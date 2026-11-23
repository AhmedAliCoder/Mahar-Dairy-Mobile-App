import { createHash } from 'node:crypto';
import { readdir, readFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { pool } from '../src/db.js';

export const migrationsDirectory = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  '../db/migrations',
);

const migrationLockId = 184972031;
const reservedStatusMigration = '012_reserved_animal_status.sql';

export async function runMigrations(
  dbPool = pool,
  directory = migrationsDirectory,
  { onlyMigration } = {},
) {
  const client = await dbPool.connect();
  try {
    const state = await client.query(`
      SELECT
        to_regclass('public.schema_migrations') IS NOT NULL AS has_migration_history,
        to_regclass('public.users') IS NOT NULL AS has_users,
        to_regclass('public.animals') IS NOT NULL AS has_animals,
        to_regclass('public.bids') IS NOT NULL AS has_bids
    `);
    const database = state.rows[0];
    if (onlyMigration && !database.has_migration_history) {
      throw new Error(
        'A targeted migration requires an existing schema_migrations history; refusing to run.',
      );
    }
    if (
      !database.has_migration_history &&
      (database.has_users || database.has_animals || database.has_bids)
    ) {
      throw new Error(
        'Existing application tables have no migration history. Refusing to run migrations; review and use the explicit legacy upgrade command.',
      );
    }

    const availableFiles = (await readdir(directory))
      .filter((name) => name.endsWith('.sql'))
      .sort();
    if (
      onlyMigration &&
      (onlyMigration !== reservedStatusMigration ||
        path.basename(onlyMigration) !== onlyMigration ||
        !availableFiles.includes(onlyMigration))
    ) {
      throw new Error(`Unknown targeted migration "${onlyMigration}".`);
    }
    const files = onlyMigration ? [onlyMigration] : availableFiles;

    for (const name of files) {
      const sql = await readFile(path.join(directory, name), 'utf8');
      const checksum = createHash('sha256').update(sql).digest('hex');
      await client.query('BEGIN');
      try {
        await client.query('SELECT pg_advisory_xact_lock($1)', [migrationLockId]);
        await client.query(`
          CREATE TABLE IF NOT EXISTS schema_migrations (
            name TEXT PRIMARY KEY,
            checksum TEXT NOT NULL,
            applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
          )
        `);
        const existing = await client.query(
          'SELECT checksum FROM schema_migrations WHERE name = $1',
          [name],
        );

        if (existing.rows[0]) {
          if (existing.rows[0].checksum !== checksum) {
            throw new Error(`Applied migration "${name}" has been modified.`);
          }
          await client.query('COMMIT');
          continue;
        }

        await client.query(sql);
        await client.query(
          'INSERT INTO schema_migrations (name, checksum) VALUES ($1, $2)',
          [name, checksum],
        );
        await client.query('COMMIT');
        console.log(`Applied migration ${name}`);
      } catch (error) {
        await client.query('ROLLBACK');
        throw error;
      }
    }
  } finally {
    client.release();
  }
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const args = process.argv.slice(2);
  if (
    args.length > 0 &&
    (args.length !== 2 || args[0] !== '--only' || args[1] !== reservedStatusMigration)
  ) {
    console.error(
      `Usage: node scripts/migrate.js [--only ${reservedStatusMigration}]`,
    );
    process.exitCode = 1;
    pool.end();
  } else {
    const onlyMigration = args[1];
    runMigrations(pool, migrationsDirectory, { onlyMigration })
      .catch((error) => {
        console.error('Database migration failed:', error);
        process.exitCode = 1;
      })
      .finally(() => pool.end());
  }
}
