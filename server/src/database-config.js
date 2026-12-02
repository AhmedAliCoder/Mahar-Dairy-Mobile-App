const loopbackHosts = new Set(['localhost', '127.0.0.1', '::1']);

export function createLocalPoolOptions(env = process.env) {
  const host = env.PGHOST?.trim() || '127.0.0.1';
  if (!loopbackHosts.has(host.toLowerCase())) {
    throw new Error('PGHOST must point to this computer (localhost or a loopback address).');
  }

  const port = Number(env.PGPORT || 5432);
  if (!Number.isInteger(port) || port < 1 || port > 65535) {
    throw new Error('PGPORT must be an integer from 1 to 65535.');
  }
  if (!env.PGPASSWORD?.trim()) {
    throw new Error('PGPASSWORD must be set in server/.env for local PostgreSQL access.');
  }

  return {
    host,
    port,
    database: env.PGDATABASE?.trim() || 'mahar_dairy_local',
    user: env.PGUSER?.trim() || 'postgres',
    password: env.PGPASSWORD,
    ssl: false,
  };
}
