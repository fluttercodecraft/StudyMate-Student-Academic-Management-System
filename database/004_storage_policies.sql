-- =============================================================================
-- StudyMate Supabase Storage Configuration & Policies (004_storage_policies.sql)
-- =============================================================================

-- Create standard storage buckets if they don't exist
INSERT INTO storage.buckets (id, name, public)
VALUES 
    ('profile-images', 'profile-images', true),
    ('assignment-files', 'assignment-files', true),
    ('study-materials', 'study-materials', true)
ON CONFLICT (id) DO UPDATE SET public = EXCLUDED.public;

-- -----------------------------------------------------------------------------
-- Profile Images Storage Policies
-- -----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Profile images are publicly accessible" ON storage.objects;
CREATE POLICY "Profile images are publicly accessible"
ON storage.objects FOR SELECT
TO public
USING (bucket_id = 'profile-images');

DROP POLICY IF EXISTS "Authenticated users can upload profile images" ON storage.objects;
CREATE POLICY "Authenticated users can upload profile images"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'profile-images');

DROP POLICY IF EXISTS "Users can update their own profile images" ON storage.objects;
CREATE POLICY "Users can update their own profile images"
ON storage.objects FOR UPDATE
TO authenticated
USING (bucket_id = 'profile-images');

DROP POLICY IF EXISTS "Users can delete their own profile images" ON storage.objects;
CREATE POLICY "Users can delete their own profile images"
ON storage.objects FOR DELETE
TO authenticated
USING (bucket_id = 'profile-images');

-- -----------------------------------------------------------------------------
-- Assignment Files Storage Policies
-- -----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Assignment files are accessible by authenticated users" ON storage.objects;
CREATE POLICY "Assignment files are accessible by authenticated users"
ON storage.objects FOR SELECT
TO authenticated
USING (bucket_id = 'assignment-files');

DROP POLICY IF EXISTS "Authenticated users can upload assignment files" ON storage.objects;
CREATE POLICY "Authenticated users can upload assignment files"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'assignment-files');

DROP POLICY IF EXISTS "Users can delete their assignment files" ON storage.objects;
CREATE POLICY "Users can delete their assignment files"
ON storage.objects FOR DELETE
TO authenticated
USING (bucket_id = 'assignment-files');

-- -----------------------------------------------------------------------------
-- Study Materials Storage Policies
-- -----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Study materials accessible by authenticated users" ON storage.objects;
CREATE POLICY "Study materials accessible by authenticated users"
ON storage.objects FOR SELECT
TO authenticated
USING (bucket_id = 'study-materials');

DROP POLICY IF EXISTS "Teachers and Admins can upload study materials" ON storage.objects;
CREATE POLICY "Teachers and Admins can upload study materials"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'study-materials');

DROP POLICY IF EXISTS "Teachers and Admins can delete study materials" ON storage.objects;
CREATE POLICY "Teachers and Admins can delete study materials"
ON storage.objects FOR DELETE
TO authenticated
USING (bucket_id = 'study-materials');

