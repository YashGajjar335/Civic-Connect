# Civic Connect

Civic Connect is a community platform for reporting and tracking local infrastructure issues.

| Directory | Project | Start locally |
| --- | --- | --- |
| [frontend](frontend/) | Flutter app | Run `flutter pub get` and `flutter run` from `frontend/`. |

See the [Flutter guide](frontend/README.md) and [project documentation](frontend/docs/Civic_Connect_Project_Documentation.md).

## Authentication

The Flutter app uses the [Civic Connect API](https://github.com/Patel-Pal/Civic-Connect-BE) by default at
`https://civic-connect-be-1hu4.onrender.com/api`. Check [service health](https://civic-connect-be-1hu4.onrender.com/health).
Run `flutter pub get` and `flutter run` in `frontend/`.

To use a local API instead, pass `--dart-define=BASE_URL=http://10.0.2.2:4000/api`
on the Android emulator or `--dart-define=BASE_URL=http://localhost:4000/api` on desktop.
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

### Tests

Run `flutter test test/screens/non_auth test/services test/screens/auth/home`
in `frontend/` for the authentication and dashboard tests.

For a read-only check of the hosted service, run `flutter test test/hosted_smoke.dart`
from `frontend/`. The separate backend's `npm run test:flutter` uses an isolated
database and expects the Flutter directory at `../frontend` relative to the API checkout.
