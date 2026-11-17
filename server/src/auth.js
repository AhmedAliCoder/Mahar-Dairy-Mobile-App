import crypto from 'node:crypto';
import jwt from 'jsonwebtoken';
import { config } from './config.js';

export function createAccessToken(user) {
  return jwt.sign(
    { role: user.role },
    config.jwtSecret,
    {
      subject: user.id,
      expiresIn: config.jwtExpiresIn,
      jwtid: crypto.randomUUID(),
    },
  );
}

export function createAuthMiddleware({ pool }) {
  if (!pool) {
    throw new Error('A PostgreSQL pool is required for authentication.');
  }

  async function authenticateToken(req, res, next, optional = false) {
    const authorization = req.get('authorization');
    const token = authorization?.startsWith('Bearer ')
      ? authorization.slice(7)
      : null;

    if (!token && optional && !authorization) return next();
    if (!token) {
      return res.status(401).json({ error: 'The session is invalid or expired.' });
    }

    let claims;
    try {
      claims = jwt.verify(token, config.jwtSecret);
    } catch {
      return res.status(401).json({ error: 'The session is invalid or expired.' });
    }

    if (typeof claims.exp !== 'number') {
      return res.status(401).json({ error: 'The session is invalid or expired.' });
    }

    const tokenHash = crypto.createHash('sha256').update(token).digest('hex');
    let revoked;
    try {
      revoked = await pool.query(
        `SELECT 1 FROM revoked_access_tokens
         WHERE token_hash = $1 AND expires_at > NOW()`,
        [tokenHash],
      );
    } catch (error) {
      return next(error);
    }
    if (revoked.rows.length > 0) {
      return res.status(401).json({ error: 'The session is invalid or expired.' });
    }

    req.auth = claims;
    req.accessTokenHash = tokenHash;
    return next();
  }

  return {
    authenticate(req, res, next) {
      if (!req.get('authorization')) {
        return res.status(401).json({ error: 'Authentication is required.' });
      }
      return authenticateToken(req, res, next);
    },
    optionalAuthenticate(req, res, next) {
      return authenticateToken(req, res, next, true);
    },
  };
}

export function requireRole(role) {
  return (req, res, next) => {
    if (req.auth?.role !== role) {
      return res.status(403).json({ error: 'You do not have permission.' });
    }
    return next();
  };
}

export function createEmailCode() {
  return String(crypto.randomInt(0, 1_000_000)).padStart(6, '0');
}

export function hashEmailCode(code) {
  return crypto.createHash('sha256').update(code).digest('hex');
}

export function isEmailCodeValid(input, storedHash) {
  const actual = Buffer.from(hashEmailCode(input), 'hex');
  const expected = Buffer.from(storedHash, 'hex');
  return actual.length === expected.length &&
    crypto.timingSafeEqual(actual, expected);
}
