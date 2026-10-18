import assert from 'node:assert/strict';
import { mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { test } from 'node:test';
import { createSecurePoolOptions } from '../src/db.js';

test('SSL URL parameters cannot disable verified TLS', () => {
  const options = createSecurePoolOptions(
    'postgresql://test:test@example.neon.tech/cattlefarm' +
      '?sslmode=disable&ssl=0&application_name=offline-test',
  );
  const connectionUrl = new URL(options.connectionString);

  assert.equal(options.ssl.rejectUnauthorized, true);
  assert.equal(connectionUrl.searchParams.has('sslmode'), false);
  assert.equal(connectionUrl.searchParams.has('ssl'), false);
  assert.equal(connectionUrl.searchParams.get('application_name'), 'offline-test');
});

test('configured TLS certificates are preserved with verification enabled', async () => {
  const directory = await mkdtemp(path.join(os.tmpdir(), 'mahar-db-tls-'));
  const caPath = path.join(directory, 'ca.pem');
  await writeFile(caPath, 'test CA certificate', 'utf8');

  try {
    const options = createSecurePoolOptions(
      `postgresql://test:test@example.neon.tech/cattlefarm?sslrootcert=${encodeURIComponent(caPath)}`,
    );

    assert.equal(options.ssl.rejectUnauthorized, true);
    assert.equal(options.ssl.ca, await readFile(caPath, 'utf8'));
    assert.equal(new URL(options.connectionString).searchParams.has('sslrootcert'), false);
  } finally {
    await rm(directory, { recursive: true, force: true });
  }
});

test('secure pool options reject non-PostgreSQL URLs', () => {
  assert.throws(
    () => createSecurePoolOptions('https://example.invalid/database'),
    /DATABASE_URL must use the PostgreSQL connection URL scheme/,
  );
});
