# Mahar Dairy Bug Fix Report

**Run date:** 2026-11-20

## Fixes made

### 5. Animal deletion physically cascaded audit and commerce history

- **Evidence:** `DELETE /api/animals/:id` physically deleted the animal row.
  Neon foreign keys cascade delete animal media and bids, while some
  transactional references require careful preservation. A deleted approved
  listing could leave stale client data and inconsistent history.
- **Fix:** active and otherwise eligible listings are now transitioned to
  `closed` rather than deleted. Reserved and sold listings are explicitly
  rejected. The route is transactional and owner/admin authorization is
  retained.
- **Verification:** focused Animal API tests verify soft deletion, no
  `DELETE FROM animals` statement, and rejection for reserved/sold listings.
  The full backend suite passed 138/138 tests.
- **Limit:** the Workflow A listing creation was verified against the
  user-confirmed disposable branch, but the deletion behavior itself was not
  exercised against Neon or a physical device.

### 6. AI prediction was not included when saving an animal

- **Evidence:** the Add Animal form displayed the current model prediction,
  but the controller/repository save path did not transfer its price, model
  version, timestamp, or health prediction metadata to the multipart API
  request.
- **Fix:** pass the current price and health predictions through the controller
  into the animal model, include valid prediction metadata in the multipart
  request, and prevent submission while price inference is still in progress.
- **Verification:** focused controller/repository tests cover prediction
  transfer; the full Flutter suite passed 67 tests and `flutter analyze` was
  clean. A real Cow/Sahiwal listing was submitted through Flutter on the
  user-confirmed disposable branch. Read-only Neon verification confirmed the
  AI estimate, model version, prediction timestamps, and health fields; both
  My Listings and detail screens displayed the AI price separately from the
  asking price.
- **Limit:** restart/logout-login persistence and negative AI-service failure
  flows were not exercised in the real app.

### 7. Animal detail omitted listing status

- **Evidence:** the saved pending listing showed its status on the My Listings
  card, but the detail screen did not show a status label.
- **Fix:** show the animal's current status in the detail metadata.
- **Verification:** the detail widget regression test now uses a pending
  listing and asserts `Listing status: PENDING`; the targeted test and Flutter
  analyzer passed. The captured real-browser detail view was taken before this
  UI update and was not manually hot-restarted afterward.

### 8. Development startup applied migrations against a drifted database

- **Evidence:** `npm run dev` automatically ran the local `010_animal_ai_predictions.sql`
  migration against a Neon database whose migration history records separate
  AI migrations and whose `animals.ai_predicted_price` column already exists.
  PostgreSQL rejected the duplicate `ADD COLUMN`.
- **Fix:** development startup no longer applies migrations by default.
  `npm run migrate` remains the explicit migration command; development
  auto-migration can be deliberately enabled with
  `RUN_MIGRATIONS_ON_START=true` after history/schema reconciliation. Production
  startup retains its previous migration behavior.
- **Verification:** ran `npm run dev` against the configured database. It
  skipped migrations, loaded the canonical AI model, listened on port 5000,
  and returned API health `ok` and readiness `ready`. The existing demo
  accounts were already present and correct; read-only preflight found no
  expired auctions to finalize. Four focused startup/migration tests and the
  full 138-test backend suite passed.
- **Limit:** `npm run migrate` is not fixed or safe against the drifted
  database. Reconcile migration history before running it; the deployed animal
  status constraint still excludes `reserved`.

### 1. Canonical API did not start its configured AI service

- **Evidence:** `server/src/index.js` had a `stopPricePredictionService` cleanup
  variable but never imported or called `startPricePredictionService`.
  `AI_SERVICE_URL` was configured for loopback and no service was listening.
- **Fix:** wired `startPricePredictionService()` into canonical startup after
  migrations and before the API listens. Existing shutdown cleanup now stops
  the process it starts.
- **Verification:** started the same service manager with the system Python
  runtime; it loaded the canonical model artifacts, produced a versioned
  prediction, and mapped unsupported input to `MODEL_INPUT_ERROR`. The
  authenticated API route also returned the actual model response.
