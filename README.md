# Civic Connect

Civic Connect is a community platform for reporting and tracking local infrastructure issues.

| Directory | Project | Start locally |
| --- | --- | --- |
| [frontend](frontend/) | Flutter app | Run `flutter pub get` and `flutter run` from `frontend/`. |
| [backend](backend/) | Express API with TypeScript and MongoDB | Run `npm ci` and `npm run dev` from `backend/` after configuring the environment. |

See the [Flutter guide](frontend/README.md) and [project documentation](frontend/docs/Civic_Connect_Project_Documentation.md).

## API setup

Start MongoDB and create a local `backend/.env` file. Set `MONGODB_URI` to your MongoDB connection string and `JWT_SECRET` to a long random secret. Keep this file out of Git.

The API defaults to port 4000. Check [GET /health](http://localhost:4000/health) after startup. Authentication routes are under `/api/auth`.

Run `npm run build` from `backend/` to compile the API and `flutter test` from `frontend/` to run the app tests.
