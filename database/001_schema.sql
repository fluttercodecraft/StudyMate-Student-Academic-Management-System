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
