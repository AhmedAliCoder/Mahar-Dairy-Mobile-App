const router = require('express').Router();
const pool = require('../db');
const { requireAuth } = require('../middleware/auth');
const { HttpError, asyncHandler, isUuid, str, notify, absUrl } = require('../utils/helpers');

function toOrder(req, r) {
  return {
    id: r.id,
    animalId: r.animal_id,
    buyerId: r.buyer_id,
    sellerId: r.seller_id,
    amount: Number(r.amount),
    status: r.status,
    paymentMethod: r.payment_method,
    shippingName: r.shipping_name,
    shippingPhone: r.shipping_phone,
    shippingCity: r.shipping_city,
    shippingAddress: r.shipping_address,
    notes: r.notes,
    createdAt: r.created_at,
    animalType: r.animal_type,
    breed: r.breed,
    mainImage: absUrl(req, r.main_image),
  };
}

const SELECT = `
  SELECT o.*, a.animal_type, a.breed, a.main_image
    FROM orders o
    JOIN animals a ON a.id = o.animal_id`;

function canSee(req, o) {
  return req.user.role === 'admin' || req.user.id === o.buyer_id || req.user.id === o.seller_id;
}

router.get('/', requireAuth, asyncHandler(async (req, res) => {
  const admin = req.user.role === 'admin';
  const status = str(req.query.status).toLowerCase();
  const vals = admin ? [] : [req.user.id];
  let sql = admin
    ? `${SELECT}`
    : `${SELECT} WHERE o.buyer_id = $1 OR o.seller_id = $1`;
  if (status) {
    vals.push(status);
    sql += admin ? ` WHERE o.status = $1` : ` AND o.status = $2`;
  }
  sql += ' ORDER BY o.created_at DESC LIMIT 200';
  const { rows } = await pool.query(sql, vals);
  res.json({ orders: rows.map((r) => toOrder(req, r)) });
}));

router.get('/:id', requireAuth, asyncHandler(async (req, res) => {
  if (!isUuid(req.params.id)) throw new HttpError(404, 'Order not found');
  const { rows } = await pool.query(`${SELECT} WHERE o.id = $1`, [req.params.id]);
  if (!rows.length) throw new HttpError(404, 'Order not found');
  if (!canSee(req, rows[0])) throw new HttpError(403, 'Not allowed');
  res.json({ order: toOrder(req, rows[0]) });
}));

router.post('/', requireAuth, asyncHandler(async (req, res) => {
  const animalId = req.body.animalId;
  if (!isUuid(animalId)) throw new HttpError(400, 'A valid animalId is required.');

  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const a = (await client.query('SELECT * FROM animals WHERE id = $1 FOR UPDATE', [animalId])).rows[0];
    if (!a) throw new HttpError(404, 'Animal not found');
    if (a.status !== 'approved') throw new HttpError(400, 'This listing is not available.');
    if (a.sale_type !== 'fixed') throw new HttpError(400, 'Use bidding for auction listings.');
    if (a.owner_id === req.user.id) throw new HttpError(403, 'You cannot buy your own animal.');

    const amount = Number(a.discount_price || a.fixed_price);
    if (!amount || amount <= 0) throw new HttpError(400, 'Listing has no valid price.');

    const paymentMethod = str(req.body.paymentMethod).toLowerCase() || 'cod';
    const { rows } = await client.query(
      `INSERT INTO orders
        (animal_id, buyer_id, seller_id, amount, status, payment_method,
         shipping_name, shipping_phone, shipping_city, shipping_address, notes)
       VALUES ($1,$2,$3,$4,'pending',$5,$6,$7,$8,$9,$10) RETURNING *`,
      [
        animalId, req.user.id, a.owner_id, amount, paymentMethod,
        str(req.body.shippingName), str(req.body.shippingPhone),
        str(req.body.shippingCity), str(req.body.shippingAddress), str(req.body.notes),
      ]
    );
    await client.query(`UPDATE animals SET status = 'sold', updated_at = now() WHERE id = $1`, [animalId]);
    await client.query('DELETE FROM cart_items WHERE animal_id = $1', [animalId]);
    await client.query('COMMIT');

    await notify(pool, a.owner_id, { title: 'New order', body: 'A buyer purchased your listing.', type: 'order' });
    await notify(pool, req.user.id, { title: 'Order placed', body: 'Your order was placed successfully.', type: 'order' });

    res.status(201).json({
      message: 'Order placed',
      order: toOrder(req, { ...rows[0], animal_type: a.animal_type, breed: a.breed, main_image: a.main_image }),
    });
  } catch (e) {
    await client.query('ROLLBACK').catch(() => {});
    throw e;
  } finally {
    client.release();
  }
}));

