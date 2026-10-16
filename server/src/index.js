import { createApp } from './app.js';
import { config } from './config.js';
import { pool } from './db.js';

const app = createApp({ pool });
const server = app.listen(config.port, () => {
  console.log(`Mahar Dairy API listening on port ${config.port}`);
});

async function shutdown(signal) {
  console.log(`${signal} received; shutting down.`);
  server.close(async (error) => {
    await pool.end();
    if (error) {
      console.error(error);
      process.exitCode = 1;
    }
  });
}

process.on('SIGINT', () => shutdown('SIGINT'));
process.on('SIGTERM', () => shutdown('SIGTERM'));
