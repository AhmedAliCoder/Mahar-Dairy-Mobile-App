const router = require('express').Router();
const pool = require('../db');
const { requireAuth, canAct, enforce } = require('../middleware/auth');
const { animalUpload } = require('../middleware/upload');
const { HttpError, asyncHandler, parseMoney, str, absUrl, removeFiles, isUuid } = require('../utils/helpers');

const DAY_MS = 24 * 60 * 60 * 1000;

/** DB row -> JSON expected by Flutter AnimalModel (+ a few extras) */
function toAnimal(req, r) {
  return {
    id: r.id,
    ownerId: r.owner_id,
    animalType: r.animal_type,
    breed: r.breed,
    gender: r.gender,
    age: r.age,
    color: r.color,
    weight: r.weight,
    health: r.health,
    milk: r.milk,
    lactation: r.lactation,
    saleType: r.sale_type,
    startPrice: r.start_price === null ? null : Number(r.start_price),
    bidIncrement: r.bid_increment === null ? null : Number(r.bid_increment),
    auctionDuration: r.auction_duration,
    fixedPrice: r.fixed_price === null ? null : Number(r.fixed_price),
    discountPrice: r.discount_price === null ? null : Number(r.discount_price),
    city: r.city,
    area: r.area,
    description: r.description,
    mainImage: absUrl(req, r.main_image),
    extraImages: (r.extra_images || []).map((p) => absUrl(req, p)),
    videoUrl: absUrl(req, r.video_url),
    createdAt: r.created_at,
    // extras (ignored by the current Flutter model, useful for auction UI)
    status: r.status,
    auctionEndAt: r.auction_end_at,
    currentBid: r.current_bid === undefined || r.current_bid === null ? null : Number(r.current_bid),
    bidCount: r.bid_count === undefined ? 0 : Number(r.bid_count),
  };
}

// animal + highest bid + bid count
const SELECT_ANIMAL = `
  SELECT a.*,
         (SELECT MAX(amount) FROM bids b WHERE b.animal_id = a.id) AS current_bid,
         (SELECT COUNT(*)    FROM bids b WHERE b.animal_id = a.id) AS bid_count
  FROM animals a`;

function fileList(req, field) {
  return ((req.files && req.files[field]) || []).map((f) => `/uploads/${f.filename}`);
}

function auctionEnd(durationText) {
  const n = parseMoney(durationText);
  if (!n || n <= 0) return null;
  const unit = Number(process.env.AUCTION_DURATION_UNIT_DAYS || 1);
  return new Date(Date.now() + n * unit * DAY_MS);
}

// GET /api/animals?type=&saleType=&city=&ownerId=&status=&search=&limit=&offset=
router.get('/', asyncHandler(async (req, res) => {
  const where = [];
  const vals = [];
  const add = (sql, v) => { vals.push(v); where.push(sql.replace('?', `$${vals.length}`)); };

  if (req.query.type) add('lower(a.animal_type) = lower(?)', str(req.query.type));
  if (req.query.saleType) add('a.sale_type = ?', str(req.query.saleType));
  if (req.query.city) add('lower(a.city) = lower(?)', str(req.query.city));
  if (req.query.status) add('a.status = ?', str(req.query.status));
  if (req.query.ownerId) {
    if (!isUuid(req.query.ownerId)) return res.json({ animals: [], total: 0 });
    add('a.owner_id = ?', req.query.ownerId);
  }
  if (req.query.search) {
    vals.push(`%${str(req.query.search)}%`);
    const n = vals.length;
    where.push(`(a.breed ILIKE $${n} OR a.animal_type ILIKE $${n} OR a.city ILIKE $${n} OR a.description ILIKE $${n})`);
  }

  const limit = Math.min(Math.max(parseInt(req.query.limit, 10) || 100, 1), 200);
  const offset = Math.max(parseInt(req.query.offset, 10) || 0, 0);

  const sql = `${SELECT_ANIMAL} ${where.length ? 'WHERE ' + where.join(' AND ') : ''}
               ORDER BY a.created_at DESC LIMIT ${limit} OFFSET ${offset}`;
  const { rows } = await pool.query(sql, vals);
  res.json({ animals: rows.map((r) => toAnimal(req, r)), count: rows.length });
}));

// GET /api/animals/:id
router.get('/:id', asyncHandler(async (req, res) => {
  if (!isUuid(req.params.id)) throw new HttpError(404, 'Animal not found');
  const { rows } = await pool.query(`${SELECT_ANIMAL} WHERE a.id = $1`, [req.params.id]);
  if (!rows.length) throw new HttpError(404, 'Animal not found');
  res.json({ animal: toAnimal(req, rows[0]) });
}));

