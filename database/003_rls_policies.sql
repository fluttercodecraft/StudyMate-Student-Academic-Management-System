-- =============================================================================
-- StudyMate Row Level Security (RLS) Policies (003_rls_policies.sql)
-- =============================================================================

-- Enable Row Level Security on all tables
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.departments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.courses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.classes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.assignments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.assignment_submissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.attendance ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.marks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.quizzes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.quiz_results ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.enrollments ENABLE ROW LEVEL SECURITY;

-- Helper function: get current user role
CREATE OR REPLACE FUNCTION public.current_user_role()
RETURNS TEXT AS $$
    SELECT role FROM public.profiles WHERE id = auth.uid();
$$ LANGUAGE sql STABLE SECURITY DEFINER;

-- -----------------------------------------------------------------------------
-- 1. PROFILES POLICIES
-- -----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Profiles are readable by authenticated users" ON public.profiles;
CREATE POLICY "Profiles are readable by authenticated users"
ON public.profiles FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "Users can insert their own profile" ON public.profiles;
CREATE POLICY "Users can insert their own profile"
ON public.profiles FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "Users can update their own profile" ON public.profiles;
CREATE POLICY "Users can update their own profile"
ON public.profiles FOR UPDATE
TO authenticated
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "Admins can manage all profiles" ON public.profiles;
CREATE POLICY "Admins can manage all profiles"
ON public.profiles FOR ALL
TO authenticated
USING (public.current_user_role() IN ('administrator', 'admin'));

-- -----------------------------------------------------------------------------
-- 2. DEPARTMENTS POLICIES
-- -----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Departments readable by authenticated users" ON public.departments;
CREATE POLICY "Departments readable by authenticated users"
ON public.departments FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "Admins & Teachers can manage departments" ON public.departments;
CREATE POLICY "Admins & Teachers can manage departments"
ON public.departments FOR ALL
TO authenticated
USING (public.current_user_role() IN ('teacher', 'administrator', 'admin'));

-- -----------------------------------------------------------------------------
-- 3. COURSES POLICIES
-- -----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Courses readable by all authenticated users" ON public.courses;
CREATE POLICY "Courses readable by all authenticated users"
ON public.courses FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "Teachers and Admins can create courses" ON public.courses;
CREATE POLICY "Teachers and Admins can create courses"
ON public.courses FOR INSERT
TO authenticated
WITH CHECK (public.current_user_role() IN ('teacher', 'administrator', 'admin'));

DROP POLICY IF EXISTS "Teachers can update own courses" ON public.courses;
CREATE POLICY "Teachers can update own courses"
ON public.courses FOR UPDATE
TO authenticated
USING (teacher_id = auth.uid()::text OR public.current_user_role() IN ('administrator', 'admin'));

DROP POLICY IF EXISTS "Teachers can delete own courses" ON public.courses;
CREATE POLICY "Teachers can delete own courses"
ON public.courses FOR DELETE
TO authenticated
USING (teacher_id = auth.uid()::text OR public.current_user_role() IN ('administrator', 'admin'));

-- -----------------------------------------------------------------------------
-- 4. CLASSES / TIMETABLE POLICIES
-- -----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Classes readable by authenticated users" ON public.classes;
CREATE POLICY "Classes readable by authenticated users"
ON public.classes FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "Teachers and Admins can manage classes" ON public.classes;
CREATE POLICY "Teachers and Admins can manage classes"
ON public.classes FOR ALL
TO authenticated
USING (public.current_user_role() IN ('teacher', 'administrator', 'admin'));

-- -----------------------------------------------------------------------------
-- 5. ASSIGNMENTS POLICIES
-- -----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Assignments readable by authenticated users" ON public.assignments;
CREATE POLICY "Assignments readable by authenticated users"
ON public.assignments FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "Teachers and Admins can manage assignments" ON public.assignments;
CREATE POLICY "Teachers and Admins can manage assignments"
ON public.assignments FOR ALL
TO authenticated
USING (public.current_user_role() IN ('teacher', 'administrator', 'admin'));

-- -----------------------------------------------------------------------------
-- 6. ASSIGNMENT SUBMISSIONS POLICIES
-- -----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Students can view own submissions, Teachers view course submissions" ON public.assignment_submissions;
CREATE POLICY "Students can view own submissions, Teachers view course submissions"
ON public.assignment_submissions FOR SELECT
TO authenticated
USING (
    student_id = auth.uid()::text 
    OR "studentId" = auth.uid()::text
    OR public.current_user_role() IN ('teacher', 'administrator', 'admin')
);

DROP POLICY IF EXISTS "Students can create submissions" ON public.assignment_submissions;
CREATE POLICY "Students can create submissions"
ON public.assignment_submissions FOR INSERT
TO authenticated
WITH CHECK (
    student_id = auth.uid()::text 
    OR "studentId" = auth.uid()::text
);

DROP POLICY IF EXISTS "Teachers and students can update submissions" ON public.assignment_submissions;
CREATE POLICY "Teachers and students can update submissions"
ON public.assignment_submissions FOR UPDATE
TO authenticated
USING (
    student_id = auth.uid()::text 
    OR "studentId" = auth.uid()::text
    OR public.current_user_role() IN ('teacher', 'administrator', 'admin')
);

