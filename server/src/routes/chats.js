import { Router } from 'express';
import { asyncRoute, httpError, isUuid, string, parseLimitOffset } from '../http.js';

function serializeConversation(request, row) {
  const me = request.auth.sub;
  const isA = row.user_a === me;
  const otherUserId = isA ? row.user_b : row.user_a;
  const otherName = isA ? row.user_b_name : row.user_a_name;
  const otherPicture = isA ? row.user_b_picture : row.user_a_picture;

  const publicUrl = (filePath) => {
    if (!filePath) return '';
    if (/^https?:\/\//i.test(filePath)) return filePath;
    const baseUrl = (process.env.PUBLIC_BASE_URL ||
      `${request.protocol}://${request.get('host')}`).replace(/\/$/, '');
    return `${baseUrl}${filePath}`;
  };

  return {
    id: row.id,
    animalId: row.animal_id || '',
    animalType: row.animal_type || '',
    breed: row.breed || '',
    animalImage: publicUrl(row.animal_image),
    otherUserId,
    otherName: otherName || 'User',
    otherPicture: publicUrl(otherPicture),
    lastMessage: row.last_message || '',
    lastMessageAt: row.last_message_at || row.updated_at,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
    unreadCount: Number(row.unread_count || 0),
  };
}

function serializeMessage(row) {
  return {
    id: row.id,
    conversationId: row.conversation_id,
    senderId: row.sender_id,
    senderName: row.sender_name || '',
    senderRole: row.sender_role || '',
    body: row.body,
    clientMessageId: row.client_message_id || '',
    createdAt: row.created_at,
    readAt: row.read_at,
  };
}

const selectConversations = `
  SELECT c.*,
    ua.full_name AS user_a_name,
    ua.profile_picture AS user_a_picture,
    ub.full_name AS user_b_name,
    ub.profile_picture AS user_b_picture,
    a.animal_type,
    a.breed,
    COALESCE((
      SELECT m.file_path FROM animal_media m
      WHERE m.animal_id = a.id AND m.media_type = 'main_image'
      LIMIT 1
    ), '') AS animal_image
  FROM conversations c
  JOIN users ua ON ua.id = c.user_a
  JOIN users ub ON ub.id = c.user_b
  LEFT JOIN animals a ON a.id = c.animal_id
  LEFT JOIN LATERAL (
    SELECT COUNT(*)::INT AS unread_count
    FROM messages m
    WHERE m.conversation_id = c.id
      AND m.sender_id <> $1
      AND m.read_at IS NULL
  ) unread ON TRUE
`;

export function createChatRouter({ pool, authenticate, notificationService, realtime }) {
  const router = Router();

  router.get('/', authenticate, asyncRoute(async (request, response) => {
    const { limit, offset } = parseLimitOffset(request.query, { defaultLimit: 50 });
    const me = request.auth.sub;

    const { rows } = await pool.query(
      `
      ${selectConversations}
      WHERE c.user_a = $1 OR c.user_b = $1
      ORDER BY c.updated_at DESC
      LIMIT $2 OFFSET $3
      `,
      [me, limit, offset],
    );

    return response.json({
      conversations: rows.map((r) => serializeConversation(request, r)),
      limit,
      offset,
    });
  }));

  router.post('/', authenticate, asyncRoute(async (request, response) => {
    const me = request.auth.sub;
    let otherId = string(request.body.userId);
    const animalId = string(request.body.animalId);
    let effectiveAnimalId = null;

    if (animalId) {
      if (!isUuid(animalId)) throw httpError(400, 'Invalid animalId.');
      const { rows } = await pool.query(
        'SELECT id, owner_id, status FROM animals WHERE id = $1',
        [animalId],
      );
      const animal = rows[0];
      if (!animal) throw httpError(404, 'Animal not found.');
      if (animal.status !== 'approved' &&
          request.auth.role !== 'admin' &&
          animal.owner_id !== me) {
        throw httpError(404, 'Animal not found.');
      }
      if (animal.owner_id === me) {
        throw httpError(400, 'You cannot start a chat about your own listing.');
      }
      otherId = animal.owner_id;
      effectiveAnimalId = animal.id;
    }

    if (!isUuid(otherId)) {
      throw httpError(400, 'A valid userId or animalId is required.');
    }
    if (otherId === me) {
      throw httpError(400, 'You cannot chat with yourself.');
    }

    const otherUserCheck = await pool.query('SELECT id FROM users WHERE id = $1', [otherId]);
    if (!otherUserCheck.rows[0]) throw httpError(404, 'User not found.');

    const existing = await pool.query(
      `
      SELECT id FROM conversations
      WHERE LEAST(user_a, user_b) = LEAST($1::uuid, $2::uuid)
        AND GREATEST(user_a, user_b) = GREATEST($1::uuid, $2::uuid)
        AND COALESCE(animal_id, '00000000-0000-0000-0000-000000000000')
            = COALESCE($3::uuid, '00000000-0000-0000-0000-000000000000')
      LIMIT 1
      `,
      [me, otherId, effectiveAnimalId],
    );

    let conversationId = existing.rows[0]?.id;

    if (!conversationId) {
      const inserted = await pool.query(
        `
        INSERT INTO conversations (user_a, user_b, animal_id)
        VALUES ($1, $2, $3)
        ON CONFLICT DO NOTHING
        RETURNING id
        `,
        [me, otherId, effectiveAnimalId],
      );
      conversationId = inserted.rows[0]?.id;
      if (!conversationId) {
        const duplicate = await pool.query(
          `
          SELECT id FROM conversations
          WHERE LEAST(user_a, user_b) = LEAST($1::uuid, $2::uuid)
            AND GREATEST(user_a, user_b) = GREATEST($1::uuid, $2::uuid)
            AND COALESCE(animal_id, '00000000-0000-0000-0000-000000000000')
                = COALESCE($3::uuid, '00000000-0000-0000-0000-000000000000')
          LIMIT 1
          `,
          [me, otherId, effectiveAnimalId],
        );
        conversationId = duplicate.rows[0]?.id;
      }
    }

    const { rows } = await pool.query(
      `${selectConversations} WHERE c.id = $2`,
      [me, conversationId],
    );

    return response.status(201).json({
      conversation: serializeConversation(request, rows[0]),
    });
  }));

  router.get('/:id/messages', authenticate, asyncRoute(async (request, response) => {
    if (!isUuid(request.params.id)) throw httpError(404, 'Conversation not found.');
    const me = request.auth.sub;

    const convResult = await pool.query(
      `SELECT c.user_a, c.user_b, c.animal_id, a.owner_id, a.status
       FROM conversations c LEFT JOIN animals a ON a.id = c.animal_id
       WHERE c.id = $1`,
      [request.params.id],
    );
    const conv = convResult.rows[0];
    if (!conv || (conv.user_a !== me && conv.user_b !== me)) {
      throw httpError(404, 'Conversation not found.');
    }
    if (conv.animal_id && conv.status !== 'approved' &&
        request.auth.role !== 'admin' && conv.owner_id !== me) {
      throw httpError(404, 'Conversation not found.');
    }

    // Mark messages from other user as read
    await pool.query(
      `UPDATE messages SET read_at = NOW()
       WHERE conversation_id = $1 AND sender_id <> $2 AND read_at IS NULL`,
      [request.params.id, me],
    );

    const { rows } = await pool.query(
      `SELECT m.*, u.full_name AS sender_name, u.role AS sender_role
       FROM messages m JOIN users u ON u.id = m.sender_id
       WHERE m.conversation_id = $1 ORDER BY m.created_at ASC LIMIT 300`,
      [request.params.id],
    );

    return response.json({
      messages: rows.map(serializeMessage),
    });
  }));

  router.post('/:id/messages', authenticate, asyncRoute(async (request, response) => {
    if (!isUuid(request.params.id)) throw httpError(404, 'Conversation not found.');
    const body = string(request.body.body);
    if (!body) throw httpError(400, 'Message body cannot be empty.');
    if (body.length > 2000) throw httpError(400, 'Message cannot exceed 2000 characters.');
    const clientMessageId = string(request.get('Idempotency-Key'));
    if (clientMessageId && !isUuid(clientMessageId)) {
      throw httpError(400, 'Invalid message idempotency key.');
    }

    const me = request.auth.sub;
    const convResult = await pool.query(
      `SELECT c.user_a, c.user_b, c.animal_id, a.owner_id, a.status
       FROM conversations c LEFT JOIN animals a ON a.id = c.animal_id
       WHERE c.id = $1`,
      [request.params.id],
    );
    const conv = convResult.rows[0];
    if (!conv || (conv.user_a !== me && conv.user_b !== me)) {
      throw httpError(404, 'Conversation not found.');
    }
    if (conv.animal_id && conv.status !== 'approved' &&
        request.auth.role !== 'admin' && conv.owner_id !== me) {
      throw httpError(404, 'Conversation not found.');
    }

    const { rows } = await pool.query(
      `INSERT INTO messages
         (conversation_id, sender_id, body, client_message_id)
       VALUES ($1, $2, $3, $4)
       ON CONFLICT (sender_id, client_message_id)
         WHERE client_message_id IS NOT NULL
       DO NOTHING
       RETURNING *`,
      [request.params.id, me, body, clientMessageId || null],
    );
    const created = rows[0];
    let messageRow = created;
    if (!messageRow && clientMessageId) {
      const existing = await pool.query(
        `SELECT m.*, u.full_name AS sender_name, u.role AS sender_role
         FROM messages m JOIN users u ON u.id = m.sender_id
         WHERE m.sender_id = $1 AND m.client_message_id = $2`,
        [me, clientMessageId],
      );
      messageRow = existing.rows[0];
      if (
        !messageRow ||
        messageRow.conversation_id !== request.params.id ||
        messageRow.body !== body
      ) {
        throw httpError(409, 'Message idempotency key was already used.');
      }
    }
    if (!messageRow) throw httpError(500, 'Message could not be saved.');

    const messageResult = await pool.query(
      `SELECT m.*, u.full_name AS sender_name, u.role AS sender_role
       FROM messages m JOIN users u ON u.id = m.sender_id
       WHERE m.id = $1`,
      [messageRow.id],
    );
    const message = messageResult.rows[0] || messageRow;

    if (created) {
      await pool.query(
        `UPDATE conversations
         SET last_message = $1, last_message_at = NOW(), updated_at = NOW()
         WHERE id = $2`,
        [body, request.params.id],
      );
    }

    const otherUserId = conv.user_a === me ? conv.user_b : conv.user_a;

    const serialized = serializeMessage(message);
    if (created && realtime) {
      realtime.emitToConversation(request.params.id, 'new_message', serialized);
      realtime.emitToUser(otherUserId, 'chat_message', serialized);
    }

    if (notificationService) {
      const senderRow = await pool.query('SELECT full_name FROM users WHERE id = $1', [me]);
      const senderName = senderRow.rows[0]?.full_name || 'Someone';
      await notificationService.notify(otherUserId, {
        title: `Message from ${senderName}`,
        body: body.length > 100 ? `${body.slice(0, 97)}...` : body,
        type: 'chat',
        relatedType: 'conversation',
        relatedId: request.params.id,
        dedupeKey: `chat_message:${message.id}`,
        required: true,
      });
    }

    return response.status(created ? 201 : 200).json({
      message: serialized,
    });
  }));

  return router;
}