// POST /api/animals  (multipart: fields + mainImage, extraImages[], video)
router.post('/', requireAuth, animalUpload, asyncHandler(async (req, res) => {
  const mainImage = fileList(req, 'mainImage')[0] || '';
  const extraImages = fileList(req, 'extraImages');
  const videoUrl = fileList(req, 'video')[0] || '';
  const uploaded = [mainImage, ...extraImages, videoUrl].filter(Boolean);

  try {
    const b = req.body;
    const ownerId = req.user ? req.user.id : str(b.ownerId);
    if (!isUuid(ownerId)) throw new HttpError(400, 'A valid ownerId is required.');
    if (req.user && b.ownerId && req.user.role !== 'admin' && str(b.ownerId) !== req.user.id) {
      throw new HttpError(403, 'You can only create listings for yourself.');
    }

    const animalType = str(b.animalType);
    if (!animalType) throw new HttpError(400, 'animalType is required.');
    if (!mainImage) throw new HttpError(400, 'Main image is required.');

    const saleType = str(b.saleType).toLowerCase() || 'auction';
    if (!['auction', 'fixed'].includes(saleType)) throw new HttpError(400, 'saleType must be "auction" or "fixed".');

    const startPrice = parseMoney(b.startPrice);
    const bidIncrement = parseMoney(b.bidIncrement);
    const fixedPrice = parseMoney(b.fixedPrice);
    const discountPrice = parseMoney(b.discountPrice);
    let endAt = null;

    if (saleType === 'auction') {
      if (!startPrice || startPrice <= 0) throw new HttpError(400, 'Start price is required for auctions.');
      endAt = auctionEnd(b.auctionDuration);
      if (!endAt) throw new HttpError(400, 'Auction duration is required for auctions.');
    } else {
      if (!fixedPrice || fixedPrice <= 0) throw new HttpError(400, 'Fixed price is required.');
      if (discountPrice !== null && discountPrice >= fixedPrice) {
        throw new HttpError(400, 'Discount price must be lower than the fixed price.');
      }
    }

    const { rows } = await pool.query(
      `INSERT INTO animals
        (owner_id, animal_type, breed, gender, age, color, weight, health, milk, lactation,
         sale_type, start_price, bid_increment, auction_duration, auction_end_at, fixed_price, discount_price,
         city, area, description, main_image, extra_images, video_url)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18,$19,$20,$21,$22,$23)
       RETURNING id`,
      [ownerId, animalType, str(b.breed), str(b.gender), str(b.age), str(b.color), str(b.weight),
       str(b.health), str(b.milk), str(b.lactation), saleType,
       saleType === 'auction' ? startPrice : null,
       saleType === 'auction' ? bidIncrement : null,
       saleType === 'auction' ? str(b.auctionDuration) : '',
       endAt,
       saleType === 'fixed' ? fixedPrice : null,
       saleType === 'fixed' ? discountPrice : null,
       str(b.city), str(b.area), str(b.description), mainImage, extraImages, videoUrl]
    );

    const created = await pool.query(`${SELECT_ANIMAL} WHERE a.id = $1`, [rows[0].id]);
    res.status(201).json({
      message: 'Animal saved successfully',
      animalId: rows[0].id,
      animal: toAnimal(req, created.rows[0]),
    });
  } catch (e) {
    removeFiles(uploaded); // don't leave orphan uploads behind on failure
    if (e.code === '23503') return Promise.reject(new HttpError(400, 'Owner does not exist.'));
    throw e;
  }
}));

// PUT /api/animals/:id  (JSON; media is not changed here)
const TEXT_FIELDS = {
  animalType: 'animal_type', breed: 'breed', gender: 'gender', age: 'age', color: 'color',
  weight: 'weight', health: 'health', milk: 'milk', lactation: 'lactation',
  city: 'city', area: 'area', description: 'description',
};
const MONEY_FIELDS = {
  startPrice: 'start_price', bidIncrement: 'bid_increment',
  fixedPrice: 'fixed_price', discountPrice: 'discount_price',
};

router.put('/:id', requireAuth, asyncHandler(async (req, res) => {
  if (!isUuid(req.params.id)) throw new HttpError(404, 'Animal not found');
  const cur = await pool.query('SELECT owner_id FROM animals WHERE id = $1', [req.params.id]);
  if (!cur.rowCount) throw new HttpError(404, 'Animal not found');
  if (!canAct(req, cur.rows[0].owner_id)) throw new HttpError(403, 'Not allowed');

  const sets = [];
  const vals = [];
  const add = (col, v) => { vals.push(v); sets.push(`${col} = $${vals.length}`); };

  for (const [k, col] of Object.entries(TEXT_FIELDS)) {
    if (req.body[k] !== undefined) add(col, str(req.body[k]));
  }
  for (const [k, col] of Object.entries(MONEY_FIELDS)) {
    if (req.body[k] !== undefined) add(col, parseMoney(req.body[k]));
  }
  if (req.body.saleType !== undefined) {
    const st = str(req.body.saleType).toLowerCase();
    if (!['auction', 'fixed'].includes(st)) throw new HttpError(400, 'saleType must be "auction" or "fixed".');
    add('sale_type', st);
  }
  if (req.body.status !== undefined) {
    const s = str(req.body.status).toLowerCase();
    if (!['active', 'sold', 'closed'].includes(s)) throw new HttpError(400, 'Invalid status.');
    add('status', s);
  }
  if (!sets.length) throw new HttpError(400, 'Nothing to update');

  vals.push(req.params.id);
  await pool.query(`UPDATE animals SET ${sets.join(', ')}, updated_at = now() WHERE id = $${vals.length}`, vals);
  const { rows } = await pool.query(`${SELECT_ANIMAL} WHERE a.id = $1`, [req.params.id]);
  res.json({ message: 'Animal updated', animal: toAnimal(req, rows[0]) });
}));

// DELETE /api/animals/:id
router.delete('/:id', requireAuth, asyncHandler(async (req, res) => {
  if (!isUuid(req.params.id)) throw new HttpError(404, 'Animal not found');
  const cur = await pool.query('SELECT owner_id, main_image, extra_images, video_url FROM animals WHERE id = $1', [req.params.id]);
  if (!cur.rowCount) throw new HttpError(404, 'Animal not found');
  const a = cur.rows[0];
  if (!canAct(req, a.owner_id)) throw new HttpError(403, 'Not allowed');

  await pool.query('DELETE FROM animals WHERE id = $1', [req.params.id]);
  removeFiles([a.main_image, ...(a.extra_images || []), a.video_url]);
  res.json({ message: 'Animal deleted' });
}));

module.exports = router;
