import { createHash } from 'node:crypto';
import { readdir, readFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { pool } from '../src/db.js';
import { migrationsDirectory, runMigrations } from './migrate.js';

const legacyMigrationName = '004_legacy_schema_compatibility.sql';

export async function runLegacyMigration(
  dbPool = pool,
  directory = migrationsDirectory,
  { confirmed = false } = {},
) {
  if (!confirmed) {
    throw new Error(
      'Legacy schema upgrade requires explicit confirmation with --confirm-legacy-upgrade.',
    );
  }

  const client = await dbPool.connect();
  try {
    await client.query('BEGIN');
    await client.query("SET LOCAL lock_timeout = '5s'");
    await client.query("SET LOCAL statement_timeout = '60s'");
    await client.query('SELECT pg_advisory_xact_lock($1)', [184972031]);

    const preflight = await client.query(`
      SELECT
        to_regclass('public.schema_migrations') IS NULL AS no_migration_history,
        to_regclass('public.users') IS NOT NULL AS has_users,
        to_regclass('public.animals') IS NOT NULL AS has_animals,
        to_regclass('public.bids') IS NOT NULL AS has_bids,
        to_regclass('public.animal_media') IS NULL AS no_animal_media,
        EXISTS (
          SELECT 1 FROM information_schema.columns
          WHERE table_schema = 'public' AND table_name = 'users'
            AND column_name = 'email_verified'
        ) AS has_email_verified,
        EXISTS (
          SELECT 1 FROM information_schema.columns
          WHERE table_schema = 'public' AND table_name = 'animals'
            AND column_name = 'main_image' AND data_type = 'text'
        ) AS has_legacy_main_image,
        EXISTS (
          SELECT 1 FROM information_schema.columns
          WHERE table_schema = 'public' AND table_name = 'animals'
            AND column_name = 'extra_images' AND data_type = 'ARRAY'
        ) AS has_legacy_extra_images,
        EXISTS (
          SELECT 1 FROM information_schema.columns
          WHERE table_schema = 'public' AND table_name = 'animals'
            AND column_name = 'video_url' AND data_type = 'text'
        ) AS has_legacy_video_url,
        EXISTS (
          SELECT 1 FROM information_schema.columns
          WHERE table_schema = 'public' AND table_name = 'animals'
            AND column_name = 'auction_duration' AND data_type = 'text'
        ) AS has_text_auction_duration,
        NOT EXISTS (
          SELECT 1 FROM public.users WHERE role NOT IN ('admin', 'buyer', 'seller', 'user')
        ) AS roles_are_mappable,
        NOT EXISTS (
          SELECT 1 FROM public.animals
          WHERE status NOT IN ('active', 'sold', 'closed')
        ) AS statuses_are_mappable,
        NOT EXISTS (
          SELECT 1 FROM public.animals
          WHERE auction_duration IS NOT NULL
            AND btrim(auction_duration::text) <> ''
            AND btrim(auction_duration::text) !~ '^[0-9]+$'
        ) AS durations_are_numeric,
        NOT EXISTS (
          SELECT 1 FROM public.animals
          WHERE auction_duration IS NOT NULL
            AND CASE
              WHEN btrim(auction_duration::text) ~ '^[0-9]+$'
                THEN btrim(auction_duration::text)::numeric > 2147483647
              ELSE FALSE
            END
        ) AS durations_are_in_range,
        NOT EXISTS (
          SELECT 1 FROM public.animals
          WHERE animal_type NOT IN ('Cow', 'Buffalo', 'Goat', 'Sheep')
        ) AS animal_types_are_supported,
        NOT EXISTS (
          SELECT 1 FROM public.animals
          WHERE start_price = 0
             OR fixed_price = 0
             OR discount_price = 0
             OR (discount_price IS NOT NULL AND discount_price >= fixed_price)
        ) AS prices_are_mappable,
        NOT EXISTS (
          SELECT 1 FROM public.animals
          WHERE (sale_type = 'auction' AND (
              start_price IS NULL OR auction_duration IS NULL
              OR btrim(auction_duration::text) = ''
            ))
             OR (sale_type = 'fixed' AND fixed_price IS NULL)
        ) AS listings_are_complete,
        NOT EXISTS (
          SELECT 1 FROM public.animals
          WHERE cardinality(extra_images) > 32768
        ) AS media_positions_are_in_range
    `);
    const state = preflight.rows[0];
    const expectedLegacySchema = [
      state.no_migration_history,
      state.has_users,
      state.has_animals,
      state.has_bids,
      state.no_animal_media,
      !state.has_email_verified,
      state.has_legacy_main_image,
      state.has_legacy_extra_images,
      state.has_legacy_video_url,
      state.has_text_auction_duration,
      state.roles_are_mappable,
      state.statuses_are_mappable,
      state.durations_are_numeric,
      state.durations_are_in_range,
      state.animal_types_are_supported,
      state.prices_are_mappable,
      state.listings_are_complete,
      state.media_positions_are_in_range,
    ].every(Boolean);
    if (!expectedLegacySchema) {
      throw new Error(
        'Database does not match the inspected legacy schema or contains unmappable values; no migration was applied.',
      );
    }

    const files = (await readdir(directory))
      .filter((name) => name.endsWith('.sql'))
      .sort();
    const legacyMigrationIndex = files.indexOf(legacyMigrationName);
    if (legacyMigrationIndex < 0) {
      throw new Error('Legacy upgrade migration is missing.');
    }

    const migrationPath = path.join(directory, legacyMigrationName);
    const migrationSql = await readFile(migrationPath, 'utf8');
    await client.query(migrationSql);

    await client.query(`
      CREATE TABLE IF NOT EXISTS schema_migrations (
        name TEXT PRIMARY KEY,
        checksum TEXT NOT NULL,
        applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
      )
    `);
    for (const name of files.slice(0, legacyMigrationIndex + 1)) {
      const sql = await readFile(path.join(directory, name));
      const checksum = createHash('sha256').update(sql).digest('hex');
      await client.query(
        'INSERT INTO schema_migrations (name, checksum) VALUES ($1, $2)',
        [name, checksum],
      );
    }
    await client.query('COMMIT');
    console.log('Legacy schema upgraded and migration history baselined.');
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
  await runMigrations(dbPool, directory);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  runLegacyMigration(pool, migrationsDirectory, {
    confirmed: process.argv.includes('--confirm-legacy-upgrade'),
  })
    .catch((error) => {
      console.error('Legacy database migration failed:', error.message);
      process.exitCode = 1;
    })
    .finally(() => pool.end());
}
