# Mahar Dairy Farm Project Audit

**Audited:** 2026-10-16

## Executive summary

The repository contains a mature Flutter UI prototype, a newer Node.js API
focused on account/authentication flows, and a separate older Node.js API with
animal, auction, order, and complaint endpoints. The root README documents
`server/` as the API to run, so it is treated as the canonical backend. The two
backend trees currently have incompatible schemas, route conventions, and role
models; they must not be treated as interchangeable.

The Flutter app and documented API now use a consistent authentication
contract, including secure token storage and current-user session validation.
The canonical API does not yet expose the marketplace routes in the Flutter
animal/auction UI. PostgreSQL connectivity remains unverified because no Neon
connection is configured in this worktree.

## Current architecture

### Flutter

- 132 Dart files under `lib/`.
- `main.dart` boots a Material app and installs Provider `UserProvider` and
  `AnimalProvider`.
- Navigation is split into Admin and User shells, with named routes in
  `myRoutes.dart` and a splash-screen redirect.
- UI is grouped mainly into `admin/`, `user/`, `animals/`, and
  `authentication/`; reusable widgets, themes, constants, and HTTP helpers live
  in `common/` and `utils/`.
- Authentication and animal code have models/repositories/services. The data
  API client is used for auth requests, and the utility HTTP helper supplies
  secure bearer headers to multipart requests.
- State management is Provider; `AnimalProvider` currently only tracks loading
  state, while `UserProvider` wraps a repository and logs/catches errors.

### Backend and PostgreSQL

- **Canonical:** `server/`, an ES-module Express API using
  `pg`, bcrypt, JWT, Nodemailer, Helmet, CORS, and rate limiting. Its API
  includes health/readiness, registration/login, email verification and
  password-reset flows, current-user/profile operations, and basic admin user
  listing/deletion. Run it from `server/` with `npm start` (entry point:
  `src/index.js`).
- `server/db/migrations/001_initial_schema.sql` defines only `users` and
  `email_codes`; it is an authentication schema, not the complete marketplace
  schema. The Node migration runner uses a PostgreSQL advisory lock, runs each
  migration in a transaction, and rejects changed checksums for applied files.
- `server/scripts/seed-owner.js` is a protected CLI bootstrap; duplicate email
  or username causes no account change and a non-zero result. Public
  registration always creates a `user`.
- **Deprecated feature source:** `backend/`, a CommonJS Express implementation
  with animal/media,
  bidding, user, order, complaint, and admin routes. Its schema also includes
  cart, chat, notifications, and password-reset tables. It uses different role
  assumptions. Its README now warns not to run it: its optional anonymous mode
  trusts client-supplied ownership, and its schema has conflicting appended
  SQL. It is an inventory/source for careful porting, not a second supported
  API.

## Existing screens and feature areas

- **Authentication:** login, signup, verification, forgot-password/reset
  screens, user model/provider, and API repositories exist. The canonical API
  supports registration, login, current user, profile patch, verification, and
  reset flows.
- **Owner/Admin UI:** the primary navigation now contains exactly Dashboard,
  Users, Animals, Auctions, and Settings. The Users screen reads the protected
  admin users endpoint. Orders remain accessible from Settings as a secondary
  screen.
- **Buyer/User UI:** home/dashboard, auctions, orders, chat, notifications, and
  settings screens exist, as do animal details, image slider, bid widgets, and
  add-animal UI.
- **Animal layer:** `AnimalModel`, add-animal service, media selection, and an
  HTTP repository exist. The separate legacy API implements animal listing,
  media upload, and bids; the canonical API does not.
- **Tests:** one Flutter widget test checks the splash screen. The canonical
  server has an auth test file. No PostgreSQL integration test or end-to-end
  workflow test was found.

## Authentication and role status

- The canonical API hashes passwords with bcrypt, signs JWTs, refuses client
  role selection at registration, and applies an admin-only check to user
  management endpoints.
- Its current roles are `user` and `admin`; the requested Owner/Seller/Buyer
  distinction is not implemented. The older backend has the same simplified
  role model.
- Login, registration, and verification use `/api/auth/*` through the same
  client. Access tokens are stored by `flutter_secure_storage`; old plaintext
  token preferences are removed. The splash flow verifies the token using
  `/api/auth/me` and gets the role from the server instead of trusting cached
  preferences. Authenticated 401 responses clear the local token. Log out
  clears the token locally; a token already copied off-device remains usable
  until its JWT expires (currently seven days).
- Profile reads/updates use `/api/auth/me` and `/api/users/me` with bearer auth.
- Auth and admin-role behavior pass the server's mocked-pool tests and the
  Flutter test/analyzer check; live Flutter-to-Neon verification is still
  blocked by absent database configuration.

