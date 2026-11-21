# Mahar Dairy Complete Testing Report

**Run date:** 2026-11-20  
**Repository:** `AhmedAliCoder/Mahar-Dairy-Mobile-App`  
**Branch/starting commit:** `main` / `71573c0`  
**Final status:** Partial verification only; the full multi-account, database-write,
and physical-device journey is not verified.

## Executive summary

| Verification | Result |
|---|---|
| Server automated tests | **PASS** — 138 tests, 138 passed |
| Canonical `npm run dev` against configured Neon | **PASS** — server and AI model started, health/readiness returned `ok`/`ready`; startup skipped automatic migrations |
| Flutter automated tests | **PASS** — 67 tests, 67 passed |
| Flutter analyzer | **PASS** — no issues |
| Socket.IO authorization/message integration | **PASS locally** — 4 tests with test clients and a mock pool |
| Local API health and database readiness | **PASS** — both returned HTTP 200 |
| Trained-model inference through the Python service and authenticated API route | **PASS** — real model files loaded; supported and unsupported input paths exercised |
| Live Neon Workflow A | **PASS for registration-to-detail** — one test user and listing were created through Flutter on the user-confirmed disposable branch; rows/media/predictions were then verified read-only |
| Neon support for the current `reserved` animal status | **FAIL** — deployed check constraint does not permit it |
| Animal deletion | **FIXED** — active listings now close transactionally instead of physically deleting bids and audit history |
| Fresh Android debug build | **PASS with warning** — `flutter build apk --debug` succeeds; plugins request NDK 27, which remains incomplete |
| Push notification delivery | **FAIL/BLOCKED** — no configured push provider or device-token registration |
| Remaining multi-role journey / connected Android phone | **BLOCKED** — seller registration-to-detail and one live admin approval API action were run; buyer sessions, complete admin UI, restart/logout persistence, and physical-device workflows remain unverified |

Passing mocked/unit tests and local smoke checks are not equivalent to a
complete end-to-end pass. One real test user and one animal listing (including
its uploaded main image and AI metadata) were created on the user-confirmed
disposable Neon branch. The existing listing was subsequently approved via
the live admin API; Neon read-back confirmed its status and one unread seller
notification. No bid, message, order, or payment journey was performed against
Neon.

## Test-case totals

The end-to-end audit matrix in [END_TO_END_TEST_CASES.md](./END_TO_END_TEST_CASES.md)
contains **30 acceptance cases: 15 passed, 2 failed, 1 fixed, and 12 blocked**. The
automated test runners are counted separately: 138 backend tests and 67
Flutter tests passed. Socket tests use a mock pool, not live Neon writes.
Additional live smoke and read-only database checks are listed below and are
not added to the runner test count.

## Project and repository inventory

- The working tree was clean at audit start on `main`; the index had no
  unmerged entries. No files were reset or deleted.
- Literal conflict markers remain in `README.md` lines 23–43. This is an
  embedded conflict in a tracked file, not an active Git merge. The user asked
  that it be preserved, and it was not edited.
- `server/` is the canonical API. `backend/` is a deprecated, incompatible
  implementation and was not run.
- `ai trained model/` is the canonical model directory. Its
  `predict_price.py`, `price_model.pkl`, `health_model.pkl`, and
  `label_encoders.pkl` were used. The older `ai trained model/main.py` was not
  used. No model was retrained or replaced.
- The server exposes authentication/profile, animal/media/moderation,
  prediction, bidding, purchase-offer, orders, payments, admin payment,
  notification, chat, health, and admin-stat routes.
- The database has the expected users, animals/media, bids, orders, payments,
  conversations/messages, notifications, purchase-offer, and migration-history
  tables.
- Configuration was inspected by key name only; no secrets or connection
  strings are included in this report.

## Automated and live checks

