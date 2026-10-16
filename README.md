# Mahar Dairy Farm

Flutter application with a Node.js/Express API and PostgreSQL database hosted on Neon.

## Backend setup

1. Create a Neon PostgreSQL project and copy its connection string. Keep it private.
2. In the Neon SQL Editor, run [`server/db/schema.sql`](server/db/schema.sql).
3. Copy `server/.env.example` to `server/.env` and set `DATABASE_URL` and a long,
   random `JWT_SECRET`. Keep `.env` out of source control.
4. For email verification and password-reset email, configure `SMTP_HOST`,
   `SMTP_PORT`, `SMTP_SECURE`, `SMTP_USER`, `SMTP_PASS`, and `SMTP_FROM`.
   Set `EMAIL_VERIFICATION_ENABLED=true` to require email verification during
   registration. Password-reset codes are available whenever SMTP is configured.
5. From `server/`, run `npm install`, then `npm start`. The API listens on port
   5000 by default; `/api/health` is a liveness check and `/api/health/ready`
   checks PostgreSQL connectivity.

New registrations are assigned the `user` role by the API. To promote an account
to administrator, run this in the Neon SQL Editor after registration:

```sql
UPDATE users SET role = 'admin' WHERE LOWER(email) = LOWER('admin@example.com');
```

The server never accepts a role from the registration request. Admin-only user
management endpoints validate the role in the signed API token.

## Run the Flutter app

The default API address is `http://10.0.2.2:5000`, for an Android emulator
connecting to a server on the development computer. Override it for another
device or a deployed HTTPS API:

```powershell
flutter run --dart-define=API_BASE_URL=https://your-api-host.example
```

For a physical device, use the development computer's LAN address. Do not put
Neon credentials, SMTP credentials, or the JWT secret in the Flutter app.

## Firebase account migration

Authentication and user-profile reads/writes now use the Node API and PostgreSQL.
Firebase user passwords cannot be exported as plaintext; existing Firebase
accounts need to be recreated or use a separate password-reset/onboarding process.
Existing Firestore profile documents are not automatically copied. Export the
profile data separately and import it into `users` before switching existing
accounts over. The schema has no Firebase dependency and new accounts default to
the `user` role.

## Checks

```powershell
Push-Location server; npm test; Pop-Location
flutter test
flutter analyze
```
