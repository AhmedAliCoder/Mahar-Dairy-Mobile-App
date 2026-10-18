import fs from 'node:fs';
import pg from 'pg';
import { config } from './config.js';

const sslParameters = new Map([
  ['sslcert', 'cert'],
  ['sslkey', 'key'],
  ['sslrootcert', 'ca'],
]);
const sslQueryParameters = new Set([
  'ssl',
  'sslmode',
  ...sslParameters.keys(),
]);

export function createSecurePoolOptions(databaseUrl) {
  let connectionUrl;
  try {
    connectionUrl = new URL(databaseUrl);
  } catch {
    throw new Error('DATABASE_URL must be a valid PostgreSQL connection URL.');
  }

  if (!['postgres:', 'postgresql:'].includes(connectionUrl.protocol)) {
    throw new Error('DATABASE_URL must use the PostgreSQL connection URL scheme.');
  }

  const ssl = { rejectUnauthorized: true };
  for (const [parameter, option] of sslParameters) {
    const certificatePath = connectionUrl.searchParams.get(parameter);
    if (certificatePath) {
      ssl[option] = fs.readFileSync(certificatePath, 'utf8');
    }
  }

  for (const parameter of [...connectionUrl.searchParams.keys()]) {
    if (sslQueryParameters.has(parameter.toLowerCase())) {
      connectionUrl.searchParams.delete(parameter);
    }
  }

  return {
    connectionString: connectionUrl.toString(),
    ssl,
  };
}

export const pool = new pg.Pool(
  createSecurePoolOptions(config.databaseUrl),
);