| Check | Expected | Actual | Result | Error / required fix |
|---|---|---|---|---|
| Backend test suite (`server/`, `npm test`) | All server tests pass | 138 passed, 0 failed | **PASS** | Includes migration-startup policy, status, payment rollback, soft-deletion, logout, and Socket.IO authorization/delivery tests |
| Flutter test suite (`flutter test`) | All Flutter tests pass | 67 passed | **PASS** | Includes regression coverage for forwarding predictions into the saved listing |
| Flutter analysis | No analyzer findings | No issues found | **PASS** | None |
| API liveness (`GET /api/health`) | HTTP 200 and `status: ok` | HTTP 200 | **PASS** | None |
| Database readiness (`GET /api/health/ready`) | HTTP 200 and `status: ready` | HTTP 200 against configured Neon | **PASS** | None |
| Trained model artifact load | Intended files load without retraining | Model service loaded files from `ai trained model/`; version `livestock-price-rf-1a75c66` | **PASS** | None |
| Supported synthetic prediction | Valid animal attributes return a prediction, model version, and matching request ID | Cow / Sahiwal / 4 years / 370 kg / Karachi returned PKR 472,538.58, health `Good`, and the expected version/request ID | **PASS** | Synthetic test data only; not a listing or veterinary opinion |
| Unsupported breed | Unsupported input is rejected with a meaningful response | HTTP 422 with supported-breed list | **PASS** | None |
| Authenticated canonical prediction route | JWT-authenticated API call reaches model and returns expected response | HTTP 200; request ID and model version matched; invalid breed returned HTTP 422 | **PASS** | The token was generated for a read-only route smoke check; this was not a login test |
| Live admin approval and marketplace visibility | Admin approval persists, notifies seller, and exposes listing to marketplace | Existing Cow/Sahiwal auction approved through the live admin API. Neon read-back found status `approved` and one unread `animal_approved` notification; the unauthenticated auction API returned the same listing at PKR 300,000 with zero bids. | **PASS for this action** | Flutter admin/buyer screens, rejection/suspension, and seller-side notification receipt remain untested; see TC-019/020 |
| Flutter registration and login | A new supported-role user is created and reaches the authenticated app | Registered one disposable test user through the Flutter UI; the app opened its authenticated area. Read-only Neon check confirmed role `user` and email verified. | **PASS** | Invalid/duplicate registration, bad-password rejection, logout, and restart session persistence were not tested. Pakistani-style local/`+92` phone formats were rejected while `+1` was accepted; intended supported regions need confirmation. |
| Save animal and upload media | Submitted listing belongs to the seller and persists form, image, and AI fields separately | Created one pending Cow/Sahiwal listing via Flutter. Neon read-back confirmed owner, attributes, asking price PKR 300,000, AI price PKR 472,538.58, model version/timestamps, and one `main_image` media row. | **PASS** | One image only; no extra-image/video, duplicate-submit, or failure-path test |
| Short listing card | The new server record is rendered consistently with its image, prices, and status | My Listings displayed the uploaded cow image, Cow/Sahiwal, Karachi, asking price PKR 300,000, AI price PKR 472,538.58, AI health `Good`, and `PENDING`. | **PASS** | Screenshot was inspected in the browser; it was not exported as a repository file |
| Animal detail | Opening the card shows persisted details, AI estimate, and distinct seller asking price | Detail screen showed the uploaded image, breed, gender, age 4, weight 370, milk 8, color Brown, location, description, AI health/confidence, model version/date, predicted price PKR 472,538.58, and asking price PKR 300,000. | **PASS** | Detail view was loaded from the card; explicit app restart/logout-login was not tested |
| Socket.IO chat and notification events | Authorized conversation participants receive a message and notification without refreshing; outsiders cannot join | Local HTTP + Socket.IO test used two participant tokens, an outsider token, and a mock pool; history retrieval and missing/revoked-token rejection passed | **PASS locally** | Does not prove Neon persistence, a physical-device connection, or background push |
| Live DB relationship checks | No orphan references in inspected records | Zero orphan animals, bids, media, orders, payments, conversations, messages, or notifications; no invalid transaction IDs | **PASS** | Snapshot only; full workflow integrity remains unverified |
| Live animal lifecycle constraint | Deployed DB accepts statuses used by current application | `animals_status_check` allows `draft`, `pending`, `approved`, `rejected`, `suspended`, `sold`, and `closed`, but not `reserved` | **FAIL** | Reconcile migration history and add the required status safely before commerce writes |
| Migration compatibility | Current migration runner can safely apply checkout migrations | Read-only reconciliation found two DB 009 entries, DB `010_demo_payments` and `011_animal_health_predictions`; local `010_animal_ai_predictions` and `011_demo_payments` are unmatched while their target objects already exist | **BLOCKED** | `npm run dev` now skips migrations and starts; do not run `npm run migrate` until the original SQL/checksums and effects are reconciled |

