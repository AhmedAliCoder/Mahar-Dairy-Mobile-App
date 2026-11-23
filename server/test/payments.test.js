import assert from 'node:assert/strict';
import { after, before, beforeEach, test } from 'node:test';
import { createServer } from 'node:http';
import { createAccessToken } from '../src/auth.js';
import { createApp } from '../src/app.js';

const buyerId = '11111111-1111-4111-8111-111111111111';
const sellerId = '22222222-2222-4222-8222-222222222222';
const adminId = '99999999-9999-4999-8999-999999999999';
const animalId = '33333333-3333-4333-8333-333333333333';
const orderId = '44444444-4444-4444-8444-444444444444';
const buyerToken = createAccessToken({ id: buyerId, role: 'user' });
const sellerToken = createAccessToken({ id: sellerId, role: 'user' });
const adminToken = createAccessToken({ id: adminId, role: 'admin' });

let server;
let baseUrl;
let animal;
let order;
let payments;
let nextPaymentId;
let notifications;
let failAnimalSaleUpdate;

function reset() {
  animal = {
    id: animalId,
    owner_id: sellerId,
    animal_type: 'Cow',
    breed: 'Sahiwal',
    status: 'approved',
    sale_type: 'fixed',
    fixed_price: '150000.00',
    discount_price: '145000.00',
    seller_name: 'Seller Sam',
    main_image: '/uploads/cow.jpg',
  };
  order = null;
  payments = [];
  nextPaymentId = 1;
  notifications = [];
  failAnimalSaleUpdate = false;
}

function joinedPayment(payment) {
  return {
    ...payment,
    order_amount: order?.amount,
    order_status: order?.status ?? 'pending',
    animal_id: animalId,
    animal_type: animal.animal_type,
    breed: animal.breed,
    buyer_name: 'Buyer Bob',
    seller_name: 'Seller Sam',
    main_image: animal.main_image,
  };
}

