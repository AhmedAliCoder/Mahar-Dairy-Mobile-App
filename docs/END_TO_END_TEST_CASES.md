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
| TC-002 | Backend regression suite | All server tests pass | `npm test` from `server/`: 138 passed, 0 failed. | **PASS** | Includes migration-startup policy, soft-deletion, local Socket.IO, and payment/status tests; mocks do not prove live DB writes. |
| TC-003 | Flutter regression suite | All Flutter tests pass | `flutter test`: 67 passed. | **PASS** | Most API interactions are mocked; Workflow A also has controller/repository prediction-persistence regression coverage. |
| TC-004 | Flutter static analysis | No analyzer errors/warnings | `flutter analyze`: no issues found. | **PASS** | None. |
| TC-005 | API liveness | `/api/health` returns healthy | Actual `npm run dev` returned HTTP 200 and `{"status":"ok"}` after logging that development migrations were skipped. | **PASS** | The explicit migration command remains blocked on history reconciliation. |
| TC-006 | Database readiness | `/api/health/ready` can reach PostgreSQL | Actual `npm run dev` returned HTTP 200 and `{"status":"ready"}` against the configured Neon target. | **PASS** | Health readiness is a connectivity check, not migration verification. |
| TC-007 | Intended model files | Canonical trained artifacts load without retraining | `predict_price.py` loaded `price_model.pkl`, `health_model.pkl`, and `label_encoders.pkl` from `ai trained model/`; version `livestock-price-rf-1a75c66`. | **PASS** | No model file changed. |
| TC-008 | AI price/health inference | Valid inputs call model and return useful, fresh, correlated output | A synthetic Cow/Sahiwal request returned PKR 472,538.58, health `Good`, confidence 0.67, expected model version and request ID. | **PASS** | Not a saved listing or a clinical/market guarantee. |
| TC-009 | Unsupported model input | Unsupported breeds/types receive a meaningful validation error | Unsupported breed returned HTTP 422 with supported breeds. Sheep is accepted by listing validation but rejected by the model with HTTP 422; supported model types are Buffalo, Cow, and Goat. | **PASS** | Sheep listings cannot receive a model estimate; the estimate failure is explicit. |
| TC-010 | Authenticated API-to-model flow | Auth middleware, route, Python service, and response contract work together | Authenticated `/api/animals/price-prediction` returned HTTP 200; unsupported breed returned HTTP 422. Test token used only for this read-only route check. | **PASS** | Does not verify username/password login or client session persistence. |
| TC-011 | Android debug build | Compile a debug APK | Fresh `flutter build apk --debug` succeeded after the Socket.IO client change using NDK 26.3. Android SDK licenses are accepted, but NDK 27 installation could not complete and remains incomplete. | **PASS** | The APK builds; plugin NDK warning and install/runtime/device test remain blocked. |
| TC-012 | Current Neon record relationships | No orphaned references in existing rows | Read-only counts found zero orphan animals, bids, media, orders, payments, conversations, messages, or notifications; zero blank transaction IDs. | **PASS** | Snapshot only; no test transaction was created. |
| TC-013 | Reserved-animal lifecycle | Database permits `reserved` while a pending sale is paid | Deployed `animals_status_check` still excludes `reserved`. Code checks reservation/sale row updates, rolls back failed payment transitions, and rejects moderation of reserved listings. | **FAIL** | Database constraint still blocks commerce. Reconcile history and apply the reviewed candidate only on an authorized disposable branch. |
| TC-014 | Migration compatibility | Canonical migrations apply safely to configured Neon | Read-only catalog inspection found deployed migration names that differ from local AI/payment migrations, although target objects already exist. `npm run dev` now skips automatic migrations and starts; `npm run migrate` was not run. | **BLOCKED** | Reconcile deployed migration sources/checksums and effects before running `npm run migrate`; see `NEON_MIGRATION_RECONCILIATION.md`. |
| TC-015 | Register/login with seller, buyer, admin | Separate accounts authenticate and receive supported roles | Registered one disposable user through Flutter; the app entered its authenticated area. Read-only Neon check confirmed role `user` and email verified. No buyer/admin accounts, invalid login, duplicate registration, or invalid signup-field tests were performed. | **BLOCKED** | Seller/user registration and login passed, but the full multi-role and negative-auth case remains incomplete. |
| TC-016 | Session persistence/logout/role navigation | Session restores and logout revokes; user/admin routes differ | Flutter and server tests cover mocked behavior, but no device/API account session was exercised. | **BLOCKED** | Requires authorized test accounts and device/app session. |
| TC-017 | Animal creation and media | Seller submits form/media; DB persists the record and app shows it in My Listings and detail | Submitted one Cow/Sahiwal listing through Flutter on the user-confirmed disposable branch. Read-only DB check confirmed seller ownership, attributes, pending status, one main-image media row, and uploaded image. My Listings and detail screens displayed the image and matching listing data; a widget regression test now verifies pending status on detail. | **PASS** | Extra images/video and upload failure were not tested; the browser was not manually hot-restarted after the status-label update. Restart/logout persistence is tracked separately in TC-028. |
| TC-018 | Listing edit/delete permissions | Owner can edit/delete only eligible listings; closed listings preserve bids/orders | Found physical deletion and cascades; changed `DELETE /api/animals/:id` to transactional soft closure. Reserved/sold listings are rejected. Focused tests passed and full backend suite passed. | **FIXED** | Live Neon and cross-screen restart verification remains blocked on an isolated database/device. |
| TC-019 | Admin listing management | Admin reviews/approves/rejects/suspends and seller receives notification | Approved the existing Cow/Sahiwal auction through the live admin API. Neon read-back verified `approved` and one unread `animal_approved` notification; seller UI receipt and reject/suspend paths were not tested. | **BLOCKED** | Approval persistence passed, but the complete moderation and seller-session workflow remains unverified. |
| TC-020 | Marketplace/search/filter | Buyers see only approved listings and filters return expected records | The unauthenticated auction-list API returned the same approved PKR 300,000 listing. Flutter buyer browsing, search, and filters were not exercised. | **BLOCKED** | Requires an authenticated buyer session and UI verification of the full browse/filter flow. |
| TC-021 | Live auctions/bidding | Own-bid denial, increment boundaries, winner and concurrency consistency | No live bids were placed. A focused backend run passed 22 selected auction, bid, and settlement tests, including increment boundaries and own-listing denial. | **BLOCKED** | The listing's first valid bid is PKR 310,000 and the next is PKR 320,000. Obtain buyer sessions and approval for these corrected amounts before writing bids. |
| TC-022 | Auction settlement/order creation | Eligible winner/seller settlement is unique and persists correct buyer/seller | Mocked settlement tests exist; live database cannot currently accept `reserved`, and no order was created. | **BLOCKED** | Fix TC-013/014 before settlement test. |
| TC-023 | Demo payment lifecycle | Success/failure/COD, duplicate prevention, order status and admin history persist | API tests cover mocked transitions; live database had zero payments and no payment was attempted. | **BLOCKED** | Run only on an isolated test dataset after schema reconciliation. |
| TC-024 | Two-user chat | Messages persist, are private, readable after restart, and update unread state | Local Socket.IO integration passed with authenticated participants and a mock pool: incoming delivery without refresh, history retrieval, hidden-conversation denial, and revoked-token rejection. No live Neon message or physical-device chat was tested. | **BLOCKED** | Repeat the complete history/unread workflow on the disposable Neon branch with buyer/seller accounts, then on Android. |
| TC-025 | Push/realtime notification delivery | Bid/order/payment/message events reach device and tap navigates correctly | The listing-approval notification was persisted unread in Neon; local chat notification delivery passed. No provider/token registration exists, and no global Flutter notification handler or OS push was verified. | **FAIL** | Configure the existing provider, implement token handling, foreground/tap behavior, and verify on a physical Android device; see `NOTIFICATION_TEST_REPORT.md`. |
| TC-026 | Physical Android workflow | USB device connects to API and completes upload/bid/chat/payment flow | Fresh debug APK built. `flutter devices` found Windows, Chrome, Edge only. Android SDK licenses are accepted, but NDK 27 remains unavailable and the Moto G41 is not connected. | **BLOCKED** | Connect the Moto G41 and use `API_BASE_URL` with the computer's reachable LAN address. Repair NDK 27 and rebuild. |
| TC-027 | Prediction persistence/display | Save current AI estimate and display it beside the seller price on the listing card and detail | Real form prediction PKR 472,538.58 was saved with model version, timestamps, health, and confidence. Read-only DB verification matched those fields; both screens displayed the AI estimate separately from the PKR 300,000 asking price. | **PASS** | App restart/logout-login persistence is not covered; see TC-028. |
| TC-028 | Restart/logout persistence | After refresh, app restart, logout, and login, the same saved animal remains with no duplicate | The listing was observed in My Listings and detail immediately after submission. Explicit refresh, app restart, logout, and re-login were not performed. | **BLOCKED** | Requires a known disposable test credential and another UI session; no additional record should be created. |
| TC-029 | Negative registration/form/service inputs | Invalid and duplicate signup, missing/invalid animal fields, unsupported breed, unavailable AI/DB, failed upload, expired token, and duplicate save are rejected safely | Automated validation/retry tests cover some form and prediction behavior, but these negative cases were not exercised through the real UI/API session. Pakistani-style local and `+92` phone formats were observed being rejected while a `+1` format was accepted; expected phone-region rules need confirmation. | **BLOCKED** | Execute each negative case in an isolated test account/environment and capture the actual user-visible error; clarify supported phone regions before treating the phone behavior as a defect. |
| TC-030 | Development server startup with migration drift | `npm run dev` starts the API without applying conflicting local migrations | Actual command logged that automatic migrations were skipped, loaded model version `livestock-price-rf-1a75c66`, listened on port 5000, and returned health `ok` and readiness `ready`. | **PASS** | Migration execution remains blocked; run `npm run migrate` only after reconciling local/deployed migration history. |

