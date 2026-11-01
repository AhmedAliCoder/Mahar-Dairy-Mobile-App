import { pool } from '../src/db.js';
import { demoAccountsEnabled, seedDemoAccounts } from '../src/demo-accounts.js';

async function main() {
  if (process.env.NODE_ENV === 'production') {
    throw new Error('Refusing to seed weak development demo accounts in production.');
  }
  if (!process.env.NODE_ENV) {
    process.env.NODE_ENV = 'development';
  }
  if (!demoAccountsEnabled()) {
    throw new Error('Demo account seeding is disabled.');
  }

  await seedDemoAccounts(pool);
  console.log('Development demo accounts are ready: admin / 123 and user / 123.');
}

main()
  .catch((error) => {
    console.error('Demo account seed failed:', error);
    process.exitCode = 1;
  })
  .finally(() => pool.end());
