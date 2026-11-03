# Mahar Dairy Farm

Flutter application with a Node.js/Express API and PostgreSQL database hosted on Neon.

## Backend setup

1. Create a Neon PostgreSQL project and copy its connection string. Keep it private.
2. Copy `server/.env.example` to `server/.env` and set `DATABASE_URL` and a long,
   random `JWT_SECRET`. The example file contains placeholders only. Keep `.env`
   out of source control.
3. From `server/`, run `npm ci`, then `npm run migrate` to apply the versioned
   PostgreSQL migrations. The original [`server/db/schema.sql`](server/db/schema.sql)
   remains available for manual/bootstrap inspection.
   For an existing legacy database without `schema_migrations`, do not run
   `npm run migrate` directly. Review and back up the database first; the
   guarded `npm run migrate:legacy -- --confirm-legacy-upgrade` command is only
   for the inspected legacy schema and must not be run without explicit
   approval.
4. For email verification and password-reset email, configure `SMTP_HOST`,
   `SMTP_PORT`, `SMTP_SECURE`, `SMTP_USER`, `SMTP_PASS`, and `SMTP_FROM`.
   Set `EMAIL_VERIFICATION_ENABLED=true` to require email verification during
   registration. Password-reset codes are available whenever SMTP is configured.
5. From `server/`, run `npm start`. The API listens on port
   5000 by default; `/api/health` is a liveness check and `/api/health/ready`
   checks PostgreSQL connectivity.

To configure Neon, create a project and copy its PostgreSQL connection string
into `DATABASE_URL` in `server/.env`; do not put that URL in Flutter or source
control. Generate a JWT secret locally with:

```powershell
Copy-Item server\.env.example server\.env
node -e "console.log(require('node:crypto').randomBytes(32).toString('base64url'))"
```

Set the output as `JWT_SECRET` in `server\.env`. The API refuses secrets shorter
than 32 bytes. Use `DATABASE_URL` from your PostgreSQL provider; never paste the
connection URL into Flutter or a committed file.
The API and CLI load `server/.env` regardless of the directory they are started
from. An operating-system or shell `DATABASE_URL` takes precedence over the
`.env` value; clear any stale override before running a command. If you rebuild
the provider URL manually, URL-encode reserved characters in the database
password; copying the complete connection string from Neon avoids this issue.
For the initial Owner account, set `SEED_OWNER_NAME`, `SEED_OWNER_USERNAME`,
`SEED_OWNER_EMAIL`, and `SEED_OWNER_PASSWORD` in `server/.env`, then run
`npm run seed:owner` from `server/`. The command only creates a new Owner; it refuses a
conflicting email or username and never promotes an existing user. Remove the
seed password from the environment after use.

Public registration always creates a `user`; it never accepts Owner/Admin role
selection. Owner/Admin access is bootstrapped only by the protected seed
command. Admin-only user management endpoints validate the role in the signed
API token.

The canonical API includes account/profile management, animal listings and
moderation, transactional auction bidding with server-calculated increments,
admin purchase offers with seller acceptance and separate purchase confirmation,
animal-specific admin/seller chat, and persisted notifications. Payments and
complaints remain incomplete in the canonical API; screens or routes in the
deprecated `backend/` directory do not make those workflows available through
the supported server.

The migration set includes purchase offers and confirmed animal purchase records.
For bids, the API derives the minimum increment from the current highest bid
(PKR 2,000 below 50,000; PKR 5,000 from 50,000; PKR 10,000 from 200,000; and
PKR 20,000 from 500,000) and serializes the actual auction end timestamp.

Admins create offers with `POST /api/purchase-offers` and an `animalId`. The
seller reads the linked offer notification and responds through
`POST /api/purchase-offers/:id/respond` with `accept` or `reject`; only an Admin
can complete an accepted offer with `POST /api/purchase-offers/:id/confirm`.
Purchase confirmation records the transaction and marks the listing sold, but
does not represent payment. Animal-specific chat uses the existing
`/api/chats` and `/api/chats/:id/messages` endpoints.

## Run the Flutter app

Flutter web defaults to `http://localhost:5000` when the browser and API run on
the same development computer. To set it explicitly, use:

```powershell
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:5000
```

The Android emulator defaults to `http://10.0.2.2:5000`. For a physical Android
device, set `API_PHYSICAL_DEVICE_HOST` to the development computer's LAN
address. `API_BASE_URL` can override the base address on any platform, for
example for a deployed HTTPS API:

```powershell
flutter run --dart-define=API_BASE_URL=https://your-api-host.example
```

The API client appends `/api`, so `API_BASE_URL` should contain only the scheme,
host, and optional port. Do not put Neon credentials, SMTP credentials, or the
JWT secret in the Flutter app.

Choose **Appearance** from either User or Admin Settings to select Light, Dark,
or System default. The selection is stored locally and restored on app launch.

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
