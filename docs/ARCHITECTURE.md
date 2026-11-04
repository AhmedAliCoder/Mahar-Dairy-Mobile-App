# Architecture

## Supported runtime

```text
Flutter screens
  -> Provider / controller
  -> repository or shared API client
  -> REST API (server/src/app.js)
  -> auth / validation / route handlers
  -> PostgreSQL pool and versioned migrations

Animal binaries
  -> authenticated multipart API
  -> MIME + file-signature validation
  -> server local upload directory
  -> animal_media path stored in PostgreSQL
  -> static /uploads route
```

## Flutter

`lib/main.dart` installs Provider state and app routes. Authentication/profile
requests use the shared `lib/data/services/api_client.dart`; animal operations
use `AnimalRepository` and `AnimalProvider`. Tokens are stored with
`flutter_secure_storage`. API URL selection is in
`lib/utils/constants/api_constants.dart`: Android emulator default
`http://10.0.2.2:5000`, web `http://localhost:5000`, and build-time overrides
through `API_BASE_URL` or `API_PHYSICAL_DEVICE_HOST`. Physical Android devices
must use the development computer's LAN IP (for example
`--dart-define=API_BASE_URL=http://192.168.1.100:5000`); see the USB debugging
instructions in the root README. Debug Android permits HTTP for local
development, while release builds do not enable cleartext traffic.

## Backend

`server/src/index.js` loads validated environment configuration, creates the
Express app, and gracefully shuts down HTTP and PostgreSQL. `app.js` registers
health, authentication, admin, and animal workflows. `auth.js` verifies bearer
JWTs and applies role middleware. Animal uploads are handled in
`middleware/animal-upload.js`; SQL access uses parameterized queries and
transactions for bids and multi-row media creation.

The older CommonJS `backend/` directory is deprecated. It uses different
routes/schema/authorization assumptions and must not be exposed as the
supported API.

## External and production dependencies

- Neon/PostgreSQL connection string and JWT secret are required to run the
  canonical API.
- SMTP is optional unless email verification is enabled.
- Upload storage is local disk, not durable object storage; production
  deployment needs a configured persistent volume or an approved object-storage
  implementation.
- No payment gateway, push-notification service, or ML model is configured.
- No Firebase runtime dependency was found.
