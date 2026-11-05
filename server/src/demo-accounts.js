import bcrypt from 'bcryptjs';

export const DEMO_PASSWORD = '123';

export const demoAccounts = [
  {
    fullName: 'Demo Admin',
    username: 'admin',
    email: 'admin@mahar-dairy.local',
    role: 'admin',
  },
  {
    fullName: 'Demo User',
    username: 'user',
    email: 'user@mahar-dairy.local',
    role: 'user',
  },
];

export function demoAccountsEnabled() {
  if (process.env.NODE_ENV === 'production') {
    return false;
  }
  return process.env.NODE_ENV === 'development' ||
    process.env.ENABLE_DEMO_ACCOUNTS === 'true';
}

export function isDemoUsername(identifier) {
  if (typeof identifier !== 'string') return false;
  const value = identifier.trim().toLowerCase();
  return demoAccounts.some((account) => account.username === value);
}

export function isSeededDemoAccount(user) {
  return demoAccounts.some((account) =>
    user.username?.toLowerCase() === account.username &&
    user.email?.toLowerCase() === account.email &&
    user.full_name === account.fullName &&
    user.role === account.role,
  );
}

export async function seedDemoAccounts(pool) {
  if (!demoAccountsEnabled()) {
    throw new Error(
      'Demo accounts are disabled. Use NODE_ENV=development (not production) or ENABLE_DEMO_ACCOUNTS=true.',
    );
  }

  const passwordHash = await bcrypt.hash(DEMO_PASSWORD, 12);

  for (const account of demoAccounts) {
    const byUsername = await pool.query(
      `SELECT id, full_name, username, email, password_hash, role, email_verified
       FROM users WHERE LOWER(username) = LOWER($1)`,
      [account.username],
    );
    const existing = byUsername.rows[0] ?? (await pool.query(
      `SELECT id, full_name, username, email, password_hash, role, email_verified
       FROM users WHERE LOWER(email) = LOWER($1)`,
      [account.email],
    )).rows[0];

    if (existing) {
      const isConfiguredDemoAccount =
        existing.full_name === account.fullName &&
        existing.username.toLowerCase() === account.username &&
        existing.email.toLowerCase() === account.email &&
        existing.role === account.role &&
        existing.email_verified &&
        await bcrypt.compare(DEMO_PASSWORD, existing.password_hash);
      if (isConfiguredDemoAccount) continue;

      throw new Error(
        `Cannot seed demo account "${account.username}": its username or email already belongs to a different account. No existing account was changed.`,
      );
    }

    await pool.query(
      `INSERT INTO users
        (full_name, username, email, password_hash, role, email_verified)
       VALUES ($1, $2, $3, $4, $5, TRUE)`,
      [
        account.fullName,
        account.username,
        account.email,
        passwordHash,
        account.role,
      ],
    );
  }
}
