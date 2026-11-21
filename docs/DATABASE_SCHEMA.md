# Database schema and migrations

PostgreSQL is accessed through the `pg` connection pool in `server/src/db.js`.
TLS certificate verification is enabled. Migrations are applied from
`server/db/migrations/` in lexical order using `npm run migrate` from `server/`.
The runner records checksums, takes an advisory lock, and runs each migration
transactionally.

`npm run dev` does not apply migrations automatically. Run `npm run migrate`
explicitly after reviewing `schema_migrations` and confirming that the local
migration files match the target database. Set `RUN_MIGRATIONS_ON_START=true`
only when automatic development startup migrations are intended. Existing
databases with migration-history drift must be reconciled before applying
pending local migrations; do not mark a migration as applied based only on
objects with matching names.

## Tables

### `users` — migration 001

Stores account profile, password hash, role (`user` or `admin`), email
verification flag, and timestamps. Case-insensitive unique indexes protect
email and username. Passwords are bcrypt hashes, never plaintext.

### `email_codes` — migration 001

Stores hashed verification/reset codes, purpose, expiry, and consumption
timestamp. Rows reference users with cascade deletion; a partial index covers
unconsumed codes.

### `animals` — migration 002

References the listing owner and reviewer. Checks animal type, sale type,
positive sale prices, discount bounds, auction duration, and lifecycle status.
Migration 010 adds `reserved` to the lifecycle and stores optional price and
health prediction metadata. Indexes support owner history, approved
marketplace filters, and moderation queues.

### `animal_media` — migration 002

Stores listing media type, local storage path, position, and timestamp. It
cascades when the listing is deleted, permits at most one main image and one
video, and stores image/video binaries outside PostgreSQL in local server
storage.

### `bids` — migration 003

References animal and bidder; positive amount and timestamp are stored for
history. The index orders bids by listing, amount descending, and creation time.

### `orders` — migration 006

References animal, buyer, and seller, and stores the agreed amount, order
status, payment method, shipping details, and timestamps. Auction settlement
creates a pending order for the highest valid bid.

### `payments` — migration 011

References order, buyer, and seller. Stores method (`jazzcash_demo`,
`easypaisa_demo`, or `cod`), status, amount, commission, total, unique demo
transaction ID, and timestamps. `is_demo` is constrained to true; no real
payment credentials or processor data are stored. A partial unique index
allows only one pending payment per order.

### `revoked_access_tokens` — migration 009

Stores a SHA-256 hash of each logged-out access token and its expiry, never the
token itself. The API checks this table during authentication and removes
expired entries on subsequent logout requests; the primary key supports token
lookups and the expiry index supports cleanup.

## Bootstrap snapshot

`server/db/schema.sql` mirrors the current migrations for manual inspection. Use
the migration runner for normal setup; do not manually run the snapshot against
an already-migrated database.

## Constraints and remaining integrity work

- API auction bidding serializes requests on the animal row inside a transaction.
- Auction finalization locks expired listings and creates one pending winner
  order; cancelled auction orders are closed instead of being immediately
  resettled.
- Payment/order transitions are transactional. Payment amounts are checked
  against the order before a demo result is recorded.
- No payout, dispute, or complaint ledger exists.
- No live database was configured for this audit; migrations and constraints
  were not verified against Neon.
