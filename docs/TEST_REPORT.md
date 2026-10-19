# Test report

Run locally from the repository root unless the command says otherwise.
Latest recorded checks for the current implementation were run 2026-10-19.

| Command | Result | Evidence / limitations |
|---|---|---|
| `flutter analyze` | Passed | No Dart analyzer issues reported |
| `flutter test` | Passed (29 tests) | Unit/widget tests, including theme preference persistence; no live API/database |
| `Push-Location server; npm test; Pop-Location` | Passed (46 tests) | API, mocked-pool, upload, auth, migration, dashboard, bid, and media-access tests; not Neon integration |
| `Push-Location server; npm audit --omit=dev; Pop-Location` | Passed (0 reported vulnerabilities) | Advisory state as of the recorded run |
| `git diff --check` | Passed | No whitespace errors |

The server tests exercise mock database pools. There is no configured
`server/.env`, Neon connection, isolated PostgreSQL integration suite, or
Flutter-to-live-API end-to-end run. Migrations must be applied and verified
against a configured development database before deployment. No production
database was modified.
