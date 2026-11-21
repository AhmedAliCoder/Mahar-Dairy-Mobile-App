import { createServer } from 'node:http';
import { createApp } from './app.js';
import { config } from './config.js';
import { pool } from './db.js';
import { demoAccountsEnabled, seedDemoAccounts } from './demo-accounts.js';
import { createNotificationService } from './notifications.js';
import { startAuctionFinalizer } from './auction-finalizer.js';
import { startPricePredictionService } from './price-prediction.js';
import { attachRealtime, createRealtimeHub } from './realtime.js';
import { runMigrations } from '../scripts/migrate.js';
import { shouldRunMigrationsOnStartup } from './migration-startup.js';

const realtime = createRealtimeHub();
const notificationService = createNotificationService({ pool, realtime });
const app = createApp({ pool, notificationService, realtime });
let stopPricePredictionService = async () => {};
let stopAuctionFinalizer = () => {};

async function start() {
  if (shouldRunMigrationsOnStartup()) {
    await runMigrations(pool);
  } else {
    console.warn(
      'Skipping automatic database migrations in development. ' +
        'Review the database migration history before running "npm run migrate".',
    );
  }
  stopPricePredictionService = await startPricePredictionService();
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

  const server = createServer(app);
  attachRealtime(server, realtime, { pool });
  let shuttingDown = false;
  server.listen(config.port, '0.0.0.0', () => {
    console.log(`Mahar Dairy API listening on port ${config.port}`);
  });

  async function shutdown(signal) {
    if (shuttingDown) return;
    shuttingDown = true;
    console.log(`${signal} received; shutting down.`);
    try {
      await new Promise((resolve, reject) => {
        const close = (error) => error ? reject(error) : resolve();
        if (realtime.io) {
          realtime.io.close(close);
        } else {
          server.close(close);
        }
      });
      await stopPricePredictionService();
      stopAuctionFinalizer();
    } catch (error) {
      console.error('API shutdown failed:', error);
      process.exitCode = 1;
    } finally {
      await pool.end();
    }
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
