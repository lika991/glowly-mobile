# Glowly mobile
Fresh Flutter source, blue/white Material 3, five role workspaces, desktop phone-sized web preview. No English School code.

## Windows setup
Extract into D:\glowly\glowly_mobile. In PowerShell: `cd D:\glowly\glowly_mobile`, then `powershell -ExecutionPolicy Bypass -File .\SETUP.ps1`. The script generates the platform folders with your local Flutter SDK (3.41.6), installs packages and runs analyzer/tests. It does not overwrite lib or the old project. Then `flutter run -d chrome --web-port=3006`. If Flutter is not recognized in the parent terminal, add your SDK bin to PATH again.

## API mode
Start Laragon MySQL and run `php artisan serve --host=0.0.0.0 --port=8000` from D:\glowly\api. Choose API settings on login. Chrome: http://127.0.0.1:8000/api/v1; Android emulator: http://10.0.2.2:8000/api/v1; physical phone: PC LAN IP plus /api/v1. Laravel must permit CORS for web. Use HTTPS for deployment; cleartext Android is enabled only for local development. Session token saved in shared preferences for development; use secure token storage before production.

## Start all three projects
Start Laragon MySQL, then run `powershell -ExecutionPolicy Bypass -File .\RUN_GLOWLY_ALL.ps1` from this folder. The launcher starts the API on port 8000, the admin/owner site on port 8001, its Vite asset server, and the Flutter app in Chrome. It also opens the admin login page. Close the API, Admin, and Vite terminal windows to stop the services; press `q` in Flutter's terminal to stop the mobile app. The admin site uses the API's MySQL database settings from its local `.env`.

## Mobile workflows currently connected

The Flutter app connects to the Laravel API routes in `D:\glowly\api`. It supports customer registration and sign-in, session restore, role-based navigation, salon name/city search, catalog browsing, booking creation, booking status actions and history, job applications, profile editing, password changes, notification read status, review submission after completion, and payment records with salon/admin confirmation. The booking API validates staff schedules, leave, and overlapping appointments before it saves a booking.

Language and theme preferences (English/Khmer, light/dark) are saved on the device. Khmer translations cover key navigation and common workflows; some less-used labels and server-provided content may still appear in English.

## API contract and remaining integrations

The app uses the current API routes: public catalog (`salons`, `salons/{id}/staff`, `salons/{id}/reviews`, `services`, `categories`, `jobs`); protected profile (`me`, `password`); booking availability, creation, status and history; payment records and manual confirmation; reviews; notifications and read status; chat; role-scoped `manage/*`; admin user/salon workflows; Telegram OTP registration, account linking, password reset and sign-in; and staff QR attendance. Telegram sign-in sends a short-lived code only to the Telegram chat linked to the account. Customers can browse nearby salons using device location and open driving directions. The sign-up screen offers independent Email and Telegram methods. Email accounts use email/password without requiring Telegram; Telegram accounts use a Telegram chat ID and one-time code without requiring email. Staff, owners, and administrators need accounts created or assigned through the backend.

Telegram signup and login require `TELEGRAM_BOT_TOKEN` in the API environment. Email signup/login works without Telegram. Nearby distance sorting uses salon coordinates; native map display requires a Google Maps API key in the Android manifest and iOS app delegate (both currently contain placeholders). Attendance QR flows require owners/admins to select their salon ID; staff scan with camera permission. The payment workflow creates a record and allows manual confirmation; it does not connect to ABA Pay or settle KHQR transactions. Appointment reminders create in-app notifications through the Laravel scheduler; Firebase push delivery is not configured. Image uploads and a dedicated owner/admin web dashboard are also outside this Flutter app.

Run `flutter analyze` and the app's widget tests from this folder when you want to validate locally. Static analysis passed after these mobile changes; no live server or payment provider was exercised.