- **Limit:** the canonical `npm run dev` entry point has since been verified
  with automatic development migrations disabled by default; `npm run migrate`
  remains blocked until the observed Neon migration history is reconciled.

### 2. Android Kotlin compiler was older than dependency metadata

- **Evidence:** APK build failed because Kotlin 1.8.22 expected metadata 1.8.0
  while Android dependencies included Kotlin metadata 2.1.0.
- **Fix:** upgraded the Kotlin Android Gradle plugin in
  `android/settings.gradle.kts` to 2.1.20.
- **Verification:** `flutter build apk --debug` succeeded and produced
  `build/app/outputs/flutter-apk/app-debug.apk`. NDK 26.3 was used because the
  local NDK 27 directory is incomplete; Flutter reports a version warning.

### 3. Chat had no active realtime transport

- **Evidence:** the server contained an unused Socket.IO hub and chat route
  hooks, but the canonical entry point did not attach the hub and Flutter used
  REST polling only.
- **Fix:** declared the Socket.IO server/client dependencies, attached the
  hub to the canonical HTTP server, passed it to notification delivery, and
  connected the chat screen with authenticated conversation joins and a
  polling fallback. Socket handshakes now reject revoked tokens, and room joins
  validate participation and listing visibility.
- **Verification:** four local Socket.IO integration tests passed using
  authenticated test clients and a mock pool. They cover message delivery
  without refreshing, notification event delivery, history retrieval, hidden
  conversation denial, missing/revoked-token rejection, and logout
  disconnection.
- **Limit:** these tests do not write to Neon or verify a physical Android
  connection. The app does not have a global handler for generic notification
  events, and no configured push provider exists.

### 4. Sale transitions could commit without a matching animal transition

- **Evidence:** checkout and payment paths did not consistently check whether
  the animal row actually changed to `reserved` or `sold`; moderation could
  also change a `reserved` listing while its order was pending.
- **Fix:** reservation and sale updates now require a returned row; payment
  and order state roll back if a reserved animal cannot become sold; moderation
  rejects both reserved and sold animals.
- **Verification:** focused backend tests verify reserved-listing moderation
  is rejected and an unsuccessful animal sale transition rolls the payment
  and order back.
- **Limit:** the deployed database still rejects `reserved`; these guards
  prevent inconsistent commits but do not replace the required schema change.

## Confirmed issues not changed

### Existing npm dependency audit findings

- **Evidence:** `npm audit` reports high-severity `body-parser` 1.20.8
  (transitive), high-severity `multer` 2.4.0, and moderate-severity
  `nodemailer` 10.1.1.
- **Baseline:** all three versions were already present in the starting
  `server/package-lock.json`; adding Socket.IO did not introduce them.
- **Action:** left unchanged because patching unrelated existing dependencies
  is outside this phase. Review and apply the npm-recommended updates in a
  separate change with the backend regression suite.

### Neon schema and migration lineage need an approved reconciliation

- **Evidence:** read-only catalog inspection found the deployed
  `animals_status_check` excludes `reserved`, while current checkout code uses
  that status to reserve an animal during checkout/auction payment. Neon already
  has the AI columns and payments table, but the recorded 009–011 migration
  filenames differ from the current checkout's 010/011 files.
- **Impact:** a live reservation update is rejected by the deployed status
  constraint. The migration runner will treat unmatched filenames as pending;
  applying the current files without reconciling the already-existing objects
  risks duplicate-column/table errors. No migration was run.
- **Required action:** a database owner should reconcile the deployed
  `schema_migrations` history with the canonical migration files, prepare a
  reviewed forward migration for the reserved status, and verify it on a
  disposable database before applying it to Neon. Do not retry checkout until
  this is resolved. See [NEON_MIGRATION_RECONCILIATION.md](./NEON_MIGRATION_RECONCILIATION.md)
  for the catalog comparison and a candidate forward migration. The configured
  target still resolves to the previously inspected Neon endpoint.
