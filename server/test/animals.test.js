import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { createServer } from 'node:http';
import { createAccessToken } from '../src/auth.js';

const { createApp } = await import('../src/app.js');
const sellerId = 'f67c26f5-49e9-4ccf-a82e-a25dc02cd491';
const ownerId = 'f245289a-c4b1-45fb-9187-92689401f193';

function animalRow(status, animalOwnerId = sellerId) {
  return {
    id: '20971723-b855-4404-99c6-68525a4edab9',
    owner_id: animalOwnerId,
    animal_type: 'Cow',
    breed: 'Sahiwal',
    gender: 'Female',
    age: '3 years',
    color: 'Brown',
    weight: '400 kg',
    health: 'Good',
    vaccination_status: 'Vaccinated',
    vaccination_details: '',
    milk: '10 litres',
    lactation: '',
    breeding_info: '',
    sale_type: 'fixed',
    start_price: null,
    bid_increment: null,
    auction_duration: null,
    auction_end_at: null,
    fixed_price: '250000.00',
    discount_price: null,
    city: 'Nawabshah',
    area: '',
    description: '',
    status,
    moderation_note: '',
    reviewed_at: null,
    created_at: new Date().toISOString(),
    updated_at: new Date().toISOString(),
    main_image: '/uploads/cow.jpg',
    extra_images: [],
    video_url: '',
  };
}

