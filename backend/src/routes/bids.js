const router = require('express').Router({ mergeParams: true });
const pool = require('../db');
const { requireAuth } = require('../middleware/auth');
const { HttpError, asyncHandler, parseMoney, str, isUuid } = require('../utils/helpers');

// GET /api/animals/:id/bids  -> highest first
router.get('/', asyncHandler(async (req, res) => {
  if (!isUuid(req.params.id)) throw new HttpError(404, 'Animal not found');
  const { rows } = await pool.query(
    `SELECT b.id, b.amount, b.created_at, b.bidder_id, u.full_name
       FROM bids b JOIN users u ON u.id = b.bidder_id
      WHERE b.animal_id = $1
      ORDER BY b.amount DESC, b.created_at ASC
      LIMIT 100`, [req.params.id]);
  res.json({
    bids: rows.map((r) => ({
      id: r.id,
      bidderId: r.bidder_id,
      bidderName: r.full_name,
      amount: Number(r.amount),
      createdAt: r.created_at,
    })),
  });
}));

// POST /api/animals/:id/bids  { amount }
router.post('/', requireAuth, asyncHandler(async (req, res) => {
  if (!isUuid(req.params.id)) throw new HttpError(404, 'Animal not found');
  const bidderId = req.user ? req.user.id : str(req.body.bidderId);
  if (!isUuid(bidderId)) throw new HttpError(400, 'A valid bidder is required.');
  const amount = parseMoney(req.body.amount);
  if (!amount || amount <= 0) throw new HttpError(400, 'A valid bid amount is required.');

  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    // lock the listing so concurrent bids are serialized
    const a = (await client.query('SELECT * FROM animals WHERE id = $1 FOR UPDATE', [req.params.id])).rows[0];
    if (!a) throw new HttpError(404, 'Animal not found');
    if (a.sale_type !== 'auction') throw new HttpError(400, 'This animal is not for auction.');
    if (a.status !== 'approved') throw new HttpError(400, 'This listing is not live.');
    if (a.auction_end_at && new Date(a.auction_end_at) <= new Date()) throw new HttpError(400, 'This auction has ended.');
    if (a.owner_id === bidderId) throw new HttpError(403, 'You cannot bid on your own animal.');

    const top = (await client.query('SELECT MAX(amount) AS m FROM bids WHERE animal_id = $1', [a.id])).rows[0].m;
    const inc = Number(a.bid_increment || 0);
    const minBid = top === null ? Number(a.start_price) : Number(top) + inc;
    if (amount < minBid) throw new HttpError(400, `Bid must be at least ${minBid}.`);

    const { rows } = await client.query(
      'INSERT INTO bids (animal_id, bidder_id, amount) VALUES ($1,$2,$3) RETURNING id, amount, created_at',
      [a.id, bidderId, amount]);
    await client.query('COMMIT');
    res.status(201).json({
      message: 'Bid placed',
      bid: { id: rows[0].id, bidderId, amount: Number(rows[0].amount), createdAt: rows[0].created_at },
    });
  } catch (e) {
    await client.query('ROLLBACK').catch(() => {});
    if (e.code === '23503') throw new HttpError(400, 'Bidder does not exist.');
    throw e;
  } finally {
    client.release();
  }
}));

module.exports = router;
