# Mahar Dairy Farm

Flutter application with a Node.js/Express API and PostgreSQL database hosted on Neon.

## Backend setup

1. Create a Neon PostgreSQL project and copy its connection string. Keep it private.
2. Copy `server/.env.example` to `server/.env` and set `DATABASE_URL` and a long,
   random `JWT_SECRET`. The example file contains placeholders only. Keep `.env`
   out of source control.
3. From `server/`, run `npm ci`. The API applies pending versioned PostgreSQL
   migrations before it begins listening. You can also run `npm run migrate`
   explicitly before deployment. The original
   [`server/db/schema.sql`](server/db/schema.sql) remains available for
   manual/bootstrap inspection. For an existing legacy database without
   `schema_migrations`, the API and normal migration command refuse to migrate
   it. Review and back up the database first; the guarded
   `npm run migrate:legacy -- --confirm-legacy-upgrade` command is only for the
   inspected legacy schema and must not be run without explicit approval.
4. For email verification and password-reset email, configure `SMTP_HOST`,
   `SMTP_PORT`, `SMTP_SECURE`, `SMTP_USER`, `SMTP_PASS`, and `SMTP_FROM`.
   Set `EMAIL_VERIFICATION_ENABLED=true` to require email verification during
   registration. Password-reset codes are available whenever SMTP is configured.
5. Install the AI inference runtime before starting the API:
   `python -m pip install -r "ai trained model/requirements.txt"`. Deploy the
   `ai trained model/` directory, including `predict_price.py` and its three
   model artifacts, with the repository. Set `AI_PYTHON_EXECUTABLE` if the
   Python executable differs on the host. The Node API adapter loads the
   original artifacts from this directory. Animal listings can still be
   submitted when inference is unavailable, but no estimate will be stored
   for that listing.
   `AI_MODEL_DIRECTORY` may point to the deployed artifact directory; by
   default, inference uses the repository's `ai trained model/` directory.
   The original training and standalone FastAPI scripts have a separate
   dependency list at `ai trained model/requirements.txt`; the standalone
   service is not used by the Mahar Dairy API. Set `DATABASE_URL` in the
   environment before starting that legacy service.
6. From `server/`, run `npm run dev` for local development. This enables and
   seeds the development-only demo accounts. Use `npm start` for deployment;
   demo accounts are disabled in production. The API listens on port 5000 by
   default; `/api/health` is a liveness check and `/api/health/ready` checks
   PostgreSQL connectivity.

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
moderation, database-backed dashboard counts, transactional auction bidding
with server-calculated increments and outbid notifications, owner-scoped listing
management, early seller settlement to the highest bidder, basic
cash-on-delivery orders, admin purchase offers with seller acceptance and
separate purchase confirmation, animal-specific admin/seller chat with persisted
messages and unread counts, and persisted notifications. Online payment
verification, seller payouts, complaints/disputes, user suspension, and
payment-backed order completion are not implemented. Orders remain pending
after creation; the app does not verify COD collection or store a separate
payment status. Purchase confirmation records the transaction and marks the
listing sold, but does not represent payment. Screens or routes in the
deprecated `backend/` directory do not provide these missing workflows.

The migration set includes purchase offers and confirmed animal purchase records.
For bids, the API derives the minimum increment from the current highest bid
(PKR 2,000 below 50,000; PKR 5,000 from 50,000; PKR 10,000 from 200,000; and
PKR 20,000 from 500,000) and serializes the actual auction end timestamp.
`GET /api/animals?mine=true` returns the authenticated user's own listings,
including their current highest bid. `DELETE /api/animals/:id` permanently
removes an eligible listing without bids; listings with bids are closed and
archived to preserve bidding history. `POST /api/orders/from-auction` lets the
seller settle an auction before expiry only when a valid highest bid exists;
after expiry, only the seller, an Admin, or the winning bidder can settle it.
Settlement creates one order and notifies the seller and winning bidder.

Admins create offers with `POST /api/purchase-offers` and an `animalId`. The
seller reads the linked offer notification and responds through
`POST /api/purchase-offers/:id/respond` with `accept` or `reject`; only an Admin
can complete an accepted offer with `POST /api/purchase-offers/:id/confirm`.
Animal-specific chat uses the existing `/api/chats` and
`/api/chats/:id/messages` endpoints.

## Run and debug on Android, Web, or an emulator

The Android application ID is `com.mahar.dairy`. Android `minSdk` is API 23
(required by `flutter_secure_storage`), `compileSdk` is API 36, and `targetSdk`
follows `flutter.targetSdkVersion`. The checked-in Gradle configuration uses
Java 11 bytecode, Android Gradle Plugin 8.10.1, Gradle 8.11.1, and NDK
26.3.11579264. Flutter supplies the app version from `pubspec.yaml`:
`versionName` 1.0.0 and `versionCode` 1. The app has the `INTERNET` permission.
Cleartext HTTP is enabled only by the debug manifest; use HTTPS for
release/production APIs.

