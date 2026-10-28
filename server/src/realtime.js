import { Server } from 'socket.io';
import jwt from 'jsonwebtoken';
import { config } from './config.js';
import { isUuid } from './http.js';

export function createRealtimeHub() {
  return {
    emitToUser() {},
    emitToConversation() {},
  };
}

export function attachRealtime(httpServer, hub, { pool }) {
  const io = new Server(httpServer, {
    cors: { origin: true, credentials: true },
    serveClient: false,
  });

  io.use((socket, next) => {
    const header = socket.handshake.headers.authorization;
    const token = socket.handshake.auth?.token
      || (typeof header === 'string' && header.startsWith('Bearer ') ? header.slice(7) : null);
    if (!token) {
      return next(new Error('Authentication is required.'));
    }
    try {
      socket.data.auth = jwt.verify(token, config.jwtSecret);
      return next();
    } catch {
      return next(new Error('The session is invalid or expired.'));
    }
  });

  io.on('connection', (socket) => {
    const userId = socket.data.auth?.sub;
    if (!isUuid(userId)) {
      socket.disconnect(true);
      return;
    }
    socket.join(`user:${userId}`);

    socket.on('join_conversation', async (conversationId, acknowledge) => {
      const reply = typeof acknowledge === 'function' ? acknowledge : () => {};
      if (!isUuid(conversationId)) {
        reply({ ok: false, error: 'Conversation not found.' });
        return;
      }
      try {
        const { rows } = await pool.query(
          'SELECT user_a, user_b FROM conversations WHERE id = $1',
          [conversationId],
        );
        const conversation = rows[0];
        if (!conversation || (conversation.user_a !== userId && conversation.user_b !== userId)) {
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
  hub.io = io;
  return hub;
}
