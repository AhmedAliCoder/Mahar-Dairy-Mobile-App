const router = require('express').Router();
const bcrypt = require('bcryptjs');
const pool = require('../db');
const { requireAuth, requireAdmin, canAct } = require('../middleware/auth');
const { HttpError, asyncHandler, str, isUuid } = require('../utils/helpers');

const ROLES = ['buyer', 'admin'];

/** DB row -> JSON expected by Flutter UserModel (never exposes password_hash) */
function toUser(r) {
  return {
    id: r.id,
    fullName: r.full_name,
    username: r.username,
    email: r.email,
    phoneNumber: r.phone_number,
    profilePicture: r.profile_picture,
    role: r.role,
    createdAt: r.created_at,
  };
}

const checkId = (req) => {
  if (!isUuid(req.params.id)) throw new HttpError(404, 'User not found');
};

// GET /api/users  (admin)
router.get('/', requireAdmin, asyncHandler(async (_req, res) => {
  const { rows } = await pool.query('SELECT * FROM users ORDER BY created_at DESC');
  res.json({ users: rows.map(toUser) });
}));

// POST /api/users  (admin creates a user; password required)
router.post('/', requireAdmin, asyncHandler(async (req, res) => {
  const fullName = str(req.body.fullName);
  const username = str(req.body.username);
  const email = str(req.body.email).toLowerCase();
  const password = String(req.body.password || '');
  const wanted = str(req.body.role).toLowerCase();
  const role = ROLES.includes(wanted) ? wanted : 'buyer';
  if (!fullName || !username || !email || password.length < 6) {
    throw new HttpError(400, 'fullName, username, email and a password (min 6 chars) are required.');
  }
  try {
    const { rows } = await pool.query(
      `INSERT INTO users (full_name, username, email, phone_number, password_hash, profile_picture, role)
       VALUES ($1,$2,$3,$4,$5,$6,$7) RETURNING *`,
      [fullName, username, email, str(req.body.phoneNumber), await bcrypt.hash(password, 12),
       str(req.body.profilePicture), role]
    );
    res.status(201).json({ message: 'User created', user: toUser(rows[0]) });
  } catch (e) {
    if (e.code === '23505') throw new HttpError(409, 'Email or username already exists.');
    throw e;
  }
}));

// GET /api/users/:id  (self or admin)
router.get('/:id', requireAuth, asyncHandler(async (req, res) => {
  checkId(req);
  if (!canAct(req, req.params.id)) throw new HttpError(403, 'Not allowed');
  const { rows } = await pool.query('SELECT * FROM users WHERE id = $1', [req.params.id]);
  if (!rows.length) throw new HttpError(404, 'User not found');
  res.json({ user: toUser(rows[0]) });
}));

// PUT /api/users/:id  (self or admin; only admins may change role)
router.put('/:id', requireAuth, asyncHandler(async (req, res) => {
  checkId(req);
  if (!canAct(req, req.params.id)) throw new HttpError(403, 'Not allowed');

  const sets = [];
  const vals = [];
  const add = (col, v) => { vals.push(v); sets.push(`${col} = $${vals.length}`); };

  if (req.body.fullName !== undefined) add('full_name', str(req.body.fullName));
  if (req.body.username !== undefined) add('username', str(req.body.username));
  if (req.body.email !== undefined) add('email', str(req.body.email).toLowerCase());
  if (req.body.phoneNumber !== undefined) add('phone_number', str(req.body.phoneNumber));
  if (req.body.profilePicture !== undefined) add('profile_picture', str(req.body.profilePicture));
  if (req.body.password) {
    if (String(req.body.password).length < 6) throw new HttpError(400, 'Password must be at least 6 characters long.');
    add('password_hash', await bcrypt.hash(String(req.body.password), 12));
  }
  // Role changes: admins only. Without a token this is reachable only when ENFORCE_AUTH=false.
  const mayChangeRole = req.user ? req.user.role === 'admin' : false;
  if (req.body.role !== undefined && mayChangeRole) {
    const role = str(req.body.role).toLowerCase();
    if (!ROLES.includes(role)) throw new HttpError(400, 'Invalid role');
    add('role', role);
  }
  if (!sets.length) throw new HttpError(400, 'Nothing to update');

  vals.push(req.params.id);
  try {
    const { rows } = await pool.query(
      `UPDATE users SET ${sets.join(', ')}, updated_at = now() WHERE id = $${vals.length} RETURNING *`, vals);
    if (!rows.length) throw new HttpError(404, 'User not found');
    res.json({ message: 'User updated', user: toUser(rows[0]) });
  } catch (e) {
    if (e.code === '23505') throw new HttpError(409, 'Email or username already exists.');
    throw e;
  }
}));

// DELETE /api/users/:id  (self or admin)
router.delete('/:id', requireAuth, asyncHandler(async (req, res) => {
  checkId(req);
  if (!canAct(req, req.params.id)) throw new HttpError(403, 'Not allowed');
  const { rowCount } = await pool.query('DELETE FROM users WHERE id = $1', [req.params.id]);
  if (!rowCount) throw new HttpError(404, 'User not found');
  res.json({ message: 'User deleted' });
}));

module.exports = router;
module.exports.toUser = toUser;
