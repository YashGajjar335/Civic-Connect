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
OTP_DELIVERY=console
```

Start the API with `npm run dev`. Check [GET /health](http://localhost:4000/health).
Run `flutter pub get` and `flutter run` in `frontend/`. Debug builds use
`http://10.0.2.2:4000/api` on the Android emulator and
`http://localhost:4000/api` elsewhere. For a physical phone or a hosted API,
pass `--dart-define=BASE_URL=https://your-host.example/api` to Flutter.
Use an HTTPS endpoint for release builds.

### Verification and recovery

- Register with a name, email and password. Enter the six-digit code from
  the backend terminal in local mode or your inbox when SMTP is configured.
  The API creates an account only after email verification.
- Codes expire after ten minutes, allow five failed attempts and are replaced
  on resend. The API limits code requests to five per email per ten minutes.
- Forgot password uses a separate code. Resetting the password revokes all
  sessions. Signing out revokes the current session when the API is reachable.
  Offline sign-out clears the device copy only.
- The app stores credentials in platform secure storage, with a memory-only
  fallback, and checks `GET /api/auth/me` before restoring a login.
  JWTs expire after seven days by default. Each account keeps up to ten sessions.

### Email delivery

For real email, remove `OTP_DELIVERY=console`, set `NODE_ENV=production`,
and configure `SMTP_HOST`, `SMTP_PORT` (587 for STARTTLS or 465 for TLS),
`SMTP_USER`, `SMTP_PASS` and `MAIL_FROM` with your provider. Use a verified
sender. Set `CORS_ORIGIN` to your Flutter web origin when serving web builds.
Never enable console delivery on a shared server.

### Tests

Run `npm test` in `backend/` for the API integration suite. After installing
Flutter dependencies, run `npm run test:flutter` in the same directory with
Flutter on PATH to exercise Flutter repositories against the actual API.
Both commands start isolated MongoDB instances and may download MongoDB
on the first run. Neither sends mail to real users.
Run `flutter test test/screens/non_auth test/services test/screens/auth/home`
in `frontend/` for the authentication and dashboard tests.