-- -----------------------------------------------------------------------------
-- 7. ATTENDANCE POLICIES
-- -----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Attendance readable by authenticated users" ON public.attendance;
CREATE POLICY "Attendance readable by authenticated users"
ON public.attendance FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "Teachers and Admins can manage attendance" ON public.attendance;
CREATE POLICY "Teachers and Admins can manage attendance"
ON public.attendance FOR ALL
TO authenticated
USING (public.current_user_role() IN ('teacher', 'administrator', 'admin'));

-- -----------------------------------------------------------------------------
-- 8. MARKS POLICIES
-- -----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Marks readable by authenticated users" ON public.marks;
CREATE POLICY "Marks readable by authenticated users"
ON public.marks FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "Teachers and Admins can manage marks" ON public.marks;
CREATE POLICY "Teachers and Admins can manage marks"
ON public.marks FOR ALL
TO authenticated
USING (public.current_user_role() IN ('teacher', 'administrator', 'admin'));

-- -----------------------------------------------------------------------------
-- 9. NOTES / STUDY MATERIALS POLICIES
-- -----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Notes readable by authenticated users" ON public.notes;
CREATE POLICY "Notes readable by authenticated users"
ON public.notes FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "Teachers and Admins can manage notes" ON public.notes;
CREATE POLICY "Teachers and Admins can manage notes"
ON public.notes FOR ALL
TO authenticated
USING (public.current_user_role() IN ('teacher', 'administrator', 'admin'));

-- -----------------------------------------------------------------------------
-- 10. QUIZZES POLICIES
-- -----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Quizzes readable by authenticated users" ON public.quizzes;
CREATE POLICY "Quizzes readable by authenticated users"
ON public.quizzes FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "Teachers and Admins can manage quizzes" ON public.quizzes;
CREATE POLICY "Teachers and Admins can manage quizzes"
ON public.quizzes FOR ALL
TO authenticated
USING (public.current_user_role() IN ('teacher', 'administrator', 'admin'));

-- -----------------------------------------------------------------------------
-- 11. QUIZ RESULTS POLICIES
-- -----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Quiz results readable by student or teachers" ON public.quiz_results;
CREATE POLICY "Quiz results readable by student or teachers"
ON public.quiz_results FOR SELECT
TO authenticated
USING (
    student_id = auth.uid()::text 
    OR "studentId" = auth.uid()::text
    OR public.current_user_role() IN ('teacher', 'administrator', 'admin')
);

DROP POLICY IF EXISTS "Students can insert own quiz result" ON public.quiz_results;
CREATE POLICY "Students can insert own quiz result"
ON public.quiz_results FOR INSERT
TO authenticated
WITH CHECK (
    student_id = auth.uid()::text 
    OR "studentId" = auth.uid()::text
);

DROP POLICY IF EXISTS "Students and teachers can update quiz results" ON public.quiz_results;
CREATE POLICY "Students and teachers can update quiz results"
ON public.quiz_results FOR UPDATE
TO authenticated
USING (
    student_id = auth.uid()::text 
    OR "studentId" = auth.uid()::text
    OR public.current_user_role() IN ('teacher', 'administrator', 'admin')
);

-- -----------------------------------------------------------------------------
-- 12. NOTIFICATIONS POLICIES
-- -----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Users can read own notifications" ON public.notifications;
CREATE POLICY "Users can read own notifications"
ON public.notifications FOR SELECT
TO authenticated
USING (
    user_id = auth.uid()::text 
    OR "userId" = auth.uid()::text
);

DROP POLICY IF EXISTS "Users or teachers can insert notifications" ON public.notifications;
CREATE POLICY "Users or teachers can insert notifications"
ON public.notifications FOR INSERT
TO authenticated
WITH CHECK (true);

DROP POLICY IF EXISTS "Users can update own notifications" ON public.notifications;
CREATE POLICY "Users can update own notifications"
ON public.notifications FOR UPDATE
TO authenticated
USING (
    user_id = auth.uid()::text 
    OR "userId" = auth.uid()::text
);

DROP POLICY IF EXISTS "Users can delete own notifications" ON public.notifications;
CREATE POLICY "Users can delete own notifications"
ON public.notifications FOR DELETE
TO authenticated
USING (
    user_id = auth.uid()::text 
    OR "userId" = auth.uid()::text
);

-- -----------------------------------------------------------------------------
-- 13. ENROLLMENTS POLICIES
-- -----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Enrollments readable by authenticated users" ON public.enrollments;
CREATE POLICY "Enrollments readable by authenticated users"
ON public.enrollments FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "Users can enroll themselves or teachers manage" ON public.enrollments;
CREATE POLICY "Users can enroll themselves or teachers manage"
ON public.enrollments FOR ALL
TO authenticated
USING (
    student_id = auth.uid()::text 
    OR public.current_user_role() IN ('teacher', 'administrator', 'admin')
);

