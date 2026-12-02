import assert from 'node:assert/strict';
import { test } from 'node:test';
import { createLocalPoolOptions } from '../src/db.js';

test('database pool options point to the local Mahar Dairy database', () => {
  assert.deepEqual(
    createLocalPoolOptions({ PGPASSWORD: 'test-password' }),
    {
      host: '127.0.0.1',
      port: 5432,
      database: 'mahar_dairy_local',
      user: 'postgres',
      password: 'test-password',
      ssl: false,
    },
  );
});

test('database pool options use configured local credentials without SSL', () => {
  assert.deepEqual(
    createLocalPoolOptions({
      PGHOST: 'localhost',
      PGPORT: '5433',
      PGDATABASE: 'mahar_dairy_local',
      PGUSER: 'farm_user',
      PGPASSWORD: 'local-only-secret',
    }),
    {
      host: 'localhost',
      port: 5433,
      database: 'mahar_dairy_local',
      user: 'farm_user',
      password: 'local-only-secret',
      ssl: false,
    },
  );
});

test('remote PostgreSQL hosts are refused', () => {
  assert.throws(
    () => createLocalPoolOptions({ PGHOST: 'database.example.com' }),
    /PGHOST must point to this computer/,
  );
});

test('invalid PostgreSQL ports are refused', () => {
  assert.throws(
    () => createLocalPoolOptions({ PGPORT: '70000' }),
    /PGPORT must be an integer/,
  );
});
