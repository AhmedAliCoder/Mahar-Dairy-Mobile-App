import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { createServer } from 'node:http';
import { createAccessToken } from '../src/auth.js';
import { createApp } from '../src/app.js';

const animalId = '93edf07a-c736-4fb9-807e-867aac4ebf41';
const sellerId = 'f7a4aa0d-0ce1-45f1-b628-74715c149bd1';
const otherUserId = 'cf80e222-787c-47c2-becb-6e16bb62238b';
const state = {};
let server;
let baseUrl;

function reset(overrides = {}) {
  Object.assign(state, {
    ownerId: sellerId,
    status: 'pending',
    hasBids: false,
    hasOrders: false,
    deleted: false,
    archived: false,
    ...overrides,
  });
}

const pool = {
  async query() {
    return { rows: [] };
  },
  async connect() {
    return {
      async query(sql) {
        if (['BEGIN', 'COMMIT', 'ROLLBACK'].includes(sql)) {
          return { rows: [] };
        }
        if (sql.includes('SELECT a.owner_id, a.status')) {
          return {
            rows: [{
              owner_id: state.ownerId,
              status: state.status,
              has_bids: state.hasBids,
              has_orders: state.hasOrders,
              file_path: null,
            }],
          };
        }
        if (sql.includes("UPDATE animals SET status = 'closed'")) {
          state.status = 'closed';
          state.archived = true;
          return { rows: [{ id: animalId }] };
        }
        if (sql.includes('DELETE FROM animals')) {
          state.deleted = true;
          return { rows: [] };
        }
        throw new Error(`Unexpected listing-deletion query: ${sql}`);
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

async function removeListing(userId) {
  return fetch(`${baseUrl}/api/animals/${animalId}`, {
    method: 'DELETE',
    headers: {
      authorization: `Bearer ${createAccessToken({
        id: userId,
        role: 'user',
      })}`,
    },
  });
}

test('seller archives listings with bids and retains bidding history', async () => {
  reset({ hasBids: true });
  const response = await removeListing(sellerId);
  assert.equal(response.status, 200);
  assert.equal((await response.json()).archived, true);
  assert.equal(state.archived, true);
  assert.equal(state.deleted, false);
});

test('seller can permanently delete an eligible listing without bids or orders', async () => {
  reset();
  const response = await removeListing(sellerId);
  assert.equal(response.status, 204);
  assert.equal(state.deleted, true);
});

test('seller cannot delete another user listing', async () => {
  reset();
  const response = await removeListing(otherUserId);
  assert.equal(response.status, 403);
  assert.equal(state.deleted, false);
});

test('sold listings and listings with orders cannot be deleted', async () => {
  reset({ status: 'sold' });
  const sold = await removeListing(sellerId);
  assert.equal(sold.status, 409);

  reset({ hasOrders: true });
  const ordered = await removeListing(sellerId);
  assert.equal(ordered.status, 409);
  assert.equal(state.deleted, false);
});
