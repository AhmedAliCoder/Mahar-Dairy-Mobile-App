import { isUuid, string } from './http.js';

export function serializeNotification(row) {
  return {
    id: row.id,
    title: row.title,
    body: row.body,
    type: row.type,
    relatedEntityType: row.related_entity_type || '',
    relatedEntityId: row.related_entity_id || '',
    isRead: row.is_read,
    createdAt: row.created_at,
  };
}

export function createNotificationService({ pool, realtime }) {
  async function notify(userId, {
    title,
    body = '',
    type = 'general',
    relatedType = '',
    relatedId = null,
    dedupeKey = null,
    required = false,
  } = {}) {
    if (!isUuid(userId) || !string(title)) {
      if (required) throw new Error('A valid notification recipient and title are required.');
      return null;
    }
    try {
      const { rows } = await pool.query(
        `INSERT INTO notifications
           (user_id, title, body, type, related_entity_type, related_entity_id, dedupe_key)
         VALUES ($1, $2, $3, $4, $5, $6, $7)
         ON CONFLICT (user_id, dedupe_key) WHERE dedupe_key IS NOT NULL DO NOTHING
         RETURNING *`,
        [
          userId,
          string(title).slice(0, 200),
          string(body).slice(0, 500),
          string(type).slice(0, 64) || 'general',
          string(relatedType).slice(0, 64),
          isUuid(relatedId) ? relatedId : null,
          string(dedupeKey) || null,
        ],
      );
      const row = rows[0];
      if (required && !row) {
        throw new Error('The notification was not persisted.');
      }
      if (row) {
        realtime?.emitToUser?.(userId, 'notification', serializeNotification(row));
      }
      return row || null;
    } catch (error) {
      if (required) throw error;
      console.error('Failed to persist notification.');
      return null;
    }
  }

  async function notifyAdmins(payload, exceptUserId) {
    try {
      const { rows } = await pool.query(
        `SELECT id FROM users WHERE role = 'admin'`,
      );
      await Promise.all(
        rows
          .filter((row) => row.id !== exceptUserId)
          .map((row) => notify(row.id, payload)),
      );
    } catch (error) {
      console.error('Failed to notify administrators.');
    }
  }

  return { notify, notifyAdmins };
}
