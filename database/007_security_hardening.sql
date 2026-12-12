-- =============================================================================
-- StudyMate Migration 007: security hardening found by auditing the LIVE project
-- Run AFTER 006. Safe to re-run. No tables, columns, rows or files are removed.
--
-- Why this exists: the live Supabase project has policies that are not in
-- 001-005 ("StudyMate ... access" = allow everything, and duplicate profile
-- policies). 006 does not remove them, and permissive policies are OR-ed, so
-- without 007 the 006 lockdown would not take effect on assignments,
-- attendance, quizzes and profiles.
-- =============================================================================
BEGIN;

-- 1. Remove policies that exist only on the live project and allow too much
DROP POLICY IF EXISTS "StudyMate assignments access" ON public.assignments;
DROP POLICY IF EXISTS "StudyMate attendance access"  ON public.attendance;
DROP POLICY IF EXISTS "StudyMate quizzes access"     ON public.quizzes;
DROP POLICY IF EXISTS "Users can view own profile"   ON public.profiles;
DROP POLICY IF EXISTS "Users can update own profile" ON public.profiles;

-- 2. Pin search_path on every function in public that does not have one
DO $$
DECLARE f RECORD;
BEGIN
    FOR f IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = 'public' AND p.prokind = 'f' AND p.proconfig IS NULL
    LOOP
        EXECUTE format('ALTER FUNCTION %s SET search_path = public', f.sig);
    END LOOP;
END $$;

-- 3. Function execution: nobody is anonymous-callable; internal/trigger
--    functions are not callable through the API at all.
DO $$
DECLARE f RECORD;
BEGIN
    FOR f IN
        SELECT p.oid::regprocedure AS sig, p.proname
        FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = 'public' AND p.prokind = 'f'
    LOOP
        EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon', f.sig);
        -- _pick_sync_* are pure helpers that the column-sync triggers call with the
        -- caller's rights, so signed-in users must keep EXECUTE on them.
        IF f.proname IN ('current_user_role', 'is_admin', 'is_active_authenticated',
                         'get_student_attendance', 'get_student_marks',
                         'notify_assignment_teacher')
           OR f.proname LIKE '\_pick\_sync\_%' THEN
            EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated', f.sig);
        ELSE
            EXECUTE format('REVOKE ALL ON FUNCTION %s FROM authenticated', f.sig);
        END IF;
    END LOOP;
END $$;

-- 4. Table privileges: RLS does not cover TRUNCATE/REFERENCES/TRIGGER.
--    Anonymous visitors only need to read department names (register screen).
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM anon;
GRANT SELECT ON public.departments TO anon;
REVOKE TRUNCATE, REFERENCES, TRIGGER ON ALL TABLES IN SCHEMA public FROM authenticated;

-- 5. Storage: private buckets for documents, size and type limits.
--    (Buckets were empty when audited, so no existing links break.)
UPDATE storage.buckets SET public = FALSE,
       file_size_limit = 10485760,
       allowed_mime_types = ARRAY['application/pdf','image/png','image/jpeg',
           'text/plain','application/msword',
           'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
           'application/vnd.openxmlformats-officedocument.presentationml.presentation']
 WHERE id IN ('assignment-files', 'study-materials');
-- Avatars stay public (shown to other users) but are small images only.
UPDATE storage.buckets SET file_size_limit = 2097152,
       allowed_mime_types = ARRAY['image/png','image/jpeg','image/webp']
 WHERE id = 'profile-images';

-- Uploads must go into a folder named after the uploader's user id
DROP POLICY IF EXISTS "Authenticated users upload own assignment files" ON storage.objects;
CREATE POLICY "Authenticated users upload own assignment files"
ON storage.objects FOR INSERT TO authenticated
WITH CHECK (
    bucket_id = 'assignment-files'
    AND public.is_active_authenticated()
    AND (storage.foldername(name))[1] = auth.uid()::text
);
DROP POLICY IF EXISTS "Only Teachers and Admins upload study materials" ON storage.objects;
CREATE POLICY "Only Teachers and Admins upload study materials"
ON storage.objects FOR INSERT TO authenticated
WITH CHECK (
    bucket_id = 'study-materials'
    AND public.current_user_role() IN ('teacher', 'administrator', 'admin')
    AND (storage.foldername(name))[1] = auth.uid()::text
);

COMMIT;
