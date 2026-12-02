import pg from 'pg';
import './env.js';
import { createLocalPoolOptions } from './database-config.js';

export { createLocalPoolOptions };

export const pool = new pg.Pool({
  ...createLocalPoolOptions(),
  connectionTimeoutMillis: 5_000,
  idleTimeoutMillis: 30_000,
  query_timeout: 10_000,
});
