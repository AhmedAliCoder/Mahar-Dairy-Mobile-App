# Canonical API

The supported API is the ES-module Express app in `server/`, listening on port
5000 by default. JSON errors use `{ "error": "..." }`; authenticated requests
send `Authorization: Bearer <access-token>`. Do not run the deprecated
`backend/` API as a substitute.

## Health

| Method | Path | Auth | Result |
|---|---|---|---|
| GET | `/api/health` | No | Application liveness |
| GET | `/api/health/ready` | No | PostgreSQL readiness |

## Authentication and profiles

| Method | Path | Auth | Purpose |
|---|---|---|---|
| POST | `/api/auth/register` | No | Register a regular user |
| POST | `/api/auth/login` | No | Verify credentials and issue access token |
| POST | `/api/auth/verify-email` | No | Verify an email code |
| POST | `/api/auth/resend-verification` | No | Resend a verification code |
| POST | `/api/auth/forgot-password` | No | Request a password-reset code |
| POST | `/api/auth/reset-password` | No | Replace password using a valid code |
| GET | `/api/auth/me` | Yes | Read the authenticated profile |
| PATCH | `/api/users/me` | Yes | Update the authenticated profile |
| GET | `/api/users` | Admin | List users |
| DELETE | `/api/users/:id` | Admin | Delete a user |

Public registration always assigns the `user` role. Create the first Owner/Admin
with the protected `npm run seed:owner` CLI command.

## Admin reporting

| Method | Path | Auth | Result |
|---|---|---|---|
| GET | `/api/admin/stats` | Admin | `{ users: { total }, animals: { total, pending, approved } }` |

Counts are database aggregates, not transaction, revenue, or payment reports.

## Animals

| Method | Path | Auth | Purpose |
|---|---|---|---|
| GET | `/api/animals` | Optional | Public approved listings; admins can filter status |
| GET | `/api/animals?mine=true` | Yes | Authenticated user's listings |
| GET | `/api/animals/:id` | Optional | Approved detail; owner/admin may read private listing |
| POST | `/api/animals/price-prediction` | Yes | Estimate `{ animalType, breed, age, weight, location }` with the trained model |
| POST | `/api/animals` | Yes | Create listing with main image, optional images/video |
| PUT | `/api/animals/:id` | Owner/Admin | Edit according to listing status and ownership |
| POST | `/api/animals/:id/submit` | Owner | Submit eligible draft/rejected listing |
| POST | `/api/animals/:id/moderate` | Admin | Approve, reject, or suspend |
| DELETE | `/api/animals/:id` | Owner/Admin | Delete eligible listing |

List parameters include `type`, `saleType`, `city`, `search`, `status` (admin),
`limit` (1–200), and `offset`. Public listing responses are restricted to
approved records. Upload fields are `mainImage` (required), `extraImages` (up
to four), and `video` (optional).

Price-prediction responses include `aiPredictedPrice`, `aiModelVersion`, and
`aiPredictionDate`. The model only supports its saved animal-type, breed, and
location categories; unsupported values return a validation error. Listing
creation recalculates and persists a supported prediction independently of
seller asking/start price.

## Auction bids

| Method | Path | Auth | Purpose |
|---|---|---|---|
| GET | `/api/animals/:id/bids` | Optional | Read bid history for approved listing, owner, or admin |
| POST | `/api/animals/:id/bids` | Yes | Place `{ "amount": 123.45 }` bid |

The API checks auction type, approval status, end time, self-bidding, and
minimum increment while holding a PostgreSQL row lock. Auction finalization,
winner selection/order creation, and idempotency keys are not implemented.
Public bid history masks bidder identity; an admin or the bidder may see their
own bidder identity.

## Operational limitations

- No order, payment, payout, complaint, chat, or notification endpoints are
  currently registered in the canonical API.
- Media URLs reference local API-server disk storage; configure durable storage
  and a public base URL before production.
- Access tokens last seven days by default; server-side logout/revocation and
  refresh-token rotation are not implemented.
- See `server/.env.example` for variable names and `README.md` for setup.
