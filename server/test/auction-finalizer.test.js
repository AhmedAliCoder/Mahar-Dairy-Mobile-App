import assert from 'node:assert/strict';
import { test } from 'node:test';
import { finalizeExpiredAuctions } from '../src/auction-finalizer.js';

const animalId = 'c03cfe0e-e6df-448a-995c-c0e0a1a0d4a0';
const sellerId = 'a4f86c49-d17f-4d3e-83d6-d14981aa0fc3';
const buyerId = '2238192b-83b8-4e16-9f9e-38a3f7397058';

function createPool({ bid } = {}) {
  const state = {
    animal: {
      id: animalId,
      owner_id: sellerId,
      animal_type: 'Cow',
      breed: 'Sahiwal',
      status: 'approved',
      sale_type: 'auction',
      start_price: '1000.00',
    },
    orders: [],
    notifications: [],
    released: false,
  };
  const pool = {
    async connect() {
      return {
        async query(sql) {
          if (['BEGIN', 'COMMIT', 'ROLLBACK'].includes(sql)) {
            return { rows: [] };
          }
          if (sql.includes("status = 'approved'") && sql.includes('FOR UPDATE SKIP LOCKED')) {
            return { rows: [state.animal] };
          }
          if (sql.includes('SELECT status FROM orders')) {
            return { rows: [] };
          }
          if (sql.includes('FROM bids') && sql.includes('ORDER BY amount DESC')) {
            return { rows: bid ? [bid] : [] };
          }
          if (sql.includes('INSERT INTO orders')) {
            const order = { id: '54f89a18-85d8-48a3-8d75-c0e0a1a0d4a0' };
            state.orders.push(order);
            return { rows: [order] };
          }
          if (sql.includes('UPDATE animals SET status = $1')) {
            state.animal.status = parameters[0];
            return { rows: [{ id: animalId }] };
          }
          if (sql.includes("SET status = 'reserved'")) {
            state.animal.status = 'reserved';
            return { rows: [{ id: animalId }] };
          }
          if (sql.includes("SET status = 'closed'")) {
            state.animal.status = 'closed';
            return { rows: [{ id: animalId }] };
          }
          throw new Error(`Unexpected finalizer query: ${sql}`);
        },
        release() {
          state.released = true;
        },
      };
    },
  };
  return { pool, state };
}

test('expired auction with a valid top bid creates one pending order and notifies both users', async () => {
  const { pool, state } = createPool({
    bid: { id: 'bid-1', bidder_id: buyerId, amount: '5000.00' },
  });
  const result = await finalizeExpiredAuctions({
    pool,
    notificationService: {
      async notify(userId, payload) {
        state.notifications.push({ userId, payload });
      },
    },
  });

  assert.deepEqual(result, { processed: 1, sold: 1, unsold: 0 });
  assert.equal(state.animal.status, 'reserved');
  assert.equal(state.orders.length, 1);
  assert.deepEqual(
    state.notifications.map(({ userId }) => userId).sort(),
    [buyerId, sellerId].sort(),
  );
  assert.equal(state.released, true);
});

test('expired auction without a valid bid is closed as unsold and notifies the seller', async () => {
  const { pool, state } = createPool();
  const result = await finalizeExpiredAuctions({
    pool,
    notificationService: {
      async notify(userId, payload) {
        state.notifications.push({ userId, payload });
      },
    },
  });

  assert.deepEqual(result, { processed: 1, sold: 0, unsold: 1 });
  assert.equal(state.animal.status, 'closed');
  assert.equal(state.orders.length, 0);
  assert.equal(state.notifications.length, 1);
  assert.equal(state.notifications[0].userId, sellerId);
  assert.equal(state.released, true);
});
