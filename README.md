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
device, use the development computer's Wi-Fi/LAN IPv4 address, not `localhost`,
`127.0.0.1`, or the emulator-only `10.0.2.2` address. Find the computer's
address with `ipconfig` (the IPv4 address on the same Wi-Fi network as the
phone). The backend and phone must be on the same network. Set the API base
address at build/run time; the client appends `/api`:

```powershell
flutter run -d <device-id> --dart-define=API_BASE_URL=http://192.168.1.100:5000
```

Replace `192.168.1.100` with the computer's current LAN address. The
`API_PHYSICAL_DEVICE_HOST` define is also supported for a non-web build if you
prefer to retain the default port. `API_BASE_URL` takes precedence and works
consistently for web, emulator, physical device, and production:

```powershell
# Android emulator
flutter run -d <emulator-id> --dart-define=API_BASE_URL=http://10.0.2.2:5000

# Flutter web on the same computer as the API
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:5000

# Production (use HTTPS)
flutter run --dart-define=API_BASE_URL=https://your-api-host.example
```

Do not include `/api` in `API_BASE_URL` and do not put Neon credentials, SMTP
credentials, or the JWT secret in the Flutter app. Android cleartext HTTP is
enabled in the debug manifest only; release builds must use HTTPS.

### Run and debug on a physical Android phone over USB

1. Install Android Studio/Android SDK and the device manufacturer's Windows USB
   driver if Windows does not recognize the phone. On the phone, enable
   Developer options and USB debugging, connect a USB data cable, then accept
   the computer authorization prompt (unlock the phone if needed).
2. From the project root, run `flutter doctor` and `flutter doctor
   --android-licenses`; accept the Android SDK licenses. Confirm the phone is
   listed by `flutter devices`.
3. Start the API from `server\` with `npm start`. It listens on port 5000 by
   default. Keep the computer and phone on the same private Wi-Fi network.
4. If Windows Firewall blocks access, add a narrowly scoped inbound rule from
   an elevated PowerShell window on a trusted Private network:

   ```powershell
   New-NetFirewallRule -DisplayName "Mahar Dairy API (Private LAN)" `
     -Direction Inbound -Protocol TCP -LocalPort 5000 -Action Allow `
     -Profile Private -RemoteAddress LocalSubnet
   ```

   Remove that rule when no longer needed with
   `Remove-NetFirewallRule -DisplayName "Mahar Dairy API (Private LAN)"`.
   Do not expose the development API port to Public networks or the internet.
5. From the project root, install/resolve dependencies and run the app with the
   computer's current LAN address:

   ```powershell
   flutter pub get
   flutter devices
   flutter run -d <device-id> --dart-define=API_BASE_URL=http://192.168.1.100:5000
   ```

   Replace the example address and device id with the values for your setup.
   The integrated Node API invokes the Python model, so the Flutter app does
   not need a separate AI service URL.
6. In VS Code, select the USB phone from the device selector in the status bar,
   open Run and Debug, and press F5. Flutter's hot reload and hot restart are
   available while the debug session is active. For a reliable physical-device
   launch, add the same `--dart-define=API_BASE_URL=...` to your selected Dart
   launch configuration's `toolArgs`, updating the LAN address when it changes.

The Android project uses application id `com.mahar.dairy`, minimum SDK 23
(Android 6.0), compile SDK 36, and the Flutter-configured target SDK (35 with
the current Flutter 3.29 toolchain). It uses Android Gradle Plugin 8.10.1,
Gradle 8.11.1, and NDK 27.0.12077973 to meet the AndroidX/plugin requirements.
Install that NDK revision from Android Studio's SDK Manager if it is missing or
incomplete. `INTERNET` is declared in the main manifest, and HTTP cleartext is
allowed only by the debug manifest.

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
flutter doctor
flutter devices
flutter pub get
flutter test
flutter analyze
flutter build apk --debug
```

`flutter devices` must show the USB phone before `flutter run -d <device-id>`
can install or launch on physical hardware. Use the resulting APK at
`build\app\outputs\flutter-apk\app-debug.apk` for a manual install if needed.
