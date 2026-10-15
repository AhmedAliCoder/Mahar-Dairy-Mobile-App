const router = require('express').Router();
const pool = require('../db');
const { requireAuth } = require('../middleware/auth');
const { HttpError, asyncHandler, str, isUuid, notify } = require('../utils/helpers');

function otherUser(row, me) {
  return row.user_a === me ? row.user_b : row.user_a;
}

function toConversation(r, me) {
  return {
    id: r.id,
    animalId: r.animal_id,
    otherUserId: otherUser(r, me),
    otherName: r.other_name,
    lastMessage: r.last_message || '',
    lastAt: r.last_at || r.updated_at,
    createdAt: r.created_at,
  };
}

function toMessage(r) {
  return {
    id: r.id,
    conversationId: r.conversation_id,
    senderId: r.sender_id,
    body: r.body,
    createdAt: r.created_at,
  };
}

function assertMember(row, userId) {
  if (!row || (row.user_a !== userId && row.user_b !== userId)) {
    throw new HttpError(404, 'Conversation not found');
  }
}

router.get('/', requireAuth, asyncHandler(async (req, res) => {
  const me = req.user.id;
  const { rows } = await pool.query(
    `SELECT c.*,
            CASE WHEN c.user_a = $1 THEN ub.full_name ELSE ua.full_name END AS other_name,
            (SELECT m.body FROM messages m WHERE m.conversation_id = c.id ORDER BY m.created_at DESC LIMIT 1) AS last_message,
            (SELECT m.created_at FROM messages m WHERE m.conversation_id = c.id ORDER BY m.created_at DESC LIMIT 1) AS last_at
       FROM conversations c
       JOIN users ua ON ua.id = c.user_a
       JOIN users ub ON ub.id = c.user_b
      WHERE c.user_a = $1 OR c.user_b = $1
      ORDER BY c.updated_at DESC
      LIMIT 100`,
    [me]
  );
  res.json({ conversations: rows.map((r) => toConversation(r, me)) });
}));

router.post('/', requireAuth, asyncHandler(async (req, res) => {
  const otherId = str(req.body.userId);
  const animalId = str(req.body.animalId);
  if (!isUuid(otherId)) throw new HttpError(400, 'userId is required.');
  if (otherId === req.user.id) throw new HttpError(400, 'You cannot chat with yourself.');

  const other = (await pool.query('SELECT id FROM users WHERE id = $1', [otherId])).rows[0];
  if (!other) throw new HttpError(404, 'User not found');

  const a = isUuid(animalId) ? animalId : null;
  const existing = await pool.query(
    `SELECT * FROM conversations
      WHERE LEAST(user_a, user_b) = LEAST($1::uuid, $2::uuid)
        AND GREATEST(user_a, user_b) = GREATEST($1::uuid, $2::uuid)
        AND COALESCE(animal_id, '00000000-0000-0000-0000-000000000000')
            = COALESCE($3::uuid, '00000000-0000-0000-0000-000000000000')`,
    [req.user.id, otherId, a]
  );

  let row = existing.rows[0];
  if (!row) {
    const inserted = await pool.query(
      `INSERT INTO conversations (user_a, user_b, animal_id) VALUES ($1,$2,$3) RETURNING *`,
      [req.user.id, otherId, a]
    );
    row = inserted.rows[0];
  }

  const named = await pool.query(
    `SELECT c.*,
            CASE WHEN c.user_a = $1 THEN ub.full_name ELSE ua.full_name END AS other_name
       FROM conversations c
       JOIN users ua ON ua.id = c.user_a
       JOIN users ub ON ub.id = c.user_b
      WHERE c.id = $2`,
    [req.user.id, row.id]
  );
  res.status(201).json({ conversation: toConversation(named.rows[0], req.user.id) });
}));

router.get('/:id/messages', requireAuth, asyncHandler(async (req, res) => {
  if (!isUuid(req.params.id)) throw new HttpError(404, 'Conversation not found');
  const conv = (await pool.query('SELECT * FROM conversations WHERE id = $1', [req.params.id])).rows[0];
  assertMember(conv, req.user.id);
  const { rows } = await pool.query(
    `SELECT * FROM messages WHERE conversation_id = $1 ORDER BY created_at ASC LIMIT 300`,
    [req.params.id]
  );
  res.json({ messages: rows.map(toMessage) });
}));

router.post('/:id/messages', requireAuth, asyncHandler(async (req, res) => {
  if (!isUuid(req.params.id)) throw new HttpError(404, 'Conversation not found');
  const body = str(req.body.body);
  if (!body) throw new HttpError(400, 'Message body is required.');

  const conv = (await pool.query('SELECT * FROM conversations WHERE id = $1', [req.params.id])).rows[0];
  assertMember(conv, req.user.id);

  const { rows } = await pool.query(
    `INSERT INTO messages (conversation_id, sender_id, body) VALUES ($1,$2,$3) RETURNING *`,
    [req.params.id, req.user.id, body]
  );
  await pool.query('UPDATE conversations SET updated_at = now() WHERE id = $1', [req.params.id]);

  const other = conv.user_a === req.user.id ? conv.user_b : conv.user_a;
  await notify(pool, other, {
    title: 'New message',
    body: body.slice(0, 120),
    type: 'chat',
  });

  res.status(201).json({ message: toMessage(rows[0]) });
}));

module.exports = router;
