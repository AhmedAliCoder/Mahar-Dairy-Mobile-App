import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { createServer } from 'node:http';
import { createAccessToken } from '../src/auth.js';
import { createApp } from '../src/app.js';

const adminId = 'c54c8785-6338-4550-9011-23a70352de22';
const sellerId = '97e80ab7-fb6d-4c70-8b10-a137e1be94c1';
const otherUserId = '7dbdf6ee-1b14-469f-84d5-3cd4298350e1';
const animalId = '132d874f-41a3-4f69-891e-a2e4a661b90f';
const offerId = '24022471-60c6-4378-a7ce-e3d41f557f25';
const adminToken = createAccessToken({ id: adminId, role: 'admin' });
const sellerToken = createAccessToken({ id: sellerId, role: 'user' });
const otherToken = createAccessToken({ id: otherUserId, role: 'user' });
const notifications = [];
let animalStatus = 'pending';
let offerStatus = null;
let offer;
let server;
let baseUrl;

const animalDetails = {
  animal_type: 'Cow',
  breed: 'Sahiwal',
  gender: 'Female',
  age: '5 years',
  color: 'Brown',
  weight: '450 kg',
  health: 'Healthy',
  calves: [],
  vaccination_status: 'Complete',
  vaccination_details: '',
  milk: '12 litres',
  lactation: '',
  breeding_info: '',
  description: 'Healthy dairy cow',
  city: 'Lahore',
  area: 'Model Town',
  main_image: '/uploads/cow.jpg',
  extra_images: ['/uploads/cow-side.jpg'],
};

function currentOffer(status = offerStatus) {
  return {
    id: offerId,
    animal_id: animalId,
    seller_id: sellerId,
    admin_id: adminId,
    asking_price: '200000.00',
    status,
    responded_at: status === 'pending' ? null : new Date().toISOString(),
    completed_at: status === 'completed' ? new Date().toISOString() : null,
    created_at: new Date().toISOString(),
    updated_at: new Date().toISOString(),
    ...animalDetails,
  };
}

