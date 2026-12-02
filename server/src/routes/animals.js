import { Router } from 'express';
import { unlink } from 'node:fs/promises';
import path from 'node:path';
import {
  animalUpload,
  publicMediaPath,
  uploadedMediaPaths,
  validateUploadedMedia,
} from '../middleware/animal-upload.js';
import { config } from '../config.js';
import { minimumNextBid, requiredBidIncrement } from '../auction.js';
import { predictAnimalHealth, predictAnimalPrice } from '../price-prediction.js';
import { isUuid } from '../http.js';

const animalTypes = new Set(['Cow', 'Buffalo', 'Goat', 'Sheep']);
const saleTypes = new Set(['auction', 'fixed']);

function auctionEndTime(animal) {
  if (animal.auction_end_at) return new Date(animal.auction_end_at);
  if (animal.created_at && Number.isInteger(animal.auction_duration)) {
    return new Date(
      new Date(animal.created_at).getTime() +
        animal.auction_duration * 24 * 60 * 60 * 1000,
    );
  }
  return null;
}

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
    (SELECT MAX(b.amount) FROM bids b
     WHERE b.animal_id = a.id
       AND b.bidder_id <> a.owner_id
       AND b.amount >= a.start_price) AS current_highest_bid,
    (SELECT COUNT(*)::INT FROM bids b
     WHERE b.animal_id = a.id
       AND b.bidder_id <> a.owner_id
       AND b.amount >= a.start_price) AS bid_count,
    (SELECT o.status FROM orders o
     WHERE o.animal_id = a.id
       AND o.status NOT IN ('cancelled', 'returned')
     ORDER BY o.created_at DESC LIMIT 1) AS latest_order_status,
    (SELECT p.status FROM payments p
     JOIN orders o ON o.id = p.order_id
     WHERE o.animal_id = a.id
     ORDER BY p.created_at DESC LIMIT 1) AS latest_payment_status,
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

