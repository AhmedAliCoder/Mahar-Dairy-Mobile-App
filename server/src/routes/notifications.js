import { Router } from 'express';
import { asyncRoute, httpError, isUuid, parseLimitOffset } from '../http.js';
import { serializeNotification } from '../notifications.js';

export function createNotificationRouter({ pool, authenticate }) {
  const router = Router();

  router.get('/', authenticate, asyncRoute(async (request, response) => {
    const { limit, offset } = parseLimitOffset(request.query);
    const userId = request.auth.sub;
    const list = await pool.query(
      `SELECT * FROM notifications
       WHERE user_id = $1
       ORDER BY created_at DESC
       LIMIT $2 OFFSET $3`,
      [userId, limit, offset],
    );
    const unread = await pool.query(
      `SELECT COUNT(*)::INT AS count FROM notifications
       WHERE user_id = $1 AND is_read = FALSE`,
      [userId],
    );
    return response.json({
      notifications: list.rows.map(serializeNotification),
      unreadCount: unread.rows[0]?.count ?? 0,
      limit,
      offset,
    });
  }));

  router.get('/unread-count', authenticate, asyncRoute(async (request, response) => {
    const unread = await pool.query(
      `SELECT COUNT(*)::INT AS count FROM notifications
       WHERE user_id = $1 AND is_read = FALSE`,
      [request.auth.sub],
    );
    return response.json({ unreadCount: unread.rows[0]?.count ?? 0 });
  }));

  router.patch('/read-all', authenticate, asyncRoute(async (request, response) => {
    await pool.query(
      `UPDATE notifications SET is_read = TRUE
       WHERE user_id = $1 AND is_read = FALSE`,
      [request.auth.sub],
    );
    return response.json({ message: 'All notifications marked read.' });
  }));

  router.patch('/:id/read', authenticate, asyncRoute(async (request, response) => {
    if (!isUuid(request.params.id)) throw httpError(404, 'Notification not found.');
    const { rows } = await pool.query(
      `UPDATE notifications SET is_read = TRUE
       WHERE id = $1 AND user_id = $2
       RETURNING *`,
      [request.params.id, request.auth.sub],
    );
    if (!rows[0]) throw httpError(404, 'Notification not found.');
    return response.json({ notification: serializeNotification(rows[0]) });
  }));

  router.delete('/:id', authenticate, asyncRoute(async (request, response) => {
    if (!isUuid(request.params.id)) throw httpError(404, 'Notification not found.');
    const { rows } = await pool.query(
      `DELETE FROM notifications WHERE id = $1 AND user_id = $2 RETURNING id`,
      [request.params.id, request.auth.sub],
    );
    if (!rows[0]) throw httpError(404, 'Notification not found.');
    return response.status(204).end();
  }));

  return router;
}
