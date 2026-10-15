const router = require('express').Router();
const pool = require('../db');
const { requireAuth } = require('../middleware/auth');
const { HttpError, asyncHandler, isUuid } = require('../utils/helpers');

function toNotification(r) {
  return {
    id: r.id,
    title: r.title,
    body: r.body,
    type: r.type,
    isRead: r.is_read,
    createdAt: r.created_at,
  };
}

router.get('/', requireAuth, asyncHandler(async (req, res) => {
  const { rows } = await pool.query(
    `SELECT * FROM notifications WHERE user_id = $1 ORDER BY created_at DESC LIMIT 100`,
    [req.user.id]
  );
  const unread = rows.filter((r) => !r.is_read).length;
  res.json({ notifications: rows.map(toNotification), unread });
}));

router.put('/read-all', requireAuth, asyncHandler(async (req, res) => {
  await pool.query('UPDATE notifications SET is_read = true WHERE user_id = $1', [req.user.id]);
  res.json({ message: 'All notifications marked read' });
}));

router.put('/:id/read', requireAuth, asyncHandler(async (req, res) => {
  if (!isUuid(req.params.id)) throw new HttpError(404, 'Notification not found');
  const { rows } = await pool.query(
    `UPDATE notifications SET is_read = true WHERE id = $1 AND user_id = $2 RETURNING *`,
    [req.params.id, req.user.id]
  );
  if (!rows.length) throw new HttpError(404, 'Notification not found');
  res.json({ notification: toNotification(rows[0]) });
}));

module.exports = router;
