import bcrypt from 'bcryptjs';
import cors from 'cors';
import express from 'express';
import { rateLimit } from 'express-rate-limit';
import helmet from 'helmet';
import path from 'node:path';
import { createAccessToken, createAuthMiddleware, createEmailCode, hashEmailCode, isEmailCodeValid, requireRole } from './auth.js';
import { config } from './config.js';
import { demoAccountsEnabled, isSeededDemoAccount } from './demo-accounts.js';
import { sendCodeEmail } from './email.js';
import { createAnimalRouter } from './routes/animals.js';
import { createNotificationService } from './notifications.js';
import { createNotificationRouter } from './routes/notifications.js';
import { createOrderRouter } from './routes/orders.js';
import { createChatRouter } from './routes/chats.js';
import { createPurchaseOfferRouter } from './routes/purchase-offers.js';
import {
  createAdminPaymentRouter,
  createPaymentRouter,
} from './routes/payments.js';

const emailPattern = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const publicUserColumns = `
  id, full_name, username, email, phone_number, profile_picture,
  role, email_verified, created_at, updated_at
`;

function serializeUser(row) {
  return {
    id: row.id,
    fullName: row.full_name,
    username: row.username,
    email: row.email,
    phoneNumber: row.phone_number,
    profilePicture: row.profile_picture,
    role: row.role,
    emailVerified: row.email_verified,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

function isValidPassword(password) {
  return typeof password === 'string' && password.length >= 8 && password.length <= 72;
}

function validateCodeRequest({ email, code }) {
  return typeof email === 'string' && emailPattern.test(email.trim()) &&
    typeof code === 'string' && /^\d{6}$/.test(code);
}

export function createApp({
  pool,
  mailer = sendCodeEmail,
  realtime,
  notificationService: providedNotificationService,
  enableDemoAccounts,
} = {}) {
  if (!pool) {
    throw new Error('A PostgreSQL pool is required.');
  }
  const notificationService = providedNotificationService ||
    createNotificationService({ pool, realtime });
  const { authenticate, optionalAuthenticate } = createAuthMiddleware({ pool });

  const app = express();
  app.disable('x-powered-by');
  app.use(helmet());
  app.use(cors());
  app.use(express.json({ limit: '32kb' }));
  const authLimiter = rateLimit({
    windowMs: 15 * 60 * 1000,
    limit: 20,
    standardHeaders: 'draft-7',
    legacyHeaders: false,
  });

  app.get('/api/health', (_req, res) => res.json({ status: 'ok' }));
  app.get('/api/health/ready', async (_req, res, next) => {
    try {
      await pool.query('SELECT 1');
      return res.json({ status: 'ready' });
    } catch (error) {
      return next(error);
    }
  });
  app.use('/api/animals', createAnimalRouter({
    pool,
    authenticate,
    optionalAuthenticate,
    requireRole,
    notificationService,
  }));
  app.use('/api/purchase-offers', createPurchaseOfferRouter({
    pool,
    authenticate,
    requireRole,
    notificationService,
  }));
  app.use('/api/notifications', createNotificationRouter({
    pool,
    authenticate,
  }));
  app.use('/api/orders', createOrderRouter({
    pool,
    authenticate,
    notificationService,
  }));
  app.use('/api/admin/payments', createAdminPaymentRouter({
    pool,
    authenticate,
    requireRole,
    notificationService,
  }));
  app.use('/api/payments', createPaymentRouter({
    pool,
    authenticate,
    notificationService,
  }));
  app.use('/api/chats', createChatRouter({
    pool,
    authenticate,
    notificationService,
    realtime,
  }));

  app.get('/uploads/:filename', optionalAuthenticate, async (req, res, next) => {
    const filename = req.params.filename;
    if (
      path.basename(filename) !== filename ||
      !/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\.(?:jpg|png|webp|mp4|mov|webm)$/i.test(filename)
    ) {
      return res.status(404).json({ error: 'Media not found.' });
    }

    try {
      const result = await pool.query(
        `SELECT a.owner_id, a.status
         FROM animal_media m
         JOIN animals a ON a.id = m.animal_id
         WHERE m.file_path = $1`,
        [`/uploads/${filename}`],
      );
      const listing = result.rows[0];
      const isPublic = ['approved', 'sold', 'closed'].includes(listing?.status);
      const isOwner = req.auth?.sub === listing?.owner_id;
      const isAdmin = req.auth?.role === 'admin';
      if (!listing || (!isPublic && !isOwner && !isAdmin)) {
        return res.status(404).json({ error: 'Media not found.' });
      }

      return res.sendFile(filename, {
        dotfiles: 'deny',
        maxAge: isPublic ? '7d' : 0,
        root: config.uploadDirectory,
      }, (error) => {
        if (error && !res.headersSent) next(error);
      });
    } catch (error) {
      return next(error);
    }
  });

  app.post('/api/auth/register', authLimiter, async (req, res, next) => {
    const { fullName, username, email, phoneNumber = '', password } = req.body ?? {};
    if (
      typeof fullName !== 'string' || !fullName.trim() ||
      typeof username !== 'string' || !username.trim() ||
      typeof email !== 'string' || !emailPattern.test(email.trim()) ||
      typeof phoneNumber !== 'string' ||
      !isValidPassword(password)
    ) {
      return res.status(400).json({ error: 'Please provide valid registration details and a password of at least 8 characters.' });
    }

    try {
      const passwordHash = await bcrypt.hash(password, 12);
      const result = await pool.query(
        `INSERT INTO users
          (full_name, username, email, phone_number, password_hash, email_verified)
         VALUES ($1, $2, LOWER($3), $4, $5, $6)
         RETURNING ${publicUserColumns}`,
        [
          fullName.trim(),
          username.trim(),
          email.trim(),
          phoneNumber.trim(),
          passwordHash,
          !config.emailVerificationEnabled,
        ],
      );
      const user = result.rows[0];

      if (config.emailVerificationEnabled) {
        try {
          await issueEmailCodeWithMailer(pool, mailer, user, 'verify_email');
        } catch (error) {
          return next(error);
        }
        return res.status(201).json({
          verificationRequired: true,
          message: 'A verification code has been sent to your email.',
        });
      }

      return res.status(201).json({
        verificationRequired: false,
        token: createAccessToken(user),
        user: serializeUser(user),
      });
    } catch (error) {
      if (error.code === '23505') {
        return res.status(409).json({ error: 'That email or username is already registered.' });
      }
      return next(error);
    }
  });

  app.post('/api/auth/login', authLimiter, async (req, res, next) => {
    const { identifier: suppliedIdentifier, email, password } = req.body ?? {};
    const rawIdentifier =
      typeof suppliedIdentifier === 'string' ? suppliedIdentifier : email;
    const identifier = typeof rawIdentifier === 'string'
      ? rawIdentifier.trim()
      : '';
    const demoLoginAllowed = enableDemoAccounts ?? demoAccountsEnabled();
    const isEmail = identifier.includes('@');
    if (
      !identifier ||
      typeof password !== 'string' ||
      password.length === 0 ||
      (isEmail && !emailPattern.test(identifier)) ||
      (!isEmail && /\s/.test(identifier))
    ) {
      return res.status(400).json({
        error: 'A valid username or email and password are required.',
      });
    }

    try {
      const result = await pool.query(
        `SELECT ${publicUserColumns}, password_hash
         FROM users WHERE LOWER(${isEmail ? 'email' : 'username'}) = LOWER($1)`,
        [identifier],
      );
      const user = result.rows[0];
      if (!user || !(await bcrypt.compare(password, user.password_hash))) {
        if (process.env.NODE_ENV !== 'production') {
          console.debug(
            `Login failed: ${user ? 'password mismatch' : 'account not found'}.`,
          );
        }
        return res.status(401).json({
          error: 'Invalid username/email or password.',
        });
      }
      if (!demoLoginAllowed && isSeededDemoAccount(user)) {
        return res.status(403).json({
          error: 'Demo login is disabled on this server.',
        });
      }
      if (config.emailVerificationEnabled && !user.email_verified) {
        return res.status(403).json({
          code: 'email_not_verified',
          error: 'Verify your email address before signing in.',
        });

      }
      return res.json({ token: createAccessToken(user), user: serializeUser(user) });
    } catch (error) {
      if (process.env.NODE_ENV !== 'production') {
        console.debug(
          'Login authentication failed during account lookup or token creation.',
        );
      }
      return next(error);
    }
  });

  app.post('/api/auth/verify-email', authLimiter, async (req, res, next) => {
    const { email, code } = req.body ?? {};
    if (!validateCodeRequest({ email, code })) {
      return res.status(400).json({ error: 'A valid email and 6-digit verification code are required.' });
    }

    try {
      const client = await pool.connect();
      try {
        await client.query('BEGIN');
        const userResult = await client.query(
          `SELECT ${publicUserColumns} FROM users
           WHERE LOWER(email) = LOWER($1) FOR UPDATE`,
          [email.trim()],
        );
        const user = userResult.rows[0];
        if (!user) {
          await client.query('ROLLBACK');
          return res.status(400).json({ error: 'The code is invalid or expired.' });
        }
        const codeResult = await client.query(
          `SELECT id, code_hash FROM email_codes
           WHERE user_id = $1 AND purpose = 'verify_email'
             AND consumed_at IS NULL AND expires_at > NOW()
           ORDER BY created_at DESC LIMIT 1 FOR UPDATE`,
          [user.id],
        );
        const codeRow = codeResult.rows[0];
        if (!codeRow || !isEmailCodeValid(code, codeRow.code_hash)) {
          await client.query('ROLLBACK');
          return res.status(400).json({ error: 'The code is invalid or expired.' });
        }
        await client.query('UPDATE email_codes SET consumed_at = NOW() WHERE id = $1', [codeRow.id]);
        const updated = await client.query(
          `UPDATE users SET email_verified = TRUE, updated_at = NOW()
           WHERE id = $1 RETURNING ${publicUserColumns}`,
          [user.id],
        );
        await client.query('COMMIT');
        const verifiedUser = updated.rows[0];
        return res.json({ token: createAccessToken(verifiedUser), user: serializeUser(verifiedUser) });
      } catch (error) {
        await client.query('ROLLBACK');
        throw error;
      } finally {
        client.release();
      }
    } catch (error) {
      return next(error);
    }
  });

  app.post('/api/auth/resend-verification', authLimiter, async (req, res, next) => {
    const { email } = req.body ?? {};
    if (typeof email !== 'string' || !emailPattern.test(email.trim())) {
      return res.status(400).json({ error: 'A valid email address is required.' });
    }
    if (!config.emailVerificationEnabled) {
      return res.status(409).json({ error: 'Email verification is not enabled.' });
    }

    try {
      const result = await pool.query(
        `SELECT id, email, email_verified FROM users WHERE LOWER(email) = LOWER($1)`,
        [email.trim()],
      );
      const user = result.rows[0];
      if (user && !user.email_verified) {
        await issueEmailCodeWithMailer(pool, mailer, user, 'verify_email');
      }
      return res.json({ message: 'If the account needs verification, a code has been sent.' });
    } catch (error) {
      return next(error);
    }
  });

  app.post('/api/auth/forgot-password', authLimiter, async (req, res, next) => {
    const { email } = req.body ?? {};
    if (typeof email !== 'string' || !emailPattern.test(email.trim())) {
      return res.status(400).json({ error: 'A valid email address is required.' });
    }
    if (!config.smtpConfigured) {
      return res.status(503).json({ error: 'Password reset email is not configured on this server.' });
    }

    try {
      const result = await pool.query(
        `SELECT id, email FROM users WHERE LOWER(email) = LOWER($1)`,
        [email.trim()],
      );
      if (result.rows[0]) {
        await issueEmailCodeWithMailer(pool, mailer, result.rows[0], 'reset_password');
      }
      return res.json({ message: 'If the account exists, a reset code has been sent.' });
    } catch (error) {
      return next(error);
    }
  });

  app.post('/api/auth/reset-password', authLimiter, async (req, res, next) => {
    const { email, code, password } = req.body ?? {};
    if (!validateCodeRequest({ email, code }) || !isValidPassword(password)) {
      return res.status(400).json({ error: 'A valid email, 6-digit code, and password of at least 8 characters are required.' });
    }

    try {
      const client = await pool.connect();
      try {
        await client.query('BEGIN');
        const userResult = await client.query(
          'SELECT id FROM users WHERE LOWER(email) = LOWER($1) FOR UPDATE',
          [email.trim()],
        );
        const user = userResult.rows[0];
        if (!user) {
          await client.query('ROLLBACK');
          return res.status(400).json({ error: 'The code is invalid or expired.' });
        }
        const codeResult = await client.query(
          `SELECT id, code_hash FROM email_codes
           WHERE user_id = $1 AND purpose = 'reset_password'
             AND consumed_at IS NULL AND expires_at > NOW()
           ORDER BY created_at DESC LIMIT 1 FOR UPDATE`,
          [user.id],
        );
        const codeRow = codeResult.rows[0];
        if (!codeRow || !isEmailCodeValid(code, codeRow.code_hash)) {
          await client.query('ROLLBACK');
          return res.status(400).json({ error: 'The code is invalid or expired.' });
        }
        const passwordHash = await bcrypt.hash(password, 12);
        await client.query('UPDATE email_codes SET consumed_at = NOW() WHERE id = $1', [codeRow.id]);
        await client.query(
          `UPDATE users SET password_hash = $1, updated_at = NOW() WHERE id = $2`,
          [passwordHash, user.id],
        );
        await client.query('COMMIT');
        return res.json({ message: 'Your password has been changed. You can now sign in.' });
      } catch (error) {
        await client.query('ROLLBACK');
        throw error;
      } finally {
        client.release();
      }
    } catch (error) {
      return next(error);
    }
  });

  app.post('/api/auth/logout', authenticate, async (req, res, next) => {
    try {
      await pool.query(
        `WITH expired_tokens AS (
           DELETE FROM revoked_access_tokens
           WHERE expires_at <= NOW()
           RETURNING token_hash
         )
         INSERT INTO revoked_access_tokens (token_hash, expires_at)
         VALUES ($1, to_timestamp($2))
         ON CONFLICT (token_hash) DO NOTHING`,
        [req.accessTokenHash, req.auth.exp],
      );
      realtime?.disconnectUser?.(req.auth.sub);
      return res.json({ message: 'You have been signed out.' });
    } catch (error) {
      return next(error);
    }
  });

  app.get('/api/auth/me', authenticate, async (req, res, next) => {
    try {
      const result = await pool.query(
        `SELECT ${publicUserColumns} FROM users WHERE id = $1`,
        [req.auth.sub],
      );
      if (!result.rows[0]) {
        return res.status(401).json({ error: 'The account no longer exists.' });
      }
      return res.json({ user: serializeUser(result.rows[0]) });
    } catch (error) {
      return next(error);
    }
  });

  app.get('/api/admin/stats', authenticate, requireRole('admin'), async (_req, res, next) => {
    try {
      const result = await pool.query(
        `SELECT
           (SELECT COUNT(*) FROM users) AS total_users,
           (SELECT COUNT(*) FROM animals) AS total_animals,
           (SELECT COUNT(*) FROM animals WHERE status = 'pending') AS pending_animals,
           (SELECT COUNT(*) FROM animals WHERE status = 'approved') AS approved_animals,
           (SELECT COUNT(*) FROM orders) AS total_orders,
           (SELECT COUNT(*) FROM orders WHERE status = 'pending') AS pending_orders,
           (SELECT COUNT(*) FROM orders WHERE status = 'paid') AS paid_orders,
           (SELECT COUNT(*) FROM orders WHERE status = 'completed') AS completed_orders,
           (SELECT COUNT(*) FROM payments WHERE is_demo = TRUE) AS demo_payments,
           (SELECT COUNT(*) FROM payments WHERE status IN ('paid', 'cod_collected')) AS paid_payments,
           (SELECT COALESCE(SUM(amount), 0) FROM payments
            WHERE status IN ('paid', 'cod_collected')) AS paid_amount,
           (SELECT COUNT(*) FROM bids) AS total_bids`,
      );
      const row = result.rows[0];
      return res.json({
        users: { total: Number(row.total_users) },
        animals: {
          total: Number(row.total_animals),
          pending: Number(row.pending_animals),
          approved: Number(row.approved_animals),
        },
        orders: {
          total: Number(row.total_orders),
          pending: Number(row.pending_orders),
          paid: Number(row.paid_orders),
          completed: Number(row.completed_orders),
        },
        payments: {
          demo: Number(row.demo_payments),
          paid: Number(row.paid_payments),
          amount: Number(row.paid_amount),
        },
        auctions: { bids: Number(row.total_bids) },
      });
    } catch (error) {
      return next(error);
    }
  });

  app.patch('/api/users/me', authenticate, async (req, res, next) => {
    const { fullName, username, phoneNumber, profilePicture } = req.body ?? {};
    if (
      typeof fullName !== 'string' || !fullName.trim() ||
      typeof username !== 'string' || !username.trim() ||
      typeof phoneNumber !== 'string' ||
      typeof profilePicture !== 'string'
    ) {
      return res.status(400).json({ error: 'Profile details are invalid.' });
    }
    try {
      const result = await pool.query(
        `UPDATE users SET full_name = $1, username = $2, phone_number = $3,
           profile_picture = $4, updated_at = NOW()
         WHERE id = $5 RETURNING ${publicUserColumns}`,
        [fullName.trim(), username.trim(), phoneNumber.trim(), profilePicture, req.auth.sub],
      );
      if (!result.rows[0]) {
        return res.status(404).json({ error: 'User not found.' });
      }
      return res.json({ user: serializeUser(result.rows[0]) });
    } catch (error) {
      if (error.code === '23505') {
        return res.status(409).json({ error: 'That username is already registered.' });
      }
      return next(error);
    }
  });

  app.get('/api/users', authenticate, requireRole('admin'), async (_req, res, next) => {
    try {
      const result = await pool.query(
        `SELECT ${publicUserColumns} FROM users ORDER BY created_at DESC`,
      );
      return res.json({ users: result.rows.map(serializeUser) });
    } catch (error) {
      return next(error);
    }
  });

  app.delete('/api/users/:id', authenticate, requireRole('admin'), async (req, res, next) => {
    try {
      const result = await pool.query(
        'DELETE FROM users WHERE id = $1 RETURNING id',
        [req.params.id],
      );
      if (!result.rows[0]) {
        return res.status(404).json({ error: 'User not found.' });
      }
      return res.status(204).end();
    } catch (error) {
      return next(error);
    }
  });

  app.use((error, _req, res, _next) => {
    if (res.headersSent) {
      return;
    }
    const redactDatabaseUrls = (value) => String(value ?? '')
      .replace(/\bpostgres(?:ql)?:\/\/[^\s"'<>]+/gi, '[redacted database URL]');
    console.error({
      ...(error.operation ? { operation: error.operation } : {}),
      message: redactDatabaseUrls(error.message || error),
      ...(error.code ? { code: error.code } : {}),
      ...(error.stack ? { stack: redactDatabaseUrls(error.stack) } : {}),
    });
    if (error.code === 'LIMIT_FILE_SIZE') {
      return res.status(400).json({ error: 'An uploaded file exceeds the 50 MB limit.' });
    }
    if (error.code === 'LIMIT_FILE_COUNT' || error.code === 'LIMIT_UNEXPECTED_FILE') {
      return res.status(400).json({ error: 'Too many or unexpected media files were uploaded.' });
    }
    const status = Number.isInteger(error.status) &&
      error.status >= 400 && error.status < 500
      ? error.status
      : 500;
    return res.status(status).json({
      error: status === 500
        ? 'An unexpected server error occurred.'
        : error.message,
    });
  });

  return app;
}

async function issueEmailCodeWithMailer(pool, mailer, user, purpose) {
  const code = createEmailCode();
  await pool.query(
    `INSERT INTO email_codes (user_id, purpose, code_hash, expires_at)
     VALUES ($1, $2, $3, NOW() + INTERVAL '15 minutes')`,
    [user.id, purpose, hashEmailCode(code)],
  );
  await mailer({ email: user.email, code, purpose });
}
