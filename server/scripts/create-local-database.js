import pg from 'pg';
import '../src/env.js';
import { createLocalPoolOptions } from '../src/database-config.js';

const databaseName = process.env.PGDATABASE?.trim() || 'mahar_dairy_local';

async function createDatabase() {
  const adminPool = new pg.Pool({
    ...createLocalPoolOptions({ ...process.env, PGDATABASE: 'postgres' }),
    connectionTimeoutMillis: 5_000,
    idleTimeoutMillis: 5_000,
    query_timeout: 10_000,
  });
  try {
    const client = await adminPool.connect();
    try {
      const result = await client.query(
        'SELECT 1 FROM pg_database WHERE datname = $1',
        [databaseName],
      );
      if (result.rows[0]) {
        console.log(`Local database "${databaseName}" already exists.`);
        return;
      }

      const quotedName = `"${databaseName.replaceAll('"', '""')}"`;
      await client.query(`CREATE DATABASE ${quotedName}`);
      console.log(`Created local database "${databaseName}".`);
    } finally {
      client.release();
    }
  } finally {
    await adminPool.end();
  }
}

createDatabase()
  .catch((error) => {
    console.error(
      'Unable to create the local database. Check that PostgreSQL is running and ' +
      'PGUSER/PGPASSWORD in server/.env have permission to create databases.',
      error.message,
    );
    process.exitCode = 1;
  });
