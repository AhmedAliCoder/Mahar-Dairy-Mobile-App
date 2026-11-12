# Mahar Dairy Farm Project Audit

**Audited:** 2026-10-19

> The current audit supersedes earlier statements below where test counts or
> canonical API coverage differ. The active API now includes animal listings,
> moderation, admin dashboard counts, and transactional auction bidding.

## Executive summary

The repository contains a mature Flutter UI prototype, a newer Node.js API
focused on account/authentication flows, and a separate older Node.js API with
animal, auction, order, and complaint endpoints. The root README documents
`server/` as the API to run, so it is treated as the canonical backend. The two
backend trees currently have incompatible schemas, route conventions, and role
models; they must not be treated as interchangeable.

The Flutter app and documented API now use a consistent authentication
contract, including secure token storage and current-user session validation.
The canonical API supports animal listings, moderation, and bidding. Orders,
payments, chat, notifications, and complaints are not yet supported end to end.
PostgreSQL connectivity remains unverified because no Neon connection is
configured in this worktree.

## Current architecture

### Flutter

- 132 Dart files under `lib/`.
- `main.dart` boots a Material app and installs Provider `UserProvider` and
  `AnimalProvider`.
- Navigation is split into Admin and User shells, with named routes in
  `my_routes.dart` and a splash-screen redirect.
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
  password-reset flows, current-user/profile operations, admin dashboard
  counts, admin user listing/deletion, animal/media workflows, and auction
  bids. Run it from `server/` with `npm start` (entry point: `src/index.js`).
- Versioned migrations define users/email codes, animals/media, and bids. The
  Node migration runner uses a PostgreSQL advisory lock, runs each migration in
  a transaction, and rejects changed checksums for applied files.
- `server/scripts/seed-owner.js` is a protected CLI bootstrap; duplicate email
  or username causes no account change and a non-zero result. Public
  registration always creates a `user`.
- **Deprecated feature source:** `backend/`, a CommonJS Express implementation
  with animal/media, bidding, user, order, complaint, and admin routes. Its
  schema also includes cart, chat, notifications, and password-reset tables.
  Its README warns not to run it because its optional anonymous mode trusts
  client-supplied ownership and its schema has conflicting appended SQL.
  It remains an inventory/source for careful porting, not a second supported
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
  HTTP repository use the canonical listing, media, moderation, and bidding
  endpoints. Orders/chat/notification UI is not yet connected to supported
  API endpoints.
- **Tests:** Flutter unit/widget tests and canonical API tests cover animal
  validation, authentication, uploads, migrations, dashboard authorization,
  and auction bids. No PostgreSQL integration test or complete end-to-end
  workflow test is configured.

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
| PostgreSQL | Partial | Auth, animal/media, and bid schemas are versioned; no Neon URL is configured, so no live migration or connection was verified. |
| Animal listings/media | Implemented at API contract level | Canonical API has listing, media upload, edit, submit, moderate, and delete routes. |
| Approval workflow | Implemented at API contract level | Canonical API supports private pending listings and admin moderation. |
| Auctions/bidding | Partial | Bids have a transactional route and schema; auction settlement and order creation are not implemented. |
| Admin dashboard | Partial | User and animal listing counts come from the admin API; sales/order metrics are not available yet. |
| Orders/payments | Missing | Entry points now show an unavailable notice; no canonical order/payment flow or provider exists. |
| Chat/notifications/complaints | Missing | Chat and notification entry points show an unavailable notice; no canonical routes/tables exist. |
| AI price prediction | Implemented at API/client contract level | Saved Random Forest artifacts are invoked through the canonical API and predictions are stored with each animal; model data provenance/accuracy and live DB behavior remain unverified. |
| Firebase removal | Complete for runtime dependencies | No Firebase packages or code found; migration guidance remains in docs. |
| Automated verification | Partial | Flutter/API tests cover key flows; no live PostgreSQL or full-device build is configured. |

## Current build and runtime checks

- `flutter analyze`: passed with no issues.
- `flutter test`: passed (29 tests), including theme preference persistence.
- `npm test` in `server/`: passed (46 tests, including dashboard authorization,
  bidding validation, and media access control); tests use a mocked pool.
- `npm audit --omit=dev` in `server/`: reported no known production dependency
  vulnerabilities at audit time.
- Live PostgreSQL/Neon connection and migrations remain unverified because
  `server/.env` and `DATABASE_URL` are not configured.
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
3. **Auctions and commerce:** implement auction finalization, inventory-safe
   orders, and accurately labelled payment behavior.
4. **Remaining marketplace workflows:** orders, complaints/evidence, notifications,
   favorites, and role-specific user management.
6. **AI model validation:** verify the recovered model's dataset provenance,
   independent accuracy, and supported categories before relying on estimates.
7. **Final verification/docs:** add API and workflow tests, configure a real
   PostgreSQL test environment, address lint findings, verify Android run, and
   document deployment/manual configuration.

## Phase 2 progress

The canonical API uses `server/src/index.js` (`npm start`). Its environment
checks validate PostgreSQL URL scheme, JWT secret length, server/SMTP ports,
and boolean SMTP settings. Migrations use advisory locking, per-migration
transactions, and checksums. Owner seeding uses bcrypt and refuses conflicting
accounts. Neon is not operationally verified: there is no `server/.env` or
`DATABASE_URL`.
