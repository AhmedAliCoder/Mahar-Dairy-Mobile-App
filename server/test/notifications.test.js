import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { createServer } from 'node:http';
import { createApp } from '../src/app.js';
import { createAccessToken } from '../src/auth.js';

let server;
let baseUrl;
const userId = '11111111-1111-4111-8111-111111111111';
const userToken = createAccessToken({ id: userId, role: 'user' });

const mockNotifications = [
  {
    id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
    user_id: userId,
    title: 'Order Placed',
    body: 'Your order was placed successfully.',
    type: 'order',
    related_entity_type: 'order',
    related_entity_id: 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
    is_read: false,
    created_at: new Date().toISOString(),
  },
];

const pool = {
  async query(sql, parameters = []) {
    if (sql.includes('SELECT * FROM notifications')) {
      return { rows: mockNotifications };
    }
    if (sql.includes('COUNT(*)::INT AS count FROM notifications')) {
      return { rows: [{ count: 1 }] };
    }
    if (sql.includes('UPDATE notifications SET is_read = TRUE') && sql.includes('WHERE id = $1')) {
      return { rows: [{ ...mockNotifications[0], is_read: true }] };
    }
    if (sql.includes('UPDATE notifications SET is_read = TRUE') && sql.includes('WHERE user_id = $1')) {
      return { rows: [] };
    }
    if (sql.includes('DELETE FROM notifications')) {
      return { rows: [{ id: mockNotifications[0].id }] };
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
      Authorization: `Bearer ${userToken}`,
      'Content-Type': 'application/json',
      ...options.headers,
    },
  });
}

test('notification endpoints require authentication', async () => {
  const res = await fetch(`${baseUrl}/api/notifications`);
  assert.equal(res.status, 401);
});

test('lists user notifications and unread count', async () => {
  const res = await request('/api/notifications');
  assert.equal(res.status, 200);
  const data = await res.json();
  assert.equal(Array.isArray(data.notifications), true);
  assert.equal(data.unreadCount, 1);
  assert.equal(data.notifications[0].title, 'Order Placed');
});

test('fetches unread count', async () => {
  const res = await request('/api/notifications/unread-count');
  assert.equal(res.status, 200);
  const data = await res.json();
  assert.equal(data.unreadCount, 1);
});

test('marks all notifications read', async () => {
  const res = await request('/api/notifications/read-all', { method: 'PATCH' });
  assert.equal(res.status, 200);
  const data = await res.json();
  assert.equal(data.message, 'All notifications marked read.');
});

test('marks single notification read', async () => {
  const res = await request(`/api/notifications/${mockNotifications[0].id}/read`, { method: 'PATCH' });
  assert.equal(res.status, 200);
  const data = await res.json();
  assert.equal(data.notification.isRead, true);
});

test('deletes a notification', async () => {
  const res = await request(`/api/notifications/${mockNotifications[0].id}`, { method: 'DELETE' });
  assert.equal(res.status, 204);
});
