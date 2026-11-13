# Feature status

Audited 2026-10-19 against the canonical `server/` API. The deprecated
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
| Auction bid history and bidding | Bid history and bid submission on auction detail | Auth required for submissions; row lock; owner/status/time/increment checks | bids table and index in migration 003 | Mocked tests cover auth, starting price and increment; live DB unverified | Implemented but not fully verified |
| Auction completion/winner selection | No completed-auction workflow | No close/finalize job or winner-order workflow | No auction result/order relationship | Bids alone do not settle an auction | Missing |
| Direct purchase and orders | Fixed-price checkout and existing auction settlement | Buyer-scoped order endpoints with locked listing/bid validation | Existing orders migration | Online checkout uses demo-payment API; auction settlement remains available | Implemented but not fully verified |
| Demo payments | JazzCash Demo, Easypaisa Demo, COD, payment history, admin payment management | Authenticated create/retry/simulate/history/admin/COD-collection routes | Additive migration 010; separate payment status and transaction records | No provider integration or money transfer; commission currently zero | Implemented but not fully verified |
| Payouts and refunds | No UI | No payout/refund endpoint | No payout/refund ledger | Not part of simulated payment flow | Missing |
| Chat, complaints, notifications | Unavailable notices; no sample records shown | No canonical routes | No canonical tables | Do not use legacy API as a production substitute | Missing |
| Animal price prediction | Debounced Add Animal estimate; displayed on cards/details | Authenticated endpoint invokes the saved scikit-learn model | Nullable prediction, model version, and timestamp stored with animal | Trained categories are limited; runtime needs Python/model artifacts; live DB not verified | Implemented, requires deployment setup |
| Animal health prediction | Debounced Add Animal estimate; displayed separately on cards/details | Authenticated endpoint invokes the existing saved health classifier | Nullable classification, model probability, model version, and timestamp stored separately from seller health | Trained classes/categories are limited; estimate is not veterinary advice; live DB not verified | Implemented, requires deployment setup |
| Firebase runtime integration | None found in app source/manifests | None | None | Migration guidance remains in README for historical accounts | Complete and verified |
| PostgreSQL production operation | API clients target configured URL | TLS certificate validation enabled | Versioned migrations 001–003 | No `server/.env`/database URL in this worktree; migration not run against Neon | Blocked |

## Frontend behavior for unsupported workflows

Order, chat, and notification entry points explain that their server workflows
are unavailable instead of showing demo records. Settings entries for missing
features are disabled. Chat, notifications, and ratings remain unavailable in
some frontend workflows.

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
