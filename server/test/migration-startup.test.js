import assert from 'node:assert/strict';
import { test } from 'node:test';
import { shouldRunMigrationsOnStartup } from '../src/migration-startup.js';

test('development startup does not apply migrations by default', () => {
  assert.equal(
    shouldRunMigrationsOnStartup({ NODE_ENV: 'development' }),
    false,
  );
});

test('development startup can explicitly opt into migrations', () => {
  assert.equal(
    shouldRunMigrationsOnStartup({
      NODE_ENV: 'development',
      RUN_MIGRATIONS_ON_START: 'true',
    }),
    true,
  );
});

test('non-development startup retains automatic migrations by default', () => {
  assert.equal(shouldRunMigrationsOnStartup({ NODE_ENV: 'production' }), true);
  assert.equal(
    shouldRunMigrationsOnStartup({
      NODE_ENV: 'production',
      RUN_MIGRATIONS_ON_START: 'false',
    }),
    true,
  );
  assert.equal(shouldRunMigrationsOnStartup({}), true);
});

test('invalid migration startup configuration is rejected', () => {
  assert.throws(
    () => shouldRunMigrationsOnStartup({
      NODE_ENV: 'development',
      RUN_MIGRATIONS_ON_START: 'yes',
    }),
    /RUN_MIGRATIONS_ON_START must be either "true" or "false"/,
  );
});
