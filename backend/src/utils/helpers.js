const fs = require('fs');
const path = require('path');

class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

const asyncHandler = (fn) => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);

/** "1,50,000" / "Rs 50000.5" -> 150000 / 50000.5 ; empty/invalid -> null */
function parseMoney(v) {
  if (v === undefined || v === null) return null;
  const cleaned = String(v).replace(/[^0-9.]/g, '');
  if (!cleaned) return null;
  const n = Number(cleaned);
  return Number.isFinite(n) ? n : null;
}

const str = (v) => (v === undefined || v === null ? '' : String(v).trim());

const UPLOAD_DIR = path.join(__dirname, '..', '..', 'uploads');

function baseUrl(req) {
  return (process.env.PUBLIC_BASE_URL || `${req.protocol}://${req.get('host')}`).replace(/\/$/, '');
}

/** Stored as "/uploads/<file>"; returned as absolute URL */
function absUrl(req, p) {
  if (!p) return '';
  return /^https?:\/\//i.test(p) ? p : `${baseUrl(req)}${p}`;
}

function removeFiles(paths = []) {
  for (const p of paths) {
    if (!p || !p.startsWith('/uploads/')) continue;
    fs.unlink(path.join(UPLOAD_DIR, path.basename(p)), () => {});
  }
}

const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const isUuid = (v) => UUID_RE.test(String(v || ''));

async function notify(pool, userId, { title, body = '', type = 'general' }) {
  if (!isUuid(userId) || !title) return;
  await pool.query(
    `INSERT INTO notifications (user_id, title, body, type) VALUES ($1,$2,$3,$4)`,
    [userId, title, body, type]
  );
}

module.exports = {
  HttpError, asyncHandler, parseMoney, str, baseUrl, absUrl, removeFiles, isUuid, UPLOAD_DIR, notify,
};