## Firebase and configuration

- No Firebase SDK dependency, Firebase initialization, or Firebase API use was
  found in Dart or package manifests. The root README retains a Firebase
  account-migration note only.
- `server/.env.example` documents PostgreSQL, JWT, and optional SMTP settings;
  real credentials were not available or tested.
- Android emulator defaults to `10.0.2.2`; physical devices can configure
  `API_PHYSICAL_DEVICE_HOST` or use `API_BASE_URL`.

## Status by requirement

| Area | Status | Evidence / gap |
|---|---|---|
| Flutter UI and navigation | Partial | Owner shell has Dashboard, Users, Animals, Auctions, Settings; Orders moved to Settings. Other feature screens are not yet verified end to end. |
| Authentication | Implemented at API/client contract level | bcrypt/JWT server auth and protected Owner role; Flutter uses `/api/auth/*`, secure token storage, server-validated session restore, logout and 401 clearing. Live database-backed verification remains blocked. |
| Role management | Partial | `admin` is the protected Owner role. Public registration always creates `user`; a User can be buyer/seller without a separate seller role. |
| PostgreSQL | Partial | Auth-only schema and readiness check exist; marketplace tables are not in canonical migrations. No Neon URL is configured, so no real connection/migration was attempted. |
| Animal listings/media | Partial | UI/model/repository plus legacy API/schema exist; canonical API has no animal routes. |
| Approval workflow | Partial | Legacy animal schema/routes include moderation fields; not available in canonical API. |
| Auctions/bidding | Partial | Legacy schema and transactional bid route exist; canonical API has no auction/bid routes. |
| Orders/payments | Partial | Screens and legacy order route/schema exist; no canonical order/payment flow or provider. |
| Chat/notifications/complaints | Partial | UI and legacy tables/routes exist; these are not connected to the canonical API. |
| AI price/health prediction | Missing | No model, dataset, or inference service found. |
| Firebase removal | Complete for runtime dependencies | No Firebase packages or code found; migration guidance remains in docs. |
| Automated verification | Partial | Flutter widget test and four canonical API tests pass; static analysis reports three existing info-level lints. |

## Build and runtime checks

- `flutter test`: passed (1 widget test, rerun after auth/navigation edits).
- `flutter analyze`: exited non-zero with three info-level findings:
  - private type in a public API in `lib/admin/screen/admin_dashboard_screen.dart`;
  - `print` calls in `lib/admin/screen/admin_dashboard_screen.dart` and
    `lib/admin/screen/admin_home_screen/admin_home_screen.dart`.
- After `npm ci`, all four canonical API tests pass, including registration
  role-spoof rejection, hashed passwords, JWT profile access, admin permission
  denial, and migration idempotency/checksum coverage. They use a mocked pool,
  not a real PostgreSQL/Neon instance.
- `server/.env` is absent and `DATABASE_URL` is unset. To configure manually,
  create a Neon project, copy its PostgreSQL URL into `server/.env`, generate
  a 32-byte JWT secret with the command in the root README, and run
  `npm run migrate` from `server/`. No credentials have been fabricated.
- No Flutter compilation/build for a target device was performed.

## Prioritized implementation checklist

1. **Backend foundation:** keep `server/` canonical and verify migrations and
   readiness against a configured Neon instance. The deprecated `backend/`
   feature source is inventoried for safe porting.
2. **Authentication integration:** test the Flutter secure-storage/session
   flow against a live API/PostgreSQL account once Neon is configured.
3. **Canonical animal workflow:** migrate only the reviewed animal/media and
   moderation behavior into `server/`; connect Flutter and verify pending
   seller listings remain private.
4. **Auctions and commerce:** implement validated transactional bidding,
   finalization, inventory-safe orders, and accurately labelled payment
   behavior; connect UI flows.
5. **Remaining marketplace workflows:** complaints/evidence, notifications,
   favorites, and role-specific user management.
6. **AI modules:** only add predictions after obtaining documented data and
   measuring model performance; otherwise expose an honest not-trained state.
7. **Final verification/docs:** add API and workflow tests, configure a real
   PostgreSQL test environment, address lint findings, verify Android run, and
   document deployment/manual configuration.

## Phase 2 progress

The canonical API uses `server/src/index.js` (`npm start`). Its environment
checks validate PostgreSQL URL scheme, JWT secret length, server/SMTP ports,
and boolean SMTP settings. Initial migration covers authentication only; it
uses advisory locking, per-migration transactions, and checksums. Owner seeding
uses bcrypt and refuses conflicting accounts. Neon is not operationally
verified: there is no `server/.env` or `DATABASE_URL`.
