import assert from 'node:assert/strict';
import { mkdtemp, rm, writeFile } from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { test } from 'node:test';
import { runLegacyMigration } from '../scripts/migrate-legacy.js';

const legacySchema = {
  no_migration_history: true,
  has_users: true,
  has_animals: true,
  has_bids: true,
  no_animal_media: true,
  has_email_verified: false,
  has_legacy_main_image: true,
  has_legacy_extra_images: true,
  has_legacy_video_url: true,
  has_text_auction_duration: true,
  roles_are_mappable: true,
  statuses_are_mappable: true,
  durations_are_numeric: true,
  durations_are_in_range: true,
  animal_types_are_supported: true,
  prices_are_mappable: true,
  listings_are_complete: true,
  media_positions_are_in_range: true,
};

test('legacy migration requires explicit confirmation before connecting', async () => {
  let connected = false;
  const dbPool = {
    async connect() {
      connected = true;
      throw new Error('Unexpected connection.');
    },
  };

  await assert.rejects(
    runLegacyMigration(dbPool, '.', { confirmed: false }),
    /requires explicit confirmation/,
  );
  assert.equal(connected, false);
});

test('legacy migration refuses an unexpected schema before applying SQL', async () => {
  const statements = [];
  const client = {
    async query(sql) {
      const statement = sql.trim();
      statements.push(statement);
      if (statement.startsWith('SELECT') && statement.includes('no_migration_history')) {
        return { rows: [{ ...legacySchema, has_legacy_video_url: false }] };
      }
      return { rows: [] };
    },
    release() {},
  };

  await assert.rejects(
    runLegacyMigration({ async connect() { return client; } }, '.', { confirmed: true }),
    /does not match the inspected legacy schema/,
  );
  assert.equal(statements.includes('ROLLBACK'), true);
  assert.equal(statements.some((statement) => statement.includes('CREATE TABLE')), false);
});

test('legacy migration upgrades and baselines the versioned migrations atomically', async () => {
  const directory = await mkdtemp(path.join(os.tmpdir(), 'mahar-legacy-migrations-'));
  const statements = [];
  const appliedMigrations = [];
  const checksums = new Map();
  let migrationHistoryReady = false;
  const client = {
    async query(sql, parameters = []) {
      const statement = sql.trim();
      statements.push(statement);
      if (statement.startsWith('SELECT') && statement.includes('has_migration_history')) {
        return {
          rows: [{
            has_migration_history: migrationHistoryReady,
            has_users: migrationHistoryReady,
            has_animals: migrationHistoryReady,
            has_bids: migrationHistoryReady,
          }],
        };
      }
      if (statement.startsWith('SELECT') && statement.includes('no_migration_history')) {
        return { rows: [legacySchema] };
      }
      if (statement.startsWith('INSERT INTO schema_migrations')) {
        appliedMigrations.push(parameters);
        checksums.set(parameters[0], parameters[1]);
        migrationHistoryReady = true;
      }
      if (statement.startsWith('SELECT checksum FROM schema_migrations')) {
        const checksum = checksums.get(parameters[0]);
        return { rows: checksum ? [{ checksum }] : [] };
      }
      return { rows: [] };
    },
    release() {},
  };
  const dbPool = { async connect() { return client; } };

  try {
    for (const [name, sql] of [
      ['001_initial_schema.sql', 'SELECT 1;'],
      ['002_animals.sql', 'SELECT 2;'],
      ['003_bids.sql', 'SELECT 3;'],
      ['004_legacy_schema_compatibility.sql', 'SELECT 4;'],
      ['005_notifications_and_messaging.sql', 'SELECT 5;'],
      ['006_orders.sql', 'SELECT 6;'],
      ['007_animal_calves.sql', 'SELECT 7;'],
      ['008_purchase_offers.sql', 'SELECT 8;'],
    ]) {
      await writeFile(path.join(directory, name), sql, 'utf8');
    }

    await runLegacyMigration(dbPool, directory, { confirmed: true });

    assert.equal(statements[0], 'BEGIN');
    assert.equal(statements.includes('SELECT 4;'), true);
    assert.deepEqual(
      appliedMigrations.map(([name]) => name),
      [
        '001_initial_schema.sql',
        '002_animals.sql',
        '003_bids.sql',
        '004_legacy_schema_compatibility.sql',
        '005_notifications_and_messaging.sql',
        '006_orders.sql',
        '007_animal_calves.sql',
        '008_purchase_offers.sql',
      ],
    );
    for (const migrationName of [
      '005_notifications_and_messaging.sql',
      '006_orders.sql',
      '007_animal_calves.sql',
      '008_purchase_offers.sql',
    ]) {
      assert.ok(statements.some((statement) => statement === `SELECT ${migrationName[2]};`));
    }
    assert.equal(statements.at(-1), 'COMMIT');
  } finally {
    await rm(directory, { recursive: true, force: true });
  }
});
