import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { createServer } from 'node:http';
import { mkdir, unlink, writeFile } from 'node:fs/promises';
import { randomUUID } from 'node:crypto';
import path from 'node:path';
import { createAccessToken } from '../src/auth.js';
import { config } from '../src/config.js';

const { createApp } = await import('../src/app.js');
const ownerId = 'f67c26f5-49e9-4ccf-a82e-a25dc02cd491';
const userId = 'f245289a-c4b1-45fb-9187-92689401f193';
const filename = `${randomUUID()}.jpg`;
const filePath = path.join(config.uploadDirectory, filename);
let status = 'approved';
let server;
let baseUrl;

const pool = {
  async query(sql) {
    if (sql.trim().startsWith('SELECT 1 FROM revoked_access_tokens')) {
      return { rows: [] };
    }
    if (sql.includes('FROM animal_media m')) {
      return { rows: [{ owner_id: ownerId, status }] };
    }
    throw new Error(`Unexpected query in media access test: ${sql}`);
  },
};

before(async () => {
  await mkdir(config.uploadDirectory, { recursive: true });
  await writeFile(filePath, 'test-media');
  server = createServer(createApp({ pool }));
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  baseUrl = `http://127.0.0.1:${server.address().port}`;
});

after(async () => {
  await new Promise((resolve, reject) =>
    server.close((error) => error ? reject(error) : resolve()),
  );
  await unlink(filePath);
});

async function request(token) {
  return fetch(`${baseUrl}/uploads/${filename}`, {
    headers: token ? { authorization: `Bearer ${token}` } : {},
  });
}

test('published animal media can be read publicly', async () => {
  status = 'approved';
  const response = await request();
  assert.equal(response.status, 200);
  assert.equal(await response.text(), 'test-media');
});

test('private animal media is available only to its owner or an admin', async () => {
  status = 'pending';
  assert.equal((await request()).status, 404);
  const userToken = createAccessToken({ id: userId, role: 'user' });
  assert.equal((await request(userToken)).status, 404);
  const ownerToken = createAccessToken({ id: ownerId, role: 'user' });
  assert.equal((await request(ownerToken)).status, 200);
  const adminToken = createAccessToken({ id: userId, role: 'admin' });
  assert.equal((await request(adminToken)).status, 200);
});

test('media paths outside the generated filename format are rejected', async () => {
  const response = await fetch(`${baseUrl}/uploads/..%2F${filename}`);
  assert.equal(response.status, 404);
});
