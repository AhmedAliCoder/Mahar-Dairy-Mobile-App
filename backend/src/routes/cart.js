const router = require('express').Router();
const pool = require('../db');
const { requireAuth } = require('../middleware/auth');
const { HttpError, asyncHandler, str, isUuid, absUrl, parseMoney, notify } = require('../utils/helpers');

function toCartItem(req, r) {
  const price = Number(r.discount_price || r.fixed_price || r.start_price || 0);
  return {
    id: r.id,
    animalId: r.animal_id,
    animalType: r.animal_type,
    breed: r.breed,
    color: r.color,
    city: r.city,
    saleType: r.sale_type,
    price,
    mainImage: absUrl(req, r.main_image),
    ownerName: r.owner_name,
    createdAt: r.created_at,
  };
}

const SELECT = `
  SELECT c.*, a.animal_type, a.breed, a.color, a.city, a.sale_type, a.fixed_price,
         a.discount_price, a.start_price, a.main_image, a.status AS animal_status, a.owner_id,
         u.full_name AS owner_name
    FROM cart_items c
    JOIN animals a ON a.id = c.animal_id
    JOIN users u ON u.id = a.owner_id`;

router.get('/', requireAuth, asyncHandler(async (req, res) => {
  const { rows } = await pool.query(
    `${SELECT} WHERE c.user_id = $1 ORDER BY c.created_at DESC`,
    [req.user.id]
  );
  const items = rows.map((r) => toCartItem(req, r));
  const total = items.reduce((sum, i) => sum + Number(i.price || 0), 0);
  res.json({ items, total, count: items.length });
}));

router.post('/', requireAuth, asyncHandler(async (req, res) => {
  const animalId = str(req.body.animalId);
  if (!isUuid(animalId)) throw new HttpError(400, 'A valid animalId is required.');

  const a = (await pool.query('SELECT * FROM animals WHERE id = $1', [animalId])).rows[0];
  if (!a) throw new HttpError(404, 'Animal not found');
  if (a.status !== 'approved') throw new HttpError(400, 'This listing is not available.');
  if (a.sale_type !== 'fixed') throw new HttpError(400, 'Auction listings cannot be added to cart. Place a bid instead.');
  if (a.owner_id === req.user.id) throw new HttpError(403, 'You cannot add your own animal.');

  try {
    await pool.query(
      `INSERT INTO cart_items (user_id, animal_id) VALUES ($1,$2)
       ON CONFLICT (user_id, animal_id) DO NOTHING`,
      [req.user.id, animalId]
    );
  } catch (e) {
    if (e.code === '23503') throw new HttpError(400, 'Invalid cart item.');
    throw e;
  }
  const { rows } = await pool.query(`${SELECT} WHERE c.user_id = $1 AND c.animal_id = $2`, [req.user.id, animalId]);
  res.status(201).json({ message: 'Added to cart', item: rows[0] ? toCartItem(req, rows[0]) : null });
}));

router.delete('/:id', requireAuth, asyncHandler(async (req, res) => {
  if (!isUuid(req.params.id)) throw new HttpError(404, 'Cart item not found');
  const { rowCount } = await pool.query(
    'DELETE FROM cart_items WHERE id = $1 AND user_id = $2',
    [req.params.id, req.user.id]
  );
  if (!rowCount) throw new HttpError(404, 'Cart item not found');
  res.json({ message: 'Removed from cart' });
}));

router.delete('/', requireAuth, asyncHandler(async (req, res) => {
  await pool.query('DELETE FROM cart_items WHERE user_id = $1', [req.user.id]);
  res.json({ message: 'Cart cleared' });
}));

router.post('/checkout', requireAuth, asyncHandler(async (req, res) => {
  const paymentMethod = str(req.body.paymentMethod).toLowerCase() || 'cod';
  if (!['cod', 'bank', 'wallet'].includes(paymentMethod)) {
    throw new HttpError(400, 'paymentMethod must be cod, bank, or wallet.');
  }

  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const cart = (await client.query(
      `${SELECT} WHERE c.user_id = $1 FOR UPDATE OF c`,
      [req.user.id]
    )).rows;
    if (!cart.length) throw new HttpError(400, 'Your cart is empty.');

    const orders = [];
    for (const row of cart) {
      if (row.animal_status !== 'approved' || row.sale_type !== 'fixed') {
        throw new HttpError(400, `${row.animal_type || 'Listing'} is no longer available.`);
      }
      const amount = Number(row.discount_price || row.fixed_price);
      if (!amount || amount <= 0) throw new HttpError(400, 'Listing has no valid price.');

      const { rows } = await client.query(
        `INSERT INTO orders
          (animal_id, buyer_id, seller_id, amount, status, payment_method,
           shipping_name, shipping_phone, shipping_city, shipping_address, notes)
         VALUES ($1,$2,$3,$4,'pending',$5,$6,$7,$8,$9,$10) RETURNING *`,
        [
          row.animal_id, req.user.id, row.owner_id, amount, paymentMethod,
          str(req.body.shippingName), str(req.body.shippingPhone),
          str(req.body.shippingCity), str(req.body.shippingAddress), str(req.body.notes),
        ]
      );
      await client.query(`UPDATE animals SET status = 'sold', updated_at = now() WHERE id = $1`, [row.animal_id]);
      orders.push(rows[0]);
    }

    await client.query('DELETE FROM cart_items WHERE user_id = $1', [req.user.id]);
    await client.query('COMMIT');

    for (const o of orders) {
      await notify(pool, o.seller_id, {
        title: 'New order',
        body: 'A buyer purchased one of your listings.',
        type: 'order',
      });
      await notify(pool, o.buyer_id, {
        title: 'Order placed',
        body: 'Your order was placed successfully.',
        type: 'order',
      });
    }

    res.status(201).json({
      message: 'Checkout complete',
      orders: orders.map((o) => ({
        id: o.id,
        animalId: o.animal_id,
        amount: Number(o.amount),
        status: o.status,
      })),
    });
  } catch (e) {
    await client.query('ROLLBACK').catch(() => {});
    throw e;
  } finally {
    client.release();
  }
}));

module.exports = router;
