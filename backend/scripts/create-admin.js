// Usage: node scripts/create-admin.js "Full Name" username email password
require('dotenv').config();
const bcrypt = require('bcryptjs');
const pool = require('../src/db');

(async () => {
  const [fullName, username, email, password] = process.argv.slice(2);
  if (!fullName || !username || !email || !password) {
    console.error('Usage: node scripts/create-admin.js "Full Name" username email password');
    process.exit(1);
  }
  try {
    const hash = await bcrypt.hash(password, 12);
    const { rows } = await pool.query(
      `INSERT INTO users (full_name, username, email, password_hash, role)
       VALUES ($1, $2, lower($3), $4, 'admin') RETURNING id, email`,
      [fullName, username, email, hash]
    );
    console.log('Admin created:', rows[0]);
  } catch (e) {
    console.error('Failed:', e.message);
    process.exitCode = 1;
  } finally {
    await pool.end();
  }
})();
