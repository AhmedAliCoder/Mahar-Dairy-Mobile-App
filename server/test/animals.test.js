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
const statements = [];
const pool = {
  async query(sql, parameters = []) {
    statements.push({ sql, parameters });
    if (sql.includes('FROM animals a')) {
      if (sql.includes('WHERE a.id = $1')) {
        const status = parameters[0] === animalRow('pending').id
          ? 'pending'
          : 'approved';
        return { rows: [animalRow(status)] };
      }
      return { rows: [] };
    }
    if (sql.includes('UPDATE animals SET status')) {
      return { rows: [{ id: parameters.at(-1) }] };
    }
    throw new Error(`Unexpected query in animal route test: ${sql}`);
  },
  async connect() {
    throw new Error('Unexpected database transaction in animal route test.');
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

test('only Owner/Admin can moderate listings', async () => {
  const userToken = createAccessToken({ id: sellerId, role: 'user' });
  const response = await request(
    `/api/animals/${animalRow('pending').id}/moderate`,
    { method: 'POST', token: userToken, body: { action: 'approve' } },
  );
  assert.equal(response.status, 403);
});
