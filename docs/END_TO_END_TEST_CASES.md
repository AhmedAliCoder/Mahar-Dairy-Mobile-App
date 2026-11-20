# Mahar Dairy End-to-End Test Cases

**Run date:** 2026-11-20  
**Status meanings:** **PASS** = executed and met the stated expected result;
**FAIL** = executed/inspected and the expected capability is absent or the
observed schema contradicts it; **BLOCKED** = not safely executable in the
available environment. Mocked tests are identified separately and do not turn
a blocked live journey into a pass.

## Results

| ID | Feature | Expected behavior | Actual behavior / evidence | Result | Error details / required fix |
|---|---|---|---|---|---|
| TC-001 | Project/Git inspection | Identify worktree, branch, conflicts, duplicates, canonical directories | Started clean on `main`; no unmerged index entries. Embedded conflict markers found in README and preserved. Canonical `server/` and `ai trained model/` identified; legacy trees not run. | **PASS** | Resolve README conflict separately when authorized. |
| TC-002 | Backend regression suite | All server tests pass | `npm test` from `server/`: 132 passed, 0 failed. | **PASS** | Includes local Socket.IO tests; tests use mocks and do not prove live DB writes. |
| TC-003 | Flutter regression suite | All Flutter tests pass | `flutter test`: 66 passed. | **PASS** | Most API interactions are mocked. |
| TC-004 | Flutter static analysis | No analyzer errors/warnings | `flutter analyze`: no issues found. | **PASS** | None. |
| TC-005 | API liveness | `/api/health` returns healthy | Temporary in-process app returned HTTP 200 and `{"status":"ok"}`. | **PASS** | Did not invoke the migration-running entry point. |
| TC-006 | Database readiness | `/api/health/ready` can reach PostgreSQL | Temporary in-process app returned HTTP 200 and `{"status":"ready"}` against Neon. | **PASS** | Read-only `SELECT 1`; no writes. |
| TC-007 | Intended model files | Canonical trained artifacts load without retraining | `predict_price.py` loaded `price_model.pkl`, `health_model.pkl`, and `label_encoders.pkl` from `ai trained model/`; version `livestock-price-rf-1a75c66`. | **PASS** | No model file changed. |
| TC-008 | AI price/health inference | Valid inputs call model and return useful, fresh, correlated output | A synthetic Cow/Sahiwal request returned PKR 472,538.58, health `Good`, confidence 0.67, expected model version and request ID. | **PASS** | Not a saved listing or a clinical/market guarantee. |
| TC-009 | Unsupported model input | Unsupported breeds/types receive a meaningful validation error | Unsupported breed returned HTTP 422 with supported breeds. Sheep is accepted by listing validation but rejected by the model with HTTP 422; supported model types are Buffalo, Cow, and Goat. | **PASS** | Sheep listings cannot receive a model estimate; the estimate failure is explicit. |
| TC-010 | Authenticated API-to-model flow | Auth middleware, route, Python service, and response contract work together | Authenticated `/api/animals/price-prediction` returned HTTP 200; unsupported breed returned HTTP 422. Test token used only for this read-only route check. | **PASS** | Does not verify username/password login or client session persistence. |
| TC-011 | Android debug build | Compile a debug APK | Fresh `flutter build apk --debug` succeeded after the Socket.IO client change. NDK mismatch warning remains: plugins require 27.0.12077973, whose local directory lacks `source.properties`. | **PASS** | Install/runtime/device test remains blocked; Flutter Doctor also reports unaccepted Android licenses. |
| TC-012 | Current Neon record relationships | No orphaned references in existing rows | Read-only counts found zero orphan animals, bids, media, orders, payments, conversations, messages, or notifications; zero blank transaction IDs. | **PASS** | Snapshot only; no test transaction was created. |
| TC-013 | Reserved-animal lifecycle | Database permits `reserved` while a pending sale is paid | Deployed `animals_status_check` still excludes `reserved`. Code checks reservation/sale row updates, rolls back failed payment transitions, and rejects moderation of reserved listings. | **FAIL** | Database constraint still blocks commerce. Reconcile history and apply the reviewed candidate only on an authorized disposable branch. |
| TC-014 | Migration compatibility | Canonical migrations apply safely to configured Neon | Read-only catalog inspection found two DB `009` entries, DB `010_demo_payments` and `011_animal_health_predictions`; local `010_animal_ai_predictions` and `011_demo_payments` are unmatched although their target objects exist. | **BLOCKED** | Obtain deployed migration sources/checksums and reconcile on a disposable DB. Nothing was run; see `NEON_MIGRATION_RECONCILIATION.md`. |
| TC-015 | Register/login with seller, buyer, admin | Separate accounts authenticate and receive supported roles | No test accounts were created; existing accounts were not used for interactive login. Unit tests cover auth contracts only. | **BLOCKED** | Provide approved disposable accounts or isolated test DB. |
| TC-016 | Session persistence/logout/role navigation | Session restores and logout revokes; user/admin routes differ | Flutter and server tests cover mocked behavior, but no device/API account session was exercised. | **BLOCKED** | Requires authorized test accounts and device/app session. |
| TC-017 | Animal creation and media | Seller submits form/media; DB persists exact record and app displays it after restart | Not executed on a real account/device; live Neon has no test listing. | **BLOCKED** | Requires safe test account, migration-ready schema, upload test media, and device. |
| TC-018 | Listing edit/delete permissions | Owner can edit/delete only eligible listings | Route/unit coverage exists; no live owner/non-owner transaction performed. | **BLOCKED** | Verify on isolated test data after migration alignment. |
| TC-019 | Admin listing management | Admin reviews/approves/rejects/suspends and seller receives notification | Mocked API tests exist; no live listing or admin action was made. | **BLOCKED** | Requires separate seller/admin accounts and persistence checks. |
| TC-020 | Marketplace/search/filter | Buyers see only approved listings and filters return expected records | Public-listing API tests exist; no full Flutter-to-Neon browse journey was run. | **BLOCKED** | Requires test listings with known attributes. |
| TC-021 | Live auctions/bidding | Own-bid denial, increment boundaries, winner and concurrency consistency | Backend unit tests cover bid validation, increment tiers, self-bids, and concurrency; no live two-account bids were placed. | **BLOCKED** | Requires disposable auction data and simultaneous buyer sessions. |
| TC-022 | Auction settlement/order creation | Eligible winner/seller settlement is unique and persists correct buyer/seller | Mocked settlement tests exist; live database cannot currently accept `reserved`, and no order was created. | **BLOCKED** | Fix TC-013/014 before settlement test. |
| TC-023 | Demo payment lifecycle | Success/failure/COD, duplicate prevention, order status and admin history persist | API tests cover mocked transitions; live database had zero payments and no payment was attempted. | **BLOCKED** | Run only on an isolated test dataset after schema reconciliation. |
| TC-024 | Two-user chat | Messages persist, are private, readable after restart, and update unread state | Local Socket.IO integration passed with authenticated participants and a mock pool: incoming delivery without refresh, history retrieval, hidden-conversation denial, and revoked-token rejection. No live Neon message or physical-device chat was tested. | **BLOCKED** | Repeat the complete history/unread workflow on the disposable Neon branch with buyer/seller accounts, then on Android. |
| TC-025 | Push/realtime notification delivery | Bid/order/payment/message events reach device and tap navigates correctly | Server notification events are persisted and the Socket.IO hub emits foreground events; local chat notification delivery passed. No provider/token registration exists, and no global Flutter notification handler or OS push was verified. | **FAIL** | Configure the existing provider, implement token handling, foreground/tap behavior, and verify on a physical Android device; see `NOTIFICATION_TEST_REPORT.md`. |
| TC-026 | Physical Android workflow | USB device connects to API and completes upload/bid/chat/payment flow | Fresh debug APK built. `flutter devices` found Windows, Chrome, Edge only. NDK 26.3 builds with a warning because NDK 27 is incomplete; Android licenses are not fully accepted. | **BLOCKED** | Connect the Moto G41 and use `API_BASE_URL` with the computer's reachable LAN address. Repair/install NDK 27 after license approval. |
| TC-027 | Prediction persistence/display | Saved listing stores prediction metadata and renders it after restart | Model API succeeds and schema columns exist, but no listing write or restart was performed. | **BLOCKED** | Verify using an isolated test listing after migration reconciliation. |