Before the test registration, the read-only Neon snapshot contained six users
(two admin, four user), one closed animal, and one bid. After the approved
Workflow A test, a read-only verification confirmed the new `user` account and
one owned Cow/Sahiwal listing with one media row. Workflow B then approved that
existing listing through the live admin API; a read-only check confirmed its
approved status and one unread approval notification. No user credentials are
included here. No migration was executed.

## AI/model verification

The backend integration points at
`ai trained model/predict_price.py`; the script loads the existing
`health_model.pkl`, `price_model.pkl`, and `label_encoders.pkl`. A live local
service and the canonical authenticated `/api/animals/price-prediction` route
were exercised. The response was model-versioned and request-correlated, not a
Flutter mock or a hardcoded test value. An unsupported breed was rejected with
HTTP 422 and a useful supported-values message.

The loaded encoders list model-supported animal types as `Buffalo`, `Cow`, and
`Goat`; breeds as Azi Kheli, Barbari, Beetal, Cholistani, Dhanni, Kamori, Kundi,
Nili-Ravi, Sahiwal, Teddy, and Thari; and market locations as Faisalabad Mandi,
Hyderabad Mandi, Karachi Mandi, Lahore Shahpur Kanjra, Multan Mandi, and
Peshawar Mandi. A city such as Karachi is matched to its market label. The
listing API also accepts `Sheep`, but the trained model does not: it returns a
specific unsupported-type error listing Buffalo, Cow, and Goat. This is
expected model validation, not verified Sheep prediction support.

Two different valid synthetic inputs produced different outputs: Cow/Sahiwal,
4 years/370 kg returned PKR 472,538.58 and `Good`; Goat/Beetal, 2 years/50 kg
returned PKR 100,316.91 and `Fair`. This supports that inference is executed
from the loaded artifacts and consumes input features; it does not evaluate
model accuracy against independent ground truth.

The prediction API/model features are animal type, breed, age, weight, and
location; the price model also uses the model's predicted health condition.
Gender, color, vaccination details, milk, and other listing fields are not
model features and were not claimed as inputs to the estimate.

The same real form prediction was saved with the listing and displayed in both
the My Listings card and detail view. Read-only Neon inspection confirmed the
AI estimate, model version, prediction timestamps, and health metadata alongside
the distinct seller asking price. A restart/logout-login persistence check and
broader negative-path testing remain blocked.

## Database and migration findings

The Neon database was inspected in read-only transactions before and after the
approved disposable-branch Workflow A test. The listing save was performed
through Flutter; subsequent read-back verified its owner, fields, prediction
metadata, pending status, and media row. The subsequent moderation API action
changed that listing to `approved` and persisted an unread seller notification.
Existing sampled foreign-key relationships had no orphans before this test.
The deployed schema has AI
columns and a `payments` table, but its migration history differs from the
checkout. The full catalog comparison, duplicate-index observations,
trigger/function inventory, and unexecuted candidate status migration are in
[NEON_MIGRATION_RECONCILIATION.md](./NEON_MIGRATION_RECONCILIATION.md).

