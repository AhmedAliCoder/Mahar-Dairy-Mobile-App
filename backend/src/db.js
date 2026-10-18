const fs = require('node:fs');
const { Pool } = require('pg');

function createSecurePoolOptions(connectionString) {
  let url;
  try {
    url = new URL(connectionString);
  } catch {
    throw new Error('DATABASE_URL must be a valid PostgreSQL connection URL.');
  }

  if (!['postgres:', 'postgresql:'].includes(url.protocol)) {
    throw new Error('DATABASE_URL must use the PostgreSQL connection URL scheme.');
  }

  const ssl = { rejectUnauthorized: true };
  const certificateOptions = new Map([
    ['sslcert', 'cert'],
    ['sslkey', 'key'],
    ['sslrootcert', 'ca'],
  ]);
  const sslParameters = new Set(['ssl', 'sslmode', ...certificateOptions.keys()]);

  for (const [parameter, option] of certificateOptions) {
    const certificatePath = url.searchParams.get(parameter);
    if (certificatePath) {
      ssl[option] = fs.readFileSync(certificatePath, 'utf8');
    }
  }

  for (const parameter of [...url.searchParams.keys()]) {
    if (sslParameters.has(parameter.toLowerCase())) {
      url.searchParams.delete(parameter);
    }
  }

  return {
    connectionString: url.toString(),
    ssl,
    max: 10,
  };
}

const pool = new Pool(createSecurePoolOptions(process.env.DATABASE_URL));

pool.on('error', (err) => console.error('Unexpected PG pool error:', err.message));

module.exports = pool;
