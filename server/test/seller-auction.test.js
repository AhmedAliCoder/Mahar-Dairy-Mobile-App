import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { createServer } from 'node:http';
import { createAccessToken } from '../src/auth.js';
import { createApp } from '../src/app.js';

const animalId = 'c03cfe0e-e6df-448a-995c-c0e0a1a0d4a0';
const sellerId = 'a4f86c49-d17f-4d3e-83d6-d14981aa0fc3';
const firstBidderId = '2238192b-83b8-4e16-9f9e-38a3f7397058';
const secondBidderId = '42c0a796-c6da-4a34-9b1f-e1ad6c9a0861';
const adminId = 'ae2f1097-3fbf-4241-8807-2e6e4bcb0da1';
const tokens = new Map([
  [sellerId, createAccessToken({ id: sellerId, role: 'user' })],
  [firstBidderId, createAccessToken({ id: firstBidderId, role: 'user' })],
  [secondBidderId, createAccessToken({ id: secondBidderId, role: 'user' })],
  [adminId, createAccessToken({ id: adminId, role: 'admin' })],
]);
const state = {
  animal: null,
  bids: [],
  orders: [],
  notifications: [],
};
let lockTail = Promise.resolve();
let server;
let baseUrl;

function reset({ endAt = new Date(Date.now() + 60_000), bids = [] } = {}) {
  state.animal = {
    id: animalId,
    owner_id: sellerId,
    animal_type: 'Cow',
    breed: 'Sahiwal',
    sale_type: 'auction',
    status: 'approved',
    start_price: '1000.00',
    auction_end_at: endAt,
  };
  state.bids = bids.map((bid, index) => ({
    id: `c03cfe0e-e6df-448a-995c-c0e0a1a0d4a${index}`,
    animal_id: animalId,
    bidder_id: bid.bidderId,
    amount: String(bid.amount),
    created_at: new Date(Date.now() + index).toISOString(),
  }));
  state.orders = [];
  state.notifications = [];
  lockTail = Promise.resolve();
}

const pool = {
  async query(sql, parameters = []) {
    if (sql.trim().startsWith('SELECT 1 FROM revoked_access_tokens')) {
      return { rows: [] };
    }
    if (sql.includes('INSERT INTO notifications')) {
      state.notifications.push({ userId: parameters[0], type: parameters[3] });
      return { rows: [{ id: `${state.notifications.length}` }] };
    }
    if (sql.includes('SELECT o.*')) {
      const order = state.orders.find((item) => item.id === parameters.at(-1));
      return {
        rows: order
          ? [{
              ...order,
              buyer_name: 'Winning Buyer',
              seller_name: 'Animal Seller',
              animal_type: 'Cow',
              breed: 'Sahiwal',
              sale_type: 'auction',
              latest_payment_status: '',
              main_image: '',
            }]
          : [],
      };
    }
    throw new Error(`Unexpected seller-auction pool query: ${sql}`);
  },
  async connect() {
    let unlock = () => {};
    return {
      async query(sql, parameters = []) {
        if (sql === 'BEGIN') return { rows: [] };
        if (sql === 'COMMIT' || sql === 'ROLLBACK') {
          unlock();
          return { rows: [] };
        }
        if (sql.includes('FROM animals WHERE id = $1 FOR UPDATE')) {
          const previous = lockTail;
          lockTail = new Promise((resolve) => {
            unlock = resolve;
          });
          await previous;
          return { rows: [{ ...state.animal }] };
        }
        if (sql.includes('FROM orders') && sql.includes('animal_id = $1')) {
          return {
            rows: state.orders.map((order) => ({ id: order.id })),
          };
        }
        if (sql.includes('FROM bids') && sql.includes('ORDER BY amount DESC')) {
          const highest = [...state.bids].sort(
            (left, right) =>
              Number(right.amount) - Number(left.amount) ||
              left.created_at.localeCompare(right.created_at),
          ).find(
            (bid) =>
              bid.bidder_id !== state.animal.owner_id &&
              Number(bid.amount) >= Number(state.animal.start_price),
          );
          return { rows: highest ? [{ ...highest }] : [] };
        }
        if (sql.includes('highest_bidder_id')) {
          const highest = [...state.bids].sort(
            (left, right) =>
              Number(right.amount) - Number(left.amount) ||
              left.created_at.localeCompare(right.created_at),
          )[0];
          return {
            rows: [{
              highest_bid: highest?.amount ?? null,
              highest_bidder_id: highest?.bidder_id ?? null,
            }],
          };
        }
        if (sql.includes('INSERT INTO bids')) {
          const bid = {
            id: `bid-${state.bids.length + 1}`,
            animal_id: animalId,
            bidder_id: parameters[1],
            amount: String(parameters[2]),
            created_at: new Date().toISOString(),
          };
          state.bids.push(bid);
          return { rows: [bid] };
        }
        if (sql.includes('INSERT INTO orders')) {
          const order = {
            id: `order-${state.orders.length + 1}`,
            animal_id: parameters[0],
            buyer_id: parameters[1],
            seller_id: parameters[2],
            amount: String(parameters[3]),
            status: 'pending',
            payment_method: 'cod',
            shipping_name: '',
            shipping_phone: '',
            shipping_city: '',
            shipping_address: '',
            notes: '',
            created_at: new Date().toISOString(),
            updated_at: new Date().toISOString(),
          };
          state.orders.push(order);
          return { rows: [order] };
        }
        if (sql.includes("UPDATE animals SET status = 'reserved'")) {
          state.animal.status = 'reserved';
          if (sql.includes('auction_end_at = NOW()')) {
            state.animal.auction_end_at = new Date();
          }
          return { rows: [{ id: animalId }] };
        }
        if (sql.includes("UPDATE animals SET status = 'closed'")) {
          state.animal.status = 'closed';
          return { rows: [{ id: animalId }] };
        }
        throw new Error(`Unexpected seller-auction transaction query: ${sql}`);
      },
      release() {},
    };
  },
};

