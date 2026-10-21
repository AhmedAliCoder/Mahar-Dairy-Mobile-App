import assert from 'node:assert/strict';
import { mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { test } from 'node:test';
import { runMigrations } from '../scripts/migrate.js';

test('migrations are recorded, repeatable, and protected by checksums', async () => {
  const directory = await mkdtemp(path.join(os.tmpdir(), 'mahar-migrations-'));
  const migrationPath = path.join(directory, '001_test.sql');
  await writeFile(migrationPath, 'SELECT 42;', 'utf8');

  const applied = new Map();
  const executed = [];
  const transactionEvents = [];
  const client = {
    async query(sql, parameters = []) {
      const statement = sql.trim();
      if (statement.startsWith('SELECT') && statement.includes('has_migration_history')) {
        return {
          rows: [{
            has_migration_history: true,
            has_users: true,
            has_animals: true,
            has_bids: true,
          }],
        };
      }
      if (
        statement === 'BEGIN' || statement === 'COMMIT' ||
        statement === 'ROLLBACK'
      ) {
        transactionEvents.push(statement);
        return { rows: [] };
      }
      if (statement.startsWith('SELECT pg_advisory_xact_lock')) {
        transactionEvents.push('LOCK');
        return { rows: [] };
      }
      if (statement.startsWith('SELECT checksum FROM schema_migrations')) {
        const checksum = applied.get(parameters[0]);
        return { rows: checksum ? [{ checksum }] : [] };
      }
      if (statement.startsWith('INSERT INTO schema_migrations')) {
        applied.set(parameters[0], parameters[1]);
        return { rows: [] };
      }
      if (
        statement.startsWith('SELECT pg_advisory_')
      ) {
        return { rows: [] };
      }
      executed.push(statement);
      return { rows: [] };
    },
    release() {},
  };
  const dbPool = { async connect() { return client; } };

  try {
    await runMigrations(dbPool, directory);
    await runMigrations(dbPool, directory);
    assert.deepEqual(executed.map((statement) => statement.replace(/\s+/g, ' ').trim()), [
      'CREATE TABLE IF NOT EXISTS schema_migrations ( name TEXT PRIMARY KEY, ' +
        'checksum TEXT NOT NULL, applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW() )',
      'SELECT 42;',
      'CREATE TABLE IF NOT EXISTS schema_migrations ( name TEXT PRIMARY KEY, ' +
        'checksum TEXT NOT NULL, applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW() )',
    ]);

    const original = await readFile(migrationPath, 'utf8');
    await writeFile(migrationPath, `${original}\nSELECT 43;`, 'utf8');
    await assert.rejects(
      runMigrations(dbPool, directory),
      /Applied migration "001_test\.sql" has been modified/,
    );
    assert.deepEqual(transactionEvents, [
      'BEGIN', 'LOCK', 'COMMIT',
      'BEGIN', 'LOCK', 'COMMIT',
      'BEGIN', 'LOCK', 'ROLLBACK',
    ]);
  } finally {
    await rm(directory, { recursive: true, force: true });
  }
});

test('normal migrations refuse an untracked existing application schema', async () => {
  const statements = [];
  const client = {
    async query(sql) {
      const statement = sql.trim();
      statements.push(statement);
      if (statement.startsWith('SELECT') && statement.includes('has_migration_history')) {
        return {
          rows: [{
            has_migration_history: false,
            has_users: true,
            has_animals: true,
            has_bids: true,
          }],
        };
      }
      return { rows: [] };
    },
    release() {},
  };
  const dbPool = { async connect() { return client; } };

  await assert.rejects(
    runMigrations(dbPool),
    /Existing application tables have no migration history/,
  );
  assert.equal(statements.some((statement) => statement === 'BEGIN'), false);
});
