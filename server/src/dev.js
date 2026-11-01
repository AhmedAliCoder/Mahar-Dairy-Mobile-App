import dotenv from 'dotenv';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

dotenv.config({
  path: path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../.env'),
});

if (!process.env.NODE_ENV) {
  process.env.NODE_ENV = 'development';
}

await import('./index.js');