before(async () => {
  server = createServer(createApp({ pool }));
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  baseUrl = `http://127.0.0.1:${server.address().port}`;
});

after(async () => {
  await new Promise((resolve, reject) =>
    server.close((error) => (error ? reject(error) : resolve())),
  );
});

async function request(path, { method = 'GET', userId, body } = {}) {
  return fetch(`${baseUrl}${path}`, {
    method,
    headers: {
      ...(userId ? { authorization: `Bearer ${tokens.get(userId)}` } : {}),
      ...(body ? { 'content-type': 'application/json' } : {}),
    },
    ...(body ? { body: JSON.stringify(body) } : {}),
  });
}

test('seller cannot bid on their own listing', async () => {
  reset();
  const response = await request(`/api/animals/${animalId}/bids`, {
    method: 'POST',
    userId: sellerId,
    body: { amount: 1000 },
  });
  assert.equal(response.status, 403);
  assert.equal(state.bids.length, 0);
});

test('a successful higher bid notifies the previous highest bidder', async () => {
  reset({ bids: [{ bidderId: firstBidderId, amount: 1000 }] });
  const response = await request(`/api/animals/${animalId}/bids`, {
    method: 'POST',
    userId: secondBidderId,
    body: { amount: 3000 },
  });
  assert.equal(response.status, 201);
  assert.ok(
    state.notifications.some(({ userId, type }) =>
      userId === firstBidderId && type === 'auction',
    ),
  );
});

test('early sale requires a valid bid and settles only the current highest bid', async () => {
  reset();
  const noBidResponse = await request('/api/orders/from-auction', {
    method: 'POST',
    userId: sellerId,
    body: { animalId },
  });
  assert.equal(noBidResponse.status, 409);
  assert.equal(state.animal.status, 'approved');
  assert.equal(state.orders.length, 0);

  state.bids.push(
    {
      id: 'bid-first',
      animal_id: animalId,
      bidder_id: firstBidderId,
      amount: '3000',
      created_at: new Date().toISOString(),
    },
    {
      id: 'bid-second',
      animal_id: animalId,
      bidder_id: secondBidderId,
      amount: '5000',
      created_at: new Date().toISOString(),
    },
  );
  const saleResponse = await request('/api/orders/from-auction', {
    method: 'POST',
    userId: sellerId,
    body: { animalId },
  });
  assert.equal(saleResponse.status, 201);
  const saleData = await saleResponse.json();
  assert.equal(saleData.order.saleType, 'auction');
  assert.equal(saleData.order.paymentStatus, '');
  assert.equal(state.animal.status, 'reserved');
  assert.ok(state.animal.auction_end_at <= new Date());
  assert.equal(state.orders.length, 1);
  assert.equal(state.orders[0].buyer_id, secondBidderId);
  assert.equal(Number(state.orders[0].amount), 5000);
  assert.ok(state.notifications.some(({ userId }) => userId === secondBidderId));
  assert.ok(state.notifications.some(({ userId }) => userId === sellerId));

  const laterBid = await request(`/api/animals/${animalId}/bids`, {
    method: 'POST',
    userId: firstBidderId,
    body: { amount: 8000 },
  });
  assert.equal(laterBid.status, 400);
  const duplicateSale = await request('/api/orders/from-auction', {
    method: 'POST',
    userId: sellerId,
    body: { animalId },
  });
  assert.notEqual(duplicateSale.status, 201);
  assert.equal(state.orders.length, 1);
});

