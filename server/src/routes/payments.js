import { randomBytes } from 'node:crypto';
import { Router } from 'express';
import { asyncRoute, httpError, isUuid, parseLimitOffset, string } from '../http.js';

const paymentMethods = new Set(['jazzcash_demo', 'easypaisa_demo', 'cod']);
const paymentSelect = `
  SELECT p.*, o.status AS order_status, o.animal_id,
         a.animal_type, a.breed, ub.full_name AS buyer_name,
         us.full_name AS seller_name,
         COALESCE((
           SELECT m.file_path FROM animal_media m
           WHERE m.animal_id = a.id AND m.media_type = 'main_image'
           LIMIT 1
         ), '') AS main_image
  FROM payments p
  JOIN orders o ON o.id = p.order_id
  JOIN animals a ON a.id = o.animal_id
  JOIN users ub ON ub.id = p.buyer_id
  JOIN users us ON us.id = p.seller_id
`;

function publicUrl(request, filePath) {
  if (!filePath) return '';
  if (/^https?:\/\//i.test(filePath)) return filePath;
  const baseUrl = (process.env.PUBLIC_BASE_URL ||
    `${request.protocol}://${request.get('host')}`).replace(/\/$/, '');
  return `${baseUrl}${filePath}`;
}

function serializePayment(request, row) {
  return {
    id: row.id,
    orderId: row.order_id,
    transactionId: row.transaction_id,
    buyerId: row.buyer_id,
    sellerId: row.seller_id,
    buyerName: row.buyer_name || '',
    sellerName: row.seller_name || '',
    animalId: row.animal_id,
    animalType: row.animal_type || '',
    breed: row.breed || '',
    mainImage: publicUrl(request, row.main_image),
    method: row.method,
    status: row.status,
    amount: Number(row.amount),
    commission: Number(row.commission),
    totalAmount: Number(row.total_amount),
    orderStatus: row.order_status,
    isDemo: row.is_demo,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

function transactionId() {
  return `DEMO-${Date.now()}-${randomBytes(6).toString('hex').toUpperCase()}`;
}

function validMethod(value) {
  const method = string(value).toLowerCase();
  if (!paymentMethods.has(method)) {
    throw httpError(
      400,
      'Choose Mobile Wallet, Alternative Mobile Wallet, or Cash on Delivery.',
    );
  }
  return method;
}

async function createForOrder(client, order, method) {
  const latestResult = await client.query(
    `SELECT * FROM payments
     WHERE order_id = $1
     ORDER BY created_at DESC
     LIMIT 1
     FOR UPDATE`,
    [order.id],
  );
  const latest = latestResult.rows[0];
  if (latest?.status === 'paid' || latest?.status === 'cod_collected') {
    throw httpError(409, 'This order has already been paid.');
  }
  if (order.status !== 'pending') {
    throw httpError(409, 'Only unpaid pending orders can be retried.');
  }
  if (latest && ['pending', 'cod_pending'].includes(latest.status)) {
    if (latest.method === method) {
      return { id: latest.id, reused: true };
    }
    const updated = await client.query(
      `UPDATE payments SET method = $1, status = $2, transaction_id = $3,
         updated_at = NOW()
       WHERE id = $4 AND status IN ('pending', 'cod_pending')
       RETURNING id`,
      [
        method,
        method === 'cod' ? 'cod_pending' : 'pending',
        transactionId(),
        latest.id,
      ],
    );
    if (!updated.rows[0]) {
      throw httpError(409, 'This payment was already processed.');
    }
    return { id: updated.rows[0].id, reused: true };
  }

  const amount = Number(order.amount);
  if (!Number.isFinite(amount) || amount <= 0) {
    throw httpError(400, 'The order has an invalid amount.');
  }
  const commission = 0;
  const totalAmount = amount + commission;
  const status = method === 'cod' ? 'cod_pending' : 'pending';
  const paymentResult = await client.query(
    `INSERT INTO payments
       (order_id, buyer_id, seller_id, method, status, amount, commission,
        total_amount, transaction_id)
     VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
     RETURNING id`,
    [
      order.id,
      order.buyer_id,
      order.seller_id,
      method,
      status,
      amount,
      commission,
      totalAmount,
      transactionId(),
    ],
  );
  return { id: paymentResult.rows[0].id, reused: false };
}

function createQuoteRouter({ pool, authenticate }) {
  const router = Router();
  router.get('/', authenticate, asyncRoute(async (request, response) => {
    const animalId = string(request.query.animalId);
    if (!isUuid(animalId)) throw httpError(400, 'A valid animalId is required.');
    const result = await pool.query(
      `SELECT a.id, a.animal_type, a.breed, a.status, a.sale_type,
              a.fixed_price, a.discount_price, a.owner_id, u.full_name AS seller_name,
              COALESCE((
                SELECT m.file_path FROM animal_media m
                WHERE m.animal_id = a.id AND m.media_type = 'main_image'
                LIMIT 1
              ), '') AS main_image
       FROM animals a JOIN users u ON u.id = a.owner_id
       WHERE a.id = $1`,
      [animalId],
    );
    const animal = result.rows[0];
    if (!animal || animal.status !== 'approved' || animal.sale_type !== 'fixed') {
      throw httpError(404, 'This fixed-price listing is not available.');
    }
    if (animal.owner_id === request.auth.sub) {
      throw httpError(403, 'You cannot buy your own animal listing.');
    }
    const animalPrice = Number(animal.discount_price || animal.fixed_price);
    if (!Number.isFinite(animalPrice) || animalPrice <= 0) {
      throw httpError(400, 'Animal has no valid price.');
    }
    const commission = 0;
    return response.json({
      quote: {
        animalId: animal.id,
        animalType: animal.animal_type,
        breed: animal.breed,
        mainImage: publicUrl(request, animal.main_image),
        sellerName: animal.seller_name,
        animalPrice,
        commission,
        totalAmount: animalPrice + commission,
      },
    });
  }));
  return router;
}

export function createPaymentRouter({ pool, authenticate, notificationService }) {
  const router = Router();
  router.use('/quote', createQuoteRouter({ pool, authenticate }));

  router.post('/create', authenticate, asyncRoute(async (request, response) => {
    const method = validMethod(request.body?.method);
    const orderId = string(request.body?.orderId);
    const animalId = string(request.body?.animalId);
    if (Boolean(orderId) === Boolean(animalId)) {
      throw httpError(400, 'Provide exactly one of orderId or animalId.');
    }
    if (animalId && (
      !string(request.body?.shippingName) ||
      !string(request.body?.shippingPhone) ||
      !string(request.body?.shippingCity) ||
      !string(request.body?.shippingAddress)
    )) {
      throw httpError(400, 'Complete shipping details are required for an animal order.');
    }

    const client = await pool.connect();
    let orderIdForDetail;
    let paymentId;
    let reused = false;
    try {
      await client.query('BEGIN');
      let order;
      if (orderId) {
        if (!isUuid(orderId)) throw httpError(400, 'A valid orderId is required.');
        const orderResult = await client.query(
          'SELECT * FROM orders WHERE id = $1 FOR UPDATE',
          [orderId],
        );
        order = orderResult.rows[0];
        if (!order) throw httpError(404, 'Order not found.');
        if (order.buyer_id !== request.auth.sub) {
          throw httpError(403, 'You do not have access to this order.');
        }
      } else {
        if (!isUuid(animalId)) throw httpError(400, 'A valid animalId is required.');
        const animalResult = await client.query(
          `SELECT a.*, u.full_name AS seller_name
           FROM animals a JOIN users u ON u.id = a.owner_id
           WHERE a.id = $1 FOR UPDATE OF a`,
          [animalId],
        );
        const animal = animalResult.rows[0];
        if (!animal) {
          throw httpError(404, 'This listing is not available for purchase.');
        }
        if (animal.sale_type !== 'fixed') {
          throw httpError(400, 'This listing is an auction. Please place bids instead.');
        }
        if (animal.owner_id === request.auth.sub) {
          throw httpError(403, 'You cannot buy your own animal listing.');
        }
        const existingOrder = await client.query(
          `SELECT * FROM orders
           WHERE animal_id = $1 AND buyer_id = $2 AND status = 'pending'
           ORDER BY created_at DESC LIMIT 1 FOR UPDATE`,
          [animal.id, request.auth.sub],
        );
        order = existingOrder.rows[0];
        if (!order) {
          if (animal.status !== 'approved') {
            throw httpError(404, 'This listing is not available for purchase.');
          }
          const amount = Number(animal.discount_price || animal.fixed_price);
          if (!Number.isFinite(amount) || amount <= 0) {
            throw httpError(400, 'Animal has no valid price.');
          }
          const createdOrder = await client.query(
            `INSERT INTO orders
               (animal_id, buyer_id, seller_id, amount, status, payment_method,
                shipping_name, shipping_phone, shipping_city, shipping_address, notes)
             VALUES ($1, $2, $3, $4, 'pending', $5, $6, $7, $8, $9, $10)
             RETURNING *`,
            [
              animal.id,
              request.auth.sub,
              animal.owner_id,
              amount,
              method === 'cod' ? 'cod' : method,
              string(request.body?.shippingName),
              string(request.body?.shippingPhone),
              string(request.body?.shippingCity),
              string(request.body?.shippingAddress),
              string(request.body?.notes),
            ],
          );
          order = createdOrder.rows[0];
          const reservedAnimal = await client.query(
            `UPDATE animals SET status = 'reserved', updated_at = NOW()
             WHERE id = $1 AND status = 'approved'
             RETURNING id`,
            [animal.id],
          );
          if (!reservedAnimal.rows[0]) {
            throw httpError(409, 'This listing is no longer available for purchase.');
          }
        }
      }

      orderIdForDetail = order.id;
      const createdPayment = await createForOrder(client, order, method);
      paymentId = createdPayment.id;
      reused = createdPayment.reused;
      await client.query('COMMIT');
    } catch (error) {
      await client.query('ROLLBACK').catch((rollbackError) => {
        console.error('Failed to roll back demo payment creation:', rollbackError);
      });
      throw error;
    } finally {
      client.release();
    }

    const payment = await pool.query(
      `${paymentSelect} WHERE p.id = $1`,
      [paymentId],
    );
    const order = await pool.query(
      `SELECT o.*, a.animal_type, a.breed, ub.full_name AS buyer_name,
              us.full_name AS seller_name,
              COALESCE((
                SELECT m.file_path FROM animal_media m
                WHERE m.animal_id = a.id AND m.media_type = 'main_image'
                LIMIT 1
              ), '') AS main_image
       FROM orders o JOIN animals a ON a.id = o.animal_id
       JOIN users ub ON ub.id = o.buyer_id JOIN users us ON us.id = o.seller_id
       WHERE o.id = $1`,
      [orderIdForDetail],
    );
    if (!reused) {
      await notificationService?.notify(order.rows[0].seller_id, {
        title: 'New order received',
        body: `An order for ${order.rows[0].animal_type} (${order.rows[0].breed}) is awaiting payment.`,
        type: 'order',
        relatedType: 'order',
        relatedId: orderIdForDetail,
        dedupeKey: `order_created_seller:${orderIdForDetail}`,
      });
      await notificationService?.notify(order.rows[0].buyer_id, {
        title: 'Payment pending',
        body: `Choose a payment method to complete your order for ${order.rows[0].animal_type} (${order.rows[0].breed}).`,
        type: 'payment',
        relatedType: 'payment',
        relatedId: paymentId,
        dedupeKey: `payment_pending_buyer:${paymentId}`,
      });
    }
    return response.status(reused ? 200 : 201).json({
      payment: serializePayment(request, payment.rows[0]),
      order: serializeOrder(request, order.rows[0]),
      reused,
    });
  }));

  router.post('/:id/simulate-success', authenticate, asyncRoute(async (request, response) => {
    const payment = await simulatePayment(
      pool,
      request,
      'paid',
      notificationService,
    );
    return response.json({ payment });
  }));
  router.post('/:id/simulate-failure', authenticate, asyncRoute(async (request, response) => {
    const payment = await simulatePayment(
      pool,
      request,
      'failed',
      notificationService,
    );
    return response.json({ payment });
  }));

  router.get('/my-payments', authenticate, asyncRoute(async (request, response) => {
    const { limit, offset } = parseLimitOffset(request.query);
    const { rows } = await pool.query(
      `${paymentSelect} WHERE p.buyer_id = $1 OR p.seller_id = $1
       ORDER BY p.created_at DESC LIMIT $2 OFFSET $3`,
      [request.auth.sub, limit, offset],
    );
    return response.json({
      payments: rows.map((row) => serializePayment(request, row)),
      limit,
      offset,
    });
  }));

  router.get('/', authenticate, asyncRoute(async (request, response) => {
    const { limit, offset } = parseLimitOffset(request.query);
    const { rows } = await pool.query(
      `${paymentSelect} WHERE p.buyer_id = $1 OR p.seller_id = $1
       ORDER BY p.created_at DESC LIMIT $2 OFFSET $3`,
      [request.auth.sub, limit, offset],
    );
    return response.json({
      payments: rows.map((row) => serializePayment(request, row)),
      limit,
      offset,
    });
  }));

  router.get('/:id', authenticate, asyncRoute(async (request, response) => {
    if (!isUuid(request.params.id)) throw httpError(404, 'Payment not found.');
    const { rows } = await pool.query(
      `${paymentSelect} WHERE p.id = $1`,
      [request.params.id],
    );
    const row = rows[0];
    if (!row) throw httpError(404, 'Payment not found.');
    if (
      request.auth.role !== 'admin' &&
      row.buyer_id !== request.auth.sub &&
      row.seller_id !== request.auth.sub
    ) {
      throw httpError(403, 'You do not have access to this payment.');
    }
    return response.json({ payment: serializePayment(request, row) });
  }));
  return router;
}

async function simulatePayment(pool, request, resultStatus, notificationService) {
  if (!isUuid(request.params.id)) throw httpError(404, 'Payment not found.');
  const client = await pool.connect();
  let processedPayment;
  try {
    await client.query('BEGIN');
    const result = await client.query(
      `SELECT p.*, o.status AS order_status, o.amount AS order_amount,
              o.animal_id
       FROM payments p JOIN orders o ON o.id = p.order_id
       WHERE p.id = $1 FOR UPDATE OF p, o`,
      [request.params.id],
    );
    const payment = result.rows[0];
    if (!payment) throw httpError(404, 'Payment not found.');
    processedPayment = payment;
    if (payment.buyer_id !== request.auth.sub) {
      throw httpError(403, 'You do not have access to this payment.');
    }
    if (payment.method === 'cod') {
      throw httpError(409, 'COD payments are collected offline by the seller.');
    }
    if (
      !Number.isFinite(Number(payment.amount)) ||
      Number(payment.amount) <= 0 ||
      Number(payment.amount) !== Number(payment.order_amount) ||
      Number(payment.total_amount) !== Number(payment.amount) + Number(payment.commission)
    ) {
      throw httpError(409, 'The payment amount does not match the order.');
    }
    if (payment.status !== 'pending' || payment.order_status !== 'pending') {
      throw httpError(409, 'This payment can no longer be processed.');
    }
    const changed = await client.query(
      `UPDATE payments SET status = $1, updated_at = NOW()
       WHERE id = $2 AND status = 'pending'
       RETURNING id`,
      [resultStatus, payment.id],
    );
    if (!changed.rows[0]) throw httpError(409, 'This payment was already processed.');
    if (resultStatus === 'paid') {
      const orderUpdated = await client.query(
        `UPDATE orders SET status = 'paid', updated_at = NOW()
         WHERE id = $1 AND status = 'pending'`,
        [payment.order_id],
      );
      if (!orderUpdated.rows[0]) {
        throw httpError(409, 'The order is no longer eligible for payment.');
      }
      const soldAnimal = await client.query(
        `UPDATE animals SET status = 'sold', updated_at = NOW()
         WHERE id = $1 AND status = 'reserved'`,
        [payment.animal_id],
      );
      if (!soldAnimal.rows[0]) {
        throw httpError(409, 'The animal listing is no longer reserved for this order.');
      }
    } else {
      const cancelledOrder = await client.query(
        `UPDATE orders SET status = 'cancelled', updated_at = NOW()
         WHERE id = $1 AND status = 'pending'
         RETURNING id`,
        [payment.order_id],
      );
      if (!cancelledOrder.rows[0]) {
        throw httpError(409, 'The order is no longer eligible for cancellation.');
      }
      const releasedAnimal = await client.query(
        `UPDATE animals
         SET status = CASE WHEN sale_type = 'auction' THEN 'closed' ELSE 'approved' END,
             updated_at = NOW()
         WHERE id = $1 AND status = 'reserved'
         RETURNING id`,
        [payment.animal_id],
      );
      if (!releasedAnimal.rows[0]) {
        throw httpError(409, 'The animal listing could not be released.');
      }
    }
    await client.query('COMMIT');
  } catch (error) {
    await client.query('ROLLBACK').catch((rollbackError) => {
      console.error('Failed to roll back demo payment result:', rollbackError);
    });
    throw error;
  } finally {
    client.release();
  }
  const { rows } = await pool.query(`${paymentSelect} WHERE p.id = $1`, [
    request.params.id,
  ]);
  const updatedPayment = serializePayment(request, rows[0]);
  const payload = {
    title: resultStatus === 'paid' ? 'Payment Successful' : 'Payment Failed',
    body: resultStatus === 'paid'
      ? `Payment of PKR ${updatedPayment.amount.toLocaleString('en-US')} was completed as a practice transaction. No real money was transferred.`
      : 'The payment did not complete. The order was cancelled and the listing was released.',
    type: 'payment',
    relatedType: 'payment',
    relatedId: updatedPayment.id,
  };
  if (resultStatus === 'paid') {
    await notificationService?.notify(processedPayment.seller_id, {
      ...payload,
      title: 'Buyer payment completed',
      dedupeKey: `payment_paid_seller:${processedPayment.id}`,
    });
    await notificationService?.notify(processedPayment.buyer_id, {
      ...payload,
      dedupeKey: `payment_paid_buyer:${processedPayment.id}`,
    });
  } else {
    await notificationService?.notify(processedPayment.buyer_id, {
      ...payload,
      dedupeKey: `payment_failed_buyer:${processedPayment.id}`,
    });
  }
  return updatedPayment;
}

function serializeOrder(request, row) {
  return {
    id: row.id,
    animalId: row.animal_id,
    buyerId: row.buyer_id,
    sellerId: row.seller_id,
    buyerName: row.buyer_name || '',
    sellerName: row.seller_name || '',
    amount: Number(row.amount),
    status: row.status,
    paymentMethod: row.payment_method,
    shippingName: row.shipping_name,
    shippingPhone: row.shipping_phone,
    shippingCity: row.shipping_city,
    shippingAddress: row.shipping_address,
    notes: row.notes,
    animalType: row.animal_type || '',
    breed: row.breed || '',
    mainImage: publicUrl(request, row.main_image),
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

export function createAdminPaymentRouter({
  pool,
  authenticate,
  requireRole,
  notificationService,
}) {
  const router = Router();
  router.use(authenticate, requireRole('admin'));

  router.get('/', asyncRoute(async (request, response) => {
    const { limit, offset } = parseLimitOffset(request.query);
    const values = [];
    const conditions = [];
    const status = string(request.query.status).toLowerCase();
    const method = string(request.query.method).toLowerCase();
    if (status && status !== 'all') {
      const allowed = new Set([
        'pending', 'paid', 'failed', 'refunded', 'cod_pending', 'cod_collected',
      ]);
      if (!allowed.has(status)) throw httpError(400, 'Invalid payment status filter.');
      values.push(status);
      conditions.push(`p.status = $${values.length}`);
    }
    if (method && method !== 'all') {
      const normalizedMethod = method === 'cod' ? 'cod' : validMethod(method);
      values.push(normalizedMethod);
      conditions.push(`p.method = $${values.length}`);
    }
    const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
    values.push(limit, offset);
    const { rows } = await pool.query(
      `${paymentSelect} ${where}
       ORDER BY p.created_at DESC LIMIT $${values.length - 1} OFFSET $${values.length}`,
      values,
    );
    return response.json({
      payments: rows.map((row) => serializePayment(request, row)),
      limit,
      offset,
    });
  }));

  router.patch('/:id/cod-collected', asyncRoute(async (request, response) => {
    if (!isUuid(request.params.id)) throw httpError(404, 'Payment not found.');
    const client = await pool.connect();
    try {
      await client.query('BEGIN');
      const result = await client.query(
        `SELECT p.*, o.status AS order_status, o.animal_id
         FROM payments p JOIN orders o ON o.id = p.order_id
         WHERE p.id = $1 FOR UPDATE OF p, o`,
        [request.params.id],
      );
      const payment = result.rows[0];
      if (!payment) throw httpError(404, 'Payment not found.');
      if (payment.method !== 'cod' || payment.status !== 'cod_pending') {
        throw httpError(409, 'Only pending COD payments can be marked collected.');
      }
      if (!['pending', 'shipped', 'completed'].includes(payment.order_status)) {
        throw httpError(409, 'This order is not eligible for COD collection.');
      }
      await client.query(
        `UPDATE payments SET status = 'cod_collected', updated_at = NOW()
         WHERE id = $1 AND status = 'cod_pending'`,
        [payment.id],
      );
      if (payment.order_status !== 'completed') {
        const orderUpdated = await client.query(
          `UPDATE orders SET status = 'paid', updated_at = NOW()
           WHERE id = $1 AND status IN ('pending', 'shipped')`,
          [payment.order_id],
        );
        if (!orderUpdated.rows[0]) {
          throw httpError(409, 'The order is no longer eligible for COD collection.');
        }
      }
      const soldAnimal = await client.query(
        `UPDATE animals SET status = 'sold', updated_at = NOW()
         WHERE id = $1 AND status = 'reserved'`,
        [payment.animal_id],
      );
      if (!soldAnimal.rows[0]) {
        throw httpError(409, 'The animal listing is no longer reserved for this order.');
      }
      await client.query('COMMIT');
    } catch (error) {
      await client.query('ROLLBACK').catch((rollbackError) => {
        console.error('Failed to roll back COD collection update:', rollbackError);
      });
      throw error;
    } finally {
      client.release();
    }
    const { rows } = await pool.query(
      `${paymentSelect} WHERE p.id = $1`,
      [request.params.id],
    );
    const paymentRow = rows[0];
    await notificationService?.notify(paymentRow.seller_id, {
      title: 'Cash payment collected',
      body: `The pending cash-on-delivery payment for PKR ${Number(paymentRow.amount).toLocaleString('en-US')} was marked collected.`,
      type: 'payment',
      relatedType: 'payment',
      relatedId: paymentRow.id,
      dedupeKey: `payment_cod_collected_seller:${paymentRow.id}`,
    });
    await notificationService?.notify(paymentRow.buyer_id, {
      title: 'Cash payment confirmed',
      body: `Your cash-on-delivery payment for PKR ${Number(paymentRow.amount).toLocaleString('en-US')} was marked collected.`,
      type: 'payment',
      relatedType: 'payment',
      relatedId: paymentRow.id,
      dedupeKey: `payment_cod_collected_buyer:${paymentRow.id}`,
    });
    return response.json({ payment: serializePayment(request, paymentRow) });
  }));
  return router;
}
