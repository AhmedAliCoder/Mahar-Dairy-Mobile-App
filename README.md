# Mahar Dairy Farm

Flutter Web client, Express API, local PostgreSQL, and the existing local
livestock prediction models. The canonical backend is `server/`; the separate
`backend/` directory is legacy and is not used by the Flutter app.

## Run the application offline on Windows

The local service addresses are:

| Service | Address |
| --- | --- |
| Flutter Web | `http://localhost:8080` |
| Express API | `http://localhost:5000` |
| AI prediction | `http://127.0.0.1:8765` |
| PostgreSQL | `127.0.0.1:5432` |

PostgreSQL, Node.js 20+, Python, Flutter, and Chrome must be installed locally.
The checked-in migrations create and preserve the application tables; the
startup does not contact Neon, Firebase, or another hosted service.

1. Keep the existing `server/.env` file and set `PGHOST=127.0.0.1`,
   `PGPORT=5432`, `PGDATABASE=mahar_dairy_local`, and `PGUSER=postgres`.
   Set `PGPASSWORD` there to the password for your local PostgreSQL role.
   Credentials remain in the ignored `.env`; do not put them in source code.
2. The existing trained artifacts are in `ai trained model/`. Verify/install
   the Python packages once while setup access is available:
   `python -m pip install -r "ai trained model/requirements.txt"`.
   Node modules and Flutter packages likewise need to be installed once with
   `npm ci` in `server/` and `flutter pub get` in the project root if their
   existing local caches are unavailable. Startup itself does not install or
   download dependencies.
3. Double-click [`start_mahar_dairy_offline.bat`](./start_mahar_dairy_offline.bat).
   It starts PostgreSQL when needed, creates the local database if absent,
   applies the existing ordered migrations, starts the model service and API,
   then runs Flutter in Chrome. Each application service has its own terminal
   for logs. If PostgreSQL refuses the configured credentials, update
   `PGPASSWORD` in `server/.env` and run the launcher again.
4. To stop the services started by the launcher, run
   [`stop_mahar_dairy_offline.bat`](./stop_mahar_dairy_offline.bat). It stops
   only recorded local process IDs and stops PostgreSQL only if this launcher
   started it. It never removes the database or uploaded files.

VS Code's **Terminal > Run Task** menu also provides **Start Local PostgreSQL**,
**Start AI Service**, **Start Backend**, **Run Flutter Web in Chrome**, and
**Start Complete Application**. The complete-application task uses the same
startup script.

For manual setup, copy the keys in `server/.env.example` into the existing
`server/.env` without overwriting its JWT or seed credentials. From `server/`,
run `npm run offline:setup` to create `mahar_dairy_local` and apply migrations,
then `npm run dev` to start the API and its local AI service. Run Flutter from
the repository root with:

```powershell
flutter run -d chrome --web-port=8080 --dart-define=API_BASE_URL=http://localhost:5000
```

The API starts only against loopback PostgreSQL (`PGHOST` must be `localhost`,
`127.0.0.1`, or `::1`). Connection attempts and SQL queries have bounded
timeouts. `/api/health/ready` reports whether PostgreSQL is reachable.
PostgreSQL must allow the configured local role to create a database and run
migrations; if the role lacks `CREATEDB`, create `mahar_dairy_local` in
pgAdmin and rerun `npm run offline:setup`.

### AI price and health prediction

The backend launches `ai trained model/predict_price.py` locally and loads
`price_model.pkl`, `health_model.pkl`, and `label_encoders.pkl` from that
directory. It does not retrain the models. `AI_SERVICE_URL` defaults to
`http://127.0.0.1:8765/predict`; `AI_PYTHON_EXECUTABLE` and
`AI_MODEL_DIRECTORY` may be set in `server/.env` when the local Python/model
paths differ. Unsupported animal, breed, or location values return a clear
prediction error; a listing may still be saved without an estimate.

### Offline-first behavior

The Flutter app checks the real local API health endpoint (`/api/health/ready`);
having Wi-Fi or internet access alone does not count as the backend being online.
Previously loaded animal listings/details, the signed-in profile, orders,
notifications, and chat history are cached per user where applicable. Small
animal images (up to 256 KiB each) are retained for offline display when local
browser/device storage permits.