router.post('/from-auction', requireAuth, asyncHandler(async (req, res) => {
  const animalId = req.body.animalId;
  if (!isUuid(animalId)) throw new HttpError(400, 'A valid animalId is required.');

  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const a = (await client.query('SELECT * FROM animals WHERE id = $1 FOR UPDATE', [animalId])).rows[0];
    if (!a) throw new HttpError(404, 'Animal not found');
    if (a.sale_type !== 'auction') throw new HttpError(400, 'Not an auction listing.');
    if (!['approved', 'closed'].includes(a.status)) throw new HttpError(400, 'Auction is not ready to settle.');
    const ended = a.auction_end_at && new Date(a.auction_end_at) <= new Date();
    const isOwnerOrAdmin = req.user.role === 'admin' || req.user.id === a.owner_id;
    if (!ended && !isOwnerOrAdmin) throw new HttpError(400, 'Auction has not ended yet.');

    const top = (await client.query(
      `SELECT * FROM bids WHERE animal_id = $1 ORDER BY amount DESC, created_at ASC LIMIT 1`,
      [animalId]
    )).rows[0];
    if (!top) throw new HttpError(400, 'No bids to settle.');

    const existing = await client.query('SELECT id FROM orders WHERE animal_id = $1 LIMIT 1', [animalId]);
    if (existing.rowCount) throw new HttpError(409, 'An order already exists for this listing.');

    const { rows } = await client.query(
      `INSERT INTO orders (animal_id, buyer_id, seller_id, amount, status, payment_method)
       VALUES ($1,$2,$3,$4,'pending','cod') RETURNING *`,
      [animalId, top.bidder_id, a.owner_id, top.amount]
    );
    await client.query(`UPDATE animals SET status = 'sold', updated_at = now() WHERE id = $1`, [animalId]);
    await client.query('COMMIT');

    await notify(pool, top.bidder_id, { title: 'You won the auction', body: 'Complete payment to receive the animal.', type: 'order' });
    await notify(pool, a.owner_id, { title: 'Auction settled', body: 'A winning bid was converted to an order.', type: 'order' });

    res.status(201).json({
      message: 'Auction settled',
      order: toOrder(req, { ...rows[0], animal_type: a.animal_type, breed: a.breed, main_image: a.main_image }),
    });
  } catch (e) {
    await client.query('ROLLBACK').catch(() => {});
    throw e;
  } finally {
    client.release();
  }
}));

router.put('/:id', requireAuth, asyncHandler(async (req, res) => {
  if (!isUuid(req.params.id)) throw new HttpError(404, 'Order not found');
  const status = String(req.body.status || '').toLowerCase();
  if (!['pending', 'paid', 'shipped', 'completed', 'cancelled', 'returned'].includes(status)) {
    throw new HttpError(400, 'Invalid order status.');
  }
  const cur = await pool.query('SELECT * FROM orders WHERE id = $1', [req.params.id]);
  if (!cur.rowCount) throw new HttpError(404, 'Order not found');
  const o = cur.rows[0];

  const admin = req.user.role === 'admin';
  const seller = req.user.id === o.seller_id;
  const buyer = req.user.id === o.buyer_id;
  const allowed =
    admin ||
    (seller && ['paid', 'shipped', 'completed', 'cancelled'].includes(status)) ||
    (buyer && ['cancelled', 'paid', 'returned'].includes(status));
  if (!allowed) throw new HttpError(403, 'Not allowed');

  await pool.query('UPDATE orders SET status = $1, updated_at = now() WHERE id = $2', [status, req.params.id]);
  if (status === 'cancelled' || status === 'returned') {
    await pool.query(
      `UPDATE animals SET status = 'approved', updated_at = now() WHERE id = $1 AND status = 'sold'`,
      [o.animal_id]
    );
  }
  const { rows } = await pool.query(`${SELECT} WHERE o.id = $1`, [req.params.id]);
  await notify(pool, buyer ? o.seller_id : o.buyer_id, {
    title: 'Order updated',
    body: `Status is now ${status}.`,
    type: 'order',
  });
  res.json({ message: 'Order updated', order: toOrder(req, rows[0]) });
}));

module.exports = router;
