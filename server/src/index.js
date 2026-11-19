import { createApp } from './app.js';
import { config } from './config.js';
import { pool } from './db.js';
import { demoAccountsEnabled, seedDemoAccounts } from './demo-accounts.js';
import { createNotificationService } from './notifications.js';
import { startAuctionFinalizer } from './auction-finalizer.js';
import { runMigrations } from '../scripts/migrate.js';

const notificationService = createNotificationService({ pool });
const app = createApp({ pool, notificationService });
let stopPricePredictionService = async () => {};
let stopAuctionFinalizer = () => {};

async function start() {
  await runMigrations(pool);
  stopAuctionFinalizer = startAuctionFinalizer({ pool, notificationService });

  if (demoAccountsEnabled()) {
    await seedDemoAccounts(pool);
    console.log('Development demo login is enabled for usernames admin and user.');
  } else if (process.env.NODE_ENV === 'production') {
    console.log('Development demo login is disabled in production.');
  } else {
    console.warn(
      `Development demo login is disabled (NODE_ENV=${process.env.NODE_ENV ?? 'unset'}). ` +
        'Start with "npm run dev" or set NODE_ENV=development.',
    );
  }

  const server = app.listen(config.port, '0.0.0.0', () => {
    console.log(`Mahar Dairy API listening on port ${config.port}`);
  });

  async function shutdown(signal) {
    console.log(`${signal} received; shutting down.`);
    server.close(async (error) => {
      try {
        await stopPricePredictionService();
        stopAuctionFinalizer();
      } finally {
        await pool.end();
      }
      if (error) {
        console.error('API shutdown failed:', error);
        process.exitCode = 1;
      }
    });
  }

  process.on('SIGINT', () => shutdown('SIGINT'));
  process.on('SIGTERM', () => shutdown('SIGTERM'));
}

start().catch(async (error) => {
  console.error('API failed to start:', error);
  process.exitCode = 1;
  try {
    await Promise.all([
      stopPricePredictionService(),
      Promise.resolve(stopAuctionFinalizer()),
      pool.end(),
    ]);
  } catch (shutdownError) {
    console.error('API startup cleanup failed:', shutdownError);
    process.exitCode = 1;
  }
});