- **Safe reproduction (read-only):**
  ```sql
  SELECT name FROM schema_migrations ORDER BY name;
  SELECT pg_get_constraintdef(oid)
  FROM pg_constraint
  WHERE conrelid = 'public.animals'::regclass
    AND conname = 'animals_status_check';
  ```

### Device push notifications are not configured

- **Evidence:** no Firebase Messaging dependency/configuration, device-token
  registration or persistence, or provider credentials were found. Socket.IO
  now supports foreground message delivery, but the Flutter client does not
  handle the generic notification event globally.
- **Impact:** in-app REST notification records and local foreground chat
  sockets are not background push. No OS notification, device token, or push
  tap was verified.
- **Required action:** add the configured provider's local client/platform
  files and settings, then implement token registration and verify delivery on
  a physical Android device. See [NOTIFICATION_TEST_REPORT.md](./NOTIFICATION_TEST_REPORT.md).

### README contains an unresolved embedded conflict

- **Evidence:** `README.md` lines 23–43 contain `<<<<<<<`, `=======`, and
  `>>>>>>>` markers. Git has no unmerged index entries.
- **Action:** preserved unchanged at the user's request.

### Android NDK installation remains incomplete

- **Evidence:** Flutter plugins request NDK 27.0.12077973, but the SDK's NDK 27
  directory remains incomplete. The SDK licenses have now been accepted, and
  SDK Manager attempted installation but exited before completing the download.
- **Required action:** retry the installation with a stable network, verify
  `source.properties`, pin the project to the installed
  NDK version, rebuild, and test on a device. The previously successful APK
  used NDK 26.3 and emitted a mismatch warning.

### AI setup manifest is missing

- **Evidence:** the README conflict block references
  `ai trained model/requirements.txt`, but that file does not exist. The local
  system Python had the required packages and successfully loaded the models;
  a clean deployment cannot use that machine-specific installation.
- **Required action:** add/maintain a verified inference dependency manifest
  before reproducing model startup on a clean host. No package was installed
  and no trained artifact was changed.

### One listing type is unsupported by the price model

- **Evidence:** the listing API accepts Sheep, but the trained model encoders
  contain only Buffalo, Cow, and Goat. A Sheep prediction returns a clear
  unsupported-type validation error; the model supports the 11 breeds and six
  market labels recorded in the complete testing report.
- **Impact:** a Sheep listing may still be submitted without an estimate, but
  it cannot currently receive this model's price/health prediction.
- **Required action:** either limit the UI's prediction request to model
  supported types and explain this limitation, or supply an appropriately
  trained/approved Sheep model. No model was retrained or replaced.

### Phone number region validation needs confirmation

- **Evidence:** during signup, Pakistani-style local and `+92` phone formats
  were rejected while a `+1` format was accepted.
- **Status:** not changed because the product's supported phone regions and
  normalization rules are not specified; the observation alone does not prove
  whether the validation is defective.
- **Required action:** confirm supported regions, then add UI/API validation
  tests for the intended formats.

### Price estimate uses a subset of listing attributes

- **Evidence:** the canonical inference request and model feature list use
  animal type, breed, age, weight, and location; predicted health is included
  as a price-model feature. Gender, color, vaccination, milk, and other listing
  attributes are not passed to this model.
- **Impact:** the estimate cannot be interpreted as conditioned on all fields
  in the Add Animal form.
- **Required action:** keep the estimate labelled advisory and disclose its
  supported inputs. Expanding features requires a separately approved model
  version and evaluation; this audit did not retrain or modify artifacts.

## Regression verification

- Backend: 138 tests passed, 0 failed.
- Flutter: 67 tests passed.
- Flutter analyzer: no issues.
- Focused detail/AI presentation tests passed after adding the detail status
  label.
- Focused local realtime integration: 4 tests passed with a mock pool,
  including logout disconnect.
- Live local model service and authenticated prediction route: successful.
- Workflow A created one user and one pending animal/media record on the
  user-confirmed disposable branch; follow-up database checks were read-only.
  No schema changes or migrations were run, and the migration mismatch remains
  unresolved.
- Fresh APK build passed with the NDK warning; no physical phone was connected.
