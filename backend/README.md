# Mahar Dairy Farm – Backend (Node.js + Express + PostgreSQL)

Matches the API your Flutter app already calls (`http://10.0.2.2:5000/api`).

## Setup
```bash
cd backend
npm install
cp .env.example .env        # set DATABASE_URL and a long random JWT_SECRET
createdb mahar_dairy_farm   # or create the DB however you prefer
npm run migrate             # creates users, animals, bids tables
npm run create-admin -- "Admin Name" admin admin@example.com 'Str0ngPass'
npm run dev                 # http://localhost:5000/api/health
```
Physical phone: use `http://<PC-IP>:5000/api` in the Flutter `baseUrl` constants.

## Endpoints (`/api`)
| Method | Path | Notes |
|---|---|---|
| POST | `/auth/register` | Always creates a `buyer`. 201 / 400 / 409 |
| POST | `/auth/login` | Returns `{token, user}`; 401 on bad credentials |
| GET | `/users` | Admin only → `{users}` |
| POST | `/users` | Admin only; password required |
| GET/PUT/DELETE | `/users/:id` | Self or admin; only admins can change `role` |
| GET | `/animals` | Filters: `type, saleType, city, ownerId, status, search, limit, offset` → `{animals}` |
| GET | `/animals/:id` | → `{animal}` |
| POST | `/animals` | multipart: fields + `mainImage`, `extraImages` (max 4), `video` → `{animalId, animal}` |
| PUT | `/animals/:id` | JSON, owner or admin (media not changed) |
| DELETE | `/animals/:id` | Owner or admin; deletes files too |
| GET | `/animals/:id/bids` | Highest first (with bidder name) |
| POST | `/animals/:id/bids` | `{amount}`; validated against start price + increment, transactional |

Uploaded media is served from `/uploads/...`; responses return absolute URLs.

## Auth – one Flutter change needed
Login already saves the JWT in SharedPreferences (`token`). Write endpoints expect
`Authorization: Bearer <token>`. Your repositories don't send it yet, e.g. add:
```dart
final token = (await SharedPreferences.getInstance()).getString('token');
headers: {'Content-Type': 'application/json', if (token != null) 'Authorization': 'Bearer $token'},
// for the multipart request: request.headers['Authorization'] = 'Bearer $token';
```
Until then, set `ENFORCE_AUTH=false` in `.env` for local testing (the server then trusts `ownerId`
from the body). **Keep it `true` in production.**

## Assumptions to check
- `Auction Duration` is a plain number → treated as **days** (`AUCTION_DURATION_UNIT_DAYS`).
- Roles are `buyer` / `admin`.
- Cart, checkout, orders, chat and forgot-password have no API calls in the app yet, so no endpoints exist for them.
- `APIConstants.tSecretAPIKey` in `api_constants.dart` looks like a live key committed to source; rotate it if real.
