import { Router } from 'express';
import { existsSync } from 'node:fs';
import { unlink } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';
import {
  animalUpload,
  publicMediaPath,
  uploadedMediaPaths,
  validateUploadedMedia,
} from '../middleware/animal-upload.js';
import { config } from '../config.js';
import { minimumNextBid, requiredBidIncrement } from '../auction.js';

const modelScriptPath = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  '../../../ai model/predict_price.py',
);

const animalTypes = new Set(['Cow', 'Buffalo', 'Goat', 'Sheep']);
const saleTypes = new Set(['auction', 'fixed']);
const textFields = {
  breed: 'breed',
  gender: 'gender',
  age: 'age',
  color: 'color',
  weight: 'weight',
  health: 'health',
  vaccinationStatus: 'vaccination_status',
  vaccinationDetails: 'vaccination_details',
  milk: 'milk',
  lactation: 'lactation',
  breedingInfo: 'breeding_info',
  city: 'city',
  area: 'area',
  description: 'description',
};
const editableFields = new Set([
  'animalType',
  'saleType',
  ...Object.keys(textFields),
  'startPrice',
  'auctionDuration',
  'fixedPrice',
  'discountPrice',
]);

const selectAnimal = `
  SELECT a.*,
    a.ai_price,
    a.ai_health,
    a.ai_prediction_status,
    COALESCE((
      SELECT m.file_path FROM animal_media m
      WHERE m.animal_id = a.id AND m.media_type = 'main_image'
    ), '') AS main_image,
    COALESCE((
      SELECT array_agg(m.file_path ORDER BY m.position)
      FROM animal_media m
      WHERE m.animal_id = a.id AND m.media_type = 'image'
    ), ARRAY[]::TEXT[]) AS extra_images,
    COALESCE((
      SELECT m.file_path FROM animal_media m
      WHERE m.animal_id = a.id AND m.media_type = 'video'
    ), '') AS video_url
  FROM animals a`;

function httpError(status, message) {
  const error = new Error(message);
  error.status = status;
  return error;
}

function asyncRoute(handler) {
  return (request, response, next) => {
    Promise.resolve(handler(request, response, next)).catch(next);
  };
}

function string(value) {
  return typeof value === 'string' ? value.trim() : '';
}

function price(value, label, { optional = false, allowZero = false } = {}) {
  if (value === undefined || value === null || value === '') {
    if (optional) return null;
    throw httpError(400, `${label} is required.`);
  }
  const normalized = String(value).replaceAll(',', '').trim();
  if (!/^\d+(?:\.\d{1,2})?$/.test(normalized)) {
    throw httpError(400, `${label} must be a valid amount.`);
  }
  const amount = Number(normalized);
  if (!Number.isFinite(amount) || (allowZero ? amount < 0 : amount <= 0)) {
    throw httpError(400, `${label} must be greater than zero.`);
  }
  return amount;
}