## Workflow B live continuation

The existing pending Cow/Sahiwal auction was uniquely matched by its animal
attributes and PKR 300,000 asking price, then approved through the live admin
API. Neon read-back confirmed the approved status and one unread seller
`animal_approved` notification. The public auction API returned that same
listing with zero bids. These checks used the API and database, not the Flutter
admin or buyer screens.

No bids, accounts, orders, or payments were created. The first valid bid is PKR
310,000 and the second is PKR 320,000 under the configured increment tiers.
Those corrected amounts have not been authorized, and separate authenticated
buyer sessions are unavailable. Settlement remains blocked because Neon does
not permit the `reserved` status; no migration was run. A selected backend
regression run (`test/auction.test.js`, `test/bids.test.js`, and
`test/seller-auction.test.js`) passed 22 tests. An earlier name-filtered run
produced test-hook failures because it skipped setup tests; it was stopped and
is not counted as an application regression.

## Final acceptance-case tally

The 30 acceptance cases above are tallied separately from the individual
automated test-runner subtests:

- **Passed:** 15.
- **Failed:** 2 (reserved-status schema; actual push/realtime delivery).
- **Fixed:** 1 (animal deletion now uses a transactional soft close).
- **Blocked:** 12.

Automated runner totals are **205 passed** (138 backend + 67 Flutter), with
zero failed runner tests. The backend total includes four local Socket.IO
integration tests using a mock pool. Those numbers do not include the
acceptance-case matrix or claim a full end-to-end pass.

## Reproduction steps for remaining failures

1. **Reserved status / migration mismatch**
   - See the complete catalog comparison and candidate status migration in
     [NEON_MIGRATION_RECONCILIATION.md](./NEON_MIGRATION_RECONCILIATION.md).
   - Obtain deployed migration SQL/checksums and reconcile on a disposable
     branch before running `npm run migrate`; `npm run dev` skips automatic
     development migrations by default.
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
   - Workflow A listing/prediction persistence was verified on the
     user-confirmed disposable branch. Repeat the explicit restart/logout-login
     check in TC-028. Run settlement/payment persistence only after TC-013/014
     are reconciled and authorized.
