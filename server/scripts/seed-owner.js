import bcrypt from 'bcryptjs';
import { pool } from '../src/db.js';

function required(name) {
  const value = process.env[name]?.trim();
  if (!value) {
    throw new Error(`Missing required environment variable: ${name}`);
  }
  return value;
}

async function seedOwner() {
  const fullName = required('SEED_OWNER_NAME');
  const username = required('SEED_OWNER_USERNAME');
  const email = required('SEED_OWNER_EMAIL').toLowerCase();
  const password = required('SEED_OWNER_PASSWORD');

  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    throw new Error('SEED_OWNER_EMAIL must be a valid email address.');
  }
  if (password.length < 12 || Buffer.byteLength(password, 'utf8') > 72) {
    throw new Error('SEED_OWNER_PASSWORD must be 12 to 72 bytes long.');
  }

  const passwordHash = await bcrypt.hash(password, 12);
  const result = await pool.query(
    `INSERT INTO users (full_name, username, email, password_hash, role, email_verified)
     VALUES ($1, $2, $3, $4, 'admin', TRUE)
     ON CONFLICT DO NOTHING
     RETURNING id`,
    [fullName, username, email, passwordHash],
  );

  if (!result.rows[0]) {
    throw new Error('An account already uses that email or username; no changes were made.');
  }
  console.log(`Created Owner account ${email}.`);
}

seedOwner()
  .catch((error) => {
    console.error('Owner seed failed:', error);
    process.exitCode = 1;
  })
  .finally(() => pool.end());