function makePool() {
  return {
    async connect() {
      let transactionSnapshot;
      return {
        async query(sql, values = []) {
          if (sql === 'BEGIN') {
            transactionSnapshot = {
              animalStatus: animal.status,
              order: order ? { ...order } : null,
              payments: payments.map((payment) => ({ ...payment })),
            };
            return { rows: [] };
          }
          if (sql === 'COMMIT') {
            transactionSnapshot = null;
            return { rows: [] };
          }
          if (sql === 'ROLLBACK') {
            if (transactionSnapshot) {
              animal.status = transactionSnapshot.animalStatus;
              order = transactionSnapshot.order;
              payments.splice(
                0,
                payments.length,
                ...transactionSnapshot.payments,
              );
            }
            return { rows: [] };
          }
          if (sql.includes('FROM animals a') && sql.includes('FOR UPDATE OF a')) {
            return { rows: [animal] };
          }
          if (sql.includes('SELECT * FROM orders') &&
              sql.includes('WHERE animal_id = $1 AND buyer_id = $2')) {
            return {
              rows: order &&
                  order.animal_id === values[0] &&
                  order.buyer_id === values[1] &&
                  order.status === 'pending'
                ? [order]
                : [],
            };
          }
          if (sql.includes('SELECT * FROM orders WHERE id = $1 FOR UPDATE')) {
            return { rows: order?.id === values[0] ? [order] : [] };
          }
          if (sql.includes('SELECT * FROM payments') && sql.includes('WHERE order_id = $1')) {
            return {
              rows: payments
                .filter((payment) => payment.order_id === values[0])
                .slice(-1),
            };
          }
          if (sql.includes('INSERT INTO orders')) {
            order = {
              id: orderId,
              animal_id: values[0],
              buyer_id: values[1],
              seller_id: values[2],
              amount: values[3],
              status: 'pending',
              payment_method: values[4],
              shipping_name: values[5],
              shipping_phone: values[6],
              shipping_city: values[7],
              shipping_address: values[8],
              notes: values[9],
            };
            return { rows: [order] };
          }
          if (sql.includes("UPDATE animals SET status = 'sold'")) {
            if (failAnimalSaleUpdate) return { rows: [] };
            animal.status = 'sold';
            return { rows: [{ id: animalId }] };
          }
          if (sql.includes("UPDATE animals SET status = 'reserved'")) {
            animal.status = 'reserved';
            return { rows: [{ id: animalId }] };
          }
          if (sql.includes("UPDATE animals SET status = 'approved'")) {
            animal.status = 'approved';
            return { rows: [{ id: animalId }] };
          }
          if (sql.includes('UPDATE animals') && sql.includes("THEN 'closed' ELSE 'approved'")) {
            animal.status = animal.sale_type === 'auction' ? 'closed' : 'approved';
            return { rows: [{ id: animalId }] };
          }
          if (sql.includes('INSERT INTO payments')) {
            const payment = {
              id: `55555555-5555-4555-8555-${String(nextPaymentId++).padStart(12, '0')}`,
              order_id: values[0],
              buyer_id: values[1],
              seller_id: values[2],
              method: values[3],
              status: values[4],
              amount: values[5],
              commission: values[6],
              total_amount: values[7],
              transaction_id: values[8],
              is_demo: true,
              created_at: new Date().toISOString(),
              updated_at: new Date().toISOString(),
            };
            payments.push(payment);
            return { rows: [{ id: payment.id }] };
          }
          if (sql.includes('FROM payments p JOIN orders o') && sql.includes('FOR UPDATE OF p, o')) {
            const payment = payments.find((item) => item.id === values[0]);
            return { rows: payment ? [joinedPayment(payment)] : [] };
          }
          if (sql.includes('FROM payments p JOIN orders o') &&
              sql.includes('WHERE p.id = $1 FOR UPDATE OF p, o')) {
            const payment = payments.find((item) => item.id === values[0]);
            return { rows: payment ? [{ ...payment, order_status: order.status }] : [] };
          }
          if (sql.includes('UPDATE payments SET status = $1')) {
            const payment = payments.find((item) => item.id === values[1]);
            if (!payment || payment.status !== 'pending') return { rows: [] };
            payment.status = values[0];
            return { rows: [{ id: payment.id }] };
          }
          if (sql.includes("UPDATE payments\n           SET status = 'failed'")) {
            const payment = payments.find((item) => item.order_id === values[0]);
            if (payment) payment.status = 'failed';
            return { rows: payment ? [{ id: payment.id }] : [] };
          }
          if (sql.includes("UPDATE payments SET status = 'cod_collected'")) {
            const payment = payments.find((item) => item.id === values[0]);
            if (payment) payment.status = 'cod_collected';
            return { rows: payment ? [{ id: payment.id }] : [] };
          }
          if (sql.includes('UPDATE orders SET status = $1')) {
            if (order) order.status = values[0];
            return { rows: [{ id: order.id }] };
          }
          if (sql.includes("UPDATE orders SET status = 'paid'")) {
            if (sql.includes("status IN ('pending', 'shipped')")) {
              if (order && order.id === values[0] && order.status !== 'completed') {
                order.status = 'paid';
              }
              return { rows: [{ id: orderId }] };
            }
            if (order && order.id === values[0] && order.status === 'pending') {
              order.status = 'paid';
            }
            return { rows: [{ id: orderId }] };
          }
          if (sql.includes("UPDATE orders SET status = 'cancelled'")) {
            if (!order || order.id !== values[0] || order.status !== 'pending') {
              return { rows: [] };
            }
            order.status = 'cancelled';
            return { rows: [{ id: order.id }] };
          }
          throw new Error(`Unexpected payment transaction query: ${sql}`);
        },
        release() {},
      };
    },
    async query(sql, values = []) {
      if (sql.trim().startsWith('SELECT 1 FROM revoked_access_tokens')) {
        return { rows: [] };
      }
      if (sql.includes('SELECT a.id, a.animal_type')) {
        return { rows: [animal] };
      }
      if (sql.includes('FROM payments p') && sql.includes('WHERE p.id = $1')) {
        const payment = payments.find((item) => item.id === values[0]);
        return { rows: payment ? [joinedPayment(payment)] : [] };
      }
      if (sql.includes('FROM payments p') && sql.includes('WHERE p.buyer_id = $1')) {
        return {
          rows: payments
            .filter((payment) => payment.buyer_id === values[0])
            .map(joinedPayment),
        };
      }
      if (sql.includes('FROM payments p') && sql.includes('ORDER BY p.created_at DESC')) {
        return { rows: payments.map(joinedPayment) };
      }
      if (sql.includes('FROM orders o') && sql.includes('WHERE o.id = $1')) {
        return {
          rows: order
            ? [{
                ...order,
                animal_type: animal.animal_type,
                breed: animal.breed,
                buyer_name: 'Buyer Bob',
                seller_name: 'Seller Sam',
                main_image: animal.main_image,
              }]
            : [],
        };
      }
      throw new Error(`Unexpected payment pool query: ${sql}`);
    },
  };
}

