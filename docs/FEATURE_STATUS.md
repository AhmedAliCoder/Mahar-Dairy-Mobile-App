# Feature status

Audited 2026-10-19 against the canonical `server/` API. The deprecated
`backend/` tree is not considered a supported runtime.

| Feature | Frontend | Backend | Database | Evidence / remaining work | Status |
|---|---|---|---|---|---|
| Registration and login | Forms call the REST API; secure local token storage | bcrypt password hashes, JWT, auth rate limit | users table and uniqueness indexes | API mocked tests pass; live database is not configured | Implemented but not fully verified |
| Email verification and password reset | Verification/reset screens and API calls | Code issue/verify/reset routes; SMTP optional | Hashed, expiring email codes | SMTP delivery and live DB not verified | Implemented but not fully verified |
| Logout/session revocation | Flutter requests remote revocation, then always clears local credentials | Authenticated logout endpoint revokes the current token; refresh-token rotation is not implemented | Hashed token revocation table with expiry index | Mocked API tests cover revoked tokens on required and optional auth paths; live database is not configured | Partially implemented |
| Owner/Admin authorization | Owner navigation and user/animal administration screens | Signed `admin` role checked on privileged endpoints | `users.role` constrained to `user`/`admin` | Owner seed CLI; no public role escalation | Implemented but not fully verified |
| Seller/Buyer role distinction | Shared User UI | Public registrations create `user`; no separate seller/buyer authorization | No separate seller/buyer roles | UI intent is not enforceable as a distinct role | Missing |
| Animal listing and media | Add form, listing/detail screens, search/filter, four-extra-image selection | Create, list, read, edit, submit, moderate, delete; MIME and signature validation | animals and animal_media; ownership and media constraints | Local disk storage only; live PostgreSQL and device upload not verified | Implemented but not fully verified |
| Listing lifecycle | Seller listing and admin moderation screens; status and prediction details shown | draft, pending, approved, rejected, suspended, reserved, sold, closed | Animals and media; migration 010 adds AI metadata and reserved status | Mocked API tests; live PostgreSQL and uploads remain unverified | Implemented but not fully verified |
| Admin dashboard | Counts rendered from authenticated API, with retry/error state | Protected aggregates for users, animals, orders, demo payments, collections, and bids | Queries users, animals, orders, payments, and bids | Counts/API mocks tested; no revenue or payout accounting | Implemented but not fully verified |
| Auction bid history and bidding | Bid history, submission, and seller auction actions | Auth required for submissions; row lock; owner/status/time/increment checks | bids table and index in migration 003 | Mocked tests cover auth, starting price and increment; live DB unverified | Implemented but not fully verified |
| Auction completion/winner selection | Expiry status, seller settlement, winner payment flow | Background finalizer settles expired auctions, selects highest valid bid, creates pending order, or closes unsold listing | Orders link auction animal and winner; payment created at checkout | Finalizer and seller-auction tests; live DB/scheduler operation unverified | Implemented but not fully verified |
| Direct purchase, orders, demo payments | Checkout, order history/status, demo payment flow, payment history | Fixed-price checkout, order state transitions, JazzCash/Easypaisa demo simulation, COD collection recording | Orders in migration 006; demo-only payment ledger in migration 011 | Demo-only; no real processor, payouts, or live multi-account/device test | Implemented but not fully verified |
| Chat, complaints, notifications | Chat and persisted notification screens/entry points | Authenticated chat and notification routes; order, bid, auction, and payment events notify users | Messaging/notification tables in migration 005 | API and device/realtime delivery not fully tested; complaint workflow absent | Partially implemented |
| Price or health ML | Listing form requests and displays model estimates | Authenticated price and health prediction endpoints | Optional prediction metadata stored on animals in migration 010 | Model availability and predictions require configured model service; health/price estimates are advisory | Implemented but not fully verified |
| Firebase runtime integration | None found in app source/manifests | None | None | Migration guidance remains in README for historical accounts | Complete and verified |
| PostgreSQL production operation | API clients target configured URL | TLS certificate validation enabled | Versioned migrations 001–003 | No `server/.env`/database URL in this worktree; migration not run against Neon | Blocked |

## Frontend behavior for unsupported workflows

The order and payment UI uses canonical authenticated API routes. Demo payment
flows are explicitly labeled and never collect banking credentials. Payout,
complaint, and ratings workflows remain unavailable.

## Security and privacy notes

- Registration does not accept a role from the client; Owner/Admin seeding is a
  separate CLI operation.
- Admin-only routes authenticate and authorize on the server.
- Password-reset and verification codes are stored hashed and expire.
- Access tokens are signed JWTs; logout revokes the current token server-side and
  clears local storage. Other active sessions remain valid until expiry.
- Uploaded media is stored on the API server's local filesystem. Production
  object storage and retention/cleanup policy are unconfigured.
- Public animal/bid responses should not reveal user UUIDs or bidder names;
  private listing media is authorized by owner/admin before serving.
- API CORS is currently permissive and should be restricted to trusted web
  origins before enabling browser access in a public production deployment.