function serializeAnimal(request, row) {
  const publicUrl = (filePath) => {
    if (!filePath) return '';
    if (/^https?:\/\//i.test(filePath)) return filePath;
    const baseUrl = (process.env.PUBLIC_BASE_URL ||
      `${request.protocol}://${request.get('host')}`).replace(/\/$/, '');
    return `${baseUrl}${filePath}`;
  };
  return {
    id: row.id,
    ownerId: request.auth?.role === 'admin' || request.auth?.sub === row.owner_id
      ? row.owner_id
      : '',
    animalType: row.animal_type,
    breed: row.breed,
    gender: row.gender,
    age: row.age,
    color: row.color,
    weight: row.weight,
    health: row.health,
    vaccinationStatus: row.vaccination_status,
    vaccinationDetails: row.vaccination_details,
    milk: row.milk,
    calves: row.calves || [],
    lactation: row.lactation,
    breedingInfo: row.breeding_info,
    saleType: row.sale_type,
    startPrice: row.start_price === null ? '' : String(row.start_price),
    bidIncrement: '',
    auctionDuration: row.auction_duration === null ? '' : String(row.auction_duration),
    auctionEndAt: row.auction_end_at,
    fixedPrice: row.fixed_price === null ? '' : String(row.fixed_price),
    discountPrice: row.discount_price === null ? '' : String(row.discount_price),
    city: row.city,
    area: row.area,
    description: row.description,
    mainImage: publicUrl(row.main_image),
    extraImages: (row.extra_images || []).map(publicUrl),
    videoUrl: publicUrl(row.video_url),
    status: row.status,
    moderationNote: row.moderation_note,
    reviewedAt: row.reviewed_at,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
    aiPrice: row.ai_price ?? null,
    aiHealth: row.ai_health ?? null,
    aiPredictionStatus: row.ai_prediction_status ?? null,
  };
}

function addMediaQuery(client, animalId, files) {
  const media = [
    ...(files.mainImage || []).map((file) => ({
      type: 'main_image',
      path: publicMediaPath(file),
      position: 0,
    })),
    ...(files.extraImages || []).map((file, index) => ({
      type: 'image',
      path: publicMediaPath(file),
      position: index,
    })),
    ...(files.video || []).map((file) => ({
      type: 'video',
      path: publicMediaPath(file),
      position: 0,
    })),
  ];
  return Promise.all(
    media.map((item) => client.query(
      `INSERT INTO animal_media (animal_id, media_type, file_path, position)
       VALUES ($1, $2, $3, $4)`,
      [animalId, item.type, item.path, item.position],
    )),
  );
}

async function removeUploadedFiles(files) {
  const results = await Promise.allSettled(files.map((file) => unlink(file)));
  for (const result of results) {
    if (result.status === 'rejected' && result.reason.code !== 'ENOENT') {
      console.error('Failed to clean up an animal media upload:', result.reason);
    }
  }
}

function normalizeNumber(value, fallback = 0) {
  if (value === null || value === undefined || value === '') return fallback;
  const text = String(value).replace(/[^0-9.\-]/g, '');
  const parsed = Number.parseFloat(text);
  return Number.isFinite(parsed) ? parsed : fallback;
}

function buildAnimalValues(body, { ownerId, status, reviewedBy = null }) {
  const animalType = string(body.animalType);
  if (!animalTypes.has(animalType)) {
    throw httpError(400, 'animalType must be Cow, Buffalo, Goat, or Sheep.');
  }
  const saleType = string(body.saleType).toLowerCase() || 'auction';
  if (!saleTypes.has(saleType)) {
    throw httpError(400, 'saleType must be auction or fixed.');
  }
  const startPrice = saleType === 'auction'
    ? price(body.startPrice, 'startPrice')
    : null;
  const auctionDuration = saleType === 'auction'
    ? Number(body.auctionDuration)
    : null;
  const fixedPrice = saleType === 'fixed'
    ? price(body.fixedPrice, 'fixedPrice')
    : null;
  const discountPrice = saleType === 'fixed'
    ? price(body.discountPrice, 'discountPrice', { optional: true })
    : null;
  let calves = body.calves ?? [];
  if (typeof calves === 'string') {
    try {
      calves = calves ? JSON.parse(calves) : [];
    } catch {
      throw httpError(400, 'calves must be valid JSON.');
    }
  }
  if (!Array.isArray(calves) || calves.length > 5) {
    throw httpError(400, 'calves must contain no more than five entries.');
  }
  calves = calves.map((calf) => {
    if (!calf || typeof calf !== 'object' || Array.isArray(calf) ||
        !['Male', 'Female'].includes(string(calf.gender))) {
      throw httpError(400, 'Each calf must include a valid gender.');
    }
    return {
      gender: string(calf.gender),
      color: string(calf.color),
      age: string(calf.age),
      weight: string(calf.weight),
      health: string(calf.health),
    };
  });

  if (saleType === 'auction' &&
      (!Number.isInteger(auctionDuration) || auctionDuration < 1 || auctionDuration > 90)) {
    throw httpError(400, 'auctionDuration must be between 1 and 90 days.');
  }
  if (discountPrice !== null && discountPrice >= fixedPrice) {
    throw httpError(400, 'discountPrice must be lower than fixedPrice.');
  }

  return {
    ownerId,
    animalType,
    ...Object.fromEntries(
      Object.keys(textFields).map((key) => [textFields[key], string(body[key])]),
    ),
    calves,
    saleType,
    startPrice,
    auctionDuration,
    auctionEndAt: saleType === 'auction'
      ? new Date(Date.now() + auctionDuration * 24 * 60 * 60 * 1000)
      : null,
    fixedPrice,
    discountPrice,
    status,
    reviewedBy,
  };
}

function buildAiPredictionPayload(animal) {
  const animalType = typeof animal.animalType === 'string' ? animal.animalType.trim() : '';
  const breed = typeof animal.breed === 'string' ? animal.breed.trim() : '';
  const city = typeof animal.city === 'string' ? animal.city.trim() : '';
  const location = city || (typeof animal.area === 'string' ? animal.area.trim() : '');
  const ageYears = normalizeNumber(animal.age, 0);
  const weightKg = normalizeNumber(animal.weight, 0);

  return {
    animalType,
    breed,
    ageYears,
    weightKg,
    location,
    health: typeof animal.health === 'string' ? animal.health.trim() : '',
  };
}

function invokeAiPrediction(animal) {
  if (!existsSync(modelScriptPath)) {
    return { predictedHealth: animal.health || 'Unknown', estimatedPricePKR: null, status: 'unavailable' };
  }

  const payload = JSON.stringify(buildAiPredictionPayload(animal));
  const pythonCandidates = [
    path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../../ai model/venv/Scripts/python.exe'),
    process.env.PYTHON_BIN,
    'python',
    'python3',
  ].filter(Boolean);

  let lastResult;
  for (const pythonBinary of pythonCandidates) {
    const result = spawnSync(pythonBinary, [modelScriptPath, payload], {
      encoding: 'utf8',
      windowsHide: true,
      timeout: 15000,
    });
    lastResult = result;
    if (!result.error && result.status === 0) {
      try {
        const parsed = JSON.parse(result.stdout || '{}');
        if (parsed.error) {
          console.warn('AI prediction returned error:', parsed.error);
          return { predictedHealth: animal.health || 'Unknown', estimatedPricePKR: null, status: 'unavailable' };
        }

        const estimatedPrice = parsed.estimated_price_pkr == null ? null : Number(parsed.estimated_price_pkr);
        return {
          predictedHealth: parsed.predicted_health || animal.health || 'Unknown',
          estimatedPricePKR: Number.isFinite(estimatedPrice) ? estimatedPrice : null,
          status: Number.isFinite(estimatedPrice) ? 'ready' : 'unavailable',
        };
      } catch (error) {
        console.error('Failed to parse AI prediction result:', error);
        return { predictedHealth: animal.health || 'Unknown', estimatedPricePKR: null, status: 'unavailable' };
      }
    }
  }

  if (lastResult?.error) {
    console.error('AI prediction failed:', lastResult.error);
  } else if (lastResult) {
    console.error('AI prediction script error:', lastResult.stderr || lastResult.stdout || 'Unknown error');
  }
  return { predictedHealth: animal.health || 'Unknown', estimatedPricePKR: null, status: 'unavailable' };
}

export function createAnimalRouter({
  pool,
  authenticate,
  optionalAuthenticate,
  requireRole,
  notificationService,
}) {
  if (!pool || !authenticate || !optionalAuthenticate || !requireRole) {
    throw new Error('Animal routes require the database pool and auth middleware.');
  }
  const router = Router();

  router.get('/:id/bids', optionalAuthenticate, asyncRoute(async (request, response) => {
    if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(request.params.id)) {
      throw httpError(404, 'Animal not found.');
    }
    const listing = await pool.query(
      'SELECT owner_id, status, sale_type, start_price, auction_end_at FROM animals WHERE id = $1',
      [request.params.id],
    );
    const animal = listing.rows[0];
    const maySeeBids = animal && (
      animal.status === 'approved' ||
      request.auth?.role === 'admin' ||
      request.auth?.sub === animal.owner_id
    );
    if (!maySeeBids) throw httpError(404, 'Animal not found.');

    const { rows } = await pool.query(
      `SELECT b.id, b.amount, b.created_at, b.bidder_id, u.full_name
       FROM bids b
       JOIN users u ON u.id = b.bidder_id
       WHERE b.animal_id = $1
       ORDER BY b.amount DESC, b.created_at ASC
       LIMIT 100`,
      [request.params.id],
    );
    const highestBid = rows[0] ? Number(rows[0].amount) : Number(animal.start_price);
    const minimumBid = rows.length
      ? minimumNextBid(highestBid)
      : minimumNextBid(Number(animal.start_price), false);
    return response.json({
      bids: rows.map((row) => ({
        id: row.id,
        bidderId: request.auth?.role === 'admin' || request.auth?.sub === row.bidder_id
          ? row.bidder_id
          : '',
        bidderName: request.auth?.role === 'admin' || request.auth?.sub === row.bidder_id
          ? row.full_name
          : 'Bidder',
        amount: Number(row.amount),
        createdAt: row.created_at,
      })),
      highestBid,
      minimumBid,
      requiredIncrement: requiredBidIncrement(highestBid),
      auctionEndAt: animal.auction_end_at,
    });
  }));

  router.post('/:id/bids', authenticate, asyncRoute(async (request, response) => {
    if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(request.params.id)) {
      throw httpError(404, 'Animal not found.');
    }
    const rawAmount = request.body?.amount;
    const amountText = typeof rawAmount === 'number' ? String(rawAmount) : rawAmount;
    if (typeof amountText !== 'string' || !/^\d+(?:\.\d{1,2})?$/.test(amountText)) {
      throw httpError(400, 'A valid bid amount is required.');
    }
    const amount = Number(amountText);
    if (!Number.isFinite(amount) || amount <= 0 || amount >= 1e12) {
      throw httpError(400, 'A valid bid amount is required.');
    }

    const client = await pool.connect();
    try {
      await client.query('BEGIN');
      const listingResult = await client.query(
        'SELECT * FROM animals WHERE id = $1 FOR UPDATE',
        [request.params.id],
      );
      const animal = listingResult.rows[0];
      if (!animal) throw httpError(404, 'Animal not found.');
      if (animal.sale_type !== 'auction') throw httpError(400, 'This animal is not for auction.');
      if (animal.status !== 'approved') throw httpError(400, 'This listing is not live.');
      if (animal.auction_end_at && new Date(animal.auction_end_at) <= new Date()) {
        throw httpError(400, 'This auction has ended.');
      }
      if (animal.owner_id === request.auth.sub) {
        throw httpError(403, 'You cannot bid on your own animal.');
      }

      const topResult = await client.query(
        'SELECT MAX(amount) AS highest_bid FROM bids WHERE animal_id = $1',
        [animal.id],
      );
      const highestBid = topResult.rows[0].highest_bid;
      const currentBid = highestBid === null
        ? Number(animal.start_price)
        : Number(highestBid);
      const minimumBid = minimumNextBid(currentBid, highestBid !== null);
      if (amount < minimumBid) {
        throw httpError(
          400,
          `Your bid must be at least PKR ${minimumBid.toLocaleString('en-US')}.`,
        );
      }

      const bidResult = await client.query(
        `INSERT INTO bids (animal_id, bidder_id, amount)
         VALUES ($1, $2, $3)
         RETURNING id, amount, created_at`,
        [animal.id, request.auth.sub, amount],
      );
      await client.query('COMMIT');
      const bid = bidResult.rows[0];
      return response.status(201).json({
        message: 'Bid placed.',
        bid: {
          id: bid.id,
          bidderId: request.auth.sub,
          amount: Number(bid.amount),
          createdAt: bid.created_at,
        },
      });
    } catch (error) {
      await client.query('ROLLBACK').catch((rollbackError) => {
        console.error('Failed to roll back bid:', rollbackError);
      });
      if (error.code === '23503') throw httpError(400, 'Bidder does not exist.');
      throw error;
    } finally {
      client.release();
    }
  }));

  router.get('/', optionalAuthenticate, asyncRoute(async (request, response) => {
    const values = [];
    const filters = [];
    const addFilter = (sql, value) => {
      values.push(value);
      filters.push(sql.replace('?', `$${values.length}`));
    };
    const mine = string(request.query.mine).toLowerCase() === 'true';
    const owner = request.auth?.role === 'admin';
    if (mine) {
      if (!request.auth) throw httpError(401, 'Authentication is required.');
      addFilter('a.owner_id = ?', request.auth.sub);
    } else if (request.query.ownerId && owner) {
      addFilter('a.owner_id = ?', string(request.query.ownerId));
    } else if (!owner) {
      addFilter('a.status = ?', 'approved');
    }
    if (request.query.type) {
      const type = string(request.query.type);
      if (!animalTypes.has(type)) throw httpError(400, 'Unsupported animal type.');
      addFilter('a.animal_type = ?', type);
    }
    if (request.query.saleType) {
      const saleType = string(request.query.saleType).toLowerCase();
      if (!saleTypes.has(saleType)) throw httpError(400, 'Unsupported sale type.');
      addFilter('a.sale_type = ?', saleType);
    }
    if (request.query.city) addFilter('LOWER(a.city) = LOWER(?)', string(request.query.city));
    if (request.query.status && owner) {
      addFilter('a.status = ?', string(request.query.status).toLowerCase());
    }
    if (request.query.search) {
      values.push(`%${string(request.query.search)}%`);
      const index = values.length;
      filters.push(`(a.breed ILIKE $${index} OR a.animal_type ILIKE $${index}
        OR a.city ILIKE $${index} OR a.description ILIKE $${index})`);
    }
    const limit = Math.min(Math.max(Number.parseInt(request.query.limit, 10) || 50, 1), 200);
    const offset = Math.max(Number.parseInt(request.query.offset, 10) || 0, 0);
    const { rows } = await pool.query(
      `${selectAnimal}
       ${filters.length ? `WHERE ${filters.join(' AND ')}` : ''}
       ORDER BY a.created_at DESC LIMIT ${limit} OFFSET ${offset}`,
      values,
    );
    return response.json({ animals: rows.map((row) => serializeAnimal(request, row)) });
  }));

  router.get('/:id', optionalAuthenticate, asyncRoute(async (request, response) => {
    const { rows } = await pool.query(`${selectAnimal} WHERE a.id = $1`, [request.params.id]);
    const row = rows[0];
    const maySeePrivate = request.auth?.role === 'admin' ||
      request.auth?.sub === row?.owner_id;
    if (!row || (row.status !== 'approved' && !maySeePrivate)) {
      throw httpError(404, 'Animal not found.');
    }
    return response.json({ animal: serializeAnimal(request, row) });
  }));

  router.post('/', authenticate, animalUpload, asyncRoute(async (request, response) => {
    const files = request.files || {};
    const uploadedPaths = uploadedMediaPaths(files);
    if (!files.mainImage?.[0]) {
      await removeUploadedFiles(uploadedPaths);
      throw httpError(400, 'A main image is required.');
    }
    try {
      await validateUploadedMedia(files);
    } catch (error) {
      await removeUploadedFiles(uploadedPaths);
      throw error;
    }
    const client = await pool.connect();
    try {
      const isOwner = request.auth.role === 'admin';
      const draft = string(request.body.draft).toLowerCase() === 'true';
      const status = draft ? 'draft' : isOwner ? 'approved' : 'pending';
      const animal = buildAnimalValues(request.body, {
        ownerId: request.auth.sub,
        status,
        reviewedBy: status === 'approved' ? request.auth.sub : null,
      });
      await client.query('BEGIN');
      const { rows } = await client.query(
        `INSERT INTO animals
          (owner_id, animal_type, breed, gender, age, color, weight, health,
           vaccination_status, vaccination_details, milk, lactation, breeding_info,
           sale_type, start_price, auction_duration, auction_end_at,
           fixed_price, discount_price, city, area, description, status, reviewed_at, reviewed_by,
           calves)
         VALUES
          ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,
           $18,$19,$20,$21,$22,$23,CASE WHEN $23 = 'approved' THEN NOW() ELSE NULL END,$24,
           $25)
         RETURNING id`,
        [
          animal.ownerId,
          animal.animalType,
          animal.breed,
          animal.gender,
          animal.age,
          animal.color,
          animal.weight,
          animal.health,
          animal.vaccination_status,
          animal.vaccination_details,
          animal.milk,
          animal.lactation,
          animal.breeding_info,
          animal.saleType,
          animal.startPrice,
          animal.auctionDuration,
          animal.auctionEndAt,
          animal.fixedPrice,
          animal.discountPrice,
          animal.city,
          animal.area,
          animal.description,
          animal.status,
          animal.reviewedBy,
          JSON.stringify(animal.calves),
        ],
      );
      const aiPrediction = invokeAiPrediction({
        animalType: animal.animalType,
        breed: animal.breed,
        age: animal.age,
        weight: animal.weight,
        city: animal.city,
        area: animal.area,
        health: animal.health,
      });
      await client.query(
        `UPDATE animals
         SET ai_health = $2,
             ai_price = $3,
             ai_prediction_status = $4,
             updated_at = NOW()
         WHERE id = $1`,
        [rows[0].id, aiPrediction.predictedHealth, aiPrediction.estimatedPricePKR, aiPrediction.status],
      );
      await addMediaQuery(client, rows[0].id, files);
      await client.query('COMMIT');
      const created = await pool.query(`${selectAnimal} WHERE a.id = $1`, [rows[0].id]);
      return response.status(201).json({
        animalId: rows[0].id,
        animal: serializeAnimal(request, created.rows[0]),
        message: status === 'approved'
          ? 'Owner listing published.'
          : status === 'draft'
            ? 'Animal draft saved.'
            : 'Listing submitted for Owner approval.',
      });
    } catch (error) {
      await client.query('ROLLBACK').catch((rollbackError) => {
        console.error('Failed to roll back animal creation:', rollbackError);
      });
      await removeUploadedFiles(uploadedPaths);
      if (error.code === '23503') throw httpError(401, 'The account is no longer available.');
      throw error;
    } finally {
      client.release();
    }
  }));

  router.put('/:id', authenticate, asyncRoute(async (request, response) => {
    const current = await pool.query(
      'SELECT owner_id, status FROM animals WHERE id = $1',
      [request.params.id],
    );
    const animal = current.rows[0];
    if (!animal) throw httpError(404, 'Animal not found.');
    const isOwner = request.auth.role === 'admin';
    if (!isOwner && animal.owner_id !== request.auth.sub) {
      throw httpError(403, 'You cannot edit this listing.');
    }
    if (!isOwner && !['draft', 'rejected'].includes(animal.status)) {
      throw httpError(409, 'Only draft or rejected listings can be edited.');
    }
    const fields = Object.keys(request.body || {}).filter((key) => editableFields.has(key));
    if (!fields.length) throw httpError(400, 'No editable fields were provided.');

    const body = { ...request.body };
    if (body.animalType !== undefined && !animalTypes.has(string(body.animalType))) {
      throw httpError(400, 'animalType must be Cow, Buffalo, Goat, or Sheep.');
    }
    if (body.saleType !== undefined && !saleTypes.has(string(body.saleType).toLowerCase())) {
      throw httpError(400, 'saleType must be auction or fixed.');
    }
    const columns = [];
    const values = [];
    for (const field of fields) {
      const column = field === 'animalType'
        ? 'animal_type'
        : field === 'saleType'
          ? 'sale_type'
          : textFields[field] || ({
            startPrice: 'start_price',
            auctionDuration: 'auction_duration',
            fixedPrice: 'fixed_price',
            discountPrice: 'discount_price',
          })[field];
      let value;
      if (field in textFields) {
        value = string(body[field]);
      } else if (field === 'animalType') {
        value = string(body[field]);
      } else if (field === 'saleType') {
        value = string(body[field]).toLowerCase();
      } else if (field === 'auctionDuration') {
        value = Number(body[field]);
        if (!Number.isInteger(value) || value < 1 || value > 90) {
          throw httpError(400, 'auctionDuration must be between 1 and 90 days.');
        }
      } else {
        value = price(body[field], field, {
          optional: field === 'discountPrice',
        });
      }
      values.push(value);
      columns.push(`${column} = $${values.length}`);
      if (field === 'auctionDuration') {
        values.push(new Date(Date.now() + value * 24 * 60 * 60 * 1000));
        columns.push(`auction_end_at = $${values.length}`);
      }
    }
    values.push(request.params.id);
    const updated = await pool.query(
      `UPDATE animals SET ${columns.join(', ')}, updated_at = NOW()
       WHERE id = $${values.length} RETURNING id`,
      values,
    );
    if (!updated.rows[0]) throw httpError(404, 'Animal not found.');
    const updatedAnimal = await pool.query('SELECT * FROM animals WHERE id = $1', [request.params.id]);
    const aiPrediction = invokeAiPrediction({
      animalType: updatedAnimal.rows[0]?.animal_type,
      breed: updatedAnimal.rows[0]?.breed,
      age: updatedAnimal.rows[0]?.age,
      weight: updatedAnimal.rows[0]?.weight,
      city: updatedAnimal.rows[0]?.city,
      area: updatedAnimal.rows[0]?.area,
      health: updatedAnimal.rows[0]?.health,
    });
    await pool.query(
      `UPDATE animals
       SET ai_health = $2,
           ai_price = $3,
           ai_prediction_status = $4,
           updated_at = NOW()
       WHERE id = $1`,
      [request.params.id, aiPrediction.predictedHealth, aiPrediction.estimatedPricePKR, aiPrediction.status],
    );
    const result = await pool.query(`${selectAnimal} WHERE a.id = $1`, [request.params.id]);
    return response.json({ animal: serializeAnimal(request, result.rows[0]) });
  }));

  router.post('/:id/submit', authenticate, asyncRoute(async (request, response) => {
    const updated = await pool.query(
      `UPDATE animals SET status = 'pending', moderation_note = '',
         reviewed_at = NULL, reviewed_by = NULL, updated_at = NOW()
       WHERE id = $1 AND owner_id = $2 AND status IN ('draft', 'rejected')
       RETURNING id`,
      [request.params.id, request.auth.sub],
    );
    if (!updated.rows[0]) throw httpError(404, 'Editable draft not found.');
    const result = await pool.query(`${selectAnimal} WHERE a.id = $1`, [request.params.id]);
    return response.json({
      animal: serializeAnimal(request, result.rows[0]),
      message: 'Listing submitted for Owner approval.',
    });
  }));

  router.post('/:id/moderate', authenticate, requireRole('admin'), asyncRoute(async (request, response) => {
    const action = string(request.body.action).toLowerCase();
    const status = {
      approve: 'approved',
      reject: 'rejected',
      dismiss: 'rejected',
      suspend: 'suspended',
    }[action];
    if (!status) throw httpError(400, 'action must be approve, dismiss, reject, or suspend.');
    const client = await pool.connect();
    let ownerId;
    try {
      await client.query('BEGIN');
      const current = await client.query(
        'SELECT owner_id, status FROM animals WHERE id = $1 FOR UPDATE',
        [request.params.id],
      );
      if (!current.rows[0]) throw httpError(404, 'Animal not found.');
      if (current.rows[0].status === 'sold') {
        throw httpError(409, 'A purchased animal cannot be moderated.');
      }
      ownerId = current.rows[0].owner_id;
      const updated = await client.query(
        `UPDATE animals SET status = $1, moderation_note = $2,
           reviewed_at = NOW(), reviewed_by = $3, updated_at = NOW()
         WHERE id = $4 RETURNING id`,
        [status, string(request.body.note), request.auth.sub, request.params.id],
      );
      await client.query(
        `UPDATE purchase_offers SET status = 'cancelled', updated_at = NOW()
         WHERE animal_id = $1 AND status IN ('pending', 'accepted')`,
        [request.params.id],
      );
      await client.query('COMMIT');
      if (!updated.rows[0]) throw httpError(404, 'Animal not found.');
    } catch (error) {
      await client.query('ROLLBACK').catch((rollbackError) => {
        console.error('Failed to roll back animal moderation:', rollbackError);
      });
      throw error;
    } finally {
      client.release();
    }
    const result = await pool.query(`${selectAnimal} WHERE a.id = $1`, [request.params.id]);
    if (notificationService) {
      await notificationService.notify(ownerId, {
        title: status === 'approved' ? 'Animal approved' : 'Animal submission dismissed',
        body: status === 'approved'
          ? 'Your animal listing has been approved for the marketplace.'
          : 'Your animal submission was dismissed by the Admin.',
        type: status === 'approved' ? 'animal_approved' : 'animal_dismissed',
        relatedType: 'animal',
        relatedId: request.params.id,
        dedupeKey: `animal_moderation:${request.params.id}:${status}`,
        required: true,
      });
    }
    return response.json({ animal: serializeAnimal(request, result.rows[0]) });
  }));

  router.delete('/:id', authenticate, asyncRoute(async (request, response) => {
    const client = await pool.connect();
    try {
      await client.query('BEGIN');
      const current = await client.query(
        `SELECT a.owner_id, m.file_path
         FROM animals a LEFT JOIN animal_media m ON m.animal_id = a.id
         WHERE a.id = $1 FOR UPDATE OF a`,
        [request.params.id],
      );
      if (!current.rows.length) throw httpError(404, 'Animal not found.');
      if (request.auth.role !== 'admin' &&
          current.rows[0].owner_id !== request.auth.sub) {
        throw httpError(403, 'You cannot delete this listing.');
      }
      const paths = current.rows.map((row) => row.file_path)
        .filter((filePath) => filePath && filePath.startsWith('/uploads/'))
        .map((filePath) => path.join(config.uploadDirectory, path.basename(filePath)));
      await client.query('DELETE FROM animals WHERE id = $1', [request.params.id]);
      await client.query('COMMIT');
      await removeUploadedFiles(paths);
      return response.status(204).end();
    } catch (error) {
      await client.query('ROLLBACK').catch((rollbackError) => {
        console.error('Failed to roll back animal deletion:', rollbackError);
      });
      throw error;
    } finally {
      client.release();
    }
  }));

  return router;
}
