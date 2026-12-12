-- Undo 007 (restores the LESS secure state). Run only if 007 breaks something.
BEGIN;
-- re-open anonymous/public function and table access exactly as Supabase defaults
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO PUBLIC, anon, authenticated;
GRANT ALL ON ALL TABLES IN SCHEMA public TO anon, authenticated;
UPDATE storage.buckets SET public = TRUE, file_size_limit = NULL, allowed_mime_types = NULL
 WHERE id IN ('assignment-files', 'study-materials', 'profile-images');
-- put back the previous upload policies from 006
DROP POLICY IF EXISTS "Authenticated users upload own assignment files" ON storage.objects;
CREATE POLICY "Authenticated users upload own assignment files"
ON storage.objects FOR INSERT TO authenticated
WITH CHECK (bucket_id = 'assignment-files' AND public.is_active_authenticated());
DROP POLICY IF EXISTS "Only Teachers and Admins upload study materials" ON storage.objects;
CREATE POLICY "Only Teachers and Admins upload study materials"
ON storage.objects FOR INSERT TO authenticated
WITH CHECK (bucket_id = 'study-materials'
    AND public.current_user_role() IN ('teacher', 'administrator', 'admin'));
-- The five open policies removed by 007 are NOT restored on purpose.
-- search_path pinning is harmless and is left in place.
COMMIT;