let server;
let baseUrl;
let moderationStatus = 'pending';
let deletionStatus = 'approved';
const statements = [];
const pool = {
  async query(sql, parameters = []) {
    statements.push({ sql, parameters });
    if (sql.trim().startsWith('SELECT 1 FROM revoked_access_tokens')) {
      return { rows: [] };
    }
    if (sql.includes('SELECT owner_id, status, sale_type, start_price')) {
      return {
        rows: [{
          owner_id: sellerId,
          status: 'approved',
          sale_type: 'auction',
          start_price: '1000',
          auction_end_at: new Date(Date.now() + 60_000),
          auction_duration: 1,
          created_at: new Date().toISOString(),
        }],
      };
    }
    if (sql.includes('FROM bids b') && sql.includes('valid_bid_count')) {
      return {
        rows: [
          {
            id: 'bid-highest',
            amount: '5000',
            created_at: new Date().toISOString(),
            bidder_id: ownerId,
            full_name: 'Highest Bidder',
            valid_bid_count: 3,
          },
          {
            id: 'bid-lower',
            amount: '3000',
            created_at: new Date().toISOString(),
            bidder_id: ownerId,
            full_name: 'Other Bidder',
            valid_bid_count: 3,
          },
        ],
      };
    }
    if (sql.includes('FROM animals a')) {
      if (sql.includes('WHERE a.id = $1')) {
        const status = parameters[0] === animalRow('pending').id
          ? 'pending'
          : 'approved';
        return { rows: [animalRow(status)] };
      }
      return { rows: [] };
    }
    if (sql.includes('INSERT INTO notifications')) {
      return {
        rows: [{
          id: '60c9b212-4540-4bfc-aa64-91218b26694d',
          user_id: parameters[0],
          title: parameters[1],
          body: parameters[2],
          type: parameters[3],
          related_entity_type: parameters[4],
          related_entity_id: parameters[5],
          is_read: false,
          created_at: new Date().toISOString(),
        }],
      };
    }
    throw new Error(`Unexpected query in animal route test: ${sql}`);
  },
  async connect() {
    return {
      async query(sql, parameters = []) {
        statements.push({ sql, parameters });
        if (['BEGIN', 'COMMIT', 'ROLLBACK'].includes(sql)) return { rows: [] };
        if (sql.includes('SELECT owner_id, status FROM animals WHERE id = $1 FOR UPDATE')) {
          return { rows: [animalRow(moderationStatus)] };
        }
        if (sql.includes('SELECT owner_id, status\n         FROM animals\n         WHERE id = $1 FOR UPDATE')) {
          return { rows: [{ owner_id: sellerId, status: deletionStatus }] };
        }
        if (sql.includes('UPDATE animals SET status')) {
          return { rows: [{ id: parameters.at(-1) }] };
        }
        if (sql.includes("UPDATE animals\n         SET status = 'closed'")) {
          return { rows: [{ id: parameters[0] }] };
        }
        if (sql.includes('UPDATE purchase_offers SET status')) {
          return { rows: [] };
        }
        throw new Error(`Unexpected moderation transaction query: ${sql}`);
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

test('public animal lists are always scoped to approved listings', async () => {
  statements.length = 0;
  const response = await request('/api/animals?status=pending');
  assert.equal(response.status, 200);
  assert.deepEqual((await response.json()).animals, []);
  const listQuery = statements.find(({ sql }) => sql.includes('FROM animals a'));
  assert.match(listQuery.sql, /a\.status = \$1/);
  assert.deepEqual(listQuery.parameters, ['approved']);
});

test('ordinary users cannot request unpublished listings, while admins can filter to pending', async () => {
  const sellerToken = createAccessToken({ id: sellerId, role: 'user' });
  statements.length = 0;
  const sellerResponse = await request('/api/animals?status=pending', {
    token: sellerToken,
  });
  assert.equal(sellerResponse.status, 200);
  const sellerListQuery = statements.find(({ sql }) => sql.includes('FROM animals a'));
  assert.deepEqual(sellerListQuery.parameters, ['approved']);

  const adminToken = createAccessToken({ id: ownerId, role: 'admin' });
  statements.length = 0;
  const adminResponse = await request('/api/animals?status=pending', {
    token: adminToken,
  });
  assert.equal(adminResponse.status, 200);
  const adminListQuery = statements.find(({ sql }) => sql.includes('FROM animals a'));
  assert.deepEqual(adminListQuery.parameters, ['pending']);
});

test('an authenticated user can request only their own listings', async () => {
  statements.length = 0;
  const sellerToken = createAccessToken({ id: sellerId, role: 'user' });
  const response = await request('/api/animals?mine=true', {
    token: sellerToken,
  });
  assert.equal(response.status, 200);
  const ownListingsQuery = statements.find(({ sql }) =>
    sql.includes('FROM animals a'),
  );
  assert.match(ownListingsQuery.sql, /a\.owner_id = \$1/);
  assert.deepEqual(ownListingsQuery.parameters, [sellerId]);
});

test('seller bid summary returns valid bid count and highest bidder for early sale', async () => {
  statements.length = 0;
  const sellerToken = createAccessToken({ id: sellerId, role: 'user' });
  const response = await request(
    '/api/animals/20971723-b855-4404-99c6-68525a4edab9/bids',
    { token: sellerToken },
  );

  assert.equal(response.status, 200);
  const summary = await response.json();
  assert.equal(summary.bidCount, 3);
  assert.equal(summary.currentHighestBid, 5000);
  assert.equal(summary.bids[0].bidderName, 'Highest Bidder');
  assert.equal(summary.biddingAllowed, true);
  const bidsQuery = statements.find(({ sql }) =>
    sql.includes('FROM bids b') && sql.includes('valid_bid_count'),
  );
  assert.match(bidsQuery.sql, /b\.bidder_id <> \$2/);
  assert.match(bidsQuery.sql, /b\.amount >= \$3/);
  assert.deepEqual(bidsQuery.parameters, [
    '20971723-b855-4404-99c6-68525a4edab9',
    sellerId,
    1000,
  ]);
});

test('private listings are hidden from other visitors but visible to their seller', async () => {
  const animalId = animalRow('pending').id;
  const anonymous = await request(`/api/animals/${animalId}`);
  assert.equal(anonymous.status, 404);

  const sellerToken = createAccessToken({ id: sellerId, role: 'user' });
  const seller = await request(`/api/animals/${animalId}`, { token: sellerToken });
  assert.equal(seller.status, 200);
  assert.equal((await seller.json()).animal.status, 'pending');

  const otherUserToken = createAccessToken({ id: ownerId, role: 'user' });
  const otherUser = await request(`/api/animals/${animalId}`, { token: otherUserToken });
  assert.equal(otherUser.status, 404);
});

test('admins can view unpublished animal details for moderation', async () => {
  const adminToken = createAccessToken({ id: ownerId, role: 'admin' });
  const response = await request(
    `/api/animals/${animalRow('pending').id}`,
    { token: adminToken },
  );

  assert.equal(response.status, 200);
  assert.equal((await response.json()).animal.status, 'pending');
});

test('deleting an active listing closes it without cascading financial history', async () => {
  statements.length = 0;
  deletionStatus = 'approved';
  const sellerToken = createAccessToken({ id: sellerId, role: 'user' });
  const response = await request('/api/animals/20971723-b855-4404-99c6-68525a4edab9', {
    method: 'DELETE',
    token: sellerToken,
  });

  assert.equal(response.status, 204);
  const closeQuery = statements.find(({ sql }) =>
    sql.includes("SET status = 'closed'"),
  );
  assert.ok(closeQuery);
  assert.equal(
    statements.some(({ sql }) => sql.includes('DELETE FROM animals')),
    false,
  );
});

test('reserved or sold listings cannot be deleted', async () => {
  for (const status of ['reserved', 'sold']) {
    statements.length = 0;
    deletionStatus = status;
    const sellerToken = createAccessToken({ id: sellerId, role: 'user' });
    const response = await request('/api/animals/20971723-b855-4404-99c6-68525a4edab9', {
      method: 'DELETE',
      token: sellerToken,
    });

    assert.equal(response.status, 409);
  }
  deletionStatus = 'approved';
});

test('only Owner/Admin can moderate listings', async () => {
  const userToken = createAccessToken({ id: sellerId, role: 'user' });
  const response = await request(
    `/api/animals/${animalRow('pending').id}/moderate`,
    { method: 'POST', token: userToken, body: { action: 'approve' } },
  );
  assert.equal(response.status, 403);
});

test('moderation requires authentication', async () => {
  const response = await request(
    `/api/animals/${animalRow('pending').id}/moderate`,
    { method: 'POST', body: { action: 'approve' } },
  );

  assert.equal(response.status, 401);
});

test('moderation rejects unsupported actions without updating a listing', async () => {
  statements.length = 0;
  const adminToken = createAccessToken({ id: ownerId, role: 'admin' });
  const response = await request(
    `/api/animals/${animalRow('pending').id}/moderate`,
    { method: 'POST', token: adminToken, body: { action: 'publish' } },
  );

  assert.equal(response.status, 400);
  assert.equal(
    statements.some(({ sql }) => sql.includes('UPDATE animals SET status')),
    false,
  );
});

test('an admin cannot moderate an animal reserved by an order', async () => {
  statements.length = 0;
  moderationStatus = 'reserved';
  const adminToken = createAccessToken({ id: ownerId, role: 'admin' });
  const response = await request(
    `/api/animals/${animalRow('reserved').id}/moderate`,
    { method: 'POST', token: adminToken, body: { action: 'suspend' } },
  );
  moderationStatus = 'pending';

  assert.equal(response.status, 409);
  assert.equal(
    statements.some(({ sql }) => sql.includes('UPDATE animals SET status')),
    false,
  );
});

test('an admin can use the existing moderation endpoint to approve a listing', async () => {
  statements.length = 0;
  const adminToken = createAccessToken({ id: ownerId, role: 'admin' });
  const response = await request(
    `/api/animals/${animalRow('pending').id}/moderate`,
    { method: 'POST', token: adminToken, body: { action: 'approve' } },
  );
  assert.equal(response.status, 200);
  const moderationQuery = statements.find(({ sql }) =>
    sql.includes('UPDATE animals SET status'),
  );
  assert.ok(moderationQuery);
  assert.equal(moderationQuery.parameters[0], 'approved');
});

test('an admin can reject a listing and persist the moderation note', async () => {
  statements.length = 0;
  const adminToken = createAccessToken({ id: ownerId, role: 'admin' });
  const response = await request(
    `/api/animals/${animalRow('pending').id}/moderate`,
    {
      method: 'POST',
      token: adminToken,
      body: { action: 'reject', note: 'Missing animal details.' },
    },
  );

  assert.equal(response.status, 200);
  const moderationQuery = statements.find(({ sql }) =>
    sql.includes('UPDATE animals SET status'),
  );
  assert.ok(moderationQuery);
  assert.equal(moderationQuery.parameters[0], 'rejected');
  assert.equal(moderationQuery.parameters[1], 'Missing animal details.');
});
