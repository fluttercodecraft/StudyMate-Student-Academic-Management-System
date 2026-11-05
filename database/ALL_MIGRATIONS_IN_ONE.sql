-- =============================================================================
-- StudyMate PostgreSQL Database Schema (001_schema.sql)
-- Complete schema for StudyMate - Student Learning & Academic Management System
-- =============================================================================

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 1. PROFILES (Extends Supabase auth.users)
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    email TEXT NOT NULL,
    role TEXT NOT NULL DEFAULT 'student' CHECK (role IN ('student', 'teacher', 'administrator', 'admin')),
    department TEXT,
    semester TEXT,
    section TEXT,
    subject TEXT,
    "profileImageUrl" TEXT,
    profile_image_url TEXT,
    "fcmToken" TEXT,
    fcm_token TEXT,
    "createdAt" TIMESTAMPTZ DEFAULT NOW(),
    "updatedAt" TIMESTAMPTZ DEFAULT NOW(),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. DEPARTMENTS
CREATE TABLE IF NOT EXISTS public.departments (
    id TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::text,
    name TEXT NOT NULL UNIQUE,
    code TEXT,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 3. COURSES
CREATE TABLE IF NOT EXISTS public.courses (
    id TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::text,
    "courseId" TEXT,
    course_id TEXT,
    "courseName" TEXT NOT NULL,
    course_name TEXT,
    "courseCode" TEXT,
    course_code TEXT,
    description TEXT,
    department TEXT,
    semester TEXT,
    "teacherId" TEXT NOT NULL,
    teacher_id TEXT,
    "teacherName" TEXT,
    teacher_name TEXT,
    "teacherEmail" TEXT,
    teacher_email TEXT,
    "studentIds" JSONB DEFAULT '[]'::jsonb,
    student_ids JSONB DEFAULT '[]'::jsonb,
    "isActive" BOOLEAN DEFAULT TRUE,
    is_active BOOLEAN DEFAULT TRUE,
    "createdAt" TIMESTAMPTZ DEFAULT NOW(),
    "updatedAt" TIMESTAMPTZ DEFAULT NOW(),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 4. CLASSES / TIMETABLE
CREATE TABLE IF NOT EXISTS public.classes (
    id TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::text,
    "courseId" TEXT,
    course_id TEXT,
    "courseName" TEXT,
    course_name TEXT,
    "teacherId" TEXT,
    teacher_id TEXT,
    "teacherName" TEXT,
    teacher_name TEXT,
    day TEXT,
    time TEXT,
    room TEXT,
    department TEXT,
    semester TEXT,
    section TEXT,
    "createdAt" TIMESTAMPTZ DEFAULT NOW(),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 5. ASSIGNMENTS
CREATE TABLE IF NOT EXISTS public.assignments (
    id TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::text,
    "courseId" TEXT,
    course_id TEXT,
    "courseName" TEXT,
    course_name TEXT,
    title TEXT NOT NULL,
    description TEXT,
    "dueDate" TEXT,
    due_date TEXT,
    "teacherId" TEXT NOT NULL,
    teacher_id TEXT,
    "fileUrl" TEXT,
    file_url TEXT,
    "fileName" TEXT,
    file_name TEXT,
    "createdAt" TIMESTAMPTZ DEFAULT NOW(),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 6. ASSIGNMENT SUBMISSIONS
CREATE TABLE IF NOT EXISTS public.assignment_submissions (
    id TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::text,
    "assignmentId" TEXT,
    assignment_id TEXT,
    "studentId" TEXT NOT NULL,
    student_id TEXT,
    "studentName" TEXT,
    student_name TEXT,
    "fileUrl" TEXT,
    file_url TEXT,
    "fileName" TEXT,
    file_name TEXT,
    "submissionText" TEXT,
    submission_text TEXT,
    "submittedAt" TIMESTAMPTZ DEFAULT NOW(),
    submitted_at TIMESTAMPTZ DEFAULT NOW(),
    marks NUMERIC,
    feedback TEXT
);

-- 7. ATTENDANCE
CREATE TABLE IF NOT EXISTS public.attendance (
    id TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::text,
    "sessionId" TEXT,
    session_id TEXT,
    "courseId" TEXT,
    course_id TEXT,
    "courseName" TEXT,
    course_name TEXT,
    date TEXT,
    department TEXT,
    semester TEXT,
    section TEXT,
    "teacherId" TEXT,
    teacher_id TEXT,
    records JSONB DEFAULT '{}'::jsonb,
    "updatedAt" TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    "createdAt" TIMESTAMPTZ DEFAULT NOW(),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 8. MARKS
CREATE TABLE IF NOT EXISTS public.marks (
    id TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::text,
    "sheetId" TEXT,
    sheet_id TEXT,
    "courseId" TEXT,
    course_id TEXT,
    "courseName" TEXT,
    course_name TEXT,
    type TEXT,
    title TEXT,
    "totalMarks" NUMERIC DEFAULT 100,
    total_marks NUMERIC DEFAULT 100,
    department TEXT,
    semester TEXT,
    section TEXT,
    "teacherId" TEXT,
    teacher_id TEXT,
    records JSONB DEFAULT '{}'::jsonb,
    "updatedAt" TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    "createdAt" TIMESTAMPTZ DEFAULT NOW(),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 9. NOTES / STUDY MATERIALS
CREATE TABLE IF NOT EXISTS public.notes (
    id TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::text,
    "courseId" TEXT,
    course_id TEXT,
    "courseName" TEXT,
    course_name TEXT,
    title TEXT NOT NULL,
    description TEXT,
    "teacherId" TEXT,
    teacher_id TEXT,
    "teacherName" TEXT,
    teacher_name TEXT,
    "fileName" TEXT,
    file_name TEXT,
    "fileUrl" TEXT,
    file_url TEXT,
    "fileData" TEXT,
    file_data TEXT,
    department TEXT,
    semester TEXT,
    "createdAt" TIMESTAMPTZ DEFAULT NOW(),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 10. QUIZZES
CREATE TABLE IF NOT EXISTS public.quizzes (
    id TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::text,
    "quizId" TEXT,
    quiz_id TEXT,
    title TEXT NOT NULL,
    "courseId" TEXT,
    course_id TEXT,
    "courseName" TEXT,
    course_name TEXT,
    date TEXT,
    "durationMinutes" INTEGER DEFAULT 15,
    duration_minutes INTEGER DEFAULT 15,
    "questionCount" INTEGER DEFAULT 0,
    question_count INTEGER DEFAULT 0,
    "teacherId" TEXT,
    teacher_id TEXT,
    questions JSONB DEFAULT '[]'::jsonb,
    "createdAt" TIMESTAMPTZ DEFAULT NOW(),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 11. QUIZ RESULTS
CREATE TABLE IF NOT EXISTS public.quiz_results (
    id TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::text,
    "quizId" TEXT,
    quiz_id TEXT,
    "studentId" TEXT NOT NULL,
    student_id TEXT,
    score INTEGER DEFAULT 0,
    total INTEGER DEFAULT 0,
    "submittedAt" TIMESTAMPTZ DEFAULT NOW(),
    submitted_at TIMESTAMPTZ DEFAULT NOW()
);

-- 12. NOTIFICATIONS
CREATE TABLE IF NOT EXISTS public.notifications (
    id TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::text,
    "userId" TEXT NOT NULL,
    user_id TEXT,
    title TEXT NOT NULL,
    message TEXT NOT NULL,
    type TEXT DEFAULT 'general',
    "relatedId" TEXT,
    related_id TEXT,
    "isRead" BOOLEAN DEFAULT FALSE,
    is_read BOOLEAN DEFAULT FALSE,
    "createdAt" TIMESTAMPTZ DEFAULT NOW(),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 13. ENROLLMENTS
CREATE TABLE IF NOT EXISTS public.enrollments (
    id TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::text,
    "courseId" TEXT NOT NULL,
    course_id TEXT,
    "studentId" TEXT NOT NULL,
    student_id TEXT,
    "enrolledAt" TIMESTAMPTZ DEFAULT NOW(),
    enrolled_at TIMESTAMPTZ DEFAULT NOW()
);

-- Performance Indexes
CREATE INDEX IF NOT EXISTS idx_profiles_role ON public.profiles(role);
CREATE INDEX IF NOT EXISTS idx_courses_teacher ON public.courses("teacherId");
CREATE INDEX IF NOT EXISTS idx_classes_course ON public.classes("courseId");
CREATE INDEX IF NOT EXISTS idx_assignments_course ON public.assignments("courseId");
CREATE INDEX IF NOT EXISTS idx_attendance_course ON public.attendance("courseId");
CREATE INDEX IF NOT EXISTS idx_marks_course ON public.marks("courseId");
CREATE INDEX IF NOT EXISTS idx_notes_course ON public.notes("courseId");
CREATE INDEX IF NOT EXISTS idx_quizzes_course ON public.quizzes("courseId");
CREATE INDEX IF NOT EXISTS idx_quiz_results_quiz ON public.quiz_results("quizId");
CREATE INDEX IF NOT EXISTS idx_quiz_results_student ON public.quiz_results("studentId");
CREATE INDEX IF NOT EXISTS idx_notifications_user ON public.notifications("userId");
-- =============================================================================
-- StudyMate PostgreSQL Database Functions & Triggers (002_functions.sql)
-- =============================================================================

-- Function to automatically update the 'updated_at' timestamp
CREATE OR REPLACE FUNCTION public.handle_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = TIMEZONE('utc'::text, NOW());
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Triggers for updated_at
DROP TRIGGER IF EXISTS set_profiles_updated_at ON public.profiles;
CREATE TRIGGER set_profiles_updated_at
BEFORE UPDATE ON public.profiles
FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

DROP TRIGGER IF EXISTS set_courses_updated_at ON public.courses;
CREATE TRIGGER set_courses_updated_at
BEFORE UPDATE ON public.courses
FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

DROP TRIGGER IF EXISTS set_attendance_updated_at ON public.attendance;
CREATE TRIGGER set_attendance_updated_at
BEFORE UPDATE ON public.attendance
FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

DROP TRIGGER IF EXISTS set_marks_updated_at ON public.marks;
CREATE TRIGGER set_marks_updated_at
BEFORE UPDATE ON public.marks
FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

-- Trigger to automatically create a profile when a new user signs up via Supabase Auth
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.profiles (
        id,
        name,
        email,
        role,
        department,
        semester,
        section,
        subject,
        profile_image_url,
        "profileImageUrl"
    )
    VALUES (
        NEW.id,
        COALESCE(NEW.raw_user_meta_data->>'name', NEW.raw_user_meta_data->>'full_name', 'StudyMate User'),
        NEW.email,
        COALESCE(NEW.raw_user_meta_data->>'role', 'student'),
        NEW.raw_user_meta_data->>'department',
        NEW.raw_user_meta_data->>'semester',
        NEW.raw_user_meta_data->>'section',
        NEW.raw_user_meta_data->>'subject',
        NEW.raw_user_meta_data->>'profile_image_url',
        NEW.raw_user_meta_data->>'profile_image_url'
    )
    ON CONFLICT (id) DO UPDATE SET
        name = EXCLUDED.name,
        email = EXCLUDED.email,
        updated_at = NOW(),
        "updatedAt" = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Enable Realtime publication safely
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime'
    ) THEN
        CREATE PUBLICATION supabase_realtime;
    END IF;
END $$;

DO $$
DECLARE
    tbl text;
    tables text[] := ARRAY[
        'profiles', 'courses', 'classes', 'assignments', 'assignment_submissions',
        'attendance', 'marks', 'notes', 'quizzes', 'quiz_results', 'notifications', 'enrollments'
    ];
BEGIN
    FOREACH tbl IN ARRAY tables LOOP
        BEGIN
            EXECUTE format('ALTER PUBLICATION supabase_realtime ADD TABLE public.%I', tbl);
        EXCEPTION 
            WHEN duplicate_object THEN NULL;
            WHEN others THEN NULL;
        END;
    END LOOP;
END $$;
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
-- =============================================================================
-- StudyMate Initial Seed Data (005_seed_data.sql)
-- Initial departments and academic configuration
-- =============================================================================

INSERT INTO public.departments (name, code, description)
VALUES 
    ('Computer Science', 'CS', 'Department of Computer Science and Engineering'),
    ('Software Engineering', 'SE', 'Department of Software Engineering'),
    ('Information Technology', 'IT', 'Department of Information Technology'),
    ('Data Science', 'DS', 'Department of Data Science and AI'),
    ('Electrical Engineering', 'EE', 'Department of Electrical Engineering'),
    ('Business Administration', 'BBA', 'Department of Business Administration')
ON CONFLICT (name) DO NOTHING;