### Start the development API

Configure `server/.env` as described above, then start the canonical API in
development mode. This creates the local demo accounts (`admin / 123` and
`user / 123`) if they are missing; it does not overwrite existing accounts.
Demo accounts remain disabled for production:

```powershell
Push-Location server
npm run dev
Pop-Location
```

The development entry point sets `NODE_ENV=development` and refuses to start
when the shell explicitly sets `NODE_ENV=production`. Running `node src/index.js`
directly does not select development mode; demo login stays disabled unless
`NODE_ENV=development` or `ENABLE_DEMO_ACCOUNTS=true` is set (production always
disables it).

The API listens on port 5000 on `0.0.0.0` (all local interfaces). For a phone,
find the Windows computer's IPv4
address on the same Wi-Fi network with `ipconfig` (use the wireless adapter's
IPv4 address, not `127.0.0.1`, a VPN adapter, or the phone's address). Make sure
the phone and computer are on the same network and that router client isolation
is disabled. Open `http://<computer-ip>:5000/api/health` in the phone browser
to check connectivity.

If Windows Firewall blocks the API, allow Node.js on **Private networks** in
the firewall prompt, or create a private-profile rule from an elevated
PowerShell window:

```powershell
New-NetFirewallRule -DisplayName "Mahar Dairy API (development)" -Direction Inbound -Protocol TCP -LocalPort 5000 -Action Allow -Profile Private
```

Remove this development rule when it is no longer needed:

```powershell
Remove-NetFirewallRule -DisplayName "Mahar Dairy API (development)"
```

Do not expose the development API port to public networks.

### USB debugging and VS Code

1. Install Android Studio and the Android SDK/platform tools. From the project
   root, run `flutter doctor` and accept the Android SDK licenses with
   `flutter doctor --android-licenses`.
2. On the phone, enable Developer options (tap **Build number** seven times in
   **Settings > About phone**), then enable **USB debugging**.
3. Connect with a USB data cable, choose file/data transfer if prompted, and
   accept the computer's RSA authorization prompt on the phone.
4. Verify the phone appears in `flutter devices`. If not, try another data
   cable/USB port, authorize the prompt again, and check the Windows OEM USB
   driver and `adb devices -l`.
5. In VS Code, open this folder, select the phone from the device picker in
   the status bar, choose **Mahar Dairy (Android physical device)** in Run and
   Debug, and press **F5** (or **Run > Start Debugging**). Enter the computer's
   API origin when prompted, e.g. `http://192.168.1.100:5000`; replace the
   example IP with the one from `ipconfig`. The config passes the URL through
   `--dart-define`, so it is not embedded as a credential. Use the VS Code
   Flutter toolbar's hot-reload/hot-restart controls during the debug session.

Command-line equivalent (replace the example address):

```powershell
flutter devices
flutter run -d <device-id> --dart-define=API_BASE_URL=http://192.168.1.100:5000
```

For a USB-connected Android device, ADB reverse lets the phone's loopback port
reach the Windows computer's API loopback port. This is different from the
Android emulator's special `10.0.2.2` address:

```powershell
adb devices -l
adb reverse tcp:5000 tcp:5000
adb reverse --list
flutter run -d <device-id> --dart-define=API_BASE_URL=http://127.0.0.1:5000
```

Remove the reverse mapping when it is no longer needed with
`adb reverse --remove tcp:5000`. Without ADB reverse, use the computer's LAN
IPv4 address as shown above. Do not use `10.0.2.2` on a physical Android device.

`API_BASE_URL` is the API origin only; the app adds `/api` to API requests.
For other targets/configurations:

```powershell
# Android emulator
flutter run -d <emulator-id> --dart-define=API_BASE_URL=http://10.0.2.2:5000

# Flutter Web on the same computer as the API
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:5000

# Production (HTTPS only)
flutter run --dart-define=API_BASE_URL=https://your-api-host.example
```

The Web URL's `localhost` is for the browser on the development computer only.
Do not use it as an Android device's backend address. `API_BASE_URL` is
configurable per launch/build; alternatively, `API_PHYSICAL_DEVICE_HOST` can
provide a physical-device host (the emulator fallback is `10.0.2.2`). Never put
Neon credentials, SMTP credentials, JWT secrets, or other backend secrets in
the Flutter app.

Animal price and health predictions use the saved models and label encoders in
the original `ai trained model/` project through the canonical Node API. The
Flutter Add Animal form requests independent debounced estimates; on submission
the server runs the models again and persists both results separately from the
seller-entered health field. Health model predictions are informational
estimates and do not replace a veterinary examination.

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
