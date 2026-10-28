import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { createServer } from 'node:http';
import { createApp } from '../src/app.js';
import { createAccessToken } from '../src/auth.js';

let server;
let baseUrl;
const userA = '11111111-1111-4111-8111-111111111111';
const userB = '22222222-2222-4222-8222-222222222222';
const animalId = '33333333-3333-4333-8333-333333333333';
const convId = '44444444-4444-4444-8444-444444444444';
const tokenA = createAccessToken({ id: userA, role: 'user' });

const mockConversation = {
  id: convId,
  user_a: userA,
  user_b: userB,
  user_a_name: 'Alice',
  user_a_picture: '',
  user_b_name: 'Bob',
  user_b_picture: '',
  animal_id: animalId,
  animal_type: 'Cow',
  breed: 'Sahiwal',
  animal_image: '/uploads/cow.jpg',
  last_message: 'Is it still available?',
  last_message_at: new Date().toISOString(),
  created_at: new Date().toISOString(),
  updated_at: new Date().toISOString(),
};

const mockMessage = {
  id: '55555555-5555-4555-8555-555555555555',
  conversation_id: convId,
  sender_id: userA,
  body: 'Is it still available?',
  created_at: new Date().toISOString(),
  read_at: null,
};

const pool = {
  async query(sql, parameters = []) {
    if (sql.includes('SELECT c.*') && sql.includes('WHERE c.user_a = $1 OR c.user_b = $1')) {
      return { rows: [mockConversation] };
    }
    if (sql.includes('SELECT id, owner_id FROM animals WHERE id = $1')) {
      return { rows: [{ id: animalId, owner_id: userB }] };
    }
    if (sql.includes('SELECT id FROM users WHERE id = $1')) {
      return { rows: [{ id: parameters[0] }] };
    }
    if (sql.includes('SELECT id FROM conversations WHERE LEAST')) {
      return { rows: [{ id: convId }] };
    }
    if (sql.includes('INSERT INTO conversations')) {
      return { rows: [{ id: convId }] };
    }
    if (sql.includes('SELECT c.*') && sql.includes('WHERE c.id = $1')) {
      return { rows: [mockConversation] };
    }
    if (sql.includes('SELECT user_a, user_b FROM conversations WHERE id = $1')) {
      return { rows: [{ user_a: userA, user_b: userB }] };
    }
    if (sql.includes('UPDATE messages SET read_at = NOW()')) {
      return { rows: [] };
    }
    if (sql.includes('SELECT * FROM messages WHERE conversation_id = $1')) {
      return { rows: [mockMessage] };
    }
    if (sql.includes('INSERT INTO messages')) {
      return { rows: [mockMessage] };
    }
    if (sql.includes('UPDATE conversations SET last_message')) {
      return { rows: [] };
    }
    if (sql.includes('SELECT full_name FROM users WHERE id = $1')) {
      return { rows: [{ full_name: 'Alice' }] };
    }
    return { rows: [] };
  },
};

before(async () => {
  const app = createApp({ pool });
  server = createServer(app);
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  baseUrl = `http://127.0.0.1:${server.address().port}`;
});

after(() => server?.close());

async function request(path, options = {}) {
  return fetch(`${baseUrl}${path}`, {
    ...options,
    headers: {
      Authorization: `Bearer ${tokenA}`,
      'Content-Type': 'application/json',
      ...options.headers,
    },
  });
}

test('chat endpoints require auth', async () => {
  const res = await fetch(`${baseUrl}/api/chats`);
  assert.equal(res.status, 401);
});

test('lists conversations for user', async () => {
  const res = await request('/api/chats');
  assert.equal(res.status, 200);
  const data = await res.json();
  assert.equal(Array.isArray(data.conversations), true);
  assert.equal(data.conversations[0].otherName, 'Bob');
  assert.equal(data.conversations[0].animalType, 'Cow');
});

test('starts or retrieves conversation with animal context', async () => {
  const res = await request('/api/chats', {
    method: 'POST',
    body: JSON.stringify({ animalId }),
  });
  assert.equal(res.status, 201);
  const data = await res.json();
  assert.equal(data.conversation.id, convId);
  assert.equal(data.conversation.otherName, 'Bob');
});

test('reads messages for conversation', async () => {
  const res = await request(`/api/chats/${convId}/messages`);
  assert.equal(res.status, 200);
  const data = await res.json();
  assert.equal(Array.isArray(data.messages), true);
  assert.equal(data.messages[0].body, 'Is it still available?');
});

test('sends a message in conversation', async () => {
  const res = await request(`/api/chats/${convId}/messages`, {
    method: 'POST',
    body: JSON.stringify({ body: 'Is it still available?' }),
  });
  assert.equal(res.status, 201);
  const data = await res.json();
  assert.equal(data.message.body, 'Is it still available?');
});
