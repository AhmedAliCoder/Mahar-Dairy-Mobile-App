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
| POST | `/api/auth/logout` | Yes | Revoke the current access token |
| GET | `/api/auth/me` | Yes | Read the authenticated profile |
| PATCH | `/api/users/me` | Yes | Update the authenticated profile |
| GET | `/api/users` | Admin | List users |
| DELETE | `/api/users/:id` | Admin | Delete a user |

Public registration always assigns the `user` role. Create the first Owner/Admin
with the protected `npm run seed:owner` CLI command.
Logout stores only a SHA-256 hash of the current token. Authenticated requests
check the revocation table, and expired revocation records are pruned on logout.

## Admin reporting

| Method | Path | Auth | Result |
|---|---|---|---|
| GET | `/api/admin/stats` | Admin | `{ users: { total }, animals: { total, pending, approved } }` |

The response also includes `orders` counts (`total`, `pending`, `paid`,
`completed`), `payments` aggregates (`demo`, `paid`, `amount`), and
`auctions: { bids }`. `amount` sums recorded demo/COD collections; it is not
revenue or a payout balance.

## Animals

| Method | Path | Auth | Purpose |
|---|---|---|---|
| GET | `/api/animals` | Optional | Public approved listings; admins can filter status |
| GET | `/api/animals?mine=true` | Yes | Authenticated user's listings |
| GET | `/api/animals/:id` | Optional | Approved detail; owner/admin may read private listing |
| POST | `/api/animals` | Yes | Create listing with main image, optional images/video |
| PUT | `/api/animals/:id` | Owner/Admin | Edit according to listing status and ownership |
| POST | `/api/animals/:id/submit` | Owner | Submit eligible draft/rejected listing |
| POST | `/api/animals/:id/moderate` | Admin | Approve, reject, or suspend |
| POST | `/api/animals/price-prediction` | Yes | Request an animal price estimate |
| POST | `/api/animals/health-prediction` | Yes | Request an animal health estimate |
| DELETE | `/api/animals/:id` | Owner/Admin | Delete eligible listing |

List parameters include `type`, `saleType`, `city`, `search`, `status` (admin),
`limit` (1–200), and `offset`. Public listing responses are restricted to
approved records. Upload fields are `mainImage` (required), `extraImages` (up
to four), and `video` (optional).

Prediction requests accept the listing's animal type, breed, age, weight,
location, and optional `requestId`. Responses include `requestId`, the
prediction, model version, and timestamp. Include the returned prediction
metadata when creating a listing to persist it; predictions are advisory and
are not a substitute for veterinary assessment.

## Auction bids

| Method | Path | Auth | Purpose |
|---|---|---|---|
| GET | `/api/animals/:id/bids` | Optional | Read bid history for approved listing, owner, or admin |
| POST | `/api/animals/:id/bids` | Yes | Place `{ "amount": 123.45 }` bid |

The API checks auction type, approval status, end time, self-bidding, and
minimum increment while holding a PostgreSQL row lock. Auction finalization,
winner selection/order creation run automatically after expiry, with seller or
admin settlement also supported. A valid winning bid creates a pending order;
an auction without valid bids is closed as unsold. Bids are selected by amount
descending then creation time. Public bid history masks bidder identity; an
admin or the bidder may see their own bidder identity.

## Orders and payments

| Method | Path | Auth | Purpose |
|---|---|---|---|
| GET | `/api/orders` | Yes | List orders involving the user; admin may list all |
| GET | `/api/orders/:id` | Buyer/Seller/Admin | Read an order |
| POST | `/api/orders` | Yes | Create a fixed-price COD order |
| POST | `/api/orders/from-auction` | Winner/Seller/Admin | Settle an auction into an order |
| PATCH | `/api/orders/:id/status` | Role-dependent | Cancel, ship, complete, or return an order |
| GET | `/api/payments/quote?animalId=:id` | Yes | Get a fixed-price quote |
| POST | `/api/payments/create` | Yes | Create/retry a payment, using `animalId` or `orderId` |
| POST | `/api/payments/:id/simulate-success` | Buyer | Simulate successful demo payment |
| POST | `/api/payments/:id/simulate-failure` | Buyer | Simulate failed demo payment |
| GET | `/api/payments` or `/api/payments/my-payments` | Yes | List payments involving the user |
| GET | `/api/payments/:id` | Buyer/Seller/Admin | Read a payment |
| GET | `/api/admin/payments` | Admin | Filter/list payments |
| PATCH | `/api/admin/payments/:id/cod-collected` | Admin | Record offline COD collection |

`/api/payments/create` accepts `method` (`jazzcash_demo`, `easypaisa_demo`, or
`cod`) and either `animalId` or `orderId`. New animal orders also require
shipping name, phone, city, and address. Demo-success/failure endpoints only
simulate outcomes: no real money moves and no bank credentials are collected.
Successful demo payment marks the order paid and listing sold. Cancellation
restores fixed-price listings to approved and closes auction listings.

## Notifications and operational limitations

- Notifications and chat endpoints are registered; they require authentication.
- No payout, dispute, or complaint workflow is implemented.
- Media URLs reference local API-server disk storage; configure durable storage
  and a public base URL before production.
- Access tokens last seven days by default. Logout revokes the current token;
  refresh-token rotation and revoking all of a user's other sessions are not
  implemented.
- Demo payment methods must not be presented as live payment integrations.
- See `server/.env.example` for variable names and `README.md` for setup.
