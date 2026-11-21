export function shouldRunMigrationsOnStartup(env = process.env) {
  const override = env.RUN_MIGRATIONS_ON_START?.trim().toLowerCase();
  if (override && override !== 'true' && override !== 'false') {
    throw new Error('RUN_MIGRATIONS_ON_START must be either "true" or "false".');
  }

  if (env.NODE_ENV === 'development') {
    return override === 'true';
  }

  return true;
}
