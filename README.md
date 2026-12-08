# StudyMate

StudyMate is a Flutter application for student learning and academic management. It has separate Student, Teacher, and Administrator experiences and uses Supabase for authentication, PostgreSQL data, and file storage.

## Current integration status

The `fix/studymate-auth-security` branch contains an in-progress Supabase reconnection.

Currently connected in this integration pass:
- Email/password sign-in, registration, password reset, and session restoration.
- Course listing, teacher course creation, and student enrollment.
- Assignment creation, student submissions, teacher review, and grading.
- Quiz listing and attempts, with server-side score calculation.
- Student attendance and marks reads.
- Student notifications.
- Private Storage access using authenticated signed download URLs.

Not yet fully connected or validated:
- Administrator user management and teacher approval workflows.
- Academic department/semester/subject management persistence.
- Teacher attendance and marks write workflows.
- Notes/material upload and timetable/class persistence.
- Profile editing and profile-image lifecycle.
- Full end-to-end tests for Student, Teacher, and Administrator permissions.

Do not treat the current branch as production-ready until these workflows and the database policies have been tested.

## Requirements

- Flutter SDK (the project environment currently targets Dart `^3.12.2`)
- Android Studio or another Android SDK installation for Android builds
- Supabase project

## Install and run

From the project root:

```powershell
flutter pub get
flutter analyze
flutter test
flutter run -d edge
```

To provide a different Supabase project at build time:

```powershell
flutter run -d edge --dart-define=SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_SUPABASE_PUBLISHABLE_KEY
```

The app has a development fallback Supabase URL and publishable key in `lib/core/config/supabase_config.dart`. A publishable/anon key is intended for client use; never put a Supabase service-role or secret key in a Flutter app or commit one to Git.

## Database

SQL files are in `database/`:

1. `001_schema.sql`
2. `002_functions.sql`
3. `003_rls_policies.sql`
4. `004_storage_policies.sql`
5. `005_seed_data.sql`
6. `006_qa_alignment_and_rls_hardening.sql`

Use a disposable Supabase project to validate the complete migration sequence before touching production. Migration 006 changes row-level security and makes the StudyMate Storage buckets private. Existing public file URLs will no longer work after it is applied; the Flutter client must obtain fresh signed URLs.

**Do not apply Migration 006 to the existing production project until its current schema, existing data, Storage objects, and migration history have been reconciled and backed up.** The SQL scripts are not automatically executed by the Flutter app.

A rollback script for Migration 006 is provided at `database/rollback/006_rollback.sql`. Review and test rollback behavior on a disposable database; a rollback is not a substitute for a backup.

## GitHub validation

GitHub Actions runs dependency installation, Flutter analysis, and widget tests for pushes to the integration branch and pull requests targeting the integration or main branches.

```powershell
flutter pub get
flutter analyze
flutter test
```

## Pull request

The current integration work is tracked in [PR #4](https://github.com/fluttercodecraft/StudyMate-Student-Academic-Management-System/pull/4). It is intentionally kept as a draft while the remaining integrations and database security checks are completed.