The deployed animal status constraint does not include `reserved`, which the
current order/payment workflow writes while a sale is pending. The local
010 migration also adds AI columns that already exist in Neon, and local 011
would create the existing payments table. Applying the current migrations
blindly is unsafe; migration commands were deliberately not run. Code now
checks affected rows when reserving/selling and rolls back a paid order if the
animal cannot be marked sold, but live commerce remains blocked until the
schema/migration lineage is reconciled.

The user explicitly confirmed that `server/.env` targets a disposable Neon
branch for this test. One registration and one animal listing/media upload
were performed through the actual app. The user also authorized continuing
from that listing; the live admin API approved it and created the associated
notification. Post-write database checks were read-only. No migration or seed
insert/update was performed, and no bid, order, or payment was written.

## Android and notification findings

The APK was rebuilt after adding the socket client and succeeded using NDK
26.3.11579264. Flutter plugins request NDK 27.0.12077973; its earlier SDK
directory was incomplete. Android SDK licenses have now been accepted, but the
NDK 27.0.12077973 installation exited before completion. Until retry and
verification complete, the NDK mismatch warning remains unresolved.
`flutter devices` found Windows, Chrome, and Edge only. This verifies APK
compilation, not installation or runtime behavior on a phone.

The app's physical-device API host is configurable through `API_BASE_URL` or
`API_PHYSICAL_DEVICE_HOST`; `10.0.2.2` is the Android-emulator default, not a
Moto G41 LAN address. A physical run must provide the computer's reachable LAN
address.

No Firebase Messaging dependency/configuration or device-token registration
was found. Neon contains the unread notification created by the live listing
approval, but neither a seller-device delivery nor OS push was verified. The
existing Socket.IO server helper is now attached to the
canonical entry point, and the Flutter chat screen uses authenticated
Socket.IO for incoming messages with HTTP polling as a reconnect fallback.
Participant authorization, revoked-token rejection, chat history retrieval,
and notification event delivery passed local tests with a mock pool. This is
not push: the Flutter app has no global handler for generic notification
socket events, and background/OS push delivery and device tap navigation remain
blocked. See [NOTIFICATION_TEST_REPORT.md](./NOTIFICATION_TEST_REPORT.md).

## Evidence and artifacts

- Automated test output: 138 backend and 67 Flutter tests passed.
- Local Socket.IO integration output: 4 tests passed using a mock pool; not
  evidence of live DB writes or push delivery.
- Sanitized live prediction output: model version `livestock-price-rf-1a75c66`,
  request correlation verified, and unsupported-breed response verified.
- Workflow A evidence: the created listing's read-only Neon row/media and the
  app's My Listings card and detail screen all showed the same image, seller
  price, AI prediction, attributes, and pending status. No credentials or
  account identifiers are retained in this report.
- Workflow B evidence: the existing listing was approved through the live
  admin API; Neon read-back confirmed its approved status and one unread
  seller notification, and the public auction API returned the listing. No
  bid was placed.
- `npm run dev` startup evidence: automatic migrations were skipped, the AI
  model loaded, API health returned `ok`, and database readiness returned
  `ready`. No migrations were run.
- Android debug APK: built successfully at
  `build/app/outputs/flutter-apk/app-debug.apk` (212,587,835 bytes).
- No device screenshots are available because no physical Android device was
  detected.
- New phase-2 reports: [NEON_MIGRATION_RECONCILIATION.md](./NEON_MIGRATION_RECONCILIATION.md)
  and [NOTIFICATION_TEST_REPORT.md](./NOTIFICATION_TEST_REPORT.md).
- The repo's README conflict was preserved at the user's request.
- Bug details and safe reproduction steps are in
  [BUG_FIX_REPORT.md](./BUG_FIX_REPORT.md).