test('only the winning bidder can settle an expired auction when seller does not', async () => {
  reset({
    endAt: new Date(Date.now() - 1),
    bids: [
      { bidderId: firstBidderId, amount: 3000 },
      { bidderId: secondBidderId, amount: 5000 },
    ],
  });
  const losingBidder = await request('/api/orders/from-auction', {
    method: 'POST',
    userId: firstBidderId,
    body: { animalId },
  });
  assert.equal(losingBidder.status, 403);
  assert.equal(state.orders.length, 0);

  const winner = await request('/api/orders/from-auction', {
    method: 'POST',
    userId: secondBidderId,
    body: { animalId },
  });
  assert.equal(winner.status, 201);
  assert.equal(state.orders[0].buyer_id, secondBidderId);
});

test('only the owner can initiate an early sale and owner bids cannot win', async () => {
  reset({
    bids: [
      { bidderId: sellerId, amount: 9000 },
      { bidderId: firstBidderId, amount: 5000 },
    ],
  });
  const buyerRequest = await request('/api/orders/from-auction', {
    method: 'POST',
    userId: firstBidderId,
    body: { animalId },
  });
  assert.equal(buyerRequest.status, 403);
  assert.equal(state.orders.length, 0);

  const sellerRequest = await request('/api/orders/from-auction', {
    method: 'POST',
    userId: sellerId,
    body: { animalId },
  });
  assert.equal(sellerRequest.status, 201);
  assert.equal(state.orders[0].buyer_id, firstBidderId);
  assert.equal(Number(state.orders[0].amount), 5000);
});

test('simultaneous early-sale requests create only one winning order', async () => {
  reset({ bids: [{ bidderId: firstBidderId, amount: 5000 }] });
  const [first, second] = await Promise.all([
    request('/api/orders/from-auction', {
      method: 'POST',
      userId: sellerId,
      body: { animalId },
    }),
    request('/api/orders/from-auction', {
      method: 'POST',
      userId: sellerId,
      body: { animalId },
    }),
  ]);

  assert.equal([first.status, second.status].filter((status) => status === 201).length, 1);
  assert.equal(state.orders.length, 1);
  assert.equal(state.animal.status, 'reserved');
});

test('seller confirmation is rejected if the highest bid changed', async () => {
  reset({
    bids: [
      { bidderId: firstBidderId, amount: 3000 },
      { bidderId: secondBidderId, amount: 5000 },
    ],
  });
  const response = await request('/api/orders/from-auction', {
    method: 'POST',
    userId: sellerId,
    body: {
      animalId,
      expectedBidId: 'c03cfe0e-e6df-448a-995c-c0e0a1a0d4a0',
    },
  });
  assert.equal(response.status, 409);
  assert.match((await response.json()).error, /highest bid changed/i);
  assert.equal(state.orders.length, 0);
  assert.equal(state.animal.status, 'approved');
});

test('admin cannot sell an active auction early on behalf of the seller', async () => {
  reset({ bids: [{ bidderId: firstBidderId, amount: 3000 }] });
  const response = await request('/api/orders/from-auction', {
    method: 'POST',
    userId: adminId,
    body: { animalId },
  });
  assert.equal(response.status, 403);
  assert.match((await response.json()).error, /only the listing seller/i);
  assert.equal(state.orders.length, 0);
  assert.equal(state.animal.status, 'approved');
});

test('a concurrent bid and seller sale cannot create an inconsistent winner', async () => {
  reset({
    bids: [{ bidderId: firstBidderId, amount: 1000 }],
  });
  const [saleResponse, bidResponse] = await Promise.all([
    request('/api/orders/from-auction', {
      method: 'POST',
      userId: sellerId,
      body: { animalId },
    }),
    request(`/api/animals/${animalId}/bids`, {
      method: 'POST',
      userId: secondBidderId,
      body: { amount: 3000 },
    }),
  ]);
  assert.equal(state.orders.length, 1);
  const acceptedBid = bidResponse.status === 201;
  assert.equal(saleResponse.status, 201);
  assert.equal(state.animal.status, 'reserved');
  if (acceptedBid) {
    assert.equal(state.orders[0].buyer_id, secondBidderId);
    assert.equal(Number(state.orders[0].amount), 3000);
  } else {
    assert.equal(bidResponse.status, 400);
    assert.equal(state.orders[0].buyer_id, firstBidderId);
    assert.equal(Number(state.orders[0].amount), 1000);
  }
});
