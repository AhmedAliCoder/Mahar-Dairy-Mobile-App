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
let animalStatus = 'approved';
const messagesByClientId = new Map();
let idempotentMessageInsertCount = 0;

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
  unread_count: 2,
};

const mockMessage = {
  id: '55555555-5555-4555-8555-555555555555',
  conversation_id: convId,
  sender_id: userA,
  sender_name: 'Alice',
  sender_role: 'user',
  body: 'Is it still available?',
  created_at: new Date().toISOString(),
  read_at: null,
};

const pool = {
  async query(sql, parameters = []) {
    if (sql.includes('INSERT INTO notifications')) {
      return {
        rows: [{
          id: '66666666-6666-4666-8666-666666666666',
          user_id: parameters[0],
          title: parameters[1],
          body: parameters[2],
          type: parameters[3],
          related_entity_type: parameters[4],
          related_entity_id: parameters[5],
          is_read: false,
          created_at: new Date().toISOString(),
        }],
      };
    }
    if (sql.includes('SELECT c.*') && sql.includes('WHERE c.user_a = $1 OR c.user_b = $1')) {
      return { rows: [mockConversation] };
    }
    if (sql.includes('SELECT id, owner_id, status FROM animals WHERE id = $1')) {
      return {
        rows: [{ id: animalId, owner_id: userB, status: animalStatus }],
      };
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
    if (sql.includes('SELECT c.*') && sql.includes('WHERE c.id = $2')) {
      return { rows: [mockConversation] };
    }
    if (sql.includes('FROM conversations c LEFT JOIN animals a')) {
      return {
        rows: [{
          user_a: userA,
          user_b: userB,
          animal_id: animalId,
          owner_id: userB,
          status: 'approved',
        }],
      };
    }
    if (sql.includes('UPDATE messages SET read_at = NOW()')) {
      return { rows: [] };
    }
    if (sql.includes('WHERE m.sender_id = $1 AND m.client_message_id = $2')) {
      return { rows: [messagesByClientId.get(parameters[1])].filter(Boolean) };
    }
    if (sql.includes('WHERE m.id = $1')) {
      const message = [...messagesByClientId.values()].find(
        (item) => item.id === parameters[0],
      );
      return { rows: [message || mockMessage] };
    }
    if (sql.includes('SELECT m.*, u.full_name AS sender_name')) {
      return { rows: [mockMessage] };
    }
    if (sql.includes('SELECT m.*, u.full_name AS sender_name') && sql.includes('WHERE m.id = $1')) {
      return { rows: [mockMessage] };
    }
    if (sql.includes('INSERT INTO messages')) {
      const clientMessageId = parameters[3];
      if (!clientMessageId) return { rows: [mockMessage] };
      idempotentMessageInsertCount++;
      if (messagesByClientId.has(clientMessageId)) return { rows: [] };
      const message = {
        ...mockMessage,
        conversation_id: parameters[0],
        sender_id: parameters[1],
        sender_name: 'Alice',
        sender_role: 'user',
        body: parameters[2],
        client_message_id: clientMessageId,
      };
      messagesByClientId.set(clientMessageId, message);
      return { rows: [message] };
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
  assert.equal(data.conversations[0].unreadCount, 2);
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

test('non-admin users cannot start conversations about pending submissions', async () => {
  animalStatus = 'pending';
  const res = await request('/api/chats', {
    method: 'POST',
    body: JSON.stringify({ animalId }),
  });
  animalStatus = 'approved';
  assert.equal(res.status, 404);
});

test('reads messages for conversation', async () => {
  const res = await request(`/api/chats/${convId}/messages`);
  assert.equal(res.status, 200);
  const data = await res.json();
  assert.equal(Array.isArray(data.messages), true);
  assert.equal(data.messages[0].body, 'Is it still available?');
  assert.equal(data.messages[0].senderName, 'Alice');
  assert.equal(data.messages[0].senderRole, 'user');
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

test('message idempotency keys prevent duplicates after retry', async () => {
  const clientMessageId = '77777777-7777-4777-8777-777777777777';
  const options = {
    method: 'POST',
    headers: { 'Idempotency-Key': clientMessageId },
    body: JSON.stringify({ body: 'Retry-safe message' }),
  };
  const first = await request(`/api/chats/${convId}/messages`, options);
  const second = await request(`/api/chats/${convId}/messages`, options);

  assert.equal(first.status, 201);
  assert.equal(second.status, 200);
  assert.equal(messagesByClientId.size, 1);
  assert.equal(idempotentMessageInsertCount, 2);
  assert.equal((await second.json()).message.clientMessageId, clientMessageId);
});

test('message idempotency keys cannot be reused for a different message', async () => {
  const clientMessageId = '88888888-8888-4888-8888-888888888888';
  const first = await request(`/api/chats/${convId}/messages`, {
    method: 'POST',
    headers: { 'Idempotency-Key': clientMessageId },
    body: JSON.stringify({ body: 'Original message' }),
  });
  const retry = await request(`/api/chats/${convId}/messages`, {
    method: 'POST',
    headers: { 'Idempotency-Key': clientMessageId },
    body: JSON.stringify({ body: 'Changed message' }),
  });

  assert.equal(first.status, 201);
  assert.equal(retry.status, 409);
});
