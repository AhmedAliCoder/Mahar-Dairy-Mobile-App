import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { createServer } from 'node:http';
import bcrypt from 'bcryptjs';
import { createAccessToken } from '../src/auth.js';

const { createApp } = await import('../src/app.js');

let server;
let baseUrl;
let user;
const password = 'correct-horse-battery-staple';
const revokedTokens = new Set();

const pool = {
  async query(sql, parameters = []) {
    if (sql.trim().startsWith('SELECT 1 FROM revoked_access_tokens')) {
      return {
        rows: revokedTokens.has(parameters[0]) ? [{ '?column?': 1 }] : [],
      };
    }
    if (sql.includes('INSERT INTO revoked_access_tokens')) {
      revokedTokens.add(parameters[0]);
      return { rows: [] };
    }
    if (sql.includes('AS total_users')) {
      return {
        rows: [{
          total_users: '4',
          total_animals: '8',
          pending_animals: '2',
          approved_animals: '5',
          total_orders: '6',
          pending_orders: '2',
          paid_orders: '1',
          completed_orders: '2',
          demo_payments: '4',
          paid_payments: '3',
          paid_amount: '125000.00',
          total_bids: '12',
        }],
      };
    }
    if (sql.includes('INSERT INTO users')) {
      user = {
        id: 'b9f6a6d6-9714-4f7b-9d63-9a8c047fbbe5',
        full_name: parameters[0],
        username: parameters[1],
        email: parameters[2],
        phone_number: parameters[3],
        profile_picture: '',
        password_hash: parameters[4],
        role: 'user',
        email_verified: parameters[5],
        created_at: new Date().toISOString(),
        updated_at: new Date().toISOString(),
      };
      return { rows: [user] };
    }
    if (sql.includes('FROM users WHERE LOWER(email)')) {
      return { rows: user ? [user] : [] };
    }
    if (sql.includes('FROM users WHERE id = $1')) {
      return { rows: user ? [user] : [] };
    }
    if (sql.includes('SELECT 1')) {
      return { rows: [{ '?column?': 1 }] };
    }
    throw new Error(`Unexpected SQL in test: ${sql}`);
  },
};

before(async () => {
  const app = createApp({ pool });
  server = createServer(app);
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  baseUrl = `http://127.0.0.1:${server.address().port}`;
});

after(async () => {
  await new Promise((resolve, reject) =>
    server.close((error) => error ? reject(error) : resolve()),
  );
});

async function request(path, body, token) {
  return fetch(`${baseUrl}${path}`, {
    method: body ? 'POST' : 'GET',
    headers: {
      ...(body ? { 'content-type': 'application/json' } : {}),
      ...(token ? { authorization: `Bearer ${token}` } : {}),
    },
    ...(body ? { body: JSON.stringify(body) } : {}),
  });
}

test('registration stores a password hash and assigns the database user role', async () => {
  const response = await request('/api/auth/register', {
    fullName: 'Mahar User',
    username: 'maharuser',
    email: 'user@example.com',
    phoneNumber: '1234567890',
    password,
    role: 'admin',
  });
  const payload = await response.json();

  assert.equal(response.status, 201);
  assert.equal(payload.user.role, 'user');
  assert.equal(payload.user.email, 'user@example.com');
  assert.notEqual(user.password_hash, password);
  assert.equal(await bcrypt.compare(password, user.password_hash), true);
});

test('login returns a token and user profile; profile endpoint authenticates it', async () => {
  const response = await request('/api/auth/login', {
    email: 'user@example.com',
    password,
  });
  const payload = await response.json();

  assert.equal(response.status, 200);
  assert.equal(payload.user.role, 'user');
  const profileResponse = await request('/api/auth/me', null, payload.token);
  assert.equal(profileResponse.status, 200);
  assert.equal((await profileResponse.json()).user.id, user.id);
});

test('login supports preflight requests from the local Flutter web origin', async () => {
  const response = await fetch(`${baseUrl}/api/auth/login`, {
    method: 'OPTIONS',
    headers: {
      origin: 'http://localhost:60970',
      'access-control-request-method': 'POST',
      'access-control-request-headers': 'content-type',
    },
  });

  assert.equal(response.status, 204);
  assert.equal(response.headers.get('access-control-allow-origin'), '*');
  assert.match(response.headers.get('access-control-allow-methods'), /POST/);
  assert.match(response.headers.get('access-control-allow-headers'), /content-type/i);
});

test('admin user listing rejects an ordinary user token', async () => {
  const login = await request('/api/auth/login', {
    email: 'user@example.com',
    password,
  });
  const { token } = await login.json();
  const response = await request('/api/users', null, token);
  assert.equal(response.status, 403);
});

test('admin dashboard stats require an admin token and return live listing counts', async () => {
  const userToken = createAccessToken({ id: user.id, role: 'user' });
  const forbidden = await request('/api/admin/stats', null, userToken);
  assert.equal(forbidden.status, 403);

  const adminToken = createAccessToken({ id: user.id, role: 'admin' });
  const response = await request('/api/admin/stats', null, adminToken);
  assert.equal(response.status, 200);
  assert.deepEqual(await response.json(), {
    users: { total: 4 },
    animals: { total: 8, pending: 2, approved: 5 },
    orders: { total: 6, pending: 2, paid: 1, completed: 2 },
    payments: { demo: 4, paid: 3, amount: 125000 },
    auctions: { bids: 12 },
  });
});

test('registration rejects missing or malformed required fields', async () => {
  const response = await request('/api/auth/register', {
    fullName: ' ',
    username: 'valid-user',
    email: 'not-an-email',
    password: 'short',
  });

  assert.equal(response.status, 400);
  assert.equal(user.username, 'maharuser');
});

test('login rejects an incorrect password', async () => {
  const response = await request('/api/auth/login', {
    email: 'user@example.com',
    password: 'incorrect-password',
  });

  assert.equal(response.status, 401);
  assert.deepEqual(await response.json(), {
    error: 'Invalid username/email or password.',
  });
});

test('profile endpoint rejects an invalid bearer token', async () => {
  const response = await request('/api/auth/me', null, 'invalid-token');

  assert.equal(response.status, 401);
});

test('logout revokes the access token for required and optional authentication', async () => {
  const login = await request('/api/auth/login', {
    email: 'user@example.com',
    password,
  });
  const { token } = await login.json();
  const otherLogin = await request('/api/auth/login', {
    email: 'user@example.com',
    password,
  });
  const { token: otherToken } = await otherLogin.json();
  assert.notEqual(otherToken, token);

  const logout = await request('/api/auth/logout', {}, token);

  assert.equal(logout.status, 200);
  assert.deepEqual(await logout.json(), { message: 'You have been signed out.' });
  const [revokedTokenHash] = revokedTokens;
  assert.match(revokedTokenHash, /^[a-f0-9]{64}$/);
  assert.notEqual(revokedTokenHash, token);

  const profile = await request('/api/auth/me', null, token);
  const otherProfile = await request('/api/auth/me', null, otherToken);
  const media = await request('/uploads/not-a-valid-file', null, token);
  assert.equal(profile.status, 401);
  assert.equal(otherProfile.status, 200);
  assert.equal(media.status, 401);
});
