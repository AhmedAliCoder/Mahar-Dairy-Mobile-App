# Feature status

Audited 2026-11-03 against the canonical `server/` API. The deprecated
`backend/` tree is not considered a supported runtime.

| Feature | Frontend | Backend | Database | Evidence / remaining work | Status |
|---|---|---|---|---|---|
| Registration and login | Forms call the REST API; secure local token storage | bcrypt password hashes, JWT, auth rate limit | users table and uniqueness indexes | API mocked tests pass; live database is not configured | Implemented but not fully verified |
| Email verification and password reset | Verification/reset screens and API calls | Code issue/verify/reset routes; SMTP optional | Hashed, expiring email codes | SMTP delivery and live DB not verified | Implemented but not fully verified |
| Logout/session revocation | Flutter removes the locally stored token | No logout/revocation endpoint or refresh-token rotation | No revocable session table | A copied access token remains valid until expiry (default 7 days) | Partially implemented |
| Owner/Admin authorization | Owner navigation and user/animal administration screens | Signed `admin` role checked on privileged endpoints | `users.role` constrained to `user`/`admin` | Owner seed CLI; no public role escalation | Implemented but not fully verified |
| Seller/Buyer role distinction | Shared User UI | Public registrations create `user`; no separate seller/buyer authorization | No separate seller/buyer roles | UI intent is not enforceable as a distinct role | Missing |
| Animal listing and media | Add form, listing/detail screens, search/filter, four-extra-image selection | Create, list, read, edit, submit, moderate, delete; MIME and signature validation | animals and animal_media; ownership and media constraints | Local disk storage only; live PostgreSQL and device upload not verified | Implemented but not fully verified |
| Listing lifecycle | Status shown in listing/admin flows | draft, pending, approved, rejected, suspended, sold, closed | Status check constraint | Approval permissions tested with mocked DB | Implemented but not fully verified |
| Admin dashboard | Counts rendered from authenticated API, with retry/error state | Protected aggregate counts for users and animals | Queries users and animals | Sales, orders, payments, and complaint metrics do not exist | Partially implemented |
| Auction bid history and bidding | Bid history, live minimum/suggested bid, custom amount validation, and auction countdown | Server-calculated fixed increment tiers; row lock; owner/status/time/minimum checks | bids table and index in migration 003; auction end timestamp on animals | Backend tests cover increment boundaries, invalid bids, and concurrent bids; live DB unverified | Implemented but not fully verified |
| Auction completion/winner selection | No completed-auction workflow | No close/finalize job or winner-order workflow | No auction result/order relationship | Bids alone do not settle an auction | Missing |
| Admin animal purchase offers | Pending-review screen shows Buy, animal details, asking price, and offer status; seller can accept/reject; Admin can confirm separately | Admin creates offers, seller-only response, Admin-only confirmation; transaction and listing state updated atomically | purchase_offers and animal_purchases in migration 008 | Backend tests cover offer lifecycle and authorization; live DB unverified | Implemented but not fully verified |
| Admin-seller chat | Admin opens the animal conversation from pending review; users access conversations and messages | Authorized animal-specific conversations, chronological text messages, read status, and recipient notifications; Flutter polls for new messages | conversations and messages in migration 005 | Backend tests cover conversation access, message reads/sends, and notifications; live DB unverified | Implemented but not fully verified |
| Notifications | Persisted notification list, unread state, mark-read/delete actions, and navigation to offers, chats, and animals | Recipient-scoped notification APIs and notifications from moderation, purchase offers, purchase confirmation, bids, and chat | notifications table and indexes in migration 005 | Backend tests cover list/read/delete and related workflow tests; live DB unverified | Implemented but not fully verified |
| Regular orders, payments, payouts, complaints | Existing order screens have partial API support; payment and complaint flows are unavailable | Order routes exist; payment, payout, and complaint workflows are not implemented | Orders in migration 006; no payment ledger or complaint tables | No payment provider or live database configured | Partially implemented |
| Price or health ML | No backed prediction flow | No prediction API or model service | No prediction history | No dataset or trained model found; no predictions are claimed | Missing |
| Firebase runtime integration | None found in app source/manifests | None | None | Migration guidance remains in README for historical accounts | Complete and verified |
| PostgreSQL production operation | API clients target configured URL | TLS certificate validation enabled | Versioned migrations 001–008 | No `server/.env`/database URL in this worktree; migration not run against Neon | Blocked |

## Frontend behavior for unsupported workflows

Payment, payout, complaint, auction settlement, and rating workflows remain
unavailable. The supported chat and notification screens use the canonical API
and do not rely on demo records.

## Security and privacy notes

- Registration does not accept a role from the client; Owner/Admin seeding is a
  separate CLI operation.
- Admin-only routes authenticate and authorize on the server.
- Password-reset and verification codes are stored hashed and expire.
- Access tokens are signed JWTs; logout currently clears only local storage.
- Uploaded media is stored on the API server's local filesystem. Production
  object storage and retention/cleanup policy are unconfigured.
- Public animal/bid responses should not reveal user UUIDs or bidder names;
  private listing media is authorized by owner/admin before serving.
- API CORS is currently permissive and should be restricted to trusted web
  origins before enabling browser access in a public production deployment.