Sellers can save and edit local listing drafts. They remain private to the
signed-in device and are never shown as approved or publicly available. Draft
media is limited to 2 MiB total per listing; queued drafts upload with the same
idempotency key on retry, then continue through the existing Admin approval
workflow. Chat messages composed offline are labeled pending and are not shown
as delivered until the API confirms them. Reconnect synchronization uses the
local PostgreSQL-backed API and migration `013_offline_idempotency.sql`.

Bids, auction settlement, order changes, and payments remain server-authoritative
and cannot be completed offline. No local payment success, bid acceptance, or
auction result is generated. Predictions are requested through the backend and
local AI service; if either is unavailable, the form reports that state and
allows manual price entry instead of fabricating a prediction. Browser storage
is not a backup: clearing site data removes local caches and unsynchronized
drafts/messages.

### Local chat, notifications, uploads, and payment

Chat messages, notifications, orders, bids, and payment records are stored in
the local PostgreSQL database. Chat uses the local Socket.IO API; notifications
are persisted and their unread count is read from PostgreSQL. Browser
notifications require browser permission; localhost is treated as a secure
context by Chrome. Uploaded animal media stays in `server/uploads/` and is
served by the local API.

The existing demo payment flow remains local: it records payment/order status
in PostgreSQL and does not transfer money or contact a payment provider.
Confirmation is displayed only after the backend records the payment result.
Email verification/reset requires separately configured SMTP; leave it disabled
for an entirely offline run.

Generate a JWT secret locally if a new one is required:

```powershell
node -e "console.log(require('node:crypto').randomBytes(32).toString('base64url'))"
```

Set the output as `JWT_SECRET` in `server/.env`. The API refuses secrets shorter
than 32 bytes. The API and database scripts load `server/.env` regardless of the
directory they are started from.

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
moderation, database-backed dashboard counts, transactional auction bidding,
orders, local demo payments, admin purchase offers, animal-specific chat, and
persisted notifications. It does not integrate a real payment gateway, seller
payouts, or external notification service. Screens or routes in the deprecated
`backend/` directory do not provide these workflows.

The migration set includes purchase offers and confirmed animal purchase records.
For bids, the API derives the minimum increment from the current highest bid
(PKR 2,000 below 50,000; PKR 5,000 from 50,000; PKR 10,000 from 200,000; and
PKR 20,000 from 500,000) and serializes the actual auction end timestamp.

Admins create offers with `POST /api/purchase-offers` and an `animalId`. The
seller reads the linked offer notification and responds through
`POST /api/purchase-offers/:id/respond` with `accept` or `reject`; only an Admin
can complete an accepted offer with `POST /api/purchase-offers/:id/confirm`.
Animal-specific chat uses the existing `/api/chats` and
`/api/chats/:id/messages` endpoints.

## Run and debug on Android, Web, or an emulator

The Android application ID is `com.mahar.dairy`. Android `minSdk` is API 23
(required by `flutter_secure_storage`); compile and target SDK versions follow
the installed Flutter SDK (`flutter.compileSdkVersion` and
`flutter.targetSdkVersion`): with Flutter 3.29.0 they are both API 35. The
Android build uses Java 11 bytecode, Android Gradle Plugin 8.7, Gradle 8.10.2,
and NDK 27.0.12077973. The app has the `INTERNET` permission. Cleartext HTTP is
enabled only by the debug manifest; use HTTPS for release/production APIs.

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
flutter run -d chrome --web-port=8080 --dart-define=API_BASE_URL=http://localhost:5000

# Production (HTTPS only)
flutter run --dart-define=API_BASE_URL=https://your-api-host.example
```

The Web URL's `localhost` is for the browser on the development computer only.
Do not use it as an Android device's backend address. `API_BASE_URL` is
configurable per launch/build; alternatively, `API_PHYSICAL_DEVICE_HOST` can
provide a physical-device host (the emulator fallback is `10.0.2.2`). Never put
SMTP credentials, JWT secrets, database passwords, or other backend secrets in
the Flutter app. Price and health prediction are provided by the local Python
service through the canonical Node API.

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
