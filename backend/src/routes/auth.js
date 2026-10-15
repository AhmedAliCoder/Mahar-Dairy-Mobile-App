const router = require('express').Router();
const bcrypt = require('bcryptjs');
const rateLimit = require('express-rate-limit');
const pool = require('../db');
const { signToken } = require('../middleware/auth');
const { HttpError, asyncHandler, str } = require('../utils/helpers');
const { toUser } = require('./users');

const limiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  limit: 50,
  standardHeaders: true,
  legacyHeaders: false,
  message: { message: 'Too many attempts. Please try again later.' },
});

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
// keeps login timing similar when the email doesn't exist
const DUMMY_HASH = bcrypt.hashSync('dummy-password', 10);

// POST /api/auth/register  (public sign-ups are always "user" — buyer + seller)
router.post('/register', limiter, asyncHandler(async (req, res) => {
  const fullName = str(req.body.fullName);
  const username = str(req.body.username);
  const email = str(req.body.email).toLowerCase();
  const phoneNumber = str(req.body.phoneNumber);
  const password = String(req.body.password || '');
  const profilePicture = str(req.body.profilePicture);

  if (!fullName || !username || !email || !password) {
    throw new HttpError(400, 'Full name, username, email and password are required.');
  }
  if (!EMAIL_RE.test(email)) throw new HttpError(400, 'Invalid email address.');
  if (password.length < 6) throw new HttpError(400, 'Password must be at least 6 characters long.');
  if (!/^[A-Za-z0-9_.]{3,30}$/.test(username)) {
    throw new HttpError(400, 'Username must be 3-30 characters (letters, numbers, _ or .).');
  }

  const dup = await pool.query(
    'SELECT lower(email) = $1 AS email_taken FROM users WHERE lower(email) = $1 OR lower(username) = lower($2) LIMIT 1',
    [email, username]
  );
  if (dup.rowCount) {
    throw new HttpError(409, dup.rows[0].email_taken ? 'Email already exists.' : 'Username already exists.');
  }

  const hash = await bcrypt.hash(password, 12);
  try {
    const { rows } = await pool.query(
      `INSERT INTO users (full_name, username, email, phone_number, password_hash, profile_picture, role)
       VALUES ($1,$2,$3,$4,$5,$6,'user') RETURNING *`,
      [fullName, username, email, phoneNumber, hash, profilePicture]
    );
    res.status(201).json({ message: 'Account created successfully!', user: toUser(rows[0]) });
  } catch (e) {
    if (e.code === '23505') throw new HttpError(409, 'Email or username already exists.');
    throw e;
  }
}));

// POST /api/auth/login
router.post('/login', limiter, asyncHandler(async (req, res) => {
  const email = str(req.body.email).toLowerCase();
  const password = String(req.body.password || '');
  if (!email || !password) throw new HttpError(400, 'Email and password are required.');

  const { rows } = await pool.query('SELECT * FROM users WHERE lower(email) = $1', [email]);
  const user = rows[0];
  const ok = await bcrypt.compare(password, user ? user.password_hash : DUMMY_HASH);
  if (!user || !ok) throw new HttpError(401, 'Invalid email or password.');

  res.json({ message: 'Login successful', token: signToken(user), user: toUser(user) });
}));

module.exports = router;
