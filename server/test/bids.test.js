import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { createServer } from 'node:http';
import { createAccessToken } from '../src/auth.js';

const { createApp } = await import('../src/app.js');
const animalId = '20971723-b855-4404-99c6-68525a4edab9';
const sellerId = 'f67c26f5-49e9-4ccf-a82e-a25dc02cd491';
const bidderId = 'f245289a-c4b1-45fb-9187-92689401f193';
const animal = {
  id: animalId,
  owner_id: sellerId,
  sale_type: 'auction',
  status: 'approved',
  auction_end_at: new Date(Date.now() + 60_000),
  start_price: '100.00',
  bid_increment: '10.00',
};
const statements = [];
let server;
let baseUrl;
let highestBid = null;

const pool = {
  async query(sql, parameters = []) {
    statements.push({ sql, parameters });
    if (sql.includes('SELECT owner_id, status, sale_type, start_price')) {
      return {
        rows: [{
          owner_id: animal.owner_id,
          status: animal.status,
          sale_type: animal.sale_type,
          start_price: animal.start_price,
          auction_end_at: animal.auction_end_at,
        }],
      };
    }
    if (sql.includes('FROM bids b')) {
      return {
        rows: [{
          id: 'a10c886b-f104-40e1-a9b6-dd05e718fc8d',
          amount: '120.00',
          created_at: '2026-10-19T10:00:00.000Z',
          bidder_id: bidderId,
          full_name: 'Test Bidder',
        }],
      };
    }
    throw new Error(`Unexpected query in bid test: ${sql}`);
  },
  async connect() {
    return {
      async query(sql, parameters = []) {
        statements.push({ sql, parameters });
        if (sql === 'BEGIN' || sql === 'COMMIT' || sql === 'ROLLBACK') {
          return { rows: [] };
        }
        if (sql.includes('FROM animals WHERE id = $1 FOR UPDATE')) {
          return { rows: [animal] };
        }
        if (sql.includes('SELECT MAX(amount) AS highest_bid')) {
          return { rows: [{ highest_bid: highestBid }] };
        }
        if (sql.includes('INSERT INTO bids')) {
          return {
            rows: [{
              id: 'a10c886b-f104-40e1-a9b6-dd05e718fc8d',
              amount: parameters[2],
              created_at: new Date().toISOString(),
            }],
          };
        }
        throw new Error(`Unexpected transactional query in bid test: ${sql}`);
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
    server.close((error) => error ? reject(error) : resolve()),
  );
});

async function request(path, { method = 'GET', token, body } = {}) {
  return fetch(`${baseUrl}${path}`, {
    method,
    headers: {
      ...(body ? { 'content-type': 'application/json' } : {}),
      ...(token ? { authorization: `Bearer ${token}` } : {}),
    },
    ...(body ? { body: JSON.stringify(body) } : {}),
  });
}

test('approved auction bid history is returned in the app response format', async () => {
  const response = await request(`/api/animals/${animalId}/bids`);
  assert.equal(response.status, 200);
  const payload = await response.json();
  assert.equal(payload.bids[0].bidderName, 'Bidder');
  assert.equal(payload.bids[0].bidderId, '');
  assert.equal(payload.bids[0].amount, 120);
});

test('a signed-in user can place a bid meeting the starting price', async () => {
  statements.length = 0;
  const token = createAccessToken({ id: bidderId, role: 'user' });
  const response = await request(`/api/animals/${animalId}/bids`, {
    method: 'POST',
    token,
    body: { amount: 100 },
  });
  assert.equal(response.status, 201);
  assert.equal((await response.json()).bid.amount, 100);
  assert.ok(statements.some(({ sql }) => sql === 'COMMIT'));
});

test('bids below the starting price are rejected and the transaction is rolled back', async () => {
  statements.length = 0;
  const token = createAccessToken({ id: bidderId, role: 'user' });
  const response = await request(`/api/animals/${animalId}/bids`, {
    method: 'POST',
    token,
    body: { amount: 99 },
  });
  assert.equal(response.status, 400);
  assert.ok(statements.some(({ sql }) => sql === 'ROLLBACK'));
});

test('a new bid must exceed the current highest bid by the automatic increment', async () => {
  highestBid = '120000.00';
  const token = createAccessToken({ id: bidderId, role: 'user' });
  const response = await request(`/api/animals/${animalId}/bids`, {
    method: 'POST',
    token,
    body: { amount: 124999 },
  });
  highestBid = null;

  assert.equal(response.status, 400);
  assert.match((await response.json()).error, /at least PKR 125,000/);
  assert.ok(statements.some(({ sql }) => sql.includes('FOR UPDATE')));
});

test('bidding requires authentication', async () => {
  const response = await request(`/api/animals/${animalId}/bids`, {
    method: 'POST',
    body: { amount: 100 },
  });
  assert.equal(response.status, 401);
});
