# Civic Connect

Civic Connect is a community platform for reporting and tracking local infrastructure issues.

| Directory | Project | Start locally |
| --- | --- | --- |
| [frontend](frontend/) | Flutter app | Run `flutter pub get` and `flutter run` from `frontend/`. |

See the [Flutter guide](frontend/README.md) and [project documentation](frontend/docs/Civic_Connect_Project_Documentation.md).

## Authentication

Authentication requires a separately running Civic Connect API.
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

### Tests

Run `flutter test test/screens/non_auth test/services test/screens/auth/home`
in `frontend/` for the authentication and dashboard tests.
