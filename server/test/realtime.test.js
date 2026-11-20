import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import { after, before, test } from 'node:test';
import { createServer } from 'node:http';
import { io as connectSocket } from 'socket.io-client';
import { createAccessToken } from '../src/auth.js';
import { createApp } from '../src/app.js';
import { attachRealtime, createRealtimeHub } from '../src/realtime.js';

const userA = '11111111-1111-4111-8111-111111111111';
const userB = '22222222-2222-4222-8222-222222222222';
const outsider = '99999999-9999-4999-8999-999999999999';
const animalId = '33333333-3333-4333-8333-333333333333';
const conversationId = '44444444-4444-4444-8444-444444444444';
const messageId = '55555555-5555-4555-8555-555555555555';
const conversation = {
  user_a: userA,
  user_b: userB,
  animal_id: animalId,
  owner_id: userB,
  status: 'approved',
};
const messages = [];
const sockets = [];
let server;
let hub;
let baseUrl;
let revokedTokenHash;

const pool = {
  async query(sql, values = []) {
    if (sql.trim().startsWith('SELECT 1 FROM revoked_access_tokens')) {
      return {
        rows: values[0] === revokedTokenHash ? [{ '?column?': 1 }] : [],
      };
    }
    if (sql.includes('SELECT c.user_a, c.user_b, c.animal_id, a.owner_id, a.status')) {
      return { rows: [conversation] };
    }
    if (sql.includes('INSERT INTO messages')) {
      const message = {
        id: messageId,
        conversation_id: values[0],
        sender_id: values[1],
        body: values[2],
        created_at: new Date().toISOString(),
        read_at: null,
      };
      messages.push(message);
      return { rows: [message] };
    }
    if (sql.includes('SELECT m.*, u.full_name AS sender_name')) {
      const message = sql.includes('WHERE m.id = $1')
        ? messages.find((row) => row.id === values[0])
        : messages.find((row) => row.conversation_id === values[0]);
      return {
        rows: message
          ? [{ ...message, sender_name: 'Buyer A', sender_role: 'user' }]
          : [],
      };
    }
    if (sql.includes('INSERT INTO notifications')) {
      return {
        rows: [{
          id: '66666666-6666-4666-8666-666666666666',
          user_id: values[0],
          title: values[1],
          body: values[2],
          type: values[3],
          related_entity_type: values[4],
          related_entity_id: values[5],
          is_read: false,
          created_at: new Date().toISOString(),
        }],
      };
    }
    if (sql.includes('SELECT full_name FROM users WHERE id = $1')) {
      return { rows: [{ full_name: 'Buyer A' }] };
    }
    return { rows: [] };
  },
};

function waitForEvent(socket, event, timeoutMs = 5000) {
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => {
      socket.off(event, onEvent);
      reject(new Error(`Timed out waiting for socket event "${event}".`));
    }, timeoutMs);
    const onEvent = (payload) => {
      clearTimeout(timer);
      socket.off(event, onEvent);
      resolve(payload);
    };
    socket.on(event, onEvent);
  });
}

function connect(token) {
  const socket = connectSocket(baseUrl, {
    transports: ['websocket'],
    auth: token ? { token } : {},
    autoConnect: false,
    reconnection: false,
    timeout: 5000,
  });
  sockets.push(socket);
  socket.connect();
  return socket;
}

before(async () => {
  hub = createRealtimeHub();
  server = createServer(createApp({ pool, realtime: hub }));
  attachRealtime(server, hub, { pool });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  baseUrl = `http://127.0.0.1:${server.address().port}`;
});

after(async () => {
  for (const socket of sockets) socket.disconnect();
  await new Promise((resolve) => hub.io.close(resolve));
});

test('authenticated participants receive new chat messages without polling', async () => {
  const tokenA = createAccessToken({ id: userA, role: 'user' });
  const tokenB = createAccessToken({ id: userB, role: 'user' });
  const tokenOutsider = createAccessToken({ id: outsider, role: 'user' });
  const socketA = connect(tokenA);
  const socketB = connect(tokenB);
  const socketOutsider = connect(tokenOutsider);
  await Promise.all([
    waitForEvent(socketA, 'connect'),
    waitForEvent(socketB, 'connect'),
    waitForEvent(socketOutsider, 'connect'),
  ]);

  const joined = await new Promise((resolve) => {
    socketB.emit('join_conversation', conversationId, resolve);
  });
  assert.deepEqual(joined, { ok: true });

  const denied = await new Promise((resolve) => {
    socketOutsider.emit('join_conversation', conversationId, resolve);
  });
  assert.deepEqual(denied, { ok: false, error: 'Conversation not found.' });

  const receivedMessage = waitForEvent(socketB, 'new_message');
  const receivedNotification = waitForEvent(socketB, 'notification');
  const response = await fetch(
    `${baseUrl}/api/chats/${conversationId}/messages`,
    {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${tokenA}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ body: 'Hello in realtime.' }),
    },
  );
  assert.equal(response.status, 201);
  const [message, notification] = await Promise.all([
    receivedMessage,
    receivedNotification,
  ]);
  assert.equal(message.body, 'Hello in realtime.');
  assert.equal(message.senderId, userA);
  assert.equal(notification.relatedEntityId, conversationId);

  const outsiderReceivedMessage = new Promise((resolve) => {
    socketOutsider.once('new_message', resolve);
    setTimeout(() => resolve(null), 100);
  });
  assert.equal(await outsiderReceivedMessage, null);

  const history = await fetch(
    `${baseUrl}/api/chats/${conversationId}/messages`,
    { headers: { Authorization: `Bearer ${tokenB}` } },
  );
  assert.equal(history.status, 200);
  assert.equal((await history.json()).messages[0].body, 'Hello in realtime.');
});

test('realtime sockets reject missing and revoked access tokens', async () => {
  const missingTokenSocket = connect(null);
  const missingTokenError = await waitForEvent(missingTokenSocket, 'connect_error');
  assert.match(missingTokenError.message, /authentication is required/i);

  const revokedToken = createAccessToken({ id: userA, role: 'user' });
  revokedTokenHash = crypto.createHash('sha256').update(revokedToken).digest('hex');
  const revokedTokenSocket = connect(revokedToken);
  const revokedError = await waitForEvent(revokedTokenSocket, 'connect_error');
  assert.match(revokedError.message, /invalid or expired/i);
  revokedTokenHash = null;
});

test('logout disconnects the user realtime socket', async () => {
  const token = createAccessToken({ id: userA, role: 'user' });
  const socket = connect(token);
  await waitForEvent(socket, 'connect');
  const disconnected = waitForEvent(socket, 'disconnect');
  const response = await fetch(`${baseUrl}/api/auth/logout`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${token}` },
  });

  assert.equal(response.status, 200);
  assert.equal(typeof await disconnected, 'string');
  assert.equal((await response.json()).message, 'You have been signed out.');
});

test('realtime socket cannot join a conversation hidden by listing status', async () => {
  const token = createAccessToken({ id: userA, role: 'user' });
  const socket = connect(token);
  await waitForEvent(socket, 'connect');
  conversation.status = 'suspended';
  const denied = await new Promise((resolve) => {
    socket.emit('join_conversation', conversationId, resolve);
  });
  conversation.status = 'approved';
  assert.deepEqual(denied, { ok: false, error: 'Conversation not found.' });
});
