HS MUSIC AI — PHASE 3.5: STUDENT LOGIN + CLOUD SYNC

WHAT IS INCLUDED
- Premium Student Login and Create Account screen
- Student name, email, phone, course and branch profile
- Profile editing and persistent sign-in
- Passwords never stored as readable text in device mode
- Offline-first device backup for all saved Vocal AI sessions
- Artist Score verified-event backup
- Voice Coach daily-target backup
- Backup status, last sync, Sync Now and Restore controls
- Personalized Home greeting and account initials
- Optional free Supabase email login and multi-device sync
- User-specific Row Level Security database policies
- Safe restore confirmation before replacing local data
- Automated login, password-storage, backup and navigation tests

MOBILE TEST — NO CLOUD SETUP REQUIRED
1. Extract this complete ZIP into a new folder.
2. Open the hs_music_ai folder in Android Studio or VS Code.
3. Run:
   flutter clean
   flutter pub get
   flutter run
4. Tap the profile circle at the top-right of Home.
5. Select Create Account and make a test student account.
6. Check profile details, Edit Profile and Save Backup.
7. Sign out, then sign in again with the same email and password.
8. Confirm Home shows the student's first name and initials.
9. Confirm all existing app modules still work.

OPTIONAL REAL CLOUD SETUP
1. Create a free Supabase project.
2. Open Supabase SQL Editor and run:
   supabase/PHASE_3_5_SETUP.sql
3. Copy the Project URL and Publishable Key from Supabase Connect.
4. Run the app with:
   flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
5. Create an account, verify the email if requested, and sign in.

SECURITY
- Never put a Supabase service-role key inside the app.
- Only use the public Publishable Key with Row Level Security enabled.
- Each signed-in student can read and write only their own profile and sync row.
