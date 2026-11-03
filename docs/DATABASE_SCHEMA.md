# Database schema and migrations

PostgreSQL is accessed through the `pg` connection pool in `server/src/db.js`.
TLS certificate verification is enabled. Migrations are applied from
`server/db/migrations/` in lexical order using `npm run migrate` from `server/`.
The runner records checksums, takes an advisory lock, and runs each migration
transactionally.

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
Indexes support owner history, approved marketplace filters, and moderation
queues.

### `animal_media` — migration 002

Stores listing media type, local storage path, position, and timestamp. It
cascades when the listing is deleted, permits at most one main image and one
video, and stores image/video binaries outside PostgreSQL in local server
storage.

### `bids` — migration 003

References animal and bidder; positive amount and timestamp are stored for
history. The index orders bids by listing, amount descending, and creation time.
The API calculates the increment from the current highest bid and serializes
concurrent bids by locking the animal row in a transaction.

### `notifications`, `conversations`, and `messages` — migration 005

Notifications belong to a recipient and store type, title, body, related entity,
read state, and creation time. Conversations are unique by participant pair and
animal context. Messages reference a conversation and sender and store a body,
creation time, and read timestamp. User-scoped indexes support inbox and unread
queries.

### `orders` — migration 006

Stores order records and status for the supported order endpoints. Payment and
payout ledgers are not part of this migration.

### `animal_purchases` and `purchase_offers` — migration 008

Offers reference a pending animal, seller, and Admin; status constraints track
pending, accepted, rejected, completed, or cancelled states and response/
completion timestamps. A partial unique index prevents multiple active offers
for one animal. Confirmed purchases reference a unique animal and offer and
record the agreed amount and confirmation time. Purchase confirmation remains
separate from payment.

Migration 007 adds calf details to animal listings.

## Bootstrap snapshot

`server/db/schema.sql` mirrors the current migrations for manual inspection. Use
the migration runner for normal setup; do not manually run the snapshot against
an already-migrated database.

## Constraints and remaining integrity work

- API auction bidding serializes requests on the animal row inside a transaction.
- Active offers and confirmed purchases are constrained to prevent duplicate
  settlement; payment, payout, and dispute ledgers are not implemented.
- No live database was configured for this audit; migrations and constraints
  were not verified against Neon.
