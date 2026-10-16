import nodemailer from 'nodemailer';
import { config } from './config.js';

const transporter = config.smtpConfigured
  ? nodemailer.createTransport({
      host: config.smtp.host,
      port: config.smtp.port,
      secure: config.smtp.secure,
      auth: {
        user: config.smtp.user,
        pass: config.smtp.pass,
      },
    })
  : null;

export async function sendCodeEmail({ email, code, purpose }) {
  if (!transporter) {
    throw new Error('Email delivery is not configured on this server.');
  }

  const isVerification = purpose === 'verify_email';
  await transporter.sendMail({
    from: config.smtp.from,
    to: email,
    subject: isVerification ? 'Verify your email address' : 'Reset your password',
    text: `Your ${isVerification ? 'email verification' : 'password reset'} code is ${code}. It expires in 15 minutes.`,
  });
}