before(async () => {
  reset();
  server = createServer(createApp({
    pool: makePool(),
    notificationService: {
      async notify(userId, payload) {
        notifications.push({ userId, payload });
      },
    },
  }));
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  baseUrl = `http://127.0.0.1:${server.address().port}`;
});

beforeEach(reset);
after(() => server?.close());

async function request(path, { token = buyerToken, ...options } = {}) {
  return fetch(`${baseUrl}${path}`, {
    ...options,
    headers: {
      ...(token ? { authorization: `Bearer ${token}` } : {}),
      ...(options.body ? { 'content-type': 'application/json' } : {}),
      ...options.headers,
    },
  });
}

const shipping = {
  shippingName: 'Buyer Bob',
  shippingPhone: '03001234567',
  shippingCity: 'Lahore',
  shippingAddress: 'Model Town',
};

test('payment endpoints require authentication', async () => {
  assert.equal((await request('/api/payments/my-payments', { token: null })).status, 401);
  assert.equal((await request('/api/admin/payments', { token: null })).status, 401);
});

test('quote is calculated from the approved fixed-price listing', async () => {
  const response = await request(`/api/payments/quote?animalId=${animalId}`);
  assert.equal(response.status, 200);
  const { quote } = await response.json();
  assert.equal(quote.animalPrice, 145000);
  assert.equal(quote.commission, 0);
  assert.equal(quote.totalAmount, 145000);
  assert.equal(quote.sellerName, 'Seller Sam');
});

test('successful demo payment completes the reserved sale and rejects duplicate processing', async () => {
  const created = await request('/api/payments/create', {
    method: 'POST',
    body: JSON.stringify({
      animalId,
      method: 'jazzcash_demo',
      amount: 1,
      totalAmount: 1,
      ...shipping,
    }),
  });
  assert.equal(created.status, 201);
  const data = await created.json();
  assert.match(data.payment.transactionId, /^DEMO-/);
  assert.equal(data.payment.amount, 145000);
  assert.equal(data.payment.totalAmount, 145000);
  assert.equal(data.payment.status, 'pending');
  assert.equal(data.order.status, 'pending');
  assert.equal(data.payment.isDemo, true);
  assert.equal(animal.status, 'reserved');

  const success = await request(`/api/payments/${data.payment.id}/simulate-success`, {
    method: 'POST',
    body: JSON.stringify({}),
  });
  assert.equal(success.status, 200);
  assert.equal((await success.json()).payment.status, 'paid');
  assert.equal(order.status, 'paid');
  assert.equal(animal.status, 'sold');
  assert.ok(notifications.some(({ userId, payload }) =>
    userId === sellerId && payload.title.includes('payment completed'),
  ));
  assert.ok(notifications.some(({ userId, payload }) =>
    userId === buyerId && payload.title === 'Payment Successful',
  ));

  const duplicate = await request(`/api/payments/${data.payment.id}/simulate-success`, {
    method: 'POST',
    body: JSON.stringify({}),
  });
  assert.equal(duplicate.status, 409);
});

test('payment and order roll back if the reserved animal cannot be marked sold', async () => {
  const created = await request('/api/payments/create', {
    method: 'POST',
    body: JSON.stringify({
      animalId,
      method: 'jazzcash_demo',
      ...shipping,
    }),
  });
  const { payment } = await created.json();

  failAnimalSaleUpdate = true;
  const response = await request(`/api/payments/${payment.id}/simulate-success`, {
    method: 'POST',
    body: JSON.stringify({}),
  });
  failAnimalSaleUpdate = false;

  assert.equal(response.status, 409);
  assert.equal(order.status, 'pending');
  assert.equal(animal.status, 'reserved');
  assert.equal(payments.find((entry) => entry.id === payment.id).status, 'pending');
});

