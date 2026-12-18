# Civic Connect

Civic Connect is a community platform for reporting and tracking local infrastructure issues.

| Directory | Project | Start locally |
| --- | --- | --- |
| [frontend](frontend/) | Flutter app | Run `flutter pub get` and `flutter run` from `frontend/`. |
| [backend](backend/) | Express API with TypeScript and MongoDB | Run `npm ci` and `npm run dev` from `backend/` after configuring the environment. |

See the [Flutter guide](frontend/README.md) and [project documentation](frontend/docs/Civic_Connect_Project_Documentation.md).

## Authentication

Run MongoDB, then install the API dependencies with `npm ci` in `backend/`.
Create `backend/.env` locally and keep it out of Git. Set `MONGODB_URI` and
`JWT_SECRET`. Generate a separate secret for each environment with
`node -e "console.log(require('node:crypto').randomBytes(32).toString('hex'))"`.

For local development, use these settings alongside your generated secret.

```dotenv
MONGODB_URI=mongodb://127.0.0.1:27017/civic_connect
NODE_ENV=development
```

Start the API with `npm run dev`. Check [GET /health](http://localhost:4000/health).
Run `flutter pub get` and `flutter run` in `frontend/`. Debug builds use
`http://10.0.2.2:4000/api` on the Android emulator and
`http://localhost:4000/api` elsewhere. For a physical phone or a hosted API,
pass `--dart-define=BASE_URL=https://your-host.example/api` to Flutter.
Use an HTTPS endpoint for release builds.

### Accounts

Register with a name, email and password. Registration signs you in immediately.
Email addresses are unverified. Login uses email and password.

To update a password, open **Profile > Change password** and enter the current
password. This signs you out on all devices. There is no signed-out password
recovery flow. Signing out normally revokes the current session when the API
is reachable. Offline sign-out clears the device copy only.

The app stores credentials in platform secure storage, with a memory-only
fallback, and checks `GET /api/auth/me` before restoring a login.
JWTs expire after seven days by default. Each account keeps up to ten sessions.

### Demo data and API reference

Run `npm run db` in `backend/` if MongoDB is not installed (it starts one on
`127.0.0.1:27017`), then `npm run seed` to load demo users, issues, alert
places and alerts. Demo logins and every endpoint are listed in
[backend/API.md](backend/API.md). Uploaded photos are stored in `backend/uploads/`.

### Tests

Run `npm run test:api` in `backend/` for the issues, alerts and uploads suite (it seeds the demo data first).
Run `npm test` in `backend/` for the API integration suite. After installing
Flutter dependencies, run `npm run test:flutter` in the same directory with
Flutter on PATH to exercise Flutter repositories against the actual API.
Both commands start isolated MongoDB instances and may download MongoDB
on the first run.
Run `flutter test test/screens/non_auth test/services test/screens/auth/home`
in `frontend/` for the authentication and dashboard tests.