const pool = {
  async query(sql, parameters = []) {
    if (sql.includes('INSERT INTO notifications')) {
      notifications.push({ recipientId: parameters[0], type: parameters[3] });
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
    if (sql.includes('FROM purchase_offers o')) {
      return { rows: offer ? [currentOffer()] : [] };
    }
    return { rows: [] };
  },
  async connect() {
    return {
      async query(sql, parameters = []) {
        if (['BEGIN', 'COMMIT', 'ROLLBACK'].includes(sql)) return { rows: [] };
        if (sql.includes('FROM animals WHERE id = $1 FOR UPDATE')) {
          return {
            rows: [{
              id: animalId,
              owner_id: sellerId,
              status: animalStatus,
              sale_type: 'auction',
              start_price: '200000.00',
              fixed_price: null,
            }],
          };
        }
        if (sql.includes('INSERT INTO purchase_offers')) {
          if (offerStatus) {
            const error = new Error('Duplicate active offer');
            error.code = '23505';
            throw error;
          }
          offerStatus = 'pending';
          offer = {
            id: offerId,
            animal_id: parameters[0],
            seller_id: parameters[1],
            admin_id: parameters[2],
            asking_price: parameters[3],
            status: offerStatus,
          };
          return { rows: [offer] };
        }
        if (sql.includes('SELECT * FROM purchase_offers WHERE id = $1 FOR UPDATE')) {
          return { rows: offer ? [{ ...offer, status: offerStatus }] : [] };
        }
        if (sql.includes('FROM purchase_offers o JOIN animals a')) {
          return {
            rows: offer
              ? [{ ...offer, status: offerStatus, animal_status: animalStatus }]
              : [],
          };
        }
        if (sql.includes('SELECT animal_id FROM purchase_offers')) {
          return { rows: offer ? [{ animal_id: animalId }] : [] };
        }
        if (sql.includes('UPDATE purchase_offers SET status = $1')) {
          offerStatus = parameters[0];
          return { rows: [{ ...offer, status: offerStatus }] };
        }
        if (sql.includes('FROM purchase_offers o') && sql.includes('FOR UPDATE OF o, a')) {
          return {
            rows: offer ? [{ ...offer, status: offerStatus, animal_status: animalStatus }] : [],
          };
        }
        if (sql.includes('INSERT INTO animal_purchases')) return { rows: [] };
        if (sql.includes("UPDATE animals SET status = 'sold'")) {
          animalStatus = 'sold';
          return { rows: [] };
        }
        if (sql.includes("UPDATE purchase_offers SET status = 'completed'")) {
          offerStatus = 'completed';
          return { rows: [{ ...offer, status: offerStatus }] };
        }
        throw new Error(`Unexpected purchase-offer transaction SQL: ${sql}`);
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

test('only an Admin can offer to buy a pending animal at its listed price', async () => {
  animalStatus = 'pending';
  offerStatus = null;
  offer = null;

  const unauthenticated = await request('/api/purchase-offers', {
    method: 'POST',
    body: { animalId },
  });
  assert.equal(unauthenticated.status, 401);

  const sellerAttempt = await request('/api/purchase-offers', {
    method: 'POST',
    token: sellerToken,
    body: { animalId },
  });
  assert.equal(sellerAttempt.status, 403);

  const created = await request('/api/purchase-offers', {
    method: 'POST',
    token: adminToken,
    body: { animalId },
  });
  assert.equal(created.status, 201);
  const payload = await created.json();
  assert.equal(payload.offer.askingPrice, 200000);
  assert.equal(payload.offer.status, 'pending');
  assert.equal(payload.offer.animal.breed, 'Sahiwal');
  assert.equal(payload.offer.animal.extraImages.length, 1);
  assert.ok(notifications.some((item) => item.recipientId === sellerId));
});

test('only the seller can respond and Admin confirmation records a completed purchase', async () => {
  const unauthorized = await request(`/api/purchase-offers/${offerId}`, {
    token: otherToken,
  });
  assert.equal(unauthorized.status, 404);

  const wrongSeller = await request(`/api/purchase-offers/${offerId}/respond`, {
    method: 'POST',
    token: otherToken,
    body: { action: 'accept' },
  });
  assert.equal(wrongSeller.status, 404);

  const accepted = await request(`/api/purchase-offers/${offerId}/respond`, {
    method: 'POST',
    token: sellerToken,
    body: { action: 'accept' },
  });
  assert.equal(accepted.status, 200);
  assert.equal((await accepted.json()).offer.status, 'accepted');
  assert.ok(notifications.some((item) => item.recipientId === adminId));

  const rejectedRepeat = await request(`/api/purchase-offers/${offerId}/respond`, {
    method: 'POST',
    token: sellerToken,
    body: { action: 'reject' },
  });
  assert.equal(rejectedRepeat.status, 409);

  const completed = await request(`/api/purchase-offers/${offerId}/confirm`, {
    method: 'POST',
    token: adminToken,
    body: {},
  });
  assert.equal(completed.status, 200);
  assert.equal((await completed.json()).offer.status, 'completed');
  assert.equal(animalStatus, 'sold');

  const duplicateConfirmation = await request(
    `/api/purchase-offers/${offerId}/confirm`,
    { method: 'POST', token: adminToken, body: {} },
  );
  assert.equal(duplicateConfirmation.status, 409);
});

test('seller rejection preserves the pending listing and notifies Admin', async () => {
  animalStatus = 'pending';
  offerStatus = null;
  offer = null;
  const created = await request('/api/purchase-offers', {
    method: 'POST',
    token: adminToken,
    body: { animalId },
  });
  assert.equal(created.status, 201);

  const rejected = await request(`/api/purchase-offers/${offerId}/respond`, {
    method: 'POST',
    token: sellerToken,
    body: { action: 'reject' },
  });
  assert.equal(rejected.status, 200);
  assert.equal((await rejected.json()).offer.status, 'rejected');
  assert.equal(animalStatus, 'pending');
  assert.ok(
    notifications.some(
      (item) =>
        item.recipientId === adminId && item.type === 'purchase_offer_rejected',
    ),
  );
});