test('failed payments cancel the order and release the animal for resale', async () => {
  const created = await request('/api/payments/create', {
    method: 'POST',
    body: JSON.stringify({ animalId, method: 'easypaisa_demo', ...shipping }),
  });
  const { payment } = await created.json();
  const failed = await request(`/api/payments/${payment.id}/simulate-failure`, {
    method: 'POST',
    body: JSON.stringify({}),
  });
  assert.equal(failed.status, 200);
  assert.equal((await failed.json()).payment.status, 'failed');
  assert.equal(order.status, 'cancelled');
  assert.equal(animal.status, 'approved');

  const retry = await request('/api/payments/create', {
    method: 'POST',
    body: JSON.stringify({ orderId, method: 'easypaisa_demo' }),
  });
  assert.equal(retry.status, 409);
  assert.match((await retry.json()).error, /only unpaid pending orders can be retried/i);
  assert.equal(payments.find((entry) => entry.id === payment.id).status, 'failed');
});

test('failed auction payment closes the auction without marking the animal sold', async () => {
  const created = await request('/api/payments/create', {
    method: 'POST',
    body: JSON.stringify({ animalId, method: 'jazzcash_demo', ...shipping }),
  });
  const { payment } = await created.json();
  animal.sale_type = 'auction';

  const failed = await request(`/api/payments/${payment.id}/simulate-failure`, {
    method: 'POST',
    body: JSON.stringify({}),
  });

  assert.equal(failed.status, 200);
  assert.equal(order.status, 'cancelled');
  assert.equal(animal.status, 'closed');
  assert.notEqual(animal.status, 'sold');
});

test('COD is recorded as cod_pending and only an admin can mark collection', async () => {
  const created = await request('/api/payments/create', {
    method: 'POST',
    body: JSON.stringify({ animalId, method: 'cod', ...shipping }),
  });
  assert.equal(created.status, 201);
  const { payment } = await created.json();
  assert.equal(payment.status, 'cod_pending');

  const denied = await request(`/api/admin/payments/${payment.id}/cod-collected`, {
    method: 'PATCH',
    body: JSON.stringify({}),
  });
  assert.equal(denied.status, 403);

  const collected = await request(`/api/admin/payments/${payment.id}/cod-collected`, {
    token: adminToken,
    method: 'PATCH',
    body: JSON.stringify({}),
  });
  assert.equal(collected.status, 200);
  assert.equal((await collected.json()).payment.status, 'cod_collected');
  assert.equal(order.status, 'paid');
  assert.equal(animal.status, 'sold');
});

test('cancelled orders close any pending payment and block a retry', async () => {
  const created = await request('/api/payments/create', {
    method: 'POST',
    body: JSON.stringify({ animalId, method: 'jazzcash_demo', ...shipping }),
  });
  assert.equal(created.status, 201);
  const { payment } = await created.json();
  assert.equal(payment.status, 'pending');

  const cancelled = await request(`/api/orders/${order.id}/status`, {
    method: 'PATCH',
    body: JSON.stringify({ status: 'cancelled' }),
  });
  assert.equal(cancelled.status, 200);
  assert.equal(payments.at(-1)?.status, 'failed');

  const retry = await request('/api/payments/create', {
    method: 'POST',
    body: JSON.stringify({ orderId: order.id, method: 'jazzcash_demo' }),
  });
  assert.equal(retry.status, 409);
  assert.match((await retry.json()).error, /only unpaid pending orders can be retried/i);
});

test('buyer ownership and admin payment-list access are enforced', async () => {
  const created = await request('/api/payments/create', {
    method: 'POST',
    body: JSON.stringify({ animalId, method: 'jazzcash_demo', ...shipping }),
  });
  const { payment } = await created.json();

  assert.equal(
    (await request(`/api/payments/${payment.id}/simulate-success`, {
      token: sellerToken,
      method: 'POST',
      body: JSON.stringify({}),
    })).status,
    403,
  );
  assert.equal((await request('/api/admin/payments')).status, 403);
  assert.equal((await request('/api/admin/payments', { token: adminToken })).status, 200);
});
