import assert from 'node:assert/strict';
import { afterEach, test } from 'node:test';
import bcrypt from 'bcryptjs';
import {
  DEMO_PASSWORD,
  demoAccountsEnabled,
  isDemoUsername,
  seedDemoAccounts,
} from '../src/demo-accounts.js';

const originalNodeEnv = process.env.NODE_ENV;
const originalEnableDemo = process.env.ENABLE_DEMO_ACCOUNTS;

afterEach(() => {
  if (originalNodeEnv === undefined) delete process.env.NODE_ENV;
  else process.env.NODE_ENV = originalNodeEnv;
  if (originalEnableDemo === undefined) delete process.env.ENABLE_DEMO_ACCOUNTS;
  else process.env.ENABLE_DEMO_ACCOUNTS = originalEnableDemo;
});

test('demo usernames are admin and user', () => {
  assert.equal(isDemoUsername('admin'), true);
  assert.equal(isDemoUsername('USER'), true);
  assert.equal(isDemoUsername('admin@gmail.com'), false);
});

test('demo accounts stay disabled in production even if explicitly requested', () => {
  process.env.NODE_ENV = 'production';
  process.env.ENABLE_DEMO_ACCOUNTS = 'true';
  assert.equal(demoAccountsEnabled(), false);
});

test('demo accounts are enabled in development', () => {
  process.env.NODE_ENV = 'development';
  delete process.env.ENABLE_DEMO_ACCOUNTS;
  assert.equal(demoAccountsEnabled(), true);
});

test('demo accounts stay disabled when the environment is unspecified', () => {
  delete process.env.NODE_ENV;
  delete process.env.ENABLE_DEMO_ACCOUNTS;
  assert.equal(demoAccountsEnabled(), false);
});

test('seed stores bcrypt hashes and the buyer dashboard role as user', async () => {
  process.env.NODE_ENV = 'development';
  const users = [];
  const pool = {
    async query(sql, parameters = []) {
      if (sql.includes('FROM users WHERE LOWER(username)')) {
        return { rows: users.filter((user) => user.username === parameters[0]) };
      }
      if (sql.includes('FROM users WHERE LOWER(email)')) {
        return { rows: users.filter((user) => user.email === parameters[0]) };
      }
      if (sql.includes('INSERT INTO users')) {
        const user = {
          id: `id-${users.length + 1}`,
          full_name: parameters[0],
          username: parameters[1],
          email: parameters[2],
          password_hash: parameters[3],
          role: parameters[4],
          email_verified: true,
        };
        users.push(user);
        return { rows: [user] };
      }
      throw new Error(`Unexpected SQL in test: ${sql}`);
    },
  };

  await seedDemoAccounts(pool);

  assert.equal(users.length, 2);
  assert.equal(users[0].username, 'admin');
  assert.equal(users[0].role, 'admin');
  assert.equal(users[1].username, 'user');
  assert.equal(users[1].role, 'user');
  assert.notEqual(users[0].password_hash, DEMO_PASSWORD);
  assert.equal(await bcrypt.compare(DEMO_PASSWORD, users[0].password_hash), true);
  assert.equal(await bcrypt.compare(DEMO_PASSWORD, users[1].password_hash), true);
});

test('seeding existing demo accounts is idempotent', async () => {
  process.env.NODE_ENV = 'development';
  const users = [];
  const pool = {
    async query(sql, parameters = []) {
      if (sql.includes('SELECT id, full_name, username')) {
        return {
          rows: users.filter(
            (user) =>
              user.username === parameters[0] || user.email === parameters[0],
          ),
        };
      }
      if (sql.includes('INSERT INTO users')) {
        const user = {
          id: `id-${users.length + 1}`,
          full_name: parameters[0],
          username: parameters[1],
          email: parameters[2],
          password_hash: parameters[3],
          role: parameters[4],
          email_verified: true,
        };
        users.push(user);
        return { rows: [user] };
      }
      throw new Error(`Unexpected SQL in test: ${sql}`);
    },
  };

  await seedDemoAccounts(pool);
  const initialUsers = structuredClone(users);
  await seedDemoAccounts(pool);

  assert.equal(users.length, 2);
  assert.deepEqual(users, initialUsers);
});

test('seeding never replaces an existing account with a demo account', async () => {
  process.env.NODE_ENV = 'development';
  const existingUser = {
    id: 'existing-id',
    full_name: 'Existing Administrator',
    username: 'admin',
    email: 'admin@example.com',
    password_hash: await bcrypt.hash('existing-password', 4),
    role: 'user',
    email_verified: true,
  };
  const queries = [];
  const pool = {
    async query(sql, parameters = []) {
      queries.push(sql);
      if (sql.includes('SELECT id, full_name, username')) {
        return { rows: [existingUser] };
      }
      throw new Error('Existing account must not be modified.');
    },
  };

  await assert.rejects(
    seedDemoAccounts(pool),
    /username or email already belongs to a different account/,
  );
  assert.equal(queries.some((sql) => sql.includes('UPDATE users')), false);
  assert.equal(existingUser.role, 'user');
  assert.equal(
    await bcrypt.compare('existing-password', existingUser.password_hash),
    true,
  );
});

test('seed refuses to run when demo accounts are disabled', async () => {
  process.env.NODE_ENV = 'production';
  await assert.rejects(
    seedDemoAccounts({ query() { throw new Error('should not query'); } }),
    /Demo accounts are disabled/,
  );
});
