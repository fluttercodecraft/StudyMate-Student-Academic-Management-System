-- Rollback for migration 008.
-- This rollback deliberately keeps the secure policy posture: it removes the
-- student quiz RPCs but does NOT restore direct quiz answer access or broad
-- study-material visibility. Students will temporarily be unable to take quizzes.
BEGIN;
DROP FUNCTION IF EXISTS public.submit_quiz_answers(text, jsonb);
DROP FUNCTION IF EXISTS public.get_student_quizzes();
COMMIT;
