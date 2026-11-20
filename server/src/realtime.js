import crypto from 'node:crypto';
import { Server } from 'socket.io';
import jwt from 'jsonwebtoken';
import { config } from './config.js';
import { isUuid } from './http.js';

export function createRealtimeHub() {
  return {
    emitToUser() {},
    emitToConversation() {},
    disconnectUser() {},
  };
}

export function attachRealtime(httpServer, hub, { pool }) {
  const io = new Server(httpServer, {
    cors: { origin: true, credentials: true },
    serveClient: false,
  });

  io.use(async (socket, next) => {
    const header = socket.handshake.headers.authorization;
    const token = socket.handshake.auth?.token
      || (typeof header === 'string' && header.startsWith('Bearer ') ? header.slice(7) : null);
    if (!token) {
      return next(new Error('Authentication is required.'));
    }
    let claims;
    try {
      claims = jwt.verify(token, config.jwtSecret);
    } catch {
      return next(new Error('The session is invalid or expired.'));
    }
    if (typeof claims.exp !== 'number' || !isUuid(claims.sub)) {
      return next(new Error('The session is invalid or expired.'));
    }

    try {
      const tokenHash = crypto.createHash('sha256').update(token).digest('hex');
      const revoked = await pool.query(
        `SELECT 1 FROM revoked_access_tokens
         WHERE token_hash = $1 AND expires_at > NOW()`,
        [tokenHash],
      );
      if (revoked.rows.length > 0) {
        return next(new Error('The session is invalid or expired.'));
      }
      socket.data.auth = claims;
      return next();
    } catch (error) {
      console.error('Realtime authentication lookup failed:', error);
      return next(new Error('Authentication could not be verified.'));
    }
  });

  io.on('connection', (socket) => {
    const userId = socket.data.auth?.sub;
    if (!isUuid(userId)) {
      socket.disconnect(true);
      return;
    }
    const expiresIn = socket.data.auth.exp * 1000 - Date.now();
    const expiryTimer = setTimeout(
      () => socket.disconnect(true),
      Math.max(0, expiresIn),
    );
    expiryTimer.unref?.();
    socket.once('disconnect', () => clearTimeout(expiryTimer));
    socket.join(`user:${userId}`);

    socket.on('join_conversation', async (conversationId, acknowledge) => {
      const reply = typeof acknowledge === 'function' ? acknowledge : () => {};
      if (!isUuid(conversationId)) {
        reply({ ok: false, error: 'Conversation not found.' });
        return;
      }
      try {
        const { rows } = await pool.query(
          `SELECT c.user_a, c.user_b, c.animal_id, a.owner_id, a.status
           FROM conversations c
           LEFT JOIN animals a ON a.id = c.animal_id
           WHERE c.id = $1`,
          [conversationId],
        );
        const conversation = rows[0];
        const isParticipant = conversation &&
          (conversation.user_a === userId || conversation.user_b === userId);
        const canAccessListing = !conversation?.animal_id ||
          conversation.status === 'approved' ||
          socket.data.auth.role === 'admin' ||
          conversation.owner_id === userId;
        if (!isParticipant || !canAccessListing) {
          reply({ ok: false, error: 'Conversation not found.' });
          return;
        }
        socket.join(`conversation:${conversationId}`);
        reply({ ok: true });
      } catch (error) {
        console.error('Failed to authorize conversation socket join.');
        reply({ ok: false, error: 'Conversation not found.' });
      }
    });

    socket.on('leave_conversation', (conversationId) => {
      if (isUuid(conversationId)) {
        socket.leave(`conversation:${conversationId}`);
      }
    });
  });

  hub.emitToUser = (userId, event, payload) => {
    if (!isUuid(userId)) return;
    io.to(`user:${userId}`).emit(event, payload);
  };
  hub.emitToConversation = (conversationId, event, payload) => {
    if (!isUuid(conversationId)) return;
    io.to(`conversation:${conversationId}`).emit(event, payload);
  };
  hub.disconnectUser = (userId) => {
    if (!isUuid(userId)) return;
    io.in(`user:${userId}`).disconnectSockets(true);
  };
  hub.io = io;
  return hub;
}
