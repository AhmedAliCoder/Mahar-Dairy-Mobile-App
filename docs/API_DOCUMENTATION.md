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
| POST | `/api/animals` | Yes | Create listing with main image, optional images/video |
| PUT | `/api/animals/:id` | Owner/Admin | Edit according to listing status and ownership |
| POST | `/api/animals/:id/submit` | Owner | Submit eligible draft/rejected listing |
| POST | `/api/animals/:id/moderate` | Admin | Approve, reject, or suspend |
| DELETE | `/api/animals/:id` | Owner/Admin | Delete eligible listing |

List parameters include `type`, `saleType`, `city`, `search`, `status` (admin),
`limit` (1–200), and `offset`. Public listing responses are restricted to
approved records. Upload fields are `mainImage` (required), `extraImages` (up
to four), and `video` (optional).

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

For an auction with bids, the minimum next bid adds PKR 2,000 below PKR 50,000,
PKR 5,000 from PKR 50,000, PKR 10,000 from PKR 200,000, or PKR 20,000 from
PKR 500,000. For the first bid, the starting price is the minimum.

## Admin purchase offers

| Method | Path | Auth | Purpose |
|---|---|---|---|
| POST | `/api/purchase-offers` | Admin | Offer the seller's listed asking price for a pending animal |
| GET | `/api/purchase-offers/:id` | Admin or offer seller | Read offer and animal details |
| POST | `/api/purchase-offers/:id/respond` | Offer seller | Accept or reject `{ "action": "accept" }` / `{ "action": "reject" }` |
| POST | `/api/purchase-offers/:id/confirm` | Admin | Confirm an accepted offer and record the purchase |

Offer acceptance does not complete the purchase or represent payment.
Confirmation records the transaction and marks the animal sold. Pending offers
prevent conflicting active offers; row locks and database constraints protect
the listing and transaction state.

## Chat and notifications

| Method | Path | Auth | Purpose |
|---|---|---|---|
| GET | `/api/chats` | Yes | List authorized conversations and unread counts |
| POST | `/api/chats` | Yes | Get or create a conversation by animal or user |
| GET | `/api/chats/:id/messages` | Conversation member | Read messages and mark incoming messages read |
| POST | `/api/chats/:id/messages` | Conversation member | Send a text message |
| GET | `/api/notifications` | Yes | Read recipient notifications and unread count |
| GET | `/api/notifications/unread-count` | Yes | Read unread notification count |
| PATCH | `/api/notifications/read-all` | Yes | Mark recipient notifications read |
| PATCH | `/api/notifications/:id/read` | Yes | Mark one recipient notification read |
| DELETE | `/api/notifications/:id` | Yes | Delete one recipient notification |

Animal-specific conversations are unique for the animal and participant pair.
Flutter polls chat messages; no separate paid real-time service is required.
Notifications are persisted and link to their related animal, offer, or
conversation.

## Operational limitations

- Payment, payout, complaint, prediction, and auction-finalization workflows are
  not implemented in the canonical API.
- Media URLs reference local API-server disk storage; configure durable storage
  and a public base URL before production.
- Access tokens last seven days by default; server-side logout/revocation and
  refresh-token rotation are not implemented.
- See `server/.env.example` for variable names and `README.md` for setup.
