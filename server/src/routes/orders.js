import { randomBytes } from 'node:crypto';
import { Router } from 'express';
import { asyncRoute, httpError, isUuid, string, parseLimitOffset } from '../http.js';

const selectOrder = `
  SELECT o.*,
    a.animal_type,
    a.breed,
    a.sale_type,
    (
      SELECT p.status
      FROM payments p
      WHERE p.order_id = o.id
      ORDER BY p.created_at DESC
      LIMIT 1
    ) AS latest_payment_status,
    ub.full_name AS buyer_name,
    us.full_name AS seller_name,
    COALESCE((
      SELECT m.file_path FROM animal_media m
      WHERE m.animal_id = a.id AND m.media_type = 'main_image'
      LIMIT 1
    ), '') AS main_image
  FROM orders o
  JOIN animals a ON a.id = o.animal_id
  JOIN users ub ON ub.id = o.buyer_id
  JOIN users us ON us.id = o.seller_id
`;

function serializeOrder(request, row) {
  const publicUrl = (filePath) => {
    if (!filePath) return '';
    if (/^https?:\/\//i.test(filePath)) return filePath;
    const baseUrl = (process.env.PUBLIC_BASE_URL ||
      `${request.protocol}://${request.get('host')}`).replace(/\/$/, '');
    return `${baseUrl}${filePath}`;
  };

  return {
    id: row.id,
    animalId: row.animal_id,
    buyerId: row.buyer_id,
    sellerId: row.seller_id,
    buyerName: row.buyer_name || '',
    sellerName: row.seller_name || '',
    amount: Number(row.amount),
    status: row.status,
    paymentMethod: row.payment_method || 'cod',
    shippingName: row.shipping_name || '',
    shippingPhone: row.shipping_phone || '',
    shippingCity: row.shipping_city || '',
    shippingAddress: row.shipping_address || '',
    notes: row.notes || '',
    animalType: row.animal_type || '',
    breed: row.breed || '',
    saleType: row.sale_type || '',
    paymentStatus: row.latest_payment_status || '',
    mainImage: publicUrl(row.main_image),
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

export function createOrderRouter({ pool, authenticate, notificationService }) {
  const router = Router();

  router.get('/', authenticate, asyncRoute(async (request, response) => {
    const { limit, offset } = parseLimitOffset(request.query);
    const isAdmin = request.auth.role === 'admin';
    const status = string(request.query.status).toLowerCase();
    const values = [];
    const conditions = [];

    if (!isAdmin) {
      values.push(request.auth.sub);
      conditions.push(`(o.buyer_id = $${values.length} OR o.seller_id = $${values.length})`);
    }

    if (status) {
      values.push(status);
      conditions.push(`o.status = $${values.length}`);
    }

    const whereClause = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
    values.push(limit);
    const limitParam = `$${values.length}`;
    values.push(offset);
    const offsetParam = `$${values.length}`;

    const sql = `
      ${selectOrder}
      ${whereClause}
      ORDER BY o.created_at DESC
      LIMIT ${limitParam} OFFSET ${offsetParam}
    `;

    const { rows } = await pool.query(sql, values);
    return response.json({
      orders: rows.map((r) => serializeOrder(request, r)),
      limit,
      offset,
    });
  }));

  router.get('/:id', authenticate, asyncRoute(async (request, response) => {
    if (!isUuid(request.params.id)) throw httpError(404, 'Order not found.');
    const { rows } = await pool.query(
      `${selectOrder} WHERE o.id = $1`,
      [request.params.id],
    );
    const order = rows[0];
    if (!order) throw httpError(404, 'Order not found.');

    const isAdmin = request.auth.role === 'admin';
    const isBuyer = order.buyer_id === request.auth.sub;
    const isSeller = order.seller_id === request.auth.sub;
    if (!isAdmin && !isBuyer && !isSeller) {
      throw httpError(403, 'You do not have access to this order.');
    }

    return response.json({ order: serializeOrder(request, order) });
  }));

  router.post('/', authenticate, asyncRoute(async (request, response) => {
    const {
      animalId,
      shippingName,
      shippingPhone,
      shippingCity,
      shippingAddress,
      notes = '',
      paymentMethod = 'cod',
    } = request.body ?? {};

    if (!isUuid(animalId)) throw httpError(400, 'A valid animalId is required.');
    if (!string(shippingName)) throw httpError(400, 'Shipping name is required.');
    if (!string(shippingPhone)) throw httpError(400, 'Shipping phone number is required.');
    if (!string(shippingCity)) throw httpError(400, 'Shipping city is required.');
    if (!string(shippingAddress)) throw httpError(400, 'Shipping address is required.');
    const normalizedMethod = paymentMethod === undefined
      ? 'cod'
      : string(paymentMethod).toLowerCase();
    if (normalizedMethod !== 'cod') {
      throw httpError(
        409,
        'Online payment is unavailable through orders. Use /api/payments/create for JazzCash Demo or Easypaisa Demo.',
      );
    }

    const client = await pool.connect();
    try {
      await client.query('BEGIN');
      const animalResult = await client.query(
        'SELECT * FROM animals WHERE id = $1 FOR UPDATE',
        [animalId],
      );
      const animal = animalResult.rows[0];
      if (!animal) throw httpError(404, 'Animal listing not found.');
      if (animal.status !== 'approved') throw httpError(400, 'This listing is not available for purchase.');
      if (animal.sale_type !== 'fixed') throw httpError(400, 'This listing is an auction. Please place bids instead.');
      if (animal.owner_id === request.auth.sub) {
        throw httpError(403, 'You cannot buy your own animal listing.');
      }

      const amount = Number(animal.discount_price || animal.fixed_price);
      if (!Number.isFinite(amount) || amount <= 0) {
        throw httpError(400, 'Animal has no valid price.');
      }

      const orderResult = await client.query(
        `INSERT INTO orders
          (animal_id, buyer_id, seller_id, amount, status, payment_method,
           shipping_name, shipping_phone, shipping_city, shipping_address, notes)
         VALUES ($1, $2, $3, $4, 'pending', $5, $6, $7, $8, $9, $10)
         RETURNING *`,
        [
          animalId,
          request.auth.sub,
          animal.owner_id,
          amount,
          normalizedMethod,
          string(shippingName),
          string(shippingPhone),
          string(shippingCity),
          string(shippingAddress),
          string(notes),
        ],
      );
      const createdOrder = orderResult.rows[0];
      await client.query(
        `INSERT INTO payments
           (order_id, buyer_id, seller_id, method, status, amount, commission,
            total_amount, transaction_id)
         VALUES ($1, $2, $3, 'cod', 'cod_pending', $4, 0, $4, $5)`,
        [
          createdOrder.id,
          request.auth.sub,
          animal.owner_id,
          amount,
          `DEMO-${Date.now()}-${randomBytes(6).toString('hex').toUpperCase()}`,
        ],
      );

      const reservedAnimal = await client.query(
        `UPDATE animals SET status = 'reserved', updated_at = NOW()
         WHERE id = $1 AND status = 'approved'
         RETURNING id`,
        [animalId],
      );
      if (!reservedAnimal.rows[0]) {
        throw httpError(409, 'This listing is no longer available for purchase.');
      }

      await client.query('COMMIT');

      if (notificationService) {
        await notificationService.notify(animal.owner_id, {
          title: 'New Order Received',
          body: `Your ${animal.animal_type} (${animal.breed}) was ordered by ${shippingName} for Rs. ${amount}.`,
          type: 'order',
          relatedType: 'order',
          relatedId: createdOrder.id,
        });
        await notificationService.notify(request.auth.sub, {
          title: 'Order Placed Successfully',
          body: `Your order for ${animal.animal_type} (${animal.breed}) of Rs. ${amount} has been placed.`,
          type: 'order',
          relatedType: 'order',
          relatedId: createdOrder.id,
        });
      }

      const orderDetail = await pool.query(
        `${selectOrder} WHERE o.id = $1`,
        [createdOrder.id],
      );

      return response.status(201).json({
        message: 'Order placed successfully.',
        order: serializeOrder(request, orderDetail.rows[0]),
      });
    } catch (error) {
      await client.query('ROLLBACK').catch((rollbackError) => {
        console.error('Failed to roll back order creation:', rollbackError);
      });
      throw error;
    } finally {
      client.release();
    }
  }));

  router.post('/from-auction', authenticate, asyncRoute(async (request, response) => {
    const { animalId, expectedBidId } = request.body ?? {};
    if (!isUuid(animalId)) throw httpError(400, 'A valid animalId is required.');
    if (expectedBidId !== undefined && !isUuid(expectedBidId)) {
      throw httpError(400, 'A valid expectedBidId is required.');
    }

    const client = await pool.connect();
    try {
      await client.query('BEGIN');
      const animalResult = await client.query(
        'SELECT * FROM animals WHERE id = $1 FOR UPDATE',
        [animalId],
      );
      const animal = animalResult.rows[0];
      if (!animal) throw httpError(404, 'Animal not found.');
      if (animal.sale_type !== 'auction') throw httpError(400, 'This listing is not an auction.');
      if (animal.status !== 'approved') {
        throw httpError(400, 'Auction is not ready to settle.');
      }

      const isOwner = animal.owner_id === request.auth.sub;
      const isAdmin = request.auth.role === 'admin';
      const endAt = animal.auction_end_at
        ? new Date(animal.auction_end_at)
        : null;
      if (!endAt || Number.isNaN(endAt.getTime())) {
        throw httpError(409, 'This auction has no valid end time.');
      }
      const hasEnded = endAt <= new Date();

      if (!hasEnded && !isOwner) {
        throw httpError(403, 'Only the listing seller can sell an active auction early.');
      }

      const existingOrder = await client.query(
        `SELECT id FROM orders
         WHERE animal_id = $1 AND status NOT IN ('cancelled', 'returned')
         LIMIT 1`,
        [animalId],
      );
      if (existingOrder.rows[0]) {
        throw httpError(409, 'An order already exists for this auction listing.');
      }

      const topBidResult = await client.query(
        `SELECT * FROM bids
         WHERE animal_id = $1 AND bidder_id <> $2 AND amount >= $3
         ORDER BY amount DESC, created_at ASC LIMIT 1`,
        [animalId, animal.owner_id, Number(animal.start_price)],
      );
      const topBid = topBidResult.rows[0];

      if (!topBid) {
        if (!hasEnded) {
          throw httpError(409, 'This auction has no valid bids to sell.');
        }
        if (!isOwner && !isAdmin) {
          throw httpError(403, 'Only the seller or Admin can close an auction with no bids.');
        }
        await client.query(
          `UPDATE animals SET status = 'closed', updated_at = NOW() WHERE id = $1`,
          [animalId],
        );
        await client.query('COMMIT');
        await notificationService?.notify(animal.owner_id, {
          title: 'Auction ended without bids',
          body: `Your ${animal.animal_type} (${animal.breed}) auction ended without a valid bid. The listing is marked unsold and can be managed for relisting.`,
          type: 'auction',
          relatedType: 'animal',
          relatedId: animal.id,
          dedupeKey: `auction_unsold:${animal.id}`,
        });
        return response.json({
          message: 'Auction closed with no bids.',
          status: 'closed',
        });
      }

      if (
        Number(topBid.amount) <= 0 ||
        topBid.bidder_id === animal.owner_id
      ) {
        throw httpError(409, 'This auction has no valid highest bidder.');
      }
      if (expectedBidId && topBid.id !== expectedBidId) {
        throw httpError(
          409,
          'The highest bid changed. Review the current bidder and confirm again.',
        );
      }
      if (!hasEnded && !isOwner) {
        throw httpError(403, 'Only the seller can sell an active auction early.');
      }
      if (
        hasEnded &&
        !isOwner &&
        !isAdmin &&
        topBid.bidder_id !== request.auth.sub
      ) {
        throw httpError(403, 'Only the winning bidder can settle this auction.');
      }

      const orderResult = await client.query(
        `INSERT INTO orders
          (animal_id, buyer_id, seller_id, amount, status, payment_method)
         VALUES ($1, $2, $3, $4, 'pending', 'cod')
         RETURNING *`,
        [animalId, topBid.bidder_id, animal.owner_id, Number(topBid.amount)],
      );
      const createdOrder = orderResult.rows[0];

      const reservedAnimal = await client.query(
        `UPDATE animals SET status = 'reserved', auction_end_at = NOW(),
           updated_at = NOW()
         WHERE id = $1 AND status = 'approved'
         RETURNING id`,
        [animalId],
      );
      if (!reservedAnimal.rows[0]) {
        throw httpError(409, 'This auction listing could not be reserved.');
      }

      await client.query('COMMIT');

      if (notificationService) {
        await notificationService.notify(topBid.bidder_id, {
          title: 'Auction won - payment pending',
          body: `You are the winning bidder for ${animal.animal_type} (${animal.breed}) at PKR ${Number(topBid.amount).toLocaleString('en-US')}. Complete demo payment from your purchases.`,
          type: 'auction',
          relatedType: 'order',
          relatedId: createdOrder.id,
          dedupeKey: `auction_winner_buyer:${createdOrder.id}`,
        });
        await notificationService.notify(animal.owner_id, {
          title: 'Winning bidder identified',
          body: `Your ${animal.animal_type} (${animal.breed}) auction has a winning bid of PKR ${Number(topBid.amount).toLocaleString('en-US')}. Payment is pending.`,
          type: 'auction',
          relatedType: 'order',
          relatedId: createdOrder.id,
          dedupeKey: `auction_winner_seller:${createdOrder.id}`,
        });
      }

      const orderDetail = await pool.query(
        `${selectOrder} WHERE o.id = $1`,
        [createdOrder.id],
      );

      return response.status(201).json({
        message: 'Auction settled into order.',
        order: serializeOrder(request, orderDetail.rows[0]),
      });
    } catch (error) {
      await client.query('ROLLBACK').catch((rollbackError) => {
        console.error('Failed to roll back auction settlement:', rollbackError);
      });
      throw error;
    } finally {
      client.release();
    }
  }));

  router.patch('/:id/status', authenticate, asyncRoute(async (request, response) => {
    if (!isUuid(request.params.id)) throw httpError(404, 'Order not found.');
    const newStatus = string(request.body.status).toLowerCase();
    const validStatuses = ['pending', 'paid', 'shipped', 'completed', 'cancelled', 'returned'];
    if (!validStatuses.includes(newStatus)) {
      throw httpError(400, `Invalid order status. Must be one of: ${validStatuses.join(', ')}`);
    }
    if (newStatus === 'paid') {
      throw httpError(409, 'Payment verification is unavailable; paid status cannot be set manually.');
    }

    const client = await pool.connect();
    try {
      await client.query('BEGIN');
      const orderResult = await client.query(
        'SELECT * FROM orders WHERE id = $1 FOR UPDATE',
        [request.params.id],
      );
      const order = orderResult.rows[0];
      if (!order) throw httpError(404, 'Order not found.');

      const isAdmin = request.auth.role === 'admin';
      const isSeller = order.seller_id === request.auth.sub;
      const isBuyer = order.buyer_id === request.auth.sub;

      const allowed =
        (order.status === 'pending' &&
          newStatus === 'cancelled' &&
          (isAdmin || isSeller || isBuyer)) ||
        (order.status === 'paid' &&
          newStatus === 'shipped' &&
          (isAdmin || isSeller)) ||
        (order.status === 'shipped' &&
          newStatus === 'completed' &&
          (isAdmin || isSeller || isBuyer)) ||
        (order.status === 'completed' &&
          newStatus === 'returned' &&
          (isAdmin || isBuyer));

      if (!allowed) {
        throw httpError(403, 'You do not have permission to transition the order to this status.');
      }

      await client.query(
        'UPDATE orders SET status = $1, updated_at = NOW() WHERE id = $2',
        [newStatus, request.params.id],
      );

      // If order is cancelled or returned, restore animal listing status to approved
      if (newStatus === 'cancelled' || newStatus === 'returned') {
        await client.query(
          `UPDATE animals
           SET status = CASE WHEN sale_type = 'auction' THEN 'closed' ELSE 'approved' END,
               updated_at = NOW()
           WHERE id = $1 AND status IN ('reserved', 'sold')`,
          [order.animal_id],
        );
        await client.query(
          `UPDATE payments
           SET status = 'failed', updated_at = NOW()
           WHERE order_id = $1 AND status IN ('pending', 'cod_pending')`,
          [order.id],
        );
      }

      await client.query('COMMIT');

      if (notificationService) {
        const notification = {
          title: 'Order Status Updated',
          body: `Order status for your transaction has been updated to "${newStatus}".`,
          type: 'order',
          relatedType: 'order',
          relatedId: order.id,
          dedupeKey: `order_status:${order.id}:${newStatus}`,
        };
        await Promise.all([
          notificationService.notify(order.buyer_id, notification),
          notificationService.notify(order.seller_id, notification),
        ]);
      }

      const updatedRow = await pool.query(
        `${selectOrder} WHERE o.id = $1`,
        [request.params.id],
      );

      return response.json({
        message: 'Order status updated successfully.',
        order: serializeOrder(request, updatedRow.rows[0]),
      });
    } catch (error) {
      await client.query('ROLLBACK').catch((rollbackError) => {
        console.error('Failed to roll back order status update:', rollbackError);
      });
      throw error;
    } finally {
      client.release();
    }
  }));

  return router;
}
