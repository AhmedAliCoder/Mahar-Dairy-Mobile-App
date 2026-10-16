import 'dotenv/config';

function required(name) {
  const value = process.env[name]?.trim();
  if (!value) {
    throw new Error(`Missing required environment variable: ${name}`);
  }
  return value;
}

const emailVerificationEnabled =
  process.env.EMAIL_VERIFICATION_ENABLED?.toLowerCase() === 'true';

const smtp = {
  host: process.env.SMTP_HOST?.trim(),
  port: Number(process.env.SMTP_PORT || 587),
  secure: process.env.SMTP_SECURE?.toLowerCase() === 'true',
  user: process.env.SMTP_USER,
  pass: process.env.SMTP_PASS,
  from: process.env.SMTP_FROM,
};
const smtpConfigured =
  Boolean(smtp.host && smtp.user && smtp.pass && smtp.from && Number.isInteger(smtp.port));

if (emailVerificationEnabled && !smtpConfigured) {
  throw new Error(
    'Email verification is enabled but one or more SMTP settings are missing.',
  );
}

export const config = {
  port: Number(process.env.PORT || 5000),
  databaseUrl: required('DATABASE_URL'),
  jwtSecret: required('JWT_SECRET'),
  jwtExpiresIn: process.env.JWT_EXPIRES_IN || '7d',
  emailVerificationEnabled,
  smtpConfigured,
  smtp,
};
