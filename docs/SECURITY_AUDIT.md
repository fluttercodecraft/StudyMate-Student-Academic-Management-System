# StudyMate security audit (2026-12-10)

Scope: repository (branch `feature/supabase-reconnection`) and the **live** Supabase project `Studymate`
(`iabghehjetpnwfiyjedv`), inspected read-only. Nothing was changed on the live project.
Flutter is not installed in the audit environment, so `flutter analyze` / `flutter test` were **not run** locally (CI runs them).

## Findings

| # | Severity | Where | Problem | Status |
|---|----------|-------|---------|--------|
| 1 | **Critical** | live `handle_new_user()` | Role is copied from client-supplied signup data. Anyone can register as `administrator`. | Fixed in 006 (not applied live yet) |
| 2 | **Critical** | live policies `StudyMate assignments/attendance/quizzes access` | `FOR ALL USING (true)` for every signed-in user: students can create, edit and delete assignments and quizzes and read every attendance sheet. 006 does **not** remove them. | Fixed in 007 (not applied live yet) |
| 3 | High | live profiles, courses, marks, notes, enrollments, classes, departments | Every signed-in user can read all rows (`USING (true)`), including all student emails and all marks. | Fixed in 006 |
| 4 | High | live storage policies | No ownership checks: any signed-in user can read, replace or delete anyone's files. Buckets are public. | Fixed in 006 + 007 |
| 5 | High | live `notifications` insert policy | `WITH CHECK (true)`: anyone can send notifications to anyone. | Fixed in 006 |
| 6 | High | app: login screen | "Quick Demo Login" opens the admin dashboard with no credentials, and the whole app still runs on in-memory dummy data, so client-side screens are the only access control. | Demo login now debug-only. Full Supabase reconnection still to do. |
| 7 | Medium | live SECURITY DEFINER functions | Callable by anonymous users through the API; `search_path` not pinned. | Fixed in 007 |
| 8 | Medium | app `AuthService` | Client wrote `role` in a profile upsert; raw exception text shown to users; profile update accepted any field. | Fixed |
| 9 | Medium | app `main.dart` | Printed profile rows from the database to logs on every start. | Fixed |
| 10 | Medium | app `SupabaseStorageRef` | Overwrote files (`upsert`), no per-user folder, public URLs for documents. | Fixed |
| 11 | Low | live table grants | `anon` holds TRUNCATE/REFERENCES/TRIGGER on all tables (RLS does not cover TRUNCATE; the API does not expose it). | Fixed in 007 |
| 12 | Low | Auth settings | Leaked-password protection is off. | **You must enable it** (Dashboard > Authentication) |

Not an issue: the `sb_publishable_...` key in the app is meant to be public. No service-role key was found in the code or in git history (50 commits checked).

## Who can do what (after 006 + 007)

| Table | Read | Insert | Update | Delete |
|-------|------|--------|--------|--------|
| profiles | self; teachers/admin read others | self (student/teacher only; teacher starts inactive) | self (not role/status/email) ; admin any | admin |
| departments | anyone (names only) | admin | admin | admin |
| courses, classes, assignments, notes, quizzes | active users | owning teacher / admin | owning teacher / admin | owning teacher / admin |
| assignment_submissions | the student, owning teacher, admin | student for self (no marks) | student until graded; teacher grades own | owning teacher / admin |
| attendance, marks | owning teacher / admin; students only through `get_student_*()` for their own row | owning teacher / admin | same | same |
| quiz_results | student own, teachers, admin | student own | teacher / admin | teacher / admin |
| notifications | recipient | teacher/admin, or to self; students use `notify_assignment_teacher()` | recipient | recipient |
| enrollments | student own, course teacher, admin | student self, course teacher, admin | - | same |
| storage `assignment-files` (private) | owner, teachers, admin | own folder only | - | owner / admin |
| storage `study-materials` (private) | active users | teacher/admin, own folder | - | owning teacher / admin |
| storage `profile-images` (public) | anyone | own folder | own | own |

## Remaining risks (not fixed)

- **App is not yet using Supabase login.** Until login/register/data screens use Supabase, server-side rules protect nothing in practice and the dummy store ships in the app.
- Dummy admin-created users get the default password `123456` (`user_form_dialog.dart`). Real admin-created accounts must go through an Edge Function with the service key kept server-side.
- Quizzes: students can read correct answers and submit any score; needs server-side grading.
- Study materials are readable by every active user (not per course).
- File type is checked only by the bucket's MIME allow-list, not by content.
- No rate limiting beyond Supabase Auth defaults; email confirmation setting not verified.
- No GitHub branch protection or secret scanning could be checked from here; enable both on `main`.
