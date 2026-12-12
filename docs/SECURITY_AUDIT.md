# StudyMate security audit (2026-12-10)

## Scope and safety

- Repository branch: `security/studymate-hardening`.
- Live Supabase project `Studymate` was inspected read-only.
- **No live database migrations or data changes were made.**
- Migrations 006, 007, and 008 are proposals on this branch only. The live project remains exposed to its existing policies until separately backed up, reconciled, approved, and migrated.

## Changes on this branch

| Area | Change | Verification |
|---|---|---|
| Signup authorization | Signup no longer creates an administrator from client-supplied role data; server trigger assigns trusted roles. Self-registered teachers remain inactive pending approval. | Existing database security tests |
| Authentication | Login, registration, password-reset request, and logout use Supabase Auth. Login fails closed when profile/role is missing, invalid, or inactive. | Flutter analyzer pending latest CI |
| Client password handling | Removed password storage from `UserModel` and local dummy login/registration methods. Admin local account creation/edit/delete is disabled rather than creating accounts with a shared password. | Secret scan; Flutter analyzer pending |
| Quiz privacy | Student quiz list is served through `get_student_quizzes()`, which strips answer-key fields. `submit_quiz_answers()` grades on the server, checks enrollment, validates answer indexes, and prevents repeat submissions. | Database tests |
| Quiz teacher access | Teachers can manage quizzes and results only for courses they own. | Database tests |
| Study materials | Notes are visible only to enrolled students, the owning course teacher, and admins. Teacher note management is restricted to owned courses. | Database tests |
| Storage | Study-material objects are readable by enrolled students only when linked to an accessible note; teachers are limited to their own storage folder; admins can access all. | Database tests |
| Supabase config | Client initialization uses the publishable key parameter and compile-time configuration. No service-role key is included. | Secret scan |
| CI | Flutter informational lints are non-fatal; analyzer warnings/errors remain fatal. | Latest CI run pending |

## Database test results

The security test suite now contains **71 checks** (seven new quiz regression cases were added for invalid indexes, malformed answer counts, no-result-on-invalid-attempt behavior, and unauthorized quiz deletion). The earlier completed database-security job passed on both:
- A fresh PostgreSQL test database applying migrations 001–008.
- A PostgreSQL drift fixture representing the known live-project differences.

The seven added cases are awaiting the current CI run; do not count them as passed until that run completes. These tests are not a live Supabase migration test. They do not prove that the live project has been changed or secured.

## Important live-project status

The live project was not modified. A fresh read-only inspection on 2026-12-11 confirmed:

- The live `quizzes` and `quiz_results` tables contain both snake_case and camelCase compatibility columns. The Flutter query fields `quiz_id`, `student_id`, and `submitted_at` exist, so this specific naming concern is not a confirmed schema mismatch.
- The live `quizzes` table still has permissive authenticated SELECT and ALL policies, including policies with `USING (true)` / `WITH CHECK (true)`.
- The live `quiz_results` table still permits students to insert their own rows directly and has an UPDATE policy that allows a student to target rows using their student ID. The live policy set is therefore not yet protected by the branch's server-side grading design.
- The live project did not expose the branch's `get_student_quizzes()` or `submit_quiz_answers(text, jsonb)` RPC functions at the time of inspection.
- The live schema has indexes on legacy camelCase quiz/result columns, but no unique quiz/student attempt constraint was found in the inspected indexes. Migration 008 currently relies on its transaction-scoped advisory lock to serialize duplicate submissions.

Do not assume the branch fixes are protecting current users yet. The live quiz security findings remain until migrations are separately backed up, reconciled, approved, and applied.

Before any production migration:
1. Back up the Supabase project.
2. Reconcile live schema and policy names with migrations 001–008.
3. Test against a separate Supabase project/branch.
4. Review the SQL and rollback plan.
5. Obtain explicit approval before applying anything to production.

## Remaining risks and incomplete work

1. **Production database is not yet hardened.** Migrations 006–008 have not been applied to the live project.
2. **Not all academic screens are connected to Supabase.** Courses, assignments, attendance, marks, notes, timetable, and notifications still contain local/dummy workflows. After real login, seeded demo records are cleared to avoid mixing demo data with authenticated users, but this is not a replacement for backend integration.
3. **Admin user management is intentionally disabled.** No shared default password is used. A server-side invitation Edge Function and admin user-list/edit workflow still need to be implemented and tested.
4. Password-reset email requests are connected, but the complete deep-link/recovery-password screen flow still needs end-to-end verification.
5. File upload MIME allow-lists do not guarantee file content is safe; content inspection and malware scanning are not implemented.
6. Supabase leaked-password protection must be enabled in Authentication settings.
7. No full Flutter unit/widget test suite currently covers the authentication and quiz workflows. CI runs the analyzer and executes tests only when present.
8. Branch protection and required-review settings on `main` still need to be enabled and verified.

## Production readiness

**Not production-ready.** The database test suite passing is a meaningful improvement, but the live database is unchanged, the remaining academic modules are not fully connected, and the latest Flutter CI run must pass before this branch can be considered verified.