## Final acceptance-case tally

The 27 acceptance cases above are tallied separately from the individual
automated test-runner subtests:

- **Passed:** 12.
- **Failed:** 2 (reserved-status schema; actual push/realtime delivery).
- **Blocked:** 13.

Automated runner totals are **198 passed** (132 backend + 66 Flutter), with
zero failed runner tests. The backend total includes four local Socket.IO
integration tests using a mock pool. Those numbers do not include the
acceptance-case matrix or claim a full end-to-end pass.

## Reproduction steps for remaining failures

1. **Reserved status / migration mismatch**
   - See the complete catalog comparison and candidate status migration in
     [NEON_MIGRATION_RECONCILIATION.md](./NEON_MIGRATION_RECONCILIATION.md).
   - Obtain deployed migration SQL/checksums and reconcile on a disposable
     branch before running `npm run dev` or `npm run migrate`.
2. **Push delivery**
   - The server Socket.IO foreground path and local message test now exist.
     No FCM/provider dependency or token configuration is in the workspace.
   - Add the provider's local client/configuration and device-token flow, then
     test push and tap routing on a physical device.
3. **Physical Android**
   - Connect a USB-debugging-enabled phone, confirm it appears in `flutter
     devices`, then repeat auth, image/video upload, prediction, bid, chat,
     notification, and demo payment cases.
4. **Listing/prediction/payment persistence**
   - Use isolated test accounts/data only after TC-013/014 are resolved. Query
     the resulting rows and verify the corresponding screens after app restart.
