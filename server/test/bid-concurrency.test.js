import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { createServer } from 'node:http';
import { createAccessToken } from '../src/auth.js';
import { createApp } from '../src/app.js';

const animalId = '5167a75a-3063-4896-a36d-cf1349e25958';
const sellerId = '5f930a24-786c-4f69-a9f9-dd101b2095cc';
const bidderIds = [
  'fe22eb90-45f1-4d3e-9111-a2cdfa431310',
  'e61ec360-4751-4ab8-9d8e-ec32b003dd84',
];
let highestBid = 120_000;
let storedBids = 0;
let lockTail = Promise.resolve();
let server;
let baseUrl;

const animal = {
  id: animalId,
  owner_id: sellerId,
  sale_type: 'auction',
  status: 'approved',
  auction_end_at: new Date(Date.now() + 60_000),
  start_price: '100000.00',
};

const pool = {
  async query() {
    return { rows: [] };
  },
  async connect() {
    let releaseLock = () => {};
    return {
      async query(sql, parameters = []) {
        if (['BEGIN', 'COMMIT', 'ROLLBACK'].includes(sql)) {
          if (sql === 'COMMIT' || sql === 'ROLLBACK') releaseLock();
          return { rows: [] };
        }
        if (sql.includes('FROM animals WHERE id = $1 FOR UPDATE')) {
          const previousLock = lockTail;
          lockTail = new Promise((resolve) => {
            releaseLock = resolve;
          });
          await previousLock;
          return { rows: [animal] };
        }
        if (sql.includes('FROM bids') && sql.includes('ORDER BY amount DESC')) {
          return {
            rows: [{
              id: 'existing-bid',
              bidder_id: bidderIds[0],
              amount: highestBid,
            }],
          };
        }
        if (sql.includes('INSERT INTO bids')) {
          highestBid = Number(parameters[2]);
          storedBids += 1;
          return {
            rows: [{
              id: '4167a75a-3063-4896-a36d-cf1349e25958',
              amount: highestBid,
              created_at: new Date().toISOString(),
            }],
          };
        }
        throw new Error(`Unexpected concurrent-bid query: ${sql}`);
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

test('concurrent bids serialize on the animal row and reject the stale minimum', async () => {
  highestBid = 120_000;
  storedBids = 0;
  lockTail = Promise.resolve();

  const responses = await Promise.all(
    bidderIds.map((id) =>
      fetch(`${baseUrl}/api/animals/${animalId}/bids`, {
        method: 'POST',
        headers: {
          authorization: `Bearer ${createAccessToken({ id, role: 'user' })}`,
          'content-type': 'application/json',
        },
        body: JSON.stringify({ amount: 125_000 }),
      }),
    ),
  );
  const results = await Promise.all(
    responses.map(async (response) => ({
      status: response.status,
      body: await response.json(),
    })),
  );

  assert.deepEqual(
    results.map((result) => result.status).sort(),
    [201, 400],
  );
  assert.equal(storedBids, 1);
  assert.equal(highestBid, 125_000);
  assert.match(
    results.find((result) => result.status === 400).body.error,
    /at least PKR 130,000/,
  );
});
