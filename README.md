# Civic Connect

Civic Connect is a community platform for reporting and tracking local infrastructure issues.

| Directory | Project | Start locally |
| --- | --- | --- |
| [frontend](frontend/) | Flutter app | Run `flutter pub get` and `flutter run` from `frontend/`. |
| [backend](backend/) | Express API with TypeScript and MongoDB | Run `npm ci` and `npm run dev` from `backend/` after configuring the environment. |

See the [Flutter guide](frontend/README.md) and [project documentation](frontend/docs/Civic_Connect_Project_Documentation.md).

## Test the integrated Android app

The [API reference](backend/API.md) covers the endpoints used by the app.
For an isolated local test use a recent Node.js LTS, Flutter and Android Platform Tools.
With a USB-debugging phone connected and authorized, or one Android emulator running, run these commands from the repository root.

Terminal 1

```sh
cd backend
npm ci
npm run demo
```

Wait for the local demo ready message. The first start downloads MongoDB and seeds 14 reports.
The demo listens only on the computer's loopback interface. Its database and signing key persist in
`backend/.mongo-data/demo` and images in `backend/uploads/demo`. It does not use your configured database.
Keep this terminal open. Press Ctrl+C when finished.

Terminal 2

```sh
adb reverse tcp:4000 tcp:4000
cd frontend
flutter pub get
flutter run --dart-define=BASE_URL=http://127.0.0.1:4000/api
```

Repeat the reverse command after reconnecting USB. If using the prebuilt local debug APK,
install it with `adb install -r Civic-Connect-debug.apk` instead of running Flutter.
Internet access is needed for map tiles and online place search.

1. Sign in as `asha@civicconnect.demo` with `Demo@1234`. Search Explore for Vastrapur, Ahmedabad. Follow and support a report.
2. Save an alert place by selecting a neighborhood suggestion. Use Profile → Alert settings to change delivery options.
3. Report a new issue with a photo and location. Verify it under Profile → My reports and Saved.
4. Sign in as `officer@civicconnect.demo` with the same password. Use Profile → Officer queue to assign a team and submit a repair with a note and photo.
5. Sign in as `ravi@civicconnect.demo` with the same password. Find the case and choose Still there to dispute it. Check history and the original reporter's alerts.

These credentials are only for the local demo. Use a separate secure configuration for hosted deployments.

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
The Flutter default points to the existing Render service, which may run an older API version.
To use all features on a hosted server, deploy this branch's backend with persistent uploads,
then run `flutter run --dart-define=BASE_URL=https://your-host.example/api` in `frontend/`.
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

Run `npm test` and `npm run test:api` in `backend/` for the API integration suite. After installing
Flutter dependencies, run `npm run test:flutter` in the same directory with
Flutter on PATH to exercise Flutter repositories against the actual API.
Both commands start isolated MongoDB instances and may download MongoDB
on the first run.
Run `flutter test test/screens/non_auth test/services test/screens/auth/home`
in `frontend/` for the authentication and dashboard tests.