function pricePredictionInput(body = {}) {
  const animalType = string(body.animalType || body.animal_type);
  const breed = string(body.breed);
  const age = string(body.age ?? body.ageYears ?? body.age_years ?? body.ageYear ?? '');
  const weight = string(body.weight ?? body.weightKg ?? body.weight_kg ?? body.weightKg ?? '');
  const location = string(body.location || body.city || body.area);

  if (!animalType) throw httpError(400, 'animalType is required.');
  if (!breed) throw httpError(400, 'breed is required.');
  if (!age) throw httpError(400, 'age is required.');
  if (!weight) throw httpError(400, 'weight is required.');
  if (!location) throw httpError(400, 'location is required.');

  return { animalType, breed, age, weight, location };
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

function predictionDate(value, label) {
  const date = new Date(value);
  if (!Number.isFinite(date.getTime())) {
    throw httpError(400, `${label} must be a valid date.`);
  }
  return date;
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
    aiPredictedPrice: row.ai_predicted_price === null || row.ai_predicted_price === undefined
      ? null
      : Number(row.ai_predicted_price),
    aiModelVersion: row.ai_model_version || '',
    aiPredictionDate: row.ai_prediction_date || null,
    aiPredictedHealth: row.ai_predicted_health || '',
    aiHealthConfidence: row.ai_health_confidence === null ||
      row.ai_health_confidence === undefined
      ? null
      : Number(row.ai_health_confidence),
    aiHealthModelVersion: row.ai_health_model_version || '',
    aiHealthPredictionDate: row.ai_health_prediction_date || null,
    currentHighestBid: row.current_highest_bid === null ||
      row.current_highest_bid === undefined
      ? null
      : Number(row.current_highest_bid),
    bidCount: Number(row.bid_count || 0),
    city: row.city,
    area: row.area,
    description: row.description,
    mainImage: publicUrl(row.main_image),
    extraImages: (row.extra_images || []).map(publicUrl),
    videoUrl: publicUrl(row.video_url),
    status: row.status,
    moderationNote: row.moderation_note,
    latestOrderStatus: row.latest_order_status || '',
    latestPaymentStatus: row.latest_payment_status || '',
    reviewedAt: row.reviewed_at,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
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

  const hasPricePrediction = body.aiPredictedPrice !== undefined ||
    body.aiModelVersion !== undefined ||
    body.aiPredictionDate !== undefined;
  const hasHealthPrediction = body.aiPredictedHealth !== undefined ||
    body.aiHealthConfidence !== undefined ||
    body.aiHealthModelVersion !== undefined ||
    body.aiHealthPredictionDate !== undefined;
  let aiPredictedPrice = null;
  let aiModelVersion = null;
  let aiPredictionDate = null;
  let aiPredictedHealth = null;
  let aiHealthConfidence = null;
  let aiHealthModelVersion = null;
  let aiHealthPredictionDate = null;

  if (hasPricePrediction) {
    aiPredictedPrice = price(body.aiPredictedPrice, 'aiPredictedPrice');
    aiModelVersion = string(body.aiModelVersion);
    if (!aiModelVersion) throw httpError(400, 'aiModelVersion is required with aiPredictedPrice.');
    aiPredictionDate = predictionDate(body.aiPredictionDate, 'aiPredictionDate');
  }
  if (hasHealthPrediction) {
    aiPredictedHealth = string(body.aiPredictedHealth);
    aiHealthModelVersion = string(body.aiHealthModelVersion);
    if (!aiPredictedHealth || !aiHealthModelVersion) {
      throw httpError(
        400,
        'aiPredictedHealth and aiHealthModelVersion are required together.',
      );
    }
    if (
      body.aiHealthConfidence !== undefined &&
      body.aiHealthConfidence !== '' &&
      body.aiHealthConfidence !== null &&
      body.aiHealthConfidence !== 'null'
    ) {
      aiHealthConfidence = Number(body.aiHealthConfidence);
      if (!Number.isFinite(aiHealthConfidence) ||
          aiHealthConfidence < 0 ||
          aiHealthConfidence > 1) {
        throw httpError(400, 'aiHealthConfidence must be between 0 and 1.');
      }
    }
    aiHealthPredictionDate = predictionDate(
      body.aiHealthPredictionDate,
      'aiHealthPredictionDate',
    );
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
    aiPredictedPrice,
    aiModelVersion,
    aiPredictionDate,
    aiPredictedHealth,
    aiHealthConfidence,
    aiHealthModelVersion,
    aiHealthPredictionDate,
    status,
    reviewedBy,
  };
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
  const respondWithExistingSubmission = async (request, response, row) => {
    await notificationService?.notify(request.auth.sub, {
      title: row.status === 'approved' ? 'Animal listing published' : 'Animal submitted',
      body: row.status === 'approved'
        ? 'Your animal listing is now available in the marketplace.'
        : row.status === 'draft'
          ? 'Your animal draft was saved.'
          : 'Your animal listing was submitted for Admin approval.',
      type: 'animal_submission',
      relatedType: 'animal',
      relatedId: row.id,
      dedupeKey: `animal_submission:${row.id}:${row.status}`,
    });
    return response.status(200).json({
      animalId: row.id,
      animal: serializeAnimal(request, row),
      message: 'This listing was already accepted by the server.',
    });
  };

  router.post('/price-prediction', authenticate, asyncRoute(async (request, response) => {
    const input = pricePredictionInput(request.body || {});
    const requestId = string(request.body?.requestId).slice(0, 100) || 'unspecified';
    console.info('Animal price prediction request:', { requestId, ...input });
    let prediction;
    try {
      prediction = await predictAnimalPrice({ ...input, requestId });
    } catch (error) {
      if (error.code === 'MODEL_INPUT_ERROR') {
        throw httpError(422, error.message);
      }
      console.error('Animal price prediction is unavailable:', error.message);
      throw httpError(503, 'AI price prediction is temporarily unavailable.');
    }
    console.info('Animal price prediction result:', {
      requestId,
      modelVersion: prediction.modelVersion,
      predictedPrice: prediction.predictedPrice,
    });
    if (requestId !== 'unspecified' && prediction.requestId !== requestId) {
      throw httpError(502, 'AI prediction response did not match the current request.');
    }
    return response.json({
      aiPredictedPrice: prediction.predictedPrice,
      aiModelVersion: prediction.modelVersion,
      aiPredictionDate: new Date().toISOString(),
      requestId,
    });
  }));

  router.post('/health-prediction', authenticate, asyncRoute(async (request, response) => {
    const input = pricePredictionInput(request.body || {});
    const requestId = string(request.body?.requestId).slice(0, 100) || 'unspecified';
    let prediction;
    try {
      prediction = await predictAnimalHealth({ ...input, requestId });
    } catch (error) {
      if (error.code === 'MODEL_INPUT_ERROR') {
        throw httpError(422, error.message);
      }
      console.error('Animal health prediction is unavailable:', error.message);
      throw httpError(503, 'AI health prediction is temporarily unavailable.');
    }
    if (requestId !== 'unspecified' && prediction.requestId !== requestId) {
      throw httpError(502, 'AI health response did not match the current request.');
    }
    if (
      typeof prediction.predictedHealth !== 'string' ||
      !prediction.predictedHealth.trim() ||
      typeof prediction.modelVersion !== 'string' ||
      !prediction.modelVersion ||
      (prediction.confidence !== null &&
        (!Number.isFinite(prediction.confidence) ||
          prediction.confidence < 0 ||
          prediction.confidence > 1))
    ) {
      throw httpError(502, 'AI model returned an invalid health prediction.');
    }
    return response.json({
      aiPredictedHealth: prediction.predictedHealth,
      aiHealthConfidence: prediction.confidence,
      aiHealthModelVersion: prediction.modelVersion,
      aiHealthPredictionDate: new Date().toISOString(),
      requestId,
    });
  }));

  router.get('/:id/bids', optionalAuthenticate, asyncRoute(async (request, response) => {
    if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(request.params.id)) {
      throw httpError(404, 'Animal not found.');
    }
    const listing = await pool.query(
      `SELECT owner_id, status, sale_type, start_price, auction_end_at,
              auction_duration, created_at
       FROM animals WHERE id = $1`,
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
      `SELECT b.id, b.amount, b.created_at, b.bidder_id, u.full_name,
              COUNT(*) OVER()::INT AS valid_bid_count
       FROM bids b
       JOIN users u ON u.id = b.bidder_id
       WHERE b.animal_id = $1
         AND b.bidder_id <> $2
         AND b.amount >= $3
       ORDER BY b.amount DESC, b.created_at ASC
       LIMIT 100`,
      [request.params.id, animal.owner_id, Number(animal.start_price)],
    );
    const hasBids = rows.length > 0;
    const highestBid = hasBids ? Number(rows[0].amount) : null;
    const bidBasis = highestBid ?? Number(animal.start_price);
    const minimumBid = minimumNextBid(bidBasis, hasBids);
    const endAt = auctionEndTime(animal);
    return response.json({
      currentHighestBid: highestBid,
      minimumNextBid: minimumBid,
      auctionEndAt: endAt?.toISOString() ?? null,
      bidCount: Number(rows[0]?.valid_bid_count ?? 0),
      biddingAllowed: animal.sale_type === 'auction' &&
        animal.status === 'approved' &&
        endAt !== null &&
        endAt > new Date(),
      bids: rows.map((row) => ({
        id: row.id,
        bidderId: request.auth?.role === 'admin' ||
            request.auth?.sub === animal.owner_id ||
            request.auth?.sub === row.bidder_id
          ? row.bidder_id
          : '',
        bidderName: request.auth?.role === 'admin' ||
            request.auth?.sub === animal.owner_id ||
            request.auth?.sub === row.bidder_id
          ? row.full_name
          : 'Bidder',
        amount: Number(row.amount),
        createdAt: row.created_at,
      })),
      highestBid,
      minimumBid,
      requiredIncrement: requiredBidIncrement(bidBasis),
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
      const endAt = auctionEndTime(animal);
      if (!endAt || endAt <= new Date()) {
        throw httpError(400, 'This auction has ended.');
      }
      if (animal.owner_id === request.auth.sub) {
        throw httpError(403, 'You cannot bid on your own animal.');
      }

      const topResult = await client.query(
        `SELECT id, bidder_id, amount
         FROM bids
         WHERE animal_id = $1
         ORDER BY amount DESC, created_at ASC
         LIMIT 1`,
        [animal.id],
      );
      const previousBid = topResult.rows[0];
      const currentBid = !previousBid
        ? Number(animal.start_price)
        : Number(previousBid.amount);
      const minimumBid = minimumNextBid(currentBid, Boolean(previousBid));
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
      if (notificationService) {
        await notificationService.notify(animal.owner_id, {
          title: 'New highest bid received',
          body: `A new bid of PKR ${Number(bid.amount).toLocaleString('en-US')} was placed on your ${animal.animal_type} (${animal.breed}) listing.`,
          type: 'auction',
          relatedType: 'animal',
          relatedId: animal.id,
          dedupeKey: `auction_bid_seller:${bid.id}`,
        });
        await notificationService.notify(request.auth.sub, {
          title: 'You are the highest bidder',
          body: `Your bid of PKR ${Number(bid.amount).toLocaleString('en-US')} is currently the highest.`,
          type: 'auction',
          relatedType: 'animal',
          relatedId: animal.id,
          dedupeKey: `auction_bid_bidder:${bid.id}`,
        });
        if (previousBid && previousBid.bidder_id !== request.auth.sub) {
          await notificationService.notify(previousBid.bidder_id, {
            title: 'You have been outbid',
            body: `A higher bid was placed on the ${animal.animal_type} (${animal.breed}) listing.`,
            type: 'auction',
            relatedType: 'animal',
            relatedId: animal.id,
            dedupeKey: `auction_bid_outbid:${bid.id}`,
          });
        }
      }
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
    const clientOperationId = string(request.get('Idempotency-Key'));
    if (clientOperationId && !isUuid(clientOperationId)) {
      await removeUploadedFiles(uploadedPaths);
      throw httpError(400, 'Invalid animal idempotency key.');
    }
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
    let client;
    let operation = 'connect to database';
    let transactionStarted = false;
    let transactionCommitted = false;
    try {
      client = await pool.connect();
      if (clientOperationId) {
        const existing = await client.query(
          `${selectAnimal}
           WHERE a.owner_id = $1 AND a.client_operation_id = $2`,
          [request.auth.sub, clientOperationId],
        );
        if (existing.rows[0]) {
          await removeUploadedFiles(uploadedPaths);
          return await respondWithExistingSubmission(
            request,
            response,
            existing.rows[0],
          );
        }
      }
      operation = 'build animal listing';
      const isOwner = request.auth.role === 'admin';
      const draft = string(request.body.draft).toLowerCase() === 'true';
      const status = draft ? 'draft' : isOwner ? 'approved' : 'pending';
      const animal = buildAnimalValues(request.body, {
        ownerId: request.auth.sub,
        status,
        reviewedBy: status === 'approved' ? request.auth.sub : null,
      });
      operation = 'begin transaction';
      await client.query('BEGIN');
      transactionStarted = true;
      operation = 'insert animal';
      const { rows } = await client.query(
        `INSERT INTO animals
          (owner_id, animal_type, breed, gender, age, color, weight, health,
           vaccination_status, vaccination_details, milk, lactation, breeding_info,
           sale_type, start_price, auction_duration, auction_end_at,
           fixed_price, discount_price, city, area, description, status, reviewed_at, reviewed_by,
           calves, ai_predicted_price, ai_model_version, ai_prediction_date,
           ai_predicted_health, ai_health_confidence, ai_health_model_version,
           ai_health_prediction_date, client_operation_id)
         VALUES
          ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,
           $18,$19,$20,$21,$22,$23,CASE WHEN $23 = 'approved' THEN NOW() ELSE NULL END,$24,
           $25,$26,$27,$28,$29,$30,$31,$32,$33)
         ON CONFLICT (owner_id, client_operation_id)
           WHERE client_operation_id IS NOT NULL
         DO NOTHING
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
          animal.aiPredictedPrice,
          animal.aiModelVersion,
          animal.aiPredictionDate,
          animal.aiPredictedHealth,
          animal.aiHealthConfidence,
          animal.aiHealthModelVersion,
          animal.aiHealthPredictionDate,
          clientOperationId || null,
        ],
      );
      if (!rows[0] && clientOperationId) {
        operation = 'resolve duplicate animal submission';
        await client.query('ROLLBACK');
        transactionStarted = false;
        await removeUploadedFiles(uploadedPaths);
        const existing = await client.query(
          `${selectAnimal}
           WHERE a.owner_id = $1 AND a.client_operation_id = $2`,
          [request.auth.sub, clientOperationId],
        );
        if (!existing.rows[0]) {
          throw httpError(409, 'Animal submission could not be confirmed.');
        }
        return await respondWithExistingSubmission(
          request,
          response,
          existing.rows[0],
        );
      }
      operation = 'save animal media';
      await addMediaQuery(client, rows[0].id, files);
      operation = 'read created animal';
      const created = await client.query(`${selectAnimal} WHERE a.id = $1`, [rows[0].id]);
      if (!created.rows[0]) {
        throw new Error('Created animal could not be read before commit.');
      }
      const serializedAnimal = serializeAnimal(request, created.rows[0]);
      operation = 'commit transaction';
      await client.query('COMMIT');
      transactionCommitted = true;
      await notificationService?.notify(request.auth.sub, {
        title: status === 'approved' ? 'Animal listing published' : 'Animal submitted',
        body: status === 'approved'
          ? 'Your animal listing is now available in the marketplace.'
          : status === 'draft'
            ? 'Your animal draft was saved.'
            : 'Your animal listing was submitted for Admin approval.',
        type: 'animal_submission',
        relatedType: 'animal',
        relatedId: rows[0].id,
        dedupeKey: `animal_submission:${rows[0].id}:${status}`,
      });
      return response.status(201).json({
        animalId: rows[0].id,
        animal: serializedAnimal,
        message: status === 'approved'
          ? 'Owner listing published.'
          : status === 'draft'
            ? 'Animal draft saved.'
            : 'Listing submitted for Owner approval.',
      });
    } catch (error) {
      error.operation = `animal creation: ${operation}`;
      if (client && transactionStarted && !transactionCommitted) {
        await client.query('ROLLBACK').catch((rollbackError) => {
          console.error('Failed to roll back animal creation:', rollbackError);
        });
      }
      if (!transactionCommitted) {
        await removeUploadedFiles(uploadedPaths);
      }
      if (error.code === '23503') throw httpError(401, 'The account is no longer available.');
      throw error;
    } finally {
      client?.release();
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
    if (!isOwner && !['draft', 'rejected', 'closed'].includes(animal.status)) {
      throw httpError(409, 'Only draft, rejected, or unsold listings can be edited.');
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
    const result = await pool.query(`${selectAnimal} WHERE a.id = $1`, [request.params.id]);
    return response.json({ animal: serializeAnimal(request, result.rows[0]) });
  }));

  router.post('/:id/submit', authenticate, asyncRoute(async (request, response) => {
    const updated = await pool.query(
      `UPDATE animals SET status = 'pending', moderation_note = '',
         reviewed_at = NULL, reviewed_by = NULL, updated_at = NOW()
       WHERE id = $1 AND owner_id = $2 AND status IN ('draft', 'rejected', 'closed')
       RETURNING id`,
      [request.params.id, request.auth.sub],
    );
    if (!updated.rows[0]) throw httpError(404, 'Editable listing not found.');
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
      if (['reserved', 'sold'].includes(current.rows[0].status)) {
        throw httpError(409, 'A reserved or purchased animal cannot be moderated.');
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
        title: status === 'approved'
          ? 'Animal approved'
          : status === 'rejected'
            ? 'Animal rejected'
            : 'Animal listing suspended',
        body: status === 'approved'
          ? 'Your animal listing has been approved for the marketplace.'
          : status === 'rejected'
            ? `Your animal listing was rejected by the Admin.${string(request.body.note) ? ` Reason: ${string(request.body.note)}` : ''}`
            : `Your animal listing was suspended by the Admin.${string(request.body.note) ? ` Reason: ${string(request.body.note)}` : ''}`,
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
        `SELECT owner_id, status
         FROM animals
         WHERE id = $1 FOR UPDATE`,
        [request.params.id],
      );
      if (!current.rows.length) throw httpError(404, 'Animal not found.');
      if (request.auth.role !== 'admin' &&
          current.rows[0].owner_id !== request.auth.sub) {
        throw httpError(403, 'You cannot delete this listing.');
      }
      if (['reserved', 'sold'].includes(current.rows[0].status)) {
        throw httpError(409, 'Sold or reserved listings cannot be deleted.');
      }
      const closed = await client.query(
        `UPDATE animals
         SET status = 'closed',
             moderation_note = CASE
               WHEN $2 = 'admin' THEN 'Closed by admin'
               ELSE 'Closed by owner'
             END,
             updated_at = NOW()
         WHERE id = $1
           AND status NOT IN ('reserved', 'sold')
         RETURNING id`,
        [request.params.id, request.auth.role],
      );
      if (!closed.rows.length) {
        throw httpError(409, 'This listing is no longer eligible for deletion.');
      }
      await client.query('COMMIT');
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
