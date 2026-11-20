import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { createServer } from 'node:http';
import { createApp } from '../src/app.js';
import { createAccessToken } from '../src/auth.js';

let server;
let baseUrl;

const buyerId = '11111111-1111-4111-8111-111111111111';
const sellerId = '22222222-2222-4222-8222-222222222222';
const animalId = '33333333-3333-4333-8333-333333333333';
const orderId = '44444444-4444-4444-8444-444444444444';

const buyerToken = createAccessToken({ id: buyerId, role: 'user' });
const sellerToken = createAccessToken({ id: sellerId, role: 'user' });
const adminToken = createAccessToken({ id: '99999999-9999-4999-8999-999999999999', role: 'admin' });

const mockOrder = {
  id: orderId,
  animal_id: animalId,
  buyer_id: buyerId,
  seller_id: sellerId,
  buyer_name: 'Buyer Bob',
  seller_name: 'Seller Sam',
  amount: '150000.00',
  status: 'pending',
  payment_method: 'cod',
  shipping_name: 'Buyer Bob',
  shipping_phone: '03001234567',
  shipping_city: 'Lahore',
  shipping_address: 'Model Town',
  notes: 'Call before delivery',
  animal_type: 'Cow',
  breed: 'Sahiwal',
  main_image: '/uploads/cow.jpg',
  created_at: new Date().toISOString(),
  updated_at: new Date().toISOString(),
};

const mockAnimal = {
  id: animalId,
  owner_id: sellerId,
  animal_type: 'Cow',
  breed: 'Sahiwal',
  sale_type: 'fixed',
  fixed_price: '150000.00',
  discount_price: null,
  status: 'approved',
};

const mockClient = {
  async query(sql, parameters = []) {
    if (sql === 'BEGIN' || sql === 'COMMIT' || sql === 'ROLLBACK') {
      return { rows: [] };
    }
    if (sql.includes('SELECT * FROM animals WHERE id = $1 FOR UPDATE')) {
      return { rows: [mockAnimal] };
    }
    if (sql.includes('INSERT INTO orders')) {
      return { rows: [mockOrder] };
    }
    if (sql.includes('INSERT INTO payments')) {
      return { rows: [{ id: '55555555-5555-4555-8555-555555555555' }] };
    }
    if (sql.includes("UPDATE animals SET status = 'reserved'")) {
      return { rows: [{ id: animalId }] };
    }
    if (sql.includes('UPDATE animals SET status = $1') || sql.includes("UPDATE animals SET status = 'sold'")) {
      return { rows: [{ id: animalId }] };
    }
    if (sql.includes('SELECT * FROM orders WHERE id = $1 FOR UPDATE')) {
      return { rows: [mockOrder] };
    }
    if (sql.includes('UPDATE orders SET status = $1')) {
      mockOrder.status = parameters[0];
      return { rows: [{ id: orderId }] };
    }
    if (sql.includes('SELECT * FROM bids WHERE animal_id = $1 ORDER BY amount DESC')) {
      return { rows: [{ id: 'bid-1', bidder_id: buyerId, amount: '160000.00' }] };
    }
    if (sql.includes('SELECT id FROM orders WHERE animal_id = $1 LIMIT 1')) {
      return { rows: [] };
    }
    return { rows: [] };
  },
  release() {},
};

const pool = {
  async connect() {
    return mockClient;
  },
  async query(sql, parameters = []) {
    if (sql.includes('SELECT o.*') && sql.includes('WHERE o.id = $1')) {
      return { rows: [mockOrder] };
    }
    if (sql.includes('SELECT o.*')) {
      return { rows: [mockOrder] };
    }
    return { rows: [] };
  },
};

before(async () => {
  const app = createApp({ pool });
  server = createServer(app);
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  baseUrl = `http://127.0.0.1:${server.address().port}`;
});

after(() => server?.close());

async function request(path, options = {}, token = buyerToken) {
  return fetch(`${baseUrl}${path}`, {
    ...options,
    headers: {
      Authorization: `Bearer ${token}`,
      'Content-Type': 'application/json',
      ...options.headers,
    },
  });
}

test('orders require authentication', async () => {
  const res = await fetch(`${baseUrl}/api/orders`);
  assert.equal(res.status, 401);
});

test('buyer can place fixed price animal order', async () => {
  const res = await request('/api/orders', {
    method: 'POST',
    body: JSON.stringify({
      animalId,
      shippingName: 'Buyer Bob',
      shippingPhone: '03001234567',
      shippingCity: 'Lahore',
      shippingAddress: 'Model Town',
      paymentMethod: 'cod',
    }),
  });
  assert.equal(res.status, 201);
  const data = await res.json();
  assert.equal(data.order.id, orderId);
  assert.equal(data.order.amount, 150000);
});

test('online payment is unavailable and cannot create an order', async () => {
  const res = await request('/api/orders', {
    method: 'POST',
    body: JSON.stringify({
      animalId,
      shippingName: 'Buyer Bob',
      shippingPhone: '03001234567',
      shippingCity: 'Lahore',
      shippingAddress: 'Model Town',
      paymentMethod: 'card',
    }),
  });
  assert.equal(res.status, 409);
  assert.match((await res.json()).error, /online payment is unavailable/i);
});

test('lists user orders', async () => {
  const res = await request('/api/orders');
  assert.equal(res.status, 200);
  const data = await res.json();
  assert.equal(Array.isArray(data.orders), true);
  assert.equal(data.orders[0].id, orderId);
});

test('reads order detail for buyer', async () => {
  const res = await request(`/api/orders/${orderId}`);
  assert.equal(res.status, 200);
  const data = await res.json();
  assert.equal(data.order.shippingName, 'Buyer Bob');
});

test('seller cannot ship until payment is confirmed', async () => {
  mockOrder.status = 'pending';
  const pending = await request(`/api/orders/${orderId}/status`, {
    method: 'PATCH',
    body: JSON.stringify({ status: 'shipped' }),
  }, sellerToken);
  assert.equal(pending.status, 403);

  mockOrder.status = 'paid';
  const res = await request(`/api/orders/${orderId}/status`, {
    method: 'PATCH',
    body: JSON.stringify({ status: 'shipped' }),
  }, sellerToken);
  assert.equal(res.status, 200);
});

test('buyer can cancel pending order', async () => {
  mockOrder.status = 'pending';
  const res = await request(`/api/orders/${orderId}/status`, {
    method: 'PATCH',
    body: JSON.stringify({ status: 'cancelled' }),
  }, buyerToken);
  assert.equal(res.status, 200);
});

test('rejects invalid order status transition', async () => {
  const res = await request(`/api/orders/${orderId}/status`, {
    method: 'PATCH',
    body: JSON.stringify({ status: 'random_status' }),
  }, sellerToken);
  assert.equal(res.status, 400);
});

test('does not allow manually marking an order as paid without payment verification', async () => {
  const res = await request(`/api/orders/${orderId}/status`, {
    method: 'PATCH',
    body: JSON.stringify({ status: 'paid' }),
  }, adminToken);
  assert.equal(res.status, 409);
  assert.match((await res.json()).error, /payment verification is unavailable/i);
});
