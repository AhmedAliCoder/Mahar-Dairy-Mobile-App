import dotenv from 'dotenv';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

dotenv.config({
  path: path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../.env'),
});

function required(name) {
  const value = process.env[name]?.trim();
  if (!value) {
    throw new Error(`Missing required environment variable: ${name}`);
  }
  return value;
}

function boolean(name, defaultValue = false) {
  const value = process.env[name];
  if (value === undefined || value.trim() === '') return defaultValue;
  if (value.toLowerCase() === 'true') return true;
  if (value.toLowerCase() === 'false') return false;
  throw new Error(`${name} must be either "true" or "false".`);
}

const port = Number(process.env.PORT || 5000);
if (!Number.isInteger(port) || port < 1 || port > 65535) {
  throw new Error('PORT must be an integer from 1 to 65535.');
}

const jwtSecret = required('JWT_SECRET');
if (Buffer.byteLength(jwtSecret, 'utf8') < 32) {
  throw new Error('JWT_SECRET must contain at least 32 bytes of random data.');
}

const databaseUrl = required('DATABASE_URL');
if (!/^postgres(?:ql)?:\/\//i.test(databaseUrl)) {
  throw new Error('DATABASE_URL must use the PostgreSQL connection URL scheme.');
}

const emailVerificationEnabled = boolean('EMAIL_VERIFICATION_ENABLED');

const smtpPort = Number(process.env.SMTP_PORT || 587);
if (!Number.isInteger(smtpPort) || smtpPort < 1 || smtpPort > 65535) {
  throw new Error('SMTP_PORT must be an integer from 1 to 65535.');
}
const smtp = {
  host: process.env.SMTP_HOST?.trim(),
  port: smtpPort,
  secure: boolean('SMTP_SECURE'),
  user: process.env.SMTP_USER,
  pass: process.env.SMTP_PASS,
  from: process.env.SMTP_FROM,
};
const smtpValues = [smtp.host, smtp.user, smtp.pass, smtp.from];
const smtpPartiallyConfigured = smtpValues.some(Boolean) &&
  smtpValues.some((value) => !value);
if (smtpPartiallyConfigured) {
  throw new Error('SMTP_HOST, SMTP_USER, SMTP_PASS, and SMTP_FROM must be configured together.');
}
const smtpConfigured =
  smtpValues.every(Boolean);

if (emailVerificationEnabled && !smtpConfigured) {
  throw new Error(
    'Email verification is enabled but one or more SMTP settings are missing.',
  );
}

export const config = {
  port,
  databaseUrl,
  jwtSecret,
  jwtExpiresIn: process.env.JWT_EXPIRES_IN || '7d',
  emailVerificationEnabled,
  smtpConfigured,
  smtp,
  uploadDirectory: path.resolve(
    process.env.UPLOAD_DIRECTORY ||
      path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../uploads'),
  ),
};
