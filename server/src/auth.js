import crypto from 'node:crypto';
import jwt from 'jsonwebtoken';
import { config } from './config.js';

export function createAccessToken(user) {
  return jwt.sign(
    { role: user.role },
    config.jwtSecret,
    { subject: user.id, expiresIn: config.jwtExpiresIn },
  );
}

export function authenticate(req, res, next) {
  const authorization = req.get('authorization');
  const token = authorization?.startsWith('Bearer ')
    ? authorization.slice(7)
    : null;

  if (!token) {
    return res.status(401).json({ error: 'Authentication is required.' });
  }

  try {
    req.auth = jwt.verify(token, config.jwtSecret);
    return next();
  } catch {
    return res.status(401).json({ error: 'The session is invalid or expired.' });
  }
}

export function optionalAuthenticate(req, res, next) {
  const authorization = req.get('authorization');
  if (!authorization) return next();
  if (!authorization.startsWith('Bearer ')) {
    return res.status(401).json({ error: 'The session is invalid or expired.' });
  }
  try {
    req.auth = jwt.verify(authorization.slice(7), config.jwtSecret);
    return next();
  } catch {
    return res.status(401).json({ error: 'The session is invalid or expired.' });
  }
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
