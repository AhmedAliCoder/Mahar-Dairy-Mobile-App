const jwt = require('jsonwebtoken');
const { HttpError } = require('../utils/helpers');

const enforce = () => String(process.env.ENFORCE_AUTH ?? 'true') !== 'false';

function signToken(user) {
  return jwt.sign({ sub: user.id, role: user.role }, process.env.JWT_SECRET, {
    expiresIn: process.env.JWT_EXPIRES_IN || '7d',
  });
}

/** Decodes the bearer token if present. Never rejects by itself. */
function authenticate(req, _res, next) {
  const header = req.headers.authorization || '';
  if (header.startsWith('Bearer ')) {
    try {
      const p = jwt.verify(header.slice(7), process.env.JWT_SECRET);
      req.user = { id: p.sub, role: p.role };
    } catch (_) {
      // invalid/expired token: treated as anonymous
    }
  }
  next();
}

function requireAuth(req, _res, next) {
  if (req.user || !enforce()) return next();
  next(new HttpError(401, 'Authentication required'));
}

function requireAdmin(req, _res, next) {
  if (!enforce() && !req.user) return next();
  if (!req.user) return next(new HttpError(401, 'Authentication required'));
  if (req.user.role !== 'admin') return next(new HttpError(403, 'Admin access required'));
  next();
}

/** true if caller may act on a resource owned by ownerId */
function canAct(req, ownerId) {
  if (!req.user) return !enforce();
  return req.user.role === 'admin' || req.user.id === ownerId;
}

module.exports = { signToken, authenticate, requireAuth, requireAdmin, canAct, enforce };
