import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { createServer } from 'node:http';
import bcrypt from 'bcryptjs';
import { DEMO_PASSWORD } from '../src/demo-accounts.js';

const { createApp } = await import('../src/app.js');

const passwordHash = await bcrypt.hash(DEMO_PASSWORD, 12);
const users = [
  {
    id: '11111111-1111-4111-8111-111111111111',
    full_name: 'Demo Admin',
    username: 'admin',
    email: 'admin@mahar-dairy.local',
    phone_number: '',
    profile_picture: '',
    password_hash: passwordHash,
    role: 'admin',
    email_verified: true,
    created_at: new Date().toISOString(),
    updated_at: new Date().toISOString(),
  },
  {
    id: '22222222-2222-4222-8222-222222222222',
    full_name: 'Demo User',
    username: 'user',
    email: 'user@mahar-dairy.local',
    phone_number: '',
    profile_picture: '',
    password_hash: passwordHash,
    role: 'user',
    email_verified: true,
    created_at: new Date().toISOString(),
    updated_at: new Date().toISOString(),
  },
  {
    id: '33333333-3333-4333-8333-333333333333',
    full_name: 'Registered Buyer',
    username: 'maharuser',
    email: 'buyer@example.com',
    phone_number: '',
    profile_picture: '',
    password_hash: await bcrypt.hash('correct-horse-battery-staple', 12),
    role: 'user',
    email_verified: true,
    created_at: new Date().toISOString(),
    updated_at: new Date().toISOString(),
  },
];

const pool = {
  async query(sql, parameters = []) {
    if (sql.includes('FROM users WHERE LOWER(username)')) {
      const username = String(parameters[0]).toLowerCase();
      return { rows: users.filter((user) => user.username.toLowerCase() === username) };
    }
    if (sql.includes('FROM users WHERE LOWER(email)')) {
      const email = String(parameters[0]).toLowerCase();
      return { rows: users.filter((user) => user.email.toLowerCase() === email) };
    }
    if (sql.includes('FROM users WHERE id = $1')) {
      return { rows: users.filter((user) => user.id === parameters[0]) };
    }
    throw new Error(`Unexpected SQL in test: ${sql}`);
  },
};

let demoServer;
let demoUrl;
let prodServer;
let prodUrl;

before(async () => {
  demoServer = createServer(createApp({ pool, enableDemoAccounts: true }));
  prodServer = createServer(createApp({ pool, enableDemoAccounts: false }));
  await Promise.all([
    new Promise((resolve) => demoServer.listen(0, '127.0.0.1', resolve)),
    new Promise((resolve) => prodServer.listen(0, '127.0.0.1', resolve)),
  ]);
  demoUrl = `http://127.0.0.1:${demoServer.address().port}`;
  prodUrl = `http://127.0.0.1:${prodServer.address().port}`;
});

after(async () => {
  await Promise.all([demoServer, prodServer].map((server) =>
    new Promise((resolve, reject) =>
      server.close((error) => error ? reject(error) : resolve()),
    ),
  ));
});

async function login(baseUrl, body) {
  return fetch(`${baseUrl}/api/auth/login`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify(body),
  });
}

test('development login accepts demo usernames and returns hashed-account JWT roles', async () => {
  const adminResponse = await login(demoUrl, {
    identifier: 'admin',
    password: DEMO_PASSWORD,
  });
  const adminPayload = await adminResponse.json();
  assert.equal(adminResponse.status, 200);
  assert.equal(adminPayload.user.role, 'admin');
  assert.equal(adminPayload.user.username, 'admin');
  assert.ok(adminPayload.token);

  const userResponse = await login(demoUrl, { email: 'user', password: DEMO_PASSWORD });
  const userPayload = await userResponse.json();
  assert.equal(userResponse.status, 200);
  assert.equal(userPayload.user.role, 'user');
  assert.equal(userPayload.user.username, 'user');
});

test('development login accepts demo accounts by email as well as username', async () => {
  for (const [email, role] of [
    ['admin@mahar-dairy.local', 'admin'],
    ['user@mahar-dairy.local', 'user'],
  ]) {
    const response = await login(demoUrl, { email, password: DEMO_PASSWORD });
    const payload = await response.json();
    assert.equal(response.status, 200);
    assert.equal(payload.user.role, role);
  }
});

test('registered email login still works when demo accounts are enabled', async () => {
  const response = await login(demoUrl, {
    email: 'buyer@example.com',
    password: 'correct-horse-battery-staple',
  });
  const payload = await response.json();
  assert.equal(response.status, 200);
  assert.equal(payload.user.email, 'buyer@example.com');
  assert.equal(payload.user.role, 'user');
});

test('registered username login works even when demo accounts are enabled', async () => {
  const response = await login(demoUrl, {
    email: 'maharuser',
    password: 'correct-horse-battery-staple',
  });
  const payload = await response.json();
  assert.equal(response.status, 200);
  assert.equal(payload.user.email, 'buyer@example.com');
});

test('production rejects seeded development accounts by username or email', async () => {
  for (const email of ['admin', 'admin@mahar-dairy.local']) {
    const response = await login(prodUrl, { email, password: DEMO_PASSWORD });
    assert.equal(response.status, 403);
    assert.deepEqual(await response.json(), {
      error: 'Demo login is disabled on this server.',
    });
  }
});

test('unknown usernames and malformed email identifiers receive appropriate errors', async () => {
  const missing = await login(demoUrl, { email: 'missing-user', password: '123' });
  assert.equal(missing.status, 401);
  assert.deepEqual(await missing.json(), {
    error: 'Invalid username/email or password.',
  });

  const malformed = await login(demoUrl, { email: 'not-an-email@', password: '123' });
  assert.equal(malformed.status, 400);
  assert.deepEqual(await malformed.json(), {
    error: 'A valid username or email and password are required.',
  });

  const emptyPassword = await login(demoUrl, { email: 'admin', password: '' });
  assert.equal(emptyPassword.status, 400);
  assert.deepEqual(await emptyPassword.json(), {
    error: 'A valid username or email and password are required.',
  });
});
