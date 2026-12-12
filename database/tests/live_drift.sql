-- Objects that exist on the LIVE Studymate project but not in 001-005
-- (found by the read-only audit on 2026-12-10). Used to test against a faithful copy.
ALTER TABLE public.assignments ADD COLUMN IF NOT EXISTS "assignmentId" TEXT, ADD COLUMN IF NOT EXISTS assignment_id TEXT;
ALTER TABLE public.attendance  ADD COLUMN IF NOT EXISTS status TEXT;
CREATE POLICY "StudyMate assignments access" ON public.assignments FOR ALL TO authenticated USING (true) WITH CHECK (true);
CREATE POLICY "StudyMate attendance access"  ON public.attendance  FOR ALL TO authenticated USING (true) WITH CHECK (true);
CREATE POLICY "StudyMate quizzes access"     ON public.quizzes     FOR ALL TO authenticated USING (true) WITH CHECK (true);
CREATE POLICY "Users can view own profile"   ON public.profiles FOR SELECT TO authenticated USING (id = auth.uid());
CREATE POLICY "Users can update own profile" ON public.profiles FOR UPDATE TO authenticated USING (id = auth.uid()) WITH CHECK (id = auth.uid());
-- Supabase gives anon/authenticated broad default table grants
GRANT ALL ON ALL TABLES IN SCHEMA public TO anon, authenticated;
