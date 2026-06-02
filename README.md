# MediCare

Flutter mobile app with a PostgreSQL-backed API.

## Backend (PostgreSQL)

1. Create database and run schema:
   - `createdb medicare`
   - `psql -d medicare -f backend/schema.sql`
2. Configure env:
   - Copy `backend/.env.example` to `backend/.env`
   - Update `DATABASE_URL` and `JWT_SECRET`
3. Install and run:
   - `cd backend`
   - `npm install`
   - `npm run dev`

API runs on `http://localhost:4000/api`.

## Flutter App

1. Install dependencies:
   - `flutter pub get`
2. Run app:
   - `flutter run`

For Android emulator, app uses `http://10.0.2.2:4000/api` by default.
You can override at build time:

`flutter run --dart-define=API_BASE_URL=http://<your-host>:4000/api`

## Implemented Data Flow

- Register and login via backend JSON APIs.
- Session handling in `lib/services/app_session.dart`.
- API client in `lib/services/api_service.dart`.
- Patient QR now generated from real session/patient payload JSON.
- Medical record save now posts to backend.
