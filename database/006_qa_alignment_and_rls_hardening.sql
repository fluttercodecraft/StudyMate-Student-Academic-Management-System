-- =============================================================================
-- StudyMate Migration 006: QA Alignment, Academic Hierarchy & RLS Hardening
-- File: database/006_qa_alignment_and_rls_hardening.sql
--
-- SAFETY GUARANTEES:
--   * Strictly additive & idempotent (NO DROP TABLE, NO DROP COLUMN, NO TRUNCATE).
--   * Preserves all existing records in every table.
--   * Foreign keys over legacy TEXT IDs use NOT VALID so pre-existing orphaned rows
--     do not block deployment, while all new writes are strictly validated.
--   * DO NOT run against Supabase without explicit review & approval.
-- =============================================================================
BEGIN;
-- -----------------------------------------------------------------------------
-- 1. SCHEMA ALIGNMENT (ADDITIVE COLUMNS & NEW TABLES)
-- -----------------------------------------------------------------------------
-- 1.1 PROFILES: account status support for Admin management + lookup indexes
ALTER TABLE public.profiles
    ADD COLUMN IF NOT EXISTS "isActive" BOOLEAN NOT NULL DEFAULT TRUE,
    ADD COLUMN IF NOT EXISTS is_active BOOLEAN NOT NULL DEFAULT TRUE;
CREATE INDEX IF NOT EXISTS idx_profiles_email ON public.profiles (lower(email));
CREATE INDEX IF NOT EXISTS idx_profiles_is_active ON public.profiles (is_active);
CREATE INDEX IF NOT EXISTS idx_profiles_academic ON public.profiles (department, semester, section);
-- 1.2 DEPARTMENTS: specialization tracks, curriculum availability, updatedAt
ALTER TABLE public.departments
    ADD COLUMN IF NOT EXISTS specializations JSONB NOT NULL DEFAULT '[]'::jsonb,
    ADD COLUMN IF NOT EXISTS "isCurriculumAvailable" BOOLEAN NOT NULL DEFAULT TRUE,
    ADD COLUMN IF NOT EXISTS is_curriculum_available BOOLEAN NOT NULL DEFAULT TRUE,
    ADD COLUMN IF NOT EXISTS "updatedAt" TIMESTAMPTZ DEFAULT NOW(),
    ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT NOW();
-- 1.3 NEW TABLE: SEMESTERS (Department -> Semesters)
CREATE TABLE IF NOT EXISTS public.semesters (
    id TEXT PRIMARY KEY DEFAULT gen_random_uuid()::text,
    department_id TEXT NOT NULL REFERENCES public.departments(id) ON DELETE CASCADE,
    number INTEGER NOT NULL CHECK (number BETWEEN 1 AND 12),
    specialization TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE UNIQUE INDEX IF NOT EXISTS idx_semesters_unique_track
    ON public.semesters (department_id, number, COALESCE(specialization, ''));
CREATE INDEX IF NOT EXISTS idx_semesters_department ON public.semesters (department_id);
-- 1.4 NEW TABLE: SUBJECTS (Semester -> Subjects)
CREATE TABLE IF NOT EXISTS public.subjects (
    id TEXT PRIMARY KEY DEFAULT gen_random_uuid()::text,
    semester_id TEXT NOT NULL REFERENCES public.semesters(id) ON DELETE CASCADE,
    department_id TEXT NOT NULL REFERENCES public.departments(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    code TEXT,
    credit_hours TEXT,
    type TEXT NOT NULL DEFAULT 'theory' CHECK (type IN ('theory', 'lab', 'elective')),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_subjects_semester ON public.subjects (semester_id);
CREATE INDEX IF NOT EXISTS idx_subjects_department ON public.subjects (department_id);
-- 1.5 COURSES: ensure index coverage on snake_case + academic filters
UPDATE public.courses
SET
    "courseId" = COALESCE("courseId", course_id, id),
    course_id = COALESCE(course_id, "courseId", id),
    "teacherId" = COALESCE(NULLIF("teacherId", ''), NULLIF(teacher_id, ''), "teacherId"),
    teacher_id = COALESCE(NULLIF(teacher_id, ''), NULLIF("teacherId", ''))
WHERE "courseId" IS NULL
   OR course_id IS NULL
   OR ("teacherId" IS NOT NULL AND teacher_id IS NULL);
CREATE INDEX IF NOT EXISTS idx_courses_teacher_snake ON public.courses (teacher_id);
CREATE INDEX IF NOT EXISTS idx_courses_academic ON public.courses (department, semester);
-- 1.6 CLASSES / TIMETABLE: add app-used fields & timestamps
ALTER TABLE public.classes
    ADD COLUMN IF NOT EXISTS "classId" TEXT,
    ADD COLUMN IF NOT EXISTS class_id TEXT,
    ADD COLUMN IF NOT EXISTS subject TEXT,
    ADD COLUMN IF NOT EXISTS teacher TEXT,
    ADD COLUMN IF NOT EXISTS "startAt" TEXT,
    ADD COLUMN IF NOT EXISTS start_at TEXT,
    ADD COLUMN IF NOT EXISTS "endAt" TEXT,
    ADD COLUMN IF NOT EXISTS end_at TEXT,
    ADD COLUMN IF NOT EXISTS "updatedAt" TIMESTAMPTZ DEFAULT NOW(),
    ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT NOW();
UPDATE public.classes
SET
    "classId" = COALESCE("classId", id),
    class_id = COALESCE(class_id, "classId", id),
    subject = COALESCE(subject, "courseName", course_name),
    teacher = COALESCE(teacher, "teacherName", teacher_name),
    "courseId" = NULLIF(COALESCE(NULLIF("courseId", ''), NULLIF(course_id, '')), ''),
    course_id = NULLIF(COALESCE(NULLIF(course_id, ''), NULLIF("courseId", '')), ''),
    "teacherId" = NULLIF(COALESCE(NULLIF("teacherId", ''), NULLIF(teacher_id, '')), ''),
    teacher_id = NULLIF(COALESCE(NULLIF(teacher_id, ''), NULLIF("teacherId", '')), '')
WHERE "classId" IS NULL
   OR class_id IS NULL
   OR subject IS NULL
   OR teacher IS NULL
   OR ("courseId" IS DISTINCT FROM course_id)
   OR ("teacherId" IS DISTINCT FROM teacher_id);
CREATE INDEX IF NOT EXISTS idx_classes_course_snake ON public.classes (course_id);
CREATE INDEX IF NOT EXISTS idx_classes_teacher_snake ON public.classes (teacher_id);
CREATE INDEX IF NOT EXISTS idx_classes_academic ON public.classes (department, semester, section);
-- 1.7 ASSIGNMENTS: add academic targeting fields & updatedAt
ALTER TABLE public.assignments
    ADD COLUMN IF NOT EXISTS "assignmentId" TEXT,
    ADD COLUMN IF NOT EXISTS assignment_id TEXT,
    ADD COLUMN IF NOT EXISTS department TEXT,
    ADD COLUMN IF NOT EXISTS semester TEXT,
    ADD COLUMN IF NOT EXISTS section TEXT,
    ADD COLUMN IF NOT EXISTS "updatedAt" TIMESTAMPTZ DEFAULT NOW(),
    ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT NOW();
UPDATE public.assignments
SET
    "assignmentId" = COALESCE("assignmentId", id),
    assignment_id = COALESCE(assignment_id, "assignmentId", id),
    "courseId" = NULLIF(COALESCE(NULLIF("courseId", ''), NULLIF(course_id, '')), ''),
    course_id = NULLIF(COALESCE(NULLIF(course_id, ''), NULLIF("courseId", '')), ''),
    "teacherId" = NULLIF(COALESCE(NULLIF("teacherId", ''), NULLIF(teacher_id, '')), ''),
    teacher_id = NULLIF(COALESCE(NULLIF(teacher_id, ''), NULLIF("teacherId", '')), '')
WHERE "assignmentId" IS NULL
   OR assignment_id IS NULL
   OR ("courseId" IS DISTINCT FROM course_id)
   OR ("teacherId" IS DISTINCT FROM teacher_id);
CREATE INDEX IF NOT EXISTS idx_assignments_teacher_snake ON public.assignments (teacher_id);
CREATE INDEX IF NOT EXISTS idx_assignments_academic ON public.assignments (department, semester, section);
-- 1.8 ASSIGNMENT SUBMISSIONS: add updatedAt + sync IDs + prevent duplicates cleanly
ALTER TABLE public.assignment_submissions
    ADD COLUMN IF NOT EXISTS "updatedAt" TIMESTAMPTZ DEFAULT NOW(),
    ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT NOW(),
    ADD COLUMN IF NOT EXISTS file_path TEXT,
    ADD COLUMN IF NOT EXISTS file_size BIGINT;
UPDATE public.assignment_submissions
SET
    "assignmentId" = NULLIF(COALESCE(NULLIF("assignmentId", ''), NULLIF(assignment_id, '')), ''),
    assignment_id = NULLIF(COALESCE(NULLIF(assignment_id, ''), NULLIF("assignmentId", '')), ''),
    "studentId" = NULLIF(COALESCE(NULLIF("studentId", ''), NULLIF(student_id, '')), ''),
    student_id = NULLIF(COALESCE(NULLIF(student_id, ''), NULLIF("studentId", '')), '')
WHERE ("assignmentId" IS DISTINCT FROM assignment_id)
   OR ("studentId" IS DISTINCT FROM student_id);
CREATE INDEX IF NOT EXISTS idx_submissions_assignment ON public.assignment_submissions (assignment_id);
CREATE INDEX IF NOT EXISTS idx_submissions_student ON public.assignment_submissions (student_id);
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM public.assignment_submissions
        WHERE assignment_id IS NOT NULL AND student_id IS NOT NULL
        GROUP BY assignment_id, student_id
        HAVING COUNT(*) > 1
    ) THEN
        CREATE UNIQUE INDEX IF NOT EXISTS idx_unique_submission_per_student
            ON public.assignment_submissions (assignment_id, student_id)
            WHERE assignment_id IS NOT NULL AND student_id IS NOT NULL;
    ELSE
        RAISE NOTICE 'Skipped idx_unique_submission_per_student due to existing duplicate submissions; review and deduplicate manually first.';
    END IF;
END $$;
-- 1.9 ATTENDANCE: support per-student normalized rows (for RLS isolation) alongside legacy JSONB sheets
ALTER TABLE public.attendance
    ADD COLUMN IF NOT EXISTS "studentId" TEXT,
    ADD COLUMN IF NOT EXISTS student_id TEXT,
    ADD COLUMN IF NOT EXISTS "studentName" TEXT,
    ADD COLUMN IF NOT EXISTS student_name TEXT,
    ADD COLUMN IF NOT EXISTS status TEXT,
    ADD COLUMN IF NOT EXISTS "timestamp" BIGINT;
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'chk_attendance_status'
    ) THEN
        ALTER TABLE public.attendance
            ADD CONSTRAINT chk_attendance_status
            CHECK (status IS NULL OR status IN ('present', 'late', 'absent')) NOT VALID;
    END IF;
END $$;
UPDATE public.attendance
SET
    "courseId" = NULLIF(COALESCE(NULLIF("courseId", ''), NULLIF(course_id, '')), ''),
    course_id = NULLIF(COALESCE(NULLIF(course_id, ''), NULLIF("courseId", '')), ''),
    "teacherId" = NULLIF(COALESCE(NULLIF("teacherId", ''), NULLIF(teacher_id, '')), ''),
    teacher_id = NULLIF(COALESCE(NULLIF(teacher_id, ''), NULLIF("teacherId", '')), ''),
    "studentId" = NULLIF(COALESCE(NULLIF("studentId", ''), NULLIF(student_id, '')), ''),
    student_id = NULLIF(COALESCE(NULLIF(student_id, ''), NULLIF("studentId", '')), '')
WHERE "courseId" = ''
   OR course_id = ''
   OR ("courseId" IS DISTINCT FROM course_id)
   OR ("teacherId" IS DISTINCT FROM teacher_id)
   OR ("studentId" IS DISTINCT FROM student_id);
CREATE INDEX IF NOT EXISTS idx_attendance_student ON public.attendance (student_id);
CREATE INDEX IF NOT EXISTS idx_attendance_teacher ON public.attendance (teacher_id);
-- 1.10 NOTES: add missing fields used by AddNoteScreen / NotesScreen / TeacherNotesScreen
ALTER TABLE public.notes
    ADD COLUMN IF NOT EXISTS "noteId" TEXT,
    ADD COLUMN IF NOT EXISTS note_id TEXT,
    ADD COLUMN IF NOT EXISTS content TEXT,
    ADD COLUMN IF NOT EXISTS section TEXT,
    ADD COLUMN IF NOT EXISTS "hasFile" BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN IF NOT EXISTS has_file BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN IF NOT EXISTS "fileSize" BIGINT,
    ADD COLUMN IF NOT EXISTS file_size BIGINT,
    ADD COLUMN IF NOT EXISTS "updatedAt" TIMESTAMPTZ DEFAULT NOW(),
    ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT NOW();
UPDATE public.notes
SET
    "noteId" = COALESCE("noteId", id),
    note_id = COALESCE(note_id, "noteId", id),
    content = COALESCE(content, description),
    description = COALESCE(description, content),
    "hasFile" = "hasFile" OR has_file OR ("fileName" IS NOT NULL OR file_name IS NOT NULL OR "fileData" IS NOT NULL OR file_data IS NOT NULL),
    has_file = has_file OR "hasFile" OR ("fileName" IS NOT NULL OR file_name IS NOT NULL OR "fileData" IS NOT NULL OR file_data IS NOT NULL),
    "courseId" = NULLIF(COALESCE(NULLIF("courseId", ''), NULLIF(course_id, '')), ''),
    course_id = NULLIF(COALESCE(NULLIF(course_id, ''), NULLIF("courseId", '')), ''),
    "teacherId" = NULLIF(COALESCE(NULLIF("teacherId", ''), NULLIF(teacher_id, '')), ''),
    teacher_id = NULLIF(COALESCE(NULLIF(teacher_id, ''), NULLIF("teacherId", '')), '')
WHERE "noteId" IS NULL
   OR "fileName" IS NOT NULL OR file_name IS NOT NULL OR "fileData" IS NOT NULL OR file_data IS NOT NULL
   OR note_id IS NULL
   OR content IS NULL
   OR "courseId" = ''
   OR course_id = ''
   OR ("courseId" IS DISTINCT FROM course_id)
   OR ("teacherId" IS DISTINCT FROM teacher_id);
CREATE INDEX IF NOT EXISTS idx_notes_academic ON public.notes (department, semester, section);
CREATE INDEX IF NOT EXISTS idx_notes_teacher ON public.notes (teacher_id);
-- 1.11 QUIZZES, QUIZ RESULTS, NOTIFICATIONS, ENROLLMENTS, MARKS: timestamps & sync
ALTER TABLE public.quizzes
    ADD COLUMN IF NOT EXISTS "updatedAt" TIMESTAMPTZ DEFAULT NOW(),
    ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT NOW();
ALTER TABLE public.quiz_results
    ADD COLUMN IF NOT EXISTS "updatedAt" TIMESTAMPTZ DEFAULT NOW(),
    ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT NOW();
ALTER TABLE public.notifications
    ADD COLUMN IF NOT EXISTS "senderId" TEXT,
    ADD COLUMN IF NOT EXISTS sender_id TEXT,
    ADD COLUMN IF NOT EXISTS "updatedAt" TIMESTAMPTZ DEFAULT NOW(),
    ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT NOW();
ALTER TABLE public.enrollments
    ADD COLUMN IF NOT EXISTS "updatedAt" TIMESTAMPTZ DEFAULT NOW(),
    ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT NOW();
UPDATE public.marks
SET
    "courseId" = NULLIF(COALESCE(NULLIF("courseId", ''), NULLIF(course_id, '')), ''),
    course_id = NULLIF(COALESCE(NULLIF(course_id, ''), NULLIF("courseId", '')), ''),
    "teacherId" = NULLIF(COALESCE(NULLIF("teacherId", ''), NULLIF(teacher_id, '')), ''),
    teacher_id = NULLIF(COALESCE(NULLIF(teacher_id, ''), NULLIF("teacherId", '')), '')
WHERE "courseId" = ''
   OR course_id = ''
   OR ("courseId" IS DISTINCT FROM course_id)
   OR ("teacherId" IS DISTINCT FROM teacher_id);
UPDATE public.quizzes
SET
    "quizId" = COALESCE("quizId", quiz_id, id),
    quiz_id = COALESCE(quiz_id, "quizId", id),
    "courseId" = NULLIF(COALESCE(NULLIF("courseId", ''), NULLIF(course_id, '')), ''),
    course_id = NULLIF(COALESCE(NULLIF(course_id, ''), NULLIF("courseId", '')), ''),
    "teacherId" = NULLIF(COALESCE(NULLIF("teacherId", ''), NULLIF(teacher_id, '')), ''),
    teacher_id = NULLIF(COALESCE(NULLIF(teacher_id, ''), NULLIF("teacherId", '')), '')
WHERE "quizId" IS NULL
   OR quiz_id IS NULL
   OR "courseId" = ''
   OR course_id = ''
   OR ("courseId" IS DISTINCT FROM course_id)
   OR ("teacherId" IS DISTINCT FROM teacher_id);
UPDATE public.quiz_results
SET
    "quizId" = NULLIF(COALESCE(NULLIF("quizId", ''), NULLIF(quiz_id, '')), ''),
    quiz_id = NULLIF(COALESCE(NULLIF(quiz_id, ''), NULLIF("quizId", '')), ''),
    "studentId" = NULLIF(COALESCE(NULLIF("studentId", ''), NULLIF(student_id, '')), ''),
    student_id = NULLIF(COALESCE(NULLIF(student_id, ''), NULLIF("studentId", '')), '')
WHERE ("quizId" IS DISTINCT FROM quiz_id)
   OR ("studentId" IS DISTINCT FROM student_id);
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM public.quiz_results
        WHERE quiz_id IS NOT NULL AND student_id IS NOT NULL
        GROUP BY quiz_id, student_id
        HAVING COUNT(*) > 1
    ) THEN
        CREATE UNIQUE INDEX IF NOT EXISTS idx_unique_quiz_attempt
            ON public.quiz_results (quiz_id, student_id)
            WHERE quiz_id IS NOT NULL AND student_id IS NOT NULL;
    ELSE
        RAISE NOTICE 'Skipped idx_unique_quiz_attempt due to duplicate quiz results; clean duplicates first.';
    END IF;
END $$;
UPDATE public.notifications
SET
    "userId" = NULLIF(COALESCE(NULLIF("userId", ''), NULLIF(user_id, '')), ''),
    user_id = NULLIF(COALESCE(NULLIF(user_id, ''), NULLIF("userId", '')), '')
WHERE ("userId" IS DISTINCT FROM user_id);
UPDATE public.enrollments
SET
    "courseId" = NULLIF(COALESCE(NULLIF("courseId", ''), NULLIF(course_id, '')), ''),
    course_id = NULLIF(COALESCE(NULLIF(course_id, ''), NULLIF("courseId", '')), ''),
    "studentId" = NULLIF(COALESCE(NULLIF("studentId", ''), NULLIF(student_id, '')), ''),
    student_id = NULLIF(COALESCE(NULLIF(student_id, ''), NULLIF("studentId", '')), '')
WHERE ("courseId" IS DISTINCT FROM course_id)
   OR ("studentId" IS DISTINCT FROM student_id);
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM public.enrollments
        WHERE course_id IS NOT NULL AND student_id IS NOT NULL
        GROUP BY course_id, student_id
        HAVING COUNT(*) > 1
    ) THEN
        CREATE UNIQUE INDEX IF NOT EXISTS idx_unique_enrollment
            ON public.enrollments (course_id, student_id)
            WHERE course_id IS NOT NULL AND student_id IS NOT NULL;
    ELSE
        RAISE NOTICE 'Skipped idx_unique_enrollment due to duplicate enrollments; clean duplicates first.';
    END IF;
END $$;
CREATE INDEX IF NOT EXISTS idx_enrollments_student ON public.enrollments (student_id);
CREATE INDEX IF NOT EXISTS idx_enrollments_course ON public.enrollments (course_id);
CREATE INDEX IF NOT EXISTS idx_notifications_user_read ON public.notifications (user_id, is_read);
-- -----------------------------------------------------------------------------
-- 2. FOREIGN KEYS (NOT VALID for zero-downtime compatibility with existing data)
-- -----------------------------------------------------------------------------
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_classes_course') THEN
        ALTER TABLE public.classes
            ADD CONSTRAINT fk_classes_course
            FOREIGN KEY (course_id) REFERENCES public.courses(id) ON DELETE CASCADE NOT VALID;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_assignments_course') THEN
        ALTER TABLE public.assignments
            ADD CONSTRAINT fk_assignments_course
            FOREIGN KEY (course_id) REFERENCES public.courses(id) ON DELETE CASCADE NOT VALID;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_submissions_assignment') THEN
        ALTER TABLE public.assignment_submissions
            ADD CONSTRAINT fk_submissions_assignment
            FOREIGN KEY (assignment_id) REFERENCES public.assignments(id) ON DELETE CASCADE NOT VALID;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_attendance_course') THEN
        ALTER TABLE public.attendance
            ADD CONSTRAINT fk_attendance_course
            FOREIGN KEY (course_id) REFERENCES public.courses(id) ON DELETE SET NULL NOT VALID;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_marks_course') THEN
        ALTER TABLE public.marks
            ADD CONSTRAINT fk_marks_course
            FOREIGN KEY (course_id) REFERENCES public.courses(id) ON DELETE CASCADE NOT VALID;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_notes_course') THEN
        ALTER TABLE public.notes
            ADD CONSTRAINT fk_notes_course
            FOREIGN KEY (course_id) REFERENCES public.courses(id) ON DELETE CASCADE NOT VALID;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_quizzes_course') THEN
        ALTER TABLE public.quizzes
            ADD CONSTRAINT fk_quizzes_course
            FOREIGN KEY (course_id) REFERENCES public.courses(id) ON DELETE CASCADE NOT VALID;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_quiz_results_quiz') THEN
        ALTER TABLE public.quiz_results
            ADD CONSTRAINT fk_quiz_results_quiz
            FOREIGN KEY (quiz_id) REFERENCES public.quizzes(id) ON DELETE CASCADE NOT VALID;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_enrollments_course') THEN
        ALTER TABLE public.enrollments
            ADD CONSTRAINT fk_enrollments_course
            FOREIGN KEY (course_id) REFERENCES public.courses(id) ON DELETE CASCADE NOT VALID;
    END IF;
END $$;
-- -----------------------------------------------------------------------------
-- 3. AUDIT TIMESTAMPS, COLUMN SYNC TRIGGERS & SECURITY HELPERS
-- -----------------------------------------------------------------------------
-- For tables having ONLY updated_at (semesters, subjects)
CREATE OR REPLACE FUNCTION public.handle_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $fn$
BEGIN
    NEW.updated_at := pg_catalog.timezone('utc'::text, pg_catalog.now());
    RETURN NEW;
END;
$fn$;
-- For dual-column tables having both updated_at and "updatedAt"
CREATE OR REPLACE FUNCTION public.handle_updated_at_dual()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $fn$
DECLARE
    now_ts TIMESTAMPTZ := pg_catalog.timezone('utc'::text, pg_catalog.now());
BEGIN
    NEW.updated_at := now_ts;
    NEW."updatedAt" := now_ts;
    RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS set_profiles_updated_at ON public.profiles;
CREATE TRIGGER set_profiles_updated_at
    BEFORE UPDATE ON public.profiles
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at_dual();
DROP TRIGGER IF EXISTS set_departments_updated_at ON public.departments;
CREATE TRIGGER set_departments_updated_at
    BEFORE UPDATE ON public.departments
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at_dual();
DROP TRIGGER IF EXISTS set_semesters_updated_at ON public.semesters;
CREATE TRIGGER set_semesters_updated_at
    BEFORE UPDATE ON public.semesters
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();
DROP TRIGGER IF EXISTS set_subjects_updated_at ON public.subjects;
CREATE TRIGGER set_subjects_updated_at
    BEFORE UPDATE ON public.subjects
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();
DROP TRIGGER IF EXISTS set_courses_updated_at ON public.courses;
CREATE TRIGGER set_courses_updated_at
    BEFORE UPDATE ON public.courses
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at_dual();
DROP TRIGGER IF EXISTS set_classes_updated_at ON public.classes;
CREATE TRIGGER set_classes_updated_at
    BEFORE UPDATE ON public.classes
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at_dual();
DROP TRIGGER IF EXISTS set_assignments_updated_at ON public.assignments;
CREATE TRIGGER set_assignments_updated_at
    BEFORE UPDATE ON public.assignments
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at_dual();
DROP TRIGGER IF EXISTS set_submissions_updated_at ON public.assignment_submissions;
CREATE TRIGGER set_submissions_updated_at
    BEFORE UPDATE ON public.assignment_submissions
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at_dual();
DROP TRIGGER IF EXISTS set_attendance_updated_at ON public.attendance;
CREATE TRIGGER set_attendance_updated_at
    BEFORE UPDATE ON public.attendance
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at_dual();
DROP TRIGGER IF EXISTS set_marks_updated_at ON public.marks;
CREATE TRIGGER set_marks_updated_at
    BEFORE UPDATE ON public.marks
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at_dual();
DROP TRIGGER IF EXISTS set_notes_updated_at ON public.notes;
CREATE TRIGGER set_notes_updated_at
    BEFORE UPDATE ON public.notes
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at_dual();
DROP TRIGGER IF EXISTS set_quizzes_updated_at ON public.quizzes;
CREATE TRIGGER set_quizzes_updated_at
    BEFORE UPDATE ON public.quizzes
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at_dual();
DROP TRIGGER IF EXISTS set_quiz_results_updated_at ON public.quiz_results;
CREATE TRIGGER set_quiz_results_updated_at
    BEFORE UPDATE ON public.quiz_results
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at_dual();
DROP TRIGGER IF EXISTS set_notifications_updated_at ON public.notifications;
CREATE TRIGGER set_notifications_updated_at
    BEFORE UPDATE ON public.notifications
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at_dual();
DROP TRIGGER IF EXISTS set_enrollments_updated_at ON public.enrollments;
CREATE TRIGGER set_enrollments_updated_at
    BEFORE UPDATE ON public.enrollments
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at_dual();
-- Explicit dual-column resolution helpers so INSERT defaults and single-side
-- UPDATE statements in either camelCase or snake_case sync cleanly both ways.
CREATE OR REPLACE FUNCTION public._pick_sync_text(
    is_upd BOOLEAN,
    old_snake TEXT,
    new_snake TEXT,
    old_camel TEXT,
    new_camel TEXT
)
RETURNS TEXT
LANGUAGE sql
IMMUTABLE
SET search_path = ''
AS $fn$
    SELECT CASE
        WHEN is_upd AND (new_camel IS DISTINCT FROM old_camel) AND (new_snake IS NOT DISTINCT FROM old_snake)
            THEN NULLIF(new_camel, '')
        WHEN is_upd AND (new_snake IS DISTINCT FROM old_snake) AND (new_camel IS NOT DISTINCT FROM old_camel)
            THEN NULLIF(new_snake, '')
        ELSE NULLIF(COALESCE(NULLIF(new_snake, ''), NULLIF(new_camel, '')), '')
    END;
$$;
CREATE OR REPLACE FUNCTION public._pick_sync_bool(
    is_upd BOOLEAN,
    old_snake BOOLEAN,
    new_snake BOOLEAN,
    old_camel BOOLEAN,
    new_camel BOOLEAN,
    default_val BOOLEAN
)
RETURNS BOOLEAN
LANGUAGE sql
IMMUTABLE
SET search_path = ''
AS $fn$
    SELECT CASE
        WHEN is_upd AND (new_camel IS DISTINCT FROM old_camel) AND (new_snake IS NOT DISTINCT FROM old_snake)
            THEN COALESCE(new_camel, default_val)
        WHEN is_upd AND (new_snake IS DISTINCT FROM old_snake) AND (new_camel IS NOT DISTINCT FROM old_camel)
            THEN COALESCE(new_snake, default_val)
        WHEN NOT is_upd AND (new_camel IS DISTINCT FROM default_val) AND (new_snake IS NOT DISTINCT FROM default_val)
            THEN COALESCE(new_camel, default_val)
        ELSE COALESCE(new_snake, new_camel, default_val)
    END;
$$;
CREATE OR REPLACE FUNCTION public._pick_sync_int(
    is_upd BOOLEAN,
    old_snake INTEGER,
    new_snake INTEGER,
    old_camel INTEGER,
    new_camel INTEGER,
    default_val INTEGER
)
RETURNS INTEGER
LANGUAGE sql
IMMUTABLE
SET search_path = ''
AS $fn$
    SELECT CASE
        WHEN is_upd AND (new_camel IS DISTINCT FROM old_camel) AND (new_snake IS NOT DISTINCT FROM old_snake)
            THEN COALESCE(new_camel, default_val)
        WHEN is_upd AND (new_snake IS DISTINCT FROM old_snake) AND (new_camel IS NOT DISTINCT FROM old_camel)
            THEN COALESCE(new_snake, default_val)
        WHEN NOT is_upd AND (new_camel IS DISTINCT FROM default_val) AND (new_snake IS NOT DISTINCT FROM default_val)
            THEN COALESCE(new_camel, default_val)
        ELSE COALESCE(new_snake, new_camel, default_val)
    END;
$$;
CREATE OR REPLACE FUNCTION public._pick_sync_numeric(
    is_upd BOOLEAN,
    old_snake NUMERIC,
    new_snake NUMERIC,
    old_camel NUMERIC,
    new_camel NUMERIC,
    default_val NUMERIC
)
RETURNS NUMERIC
LANGUAGE sql
IMMUTABLE
SET search_path = ''
AS $fn$
    SELECT CASE
        WHEN is_upd AND (new_camel IS DISTINCT FROM old_camel) AND (new_snake IS NOT DISTINCT FROM old_snake)
            THEN COALESCE(new_camel, default_val)
        WHEN is_upd AND (new_snake IS DISTINCT FROM old_snake) AND (new_camel IS NOT DISTINCT FROM old_camel)
            THEN COALESCE(new_snake, default_val)
        WHEN NOT is_upd AND (new_camel IS DISTINCT FROM default_val) AND (new_snake IS NOT DISTINCT FROM default_val)
            THEN COALESCE(new_camel, default_val)
        ELSE COALESCE(new_snake, new_camel, default_val)
    END;
$$;
CREATE OR REPLACE FUNCTION public._pick_sync_bigint(
    is_upd BOOLEAN,
    old_snake BIGINT,
    new_snake BIGINT,
    old_camel BIGINT,
    new_camel BIGINT
)
RETURNS BIGINT
LANGUAGE sql
IMMUTABLE
SET search_path = ''
AS $fn$
    SELECT CASE
        WHEN is_upd AND (new_camel IS DISTINCT FROM old_camel) AND (new_snake IS NOT DISTINCT FROM old_snake)
            THEN new_camel
        WHEN is_upd AND (new_snake IS DISTINCT FROM old_snake) AND (new_camel IS NOT DISTINCT FROM old_camel)
            THEN new_snake
        ELSE COALESCE(new_snake, new_camel)
    END;
$$;
CREATE OR REPLACE FUNCTION public._pick_sync_ts(
    is_upd BOOLEAN,
    old_snake TIMESTAMPTZ,
    new_snake TIMESTAMPTZ,
    old_camel TIMESTAMPTZ,
    new_camel TIMESTAMPTZ
)
RETURNS TIMESTAMPTZ
LANGUAGE sql
STABLE
SET search_path = ''
AS $fn$
    SELECT CASE
        WHEN is_upd AND (new_camel IS DISTINCT FROM old_camel) AND (new_snake IS NOT DISTINCT FROM old_snake)
            THEN COALESCE(new_camel, NOW())
        WHEN is_upd AND (new_snake IS DISTINCT FROM old_snake) AND (new_camel IS NOT DISTINCT FROM old_camel)
            THEN COALESCE(new_snake, NOW())
        WHEN NOT is_upd AND (new_camel IS NOT NULL AND new_camel IS DISTINCT FROM NOW())
                        AND (new_snake IS NULL OR new_snake IS NOT DISTINCT FROM NOW())
            THEN new_camel
        ELSE COALESCE(new_snake, new_camel, NOW())
    END;
$$;
-- Explicit per-table camelCase <-> snake_case synchronization triggers (no polymorphic casts)
CREATE OR REPLACE FUNCTION public.sync_profiles_columns()
RETURNS TRIGGER LANGUAGE plpgsql SET search_path = '' AS $
DECLARE
    v_upd BOOLEAN := (TG_OP = 'UPDATE');
    v_img TEXT := public._pick_sync_text(v_upd, OLD.profile_image_url, NEW.profile_image_url, OLD."profileImageUrl", NEW."profileImageUrl");
    v_fcm TEXT := public._pick_sync_text(v_upd, OLD.fcm_token, NEW.fcm_token, OLD."fcmToken", NEW."fcmToken");
    v_active BOOLEAN := public._pick_sync_bool(v_upd, OLD.is_active, NEW.is_active, OLD."isActive", NEW."isActive", TRUE);
BEGIN
    NEW.profile_image_url := v_img;
    NEW."profileImageUrl" := v_img;
    NEW.fcm_token := v_fcm;
    NEW."fcmToken" := v_fcm;
    NEW.is_active := v_active;
    NEW."isActive" := v_active;
    RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS trg_sync_profiles_columns ON public.profiles;
CREATE TRIGGER trg_sync_profiles_columns
    BEFORE INSERT OR UPDATE ON public.profiles
    FOR EACH ROW EXECUTE FUNCTION public.sync_profiles_columns();
CREATE OR REPLACE FUNCTION public.sync_departments_columns()
RETURNS TRIGGER LANGUAGE plpgsql SET search_path = '' AS $
DECLARE
    v_upd BOOLEAN := (TG_OP = 'UPDATE');
    v_avail BOOLEAN := public._pick_sync_bool(
        v_upd,
        OLD.is_curriculum_available,
        NEW.is_curriculum_available,
        OLD."isCurriculumAvailable",
        NEW."isCurriculumAvailable",
        TRUE
    );
BEGIN
    NEW.is_curriculum_available := v_avail;
    NEW."isCurriculumAvailable" := v_avail;
    RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS trg_sync_departments_columns ON public.departments;
CREATE TRIGGER trg_sync_departments_columns
    BEFORE INSERT OR UPDATE ON public.departments
    FOR EACH ROW EXECUTE FUNCTION public.sync_departments_columns();
CREATE OR REPLACE FUNCTION public.sync_courses_columns()
RETURNS TRIGGER LANGUAGE plpgsql SET search_path = '' AS $
DECLARE
    v_upd BOOLEAN := (TG_OP = 'UPDATE');
    v_course TEXT := COALESCE(public._pick_sync_text(v_upd, OLD.course_id, NEW.course_id, OLD."courseId", NEW."courseId"), NEW.id);
    v_teacher TEXT := public._pick_sync_text(v_upd, OLD.teacher_id, NEW.teacher_id, OLD."teacherId", NEW."teacherId");
    v_name TEXT := public._pick_sync_text(v_upd, OLD.course_name, NEW.course_name, OLD."courseName", NEW."courseName");
    v_code TEXT := public._pick_sync_text(v_upd, OLD.course_code, NEW.course_code, OLD."courseCode", NEW."courseCode");
    v_tname TEXT := public._pick_sync_text(v_upd, OLD.teacher_name, NEW.teacher_name, OLD."teacherName", NEW."teacherName");
    v_temail TEXT := public._pick_sync_text(v_upd, OLD.teacher_email, NEW.teacher_email, OLD."teacherEmail", NEW."teacherEmail");
    v_active BOOLEAN := public._pick_sync_bool(v_upd, OLD.is_active, NEW.is_active, OLD."isActive", NEW."isActive", TRUE);
BEGIN
    NEW.course_id := v_course;
    NEW."courseId" := v_course;
    IF v_teacher IS NOT NULL THEN
        NEW.teacher_id := v_teacher;
        NEW."teacherId" := v_teacher;
    END IF;
    NEW.course_name := v_name;
    NEW."courseName" := v_name;
    NEW.course_code := v_code;
    NEW."courseCode" := v_code;
    NEW.teacher_name := v_tname;
    NEW."teacherName" := v_tname;
    NEW.teacher_email := v_temail;
    NEW."teacherEmail" := v_temail;
    NEW.is_active := v_active;
    NEW."isActive" := v_active;
    RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS trg_sync_courses_columns ON public.courses;
CREATE TRIGGER trg_sync_courses_columns
    BEFORE INSERT OR UPDATE ON public.courses
    FOR EACH ROW EXECUTE FUNCTION public.sync_courses_columns();
CREATE OR REPLACE FUNCTION public.sync_classes_columns()
RETURNS TRIGGER LANGUAGE plpgsql SET search_path = '' AS $
DECLARE
    v_upd BOOLEAN := (TG_OP = 'UPDATE');
    v_class TEXT := COALESCE(public._pick_sync_text(v_upd, OLD.class_id, NEW.class_id, OLD."classId", NEW."classId"), NEW.id);
    v_course TEXT := public._pick_sync_text(v_upd, OLD.course_id, NEW.course_id, OLD."courseId", NEW."courseId");
    v_teacher TEXT := public._pick_sync_text(v_upd, OLD.teacher_id, NEW.teacher_id, OLD."teacherId", NEW."teacherId");
    v_cname TEXT := COALESCE(public._pick_sync_text(v_upd, OLD.course_name, NEW.course_name, OLD."courseName", NEW."courseName"), NULLIF(NEW.subject, ''));
    v_tname TEXT := COALESCE(public._pick_sync_text(v_upd, OLD.teacher_name, NEW.teacher_name, OLD."teacherName", NEW."teacherName"), NULLIF(NEW.teacher, ''));
    v_start TEXT := public._pick_sync_text(v_upd, OLD.start_at, NEW.start_at, OLD."startAt", NEW."startAt");
    v_end TEXT := public._pick_sync_text(v_upd, OLD.end_at, NEW.end_at, OLD."endAt", NEW."endAt");
BEGIN
    NEW.class_id := v_class;
    NEW."classId" := v_class;
    NEW.course_id := v_course;
    NEW."courseId" := v_course;
    NEW.teacher_id := v_teacher;
    NEW."teacherId" := v_teacher;
    -- subject, course_name and "courseName" always hold the same value
    IF v_upd AND NEW.subject IS DISTINCT FROM OLD.subject THEN
        v_cname := NULLIF(NEW.subject, '');
    ELSIF v_upd AND (NEW.course_name IS DISTINCT FROM OLD.course_name OR NEW."courseName" IS DISTINCT FROM OLD."courseName") THEN
        v_cname := public._pick_sync_text(v_upd, OLD.course_name, NEW.course_name, OLD."courseName", NEW."courseName");
    ELSE
        v_cname := COALESCE(NULLIF(NEW.subject, ''), v_cname);
    END IF;
    NEW.subject := v_cname;
    NEW.course_name := v_cname;
    NEW."courseName" := v_cname;
    -- teacher, teacher_name and "teacherName" always hold the same value
    IF v_upd AND NEW.teacher IS DISTINCT FROM OLD.teacher THEN
        v_tname := NULLIF(NEW.teacher, '');
    ELSIF v_upd AND (NEW.teacher_name IS DISTINCT FROM OLD.teacher_name OR NEW."teacherName" IS DISTINCT FROM OLD."teacherName") THEN
        v_tname := public._pick_sync_text(v_upd, OLD.teacher_name, NEW.teacher_name, OLD."teacherName", NEW."teacherName");
    ELSE
        v_tname := COALESCE(NULLIF(NEW.teacher, ''), v_tname);
    END IF;
    NEW.teacher := v_tname;
    NEW.teacher_name := v_tname;
    NEW."teacherName" := v_tname;
    NEW.start_at := v_start;
    NEW."startAt" := v_start;
    NEW.end_at := v_end;
    NEW."endAt" := v_end;
    RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS trg_sync_classes_columns ON public.classes;
CREATE TRIGGER trg_sync_classes_columns
    BEFORE INSERT OR UPDATE ON public.classes
    FOR EACH ROW EXECUTE FUNCTION public.sync_classes_columns();
CREATE OR REPLACE FUNCTION public.sync_assignments_columns()
RETURNS TRIGGER LANGUAGE plpgsql SET search_path = '' AS $
DECLARE
    v_upd BOOLEAN := (TG_OP = 'UPDATE');
    v_aid TEXT := COALESCE(public._pick_sync_text(v_upd, OLD.assignment_id, NEW.assignment_id, OLD."assignmentId", NEW."assignmentId"), NEW.id);
    v_course TEXT := public._pick_sync_text(v_upd, OLD.course_id, NEW.course_id, OLD."courseId", NEW."courseId");
    v_teacher TEXT := public._pick_sync_text(v_upd, OLD.teacher_id, NEW.teacher_id, OLD."teacherId", NEW."teacherId");
    v_due TEXT := public._pick_sync_text(v_upd, OLD.due_date, NEW.due_date, OLD."dueDate", NEW."dueDate");
    v_cname TEXT := public._pick_sync_text(v_upd, OLD.course_name, NEW.course_name, OLD."courseName", NEW."courseName");
    v_furl TEXT := public._pick_sync_text(v_upd, OLD.file_url, NEW.file_url, OLD."fileUrl", NEW."fileUrl");
    v_fname TEXT := public._pick_sync_text(v_upd, OLD.file_name, NEW.file_name, OLD."fileName", NEW."fileName");
BEGIN
    NEW.assignment_id := v_aid;
    NEW."assignmentId" := v_aid;
    NEW.course_id := v_course;
    NEW."courseId" := v_course;
    IF v_teacher IS NOT NULL THEN
        NEW.teacher_id := v_teacher;
        NEW."teacherId" := v_teacher;
    END IF;
    NEW.due_date := v_due;
    NEW."dueDate" := v_due;
    NEW.course_name := v_cname;
    NEW."courseName" := v_cname;
    NEW.file_url := v_furl;
    NEW."fileUrl" := v_furl;
    NEW.file_name := v_fname;
    NEW."fileName" := v_fname;
    RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS trg_sync_assignments_columns ON public.assignments;
CREATE TRIGGER trg_sync_assignments_columns
    BEFORE INSERT OR UPDATE ON public.assignments
    FOR EACH ROW EXECUTE FUNCTION public.sync_assignments_columns();
CREATE OR REPLACE FUNCTION public.sync_submissions_columns()
RETURNS TRIGGER LANGUAGE plpgsql SET search_path = '' AS $
DECLARE
    v_upd BOOLEAN := (TG_OP = 'UPDATE');
    v_aid TEXT := public._pick_sync_text(v_upd, OLD.assignment_id, NEW.assignment_id, OLD."assignmentId", NEW."assignmentId");
    v_sid TEXT := public._pick_sync_text(v_upd, OLD.student_id, NEW.student_id, OLD."studentId", NEW."studentId");
    v_sname TEXT := public._pick_sync_text(v_upd, OLD.student_name, NEW.student_name, OLD."studentName", NEW."studentName");
    v_text TEXT := public._pick_sync_text(v_upd, OLD.submission_text, NEW.submission_text, OLD."submissionText", NEW."submissionText");
    v_furl TEXT := public._pick_sync_text(v_upd, OLD.file_url, NEW.file_url, OLD."fileUrl", NEW."fileUrl");
    v_fname TEXT := public._pick_sync_text(v_upd, OLD.file_name, NEW.file_name, OLD."fileName", NEW."fileName");
    v_sub_ts TIMESTAMPTZ := public._pick_sync_ts(v_upd, OLD.submitted_at, NEW.submitted_at, OLD."submittedAt", NEW."submittedAt");
BEGIN
    NEW.assignment_id := v_aid;
    NEW."assignmentId" := v_aid;
    IF v_sid IS NOT NULL THEN
        NEW.student_id := v_sid;
        NEW."studentId" := v_sid;
    END IF;
    NEW.student_name := v_sname;
    NEW."studentName" := v_sname;
    NEW.submission_text := v_text;
    NEW."submissionText" := v_text;
    NEW.file_url := v_furl;
    NEW."fileUrl" := v_furl;
    NEW.file_name := v_fname;
    NEW."fileName" := v_fname;
    NEW.submitted_at := v_sub_ts;
    NEW."submittedAt" := v_sub_ts;
    RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS trg_sync_submissions_columns ON public.assignment_submissions;
CREATE TRIGGER trg_sync_submissions_columns
    BEFORE INSERT OR UPDATE ON public.assignment_submissions
    FOR EACH ROW EXECUTE FUNCTION public.sync_submissions_columns();
CREATE OR REPLACE FUNCTION public.sync_attendance_columns()
RETURNS TRIGGER LANGUAGE plpgsql SET search_path = '' AS $
DECLARE
    v_upd BOOLEAN := (TG_OP = 'UPDATE');
    v_course TEXT := public._pick_sync_text(v_upd, OLD.course_id, NEW.course_id, OLD."courseId", NEW."courseId");
    v_teacher TEXT := public._pick_sync_text(v_upd, OLD.teacher_id, NEW.teacher_id, OLD."teacherId", NEW."teacherId");
    v_student TEXT := public._pick_sync_text(v_upd, OLD.student_id, NEW.student_id, OLD."studentId", NEW."studentId");
    v_cname TEXT := public._pick_sync_text(v_upd, OLD.course_name, NEW.course_name, OLD."courseName", NEW."courseName");
    v_sname TEXT := public._pick_sync_text(v_upd, OLD.student_name, NEW.student_name, OLD."studentName", NEW."studentName");
    v_sess TEXT := COALESCE(public._pick_sync_text(v_upd, OLD.session_id, NEW.session_id, OLD."sessionId", NEW."sessionId"), NEW.id);
BEGIN
    NEW.course_id := v_course;
    NEW."courseId" := v_course;
    NEW.teacher_id := v_teacher;
    NEW."teacherId" := v_teacher;
    NEW.student_id := v_student;
    NEW."studentId" := v_student;
    NEW.course_name := v_cname;
    NEW."courseName" := v_cname;
    NEW.student_name := v_sname;
    NEW."studentName" := v_sname;
    NEW.session_id := v_sess;
    NEW."sessionId" := v_sess;
    RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS trg_sync_attendance_columns ON public.attendance;
CREATE TRIGGER trg_sync_attendance_columns
    BEFORE INSERT OR UPDATE ON public.attendance
    FOR EACH ROW EXECUTE FUNCTION public.sync_attendance_columns();
CREATE OR REPLACE FUNCTION public.sync_marks_columns()
RETURNS TRIGGER LANGUAGE plpgsql SET search_path = '' AS $
DECLARE
    v_upd BOOLEAN := (TG_OP = 'UPDATE');
    v_sheet TEXT := COALESCE(public._pick_sync_text(v_upd, OLD.sheet_id, NEW.sheet_id, OLD."sheetId", NEW."sheetId"), NEW.id);
    v_course TEXT := public._pick_sync_text(v_upd, OLD.course_id, NEW.course_id, OLD."courseId", NEW."courseId");
    v_teacher TEXT := public._pick_sync_text(v_upd, OLD.teacher_id, NEW.teacher_id, OLD."teacherId", NEW."teacherId");
    v_cname TEXT := public._pick_sync_text(v_upd, OLD.course_name, NEW.course_name, OLD."courseName", NEW."courseName");
    v_total NUMERIC := public._pick_sync_numeric(v_upd, OLD.total_marks, NEW.total_marks, OLD."totalMarks", NEW."totalMarks", 100);
BEGIN
    NEW.sheet_id := v_sheet;
    NEW."sheetId" := v_sheet;
    NEW.course_id := v_course;
    NEW."courseId" := v_course;
    NEW.teacher_id := v_teacher;
    NEW."teacherId" := v_teacher;
    NEW.course_name := v_cname;
    NEW."courseName" := v_cname;
    NEW.total_marks := v_total;
    NEW."totalMarks" := v_total;
    RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS trg_sync_marks_columns ON public.marks;
CREATE TRIGGER trg_sync_marks_columns
    BEFORE INSERT OR UPDATE ON public.marks
    FOR EACH ROW EXECUTE FUNCTION public.sync_marks_columns();
CREATE OR REPLACE FUNCTION public.sync_notes_columns()
RETURNS TRIGGER LANGUAGE plpgsql SET search_path = '' AS $
DECLARE
    v_upd BOOLEAN := (TG_OP = 'UPDATE');
    v_nid TEXT := COALESCE(public._pick_sync_text(v_upd, OLD.note_id, NEW.note_id, OLD."noteId", NEW."noteId"), NEW.id);
    v_course TEXT := public._pick_sync_text(v_upd, OLD.course_id, NEW.course_id, OLD."courseId", NEW."courseId");
    v_teacher TEXT := public._pick_sync_text(v_upd, OLD.teacher_id, NEW.teacher_id, OLD."teacherId", NEW."teacherId");
    v_cname TEXT := public._pick_sync_text(v_upd, OLD.course_name, NEW.course_name, OLD."courseName", NEW."courseName");
    v_tname TEXT := public._pick_sync_text(v_upd, OLD.teacher_name, NEW.teacher_name, OLD."teacherName", NEW."teacherName");
    v_body TEXT := public._pick_sync_text(v_upd, OLD.description, NEW.description, OLD.content, NEW.content);
    v_fname TEXT := public._pick_sync_text(v_upd, OLD.file_name, NEW.file_name, OLD."fileName", NEW."fileName");
    v_furl TEXT := public._pick_sync_text(v_upd, OLD.file_url, NEW.file_url, OLD."fileUrl", NEW."fileUrl");
    v_fdata TEXT := public._pick_sync_text(v_upd, OLD.file_data, NEW.file_data, OLD."fileData", NEW."fileData");
    v_fsize BIGINT := public._pick_sync_bigint(v_upd, OLD.file_size, NEW.file_size, OLD."fileSize", NEW."fileSize");
    v_has_file BOOLEAN := public._pick_sync_bool(v_upd, OLD.has_file, NEW.has_file, OLD."hasFile", NEW."hasFile", FALSE)
                          OR (v_fname IS NOT NULL OR v_furl IS NOT NULL OR v_fdata IS NOT NULL);
BEGIN
    NEW.note_id := v_nid;
    NEW."noteId" := v_nid;
    NEW.course_id := v_course;
    NEW."courseId" := v_course;
    NEW.teacher_id := v_teacher;
    NEW."teacherId" := v_teacher;
    NEW.course_name := v_cname;
    NEW."courseName" := v_cname;
    NEW.teacher_name := v_tname;
    NEW."teacherName" := v_tname;
    NEW.content := v_body;
    NEW.description := v_body;
    NEW.file_name := v_fname;
    NEW."fileName" := v_fname;
    NEW.file_url := v_furl;
    NEW."fileUrl" := v_furl;
    NEW.file_data := v_fdata;
    NEW."fileData" := v_fdata;
    NEW.file_size := v_fsize;
    NEW."fileSize" := v_fsize;
    NEW.has_file := v_has_file;
    NEW."hasFile" := v_has_file;
    RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS trg_sync_notes_columns ON public.notes;
CREATE TRIGGER trg_sync_notes_columns
    BEFORE INSERT OR UPDATE ON public.notes
    FOR EACH ROW EXECUTE FUNCTION public.sync_notes_columns();
CREATE OR REPLACE FUNCTION public.sync_quizzes_columns()
RETURNS TRIGGER LANGUAGE plpgsql SET search_path = '' AS $
DECLARE
    v_upd BOOLEAN := (TG_OP = 'UPDATE');
    v_qid TEXT := COALESCE(public._pick_sync_text(v_upd, OLD.quiz_id, NEW.quiz_id, OLD."quizId", NEW."quizId"), NEW.id);
    v_course TEXT := public._pick_sync_text(v_upd, OLD.course_id, NEW.course_id, OLD."courseId", NEW."courseId");
    v_teacher TEXT := public._pick_sync_text(v_upd, OLD.teacher_id, NEW.teacher_id, OLD."teacherId", NEW."teacherId");
    v_cname TEXT := public._pick_sync_text(v_upd, OLD.course_name, NEW.course_name, OLD."courseName", NEW."courseName");
    v_dur INTEGER := public._pick_sync_int(v_upd, OLD.duration_minutes, NEW.duration_minutes, OLD."durationMinutes", NEW."durationMinutes", 15);
    v_cnt INTEGER := public._pick_sync_int(v_upd, OLD.question_count, NEW.question_count, OLD."questionCount", NEW."questionCount", 0);
BEGIN
    NEW.quiz_id := v_qid;
    NEW."quizId" := v_qid;
    NEW.course_id := v_course;
    NEW."courseId" := v_course;
    NEW.teacher_id := v_teacher;
    NEW."teacherId" := v_teacher;
    NEW.course_name := v_cname;
    NEW."courseName" := v_cname;
    NEW.duration_minutes := v_dur;
    NEW."durationMinutes" := v_dur;
    NEW.question_count := v_cnt;
    NEW."questionCount" := v_cnt;
    RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS trg_sync_quizzes_columns ON public.quizzes;
CREATE TRIGGER trg_sync_quizzes_columns
    BEFORE INSERT OR UPDATE ON public.quizzes
    FOR EACH ROW EXECUTE FUNCTION public.sync_quizzes_columns();
CREATE OR REPLACE FUNCTION public.sync_quiz_results_columns()
RETURNS TRIGGER LANGUAGE plpgsql SET search_path = '' AS $
DECLARE
    v_upd BOOLEAN := (TG_OP = 'UPDATE');
    v_qid TEXT := public._pick_sync_text(v_upd, OLD.quiz_id, NEW.quiz_id, OLD."quizId", NEW."quizId");
    v_sid TEXT := public._pick_sync_text(v_upd, OLD.student_id, NEW.student_id, OLD."studentId", NEW."studentId");
    v_sub_ts TIMESTAMPTZ := public._pick_sync_ts(v_upd, OLD.submitted_at, NEW.submitted_at, OLD."submittedAt", NEW."submittedAt");
BEGIN
    NEW.quiz_id := v_qid;
    NEW."quizId" := v_qid;
    IF v_sid IS NOT NULL THEN
        NEW.student_id := v_sid;
        NEW."studentId" := v_sid;
    END IF;
    NEW.submitted_at := v_sub_ts;
    NEW."submittedAt" := v_sub_ts;
    RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS trg_sync_quiz_results_columns ON public.quiz_results;
CREATE TRIGGER trg_sync_quiz_results_columns
    BEFORE INSERT OR UPDATE ON public.quiz_results
    FOR EACH ROW EXECUTE FUNCTION public.sync_quiz_results_columns();
CREATE OR REPLACE FUNCTION public.sync_notifications_columns()
RETURNS TRIGGER LANGUAGE plpgsql SET search_path = '' AS $
DECLARE
    v_upd BOOLEAN := (TG_OP = 'UPDATE');
    v_uid TEXT := public._pick_sync_text(v_upd, OLD.user_id, NEW.user_id, OLD."userId", NEW."userId");
    v_sender TEXT := public._pick_sync_text(v_upd, OLD.sender_id, NEW.sender_id, OLD."senderId", NEW."senderId");
    v_rel TEXT := public._pick_sync_text(v_upd, OLD.related_id, NEW.related_id, OLD."relatedId", NEW."relatedId");
    v_read BOOLEAN := public._pick_sync_bool(v_upd, OLD.is_read, NEW.is_read, OLD."isRead", NEW."isRead", FALSE);
BEGIN
    IF v_uid IS NOT NULL THEN
        NEW.user_id := v_uid;
        NEW."userId" := v_uid;
    END IF;
    NEW.sender_id := v_sender;
    NEW."senderId" := v_sender;
    NEW.related_id := v_rel;
    NEW."relatedId" := v_rel;
    NEW.is_read := v_read;
    NEW."isRead" := v_read;
    RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS trg_sync_notifications_columns ON public.notifications;
CREATE TRIGGER trg_sync_notifications_columns
    BEFORE INSERT OR UPDATE ON public.notifications
    FOR EACH ROW EXECUTE FUNCTION public.sync_notifications_columns();
CREATE OR REPLACE FUNCTION public.sync_enrollments_columns()
RETURNS TRIGGER LANGUAGE plpgsql SET search_path = '' AS $
DECLARE
    v_upd BOOLEAN := (TG_OP = 'UPDATE');
    v_cid TEXT := public._pick_sync_text(v_upd, OLD.course_id, NEW.course_id, OLD."courseId", NEW."courseId");
    v_sid TEXT := public._pick_sync_text(v_upd, OLD.student_id, NEW.student_id, OLD."studentId", NEW."studentId");
    v_enr_ts TIMESTAMPTZ := public._pick_sync_ts(v_upd, OLD.enrolled_at, NEW.enrolled_at, OLD."enrolledAt", NEW."enrolledAt");
BEGIN
    IF v_cid IS NOT NULL THEN
        NEW.course_id := v_cid;
        NEW."courseId" := v_cid;
    END IF;
    IF v_sid IS NOT NULL THEN
        NEW.student_id := v_sid;
        NEW."studentId" := v_sid;
    END IF;
    NEW.enrolled_at := v_enr_ts;
    NEW."enrolledAt" := v_enr_ts;
    RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS trg_sync_enrollments_columns ON public.enrollments;
CREATE TRIGGER trg_sync_enrollments_columns
    BEFORE INSERT OR UPDATE ON public.enrollments
    FOR EACH ROW EXECUTE FUNCTION public.sync_enrollments_columns();
-- Harden handle_new_user(): block client-forged 'administrator'/'admin' via raw_user_meta_data
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
    app_role TEXT := lower(COALESCE(NEW.raw_app_meta_data->>'role', ''));
    user_role TEXT := lower(COALESCE(NEW.raw_user_meta_data->>'role', 'student'));
    resolved_role TEXT;
BEGIN
    IF app_role IN ('administrator', 'admin') THEN
        resolved_role := 'administrator';
    ELSIF user_role = 'teacher' THEN
        resolved_role := 'teacher';
    ELSE
        resolved_role := 'student';
    END IF;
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
        "profileImageUrl",
        is_active,
        "isActive"
    )
    VALUES (
        NEW.id,
        COALESCE(NEW.raw_user_meta_data->>'name', NEW.raw_user_meta_data->>'full_name', 'StudyMate User'),
        COALESCE(NEW.email, ''),
        resolved_role,
        NEW.raw_user_meta_data->>'department',
        NEW.raw_user_meta_data->>'semester',
        NEW.raw_user_meta_data->>'section',
        NEW.raw_user_meta_data->>'subject',
        NEW.raw_user_meta_data->>'profile_image_url',
        NEW.raw_user_meta_data->>'profile_image_url',
        -- self-registered teachers wait for admin approval
        (resolved_role <> 'teacher' OR app_role = 'teacher'),
        (resolved_role <> 'teacher' OR app_role = 'teacher')
    )
    ON CONFLICT (id) DO UPDATE SET
        name = EXCLUDED.name,
        email = EXCLUDED.email,
        updated_at = NOW(),
        "updatedAt" = NOW();
    RETURN NEW;
END;
$$;
-- Helper role & active-account checks
CREATE OR REPLACE FUNCTION public.current_user_role()
RETURNS TEXT
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT lower(role)
    FROM public.profiles
    WHERE id = auth.uid()
      AND COALESCE(is_active, "isActive", TRUE) = TRUE;
$$;
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.profiles
        WHERE id = auth.uid()
          AND lower(role) IN ('administrator', 'admin')
          AND COALESCE(is_active, "isActive", TRUE) = TRUE
    );
$$;
CREATE OR REPLACE FUNCTION public.is_active_authenticated()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT auth.uid() IS NOT NULL AND EXISTS (
        SELECT 1
        FROM public.profiles
        WHERE id = auth.uid()
          AND COALESCE(is_active, "isActive", TRUE) = TRUE
    );
$$;
-- Keep RLS helper functions outside the exposed public API schema.
CREATE SCHEMA IF NOT EXISTS private;
REVOKE ALL ON SCHEMA private FROM PUBLIC, anon;
GRANT USAGE ON SCHEMA private TO authenticated;

CREATE OR REPLACE FUNCTION private.current_user_role()
RETURNS TEXT
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $fn$
    SELECT lower(role)
    FROM public.profiles
    WHERE id = auth.uid()
      AND COALESCE(is_active, "isActive", TRUE) = TRUE;
$fn$;

CREATE OR REPLACE FUNCTION private.is_admin()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $fn$
    SELECT EXISTS (
        SELECT 1
        FROM public.profiles
        WHERE id = auth.uid()
          AND lower(role) IN ('administrator', 'admin')
          AND COALESCE(is_active, "isActive", TRUE) = TRUE
    );
$fn$;

CREATE OR REPLACE FUNCTION private.is_active_authenticated()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $fn$
    SELECT EXISTS (
        SELECT 1
        FROM public.profiles
        WHERE id = auth.uid()
          AND COALESCE(is_active, "isActive", TRUE) = TRUE
    );
$fn$;

-- Prevent self-escalation of role or is_active by non-admin sessions
CREATE OR REPLACE FUNCTION public.protect_profile_privileged_fields()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    IF auth.uid() IS NOT NULL AND NOT private.is_admin() THEN
        IF TG_OP = 'INSERT' THEN
            IF lower(NEW.role) = 'teacher' THEN
                NEW.is_active := FALSE;
                NEW."isActive" := FALSE;
            END IF;
            RETURN NEW;
        END IF;
        IF NEW.role IS DISTINCT FROM OLD.role THEN
            RAISE EXCEPTION 'Only administrators may change user roles.'
                USING ERRCODE = '42501';
        END IF;
        IF NEW.is_active IS DISTINCT FROM OLD.is_active
           OR NEW."isActive" IS DISTINCT FROM OLD."isActive" THEN
            RAISE EXCEPTION 'Only administrators may change account status.'
                USING ERRCODE = '42501';
        END IF;
        IF lower(COALESCE(NEW.email, '')) IS DISTINCT FROM lower(COALESCE(OLD.email, '')) THEN
            RAISE EXCEPTION 'Email changes must go through authentication.'
                USING ERRCODE = '42501';
        END IF;
    END IF;
    RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS trg_protect_profile_privileged_fields ON public.profiles;
CREATE TRIGGER trg_protect_profile_privileged_fields
    BEFORE INSERT OR UPDATE ON public.profiles
    FOR EACH ROW EXECUTE FUNCTION public.protect_profile_privileged_fields();
-- Prevent students from grading/modifying marks or feedback on their own submissions
CREATE OR REPLACE FUNCTION public.protect_submission_grading()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    IF auth.uid() IS NOT NULL AND private.current_user_role() = 'student' THEN
        IF TG_OP = 'UPDATE' AND (OLD.marks IS NOT NULL OR OLD.feedback IS NOT NULL) THEN
            RAISE EXCEPTION 'Graded submissions cannot be changed.'
                USING ERRCODE = '42501';
        END IF;
        -- the server, not the phone, decides when work was submitted
        NEW.submitted_at := NOW();
        NEW."submittedAt" := NOW();
        IF TG_OP = 'INSERT' THEN
            IF NEW.marks IS NOT NULL OR NEW.feedback IS NOT NULL THEN
                RAISE EXCEPTION 'Students cannot set marks or feedback.'
                    USING ERRCODE = '42501';
            END IF;
        ELSIF TG_OP = 'UPDATE' THEN
            IF NEW.marks IS DISTINCT FROM OLD.marks
               OR NEW.feedback IS DISTINCT FROM OLD.feedback THEN
                RAISE EXCEPTION 'Students cannot modify assignment grades or feedback.'
                    USING ERRCODE = '42501';
            END IF;
        END IF;
    END IF;
    RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS trg_protect_submission_grading ON public.assignment_submissions;
CREATE TRIGGER trg_protect_submission_grading
    BEFORE INSERT OR UPDATE ON public.assignment_submissions
    FOR EACH ROW EXECUTE FUNCTION public.protect_submission_grading();
-- Controlled RPCs preventing cross-student JSONB exposure on marks & attendance
CREATE OR REPLACE FUNCTION public.get_student_attendance()
RETURNS TABLE (
    id TEXT,
    course_id TEXT,
    course_name TEXT,
    department TEXT,
    semester TEXT,
    section TEXT,
    teacher_id TEXT,
    attendance_date TEXT,
    status TEXT,
    recorded_ts BIGINT,
    updated_at TIMESTAMPTZ
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT
        a.id,
        COALESCE(a.course_id, a."courseId") AS course_id,
        COALESCE(a.course_name, a."courseName", 'Class') AS course_name,
        a.department,
        a.semester,
        a.section,
        COALESCE(a.teacher_id, a."teacherId") AS teacher_id,
        a.date AS attendance_date,
        a.status,
        a."timestamp" AS recorded_ts,
        COALESCE(a.updated_at, a."updatedAt", a.created_at) AS updated_at
    FROM public.attendance a
    WHERE private.is_active_authenticated()
      AND COALESCE(a.student_id, a."studentId") = auth.uid()::text
      AND a.status IS NOT NULL
    UNION ALL
    SELECT
        a.id || '_' || auth.uid()::text AS id,
        COALESCE(a.course_id, a."courseId") AS course_id,
        COALESCE(a.course_name, a."courseName", 'Class') AS course_name,
        a.department,
        a.semester,
        a.section,
        COALESCE(a.teacher_id, a."teacherId") AS teacher_id,
        a.date AS attendance_date,
        (a.records -> auth.uid()::text ->> 'status') AS status,
        a."timestamp" AS recorded_ts,
        COALESCE(a.updated_at, a."updatedAt", a.created_at) AS updated_at
    FROM public.attendance a
    WHERE private.is_active_authenticated()
      AND a.records ? auth.uid()::text
      AND COALESCE(a.student_id, a."studentId") IS NULL;
$$;
CREATE OR REPLACE FUNCTION public.get_student_marks()
RETURNS TABLE (
    sheet_id TEXT,
    course_id TEXT,
    course_name TEXT,
    assessment_type TEXT,
    title TEXT,
    total_marks NUMERIC,
    obtained NUMERIC,
    student_name TEXT,
    updated_at TIMESTAMPTZ
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT
        COALESCE(m.sheet_id, m."sheetId", m.id) AS sheet_id,
        COALESCE(m.course_id, m."courseId") AS course_id,
        COALESCE(m.course_name, m."courseName", 'Course') AS course_name,
        COALESCE(m.type, 'Assessment') AS assessment_type,
        COALESCE(m.title, '') AS title,
        COALESCE(m.total_marks, m."totalMarks", 100) AS total_marks,
        CASE
            WHEN (m.records -> auth.uid()::text ->> 'obtained') ~ '^-?[0-9]+(\.[0-9]+)?$'
                THEN (m.records -> auth.uid()::text ->> 'obtained')::NUMERIC
            ELSE NULL
        END AS obtained,
        COALESCE(
            m.records -> auth.uid()::text ->> 'studentName',
            m.records -> auth.uid()::text ->> 'name',
            ''
        ) AS student_name,
        COALESCE(m.updated_at, m."updatedAt", m.created_at) AS updated_at
    FROM public.marks m
    WHERE private.is_active_authenticated()
      AND m.records ? auth.uid()::text;
$$;
-- Safe RPC letting a student notify ONLY the teacher owning the assignment they submitted
CREATE OR REPLACE FUNCTION public.notify_assignment_teacher(
    p_assignment_id TEXT,
    p_title TEXT,
    p_message TEXT
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
    v_teacher_id TEXT;
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
    END IF;
    SELECT COALESCE(a.teacher_id, a."teacherId")
    INTO v_teacher_id
    FROM public.assignments a
    WHERE a.id = p_assignment_id
       OR a.assignment_id = p_assignment_id
       OR a."assignmentId" = p_assignment_id
    LIMIT 1;
    IF v_teacher_id IS NULL THEN
        RAISE EXCEPTION 'Assignment not found' USING ERRCODE = '22023';
    END IF;
    IF NOT EXISTS (
        SELECT 1
        FROM public.assignment_submissions s
        WHERE COALESCE(s.assignment_id, s."assignmentId") = p_assignment_id
          AND COALESCE(s.student_id, s."studentId") = auth.uid()::text
    ) THEN
        RAISE EXCEPTION 'Only students with a recorded submission can notify the teacher'
            USING ERRCODE = '42501';
    END IF;
    INSERT INTO public.notifications (
        id, "userId", user_id, "senderId", sender_id,
        title, message, type, "relatedId", related_id,
        "isRead", is_read
    )
    VALUES (
        gen_random_uuid()::text,
        v_teacher_id,
        v_teacher_id,
        auth.uid()::text,
        auth.uid()::text,
        p_title,
        p_message,
        'assignment',
        p_assignment_id,
        p_assignment_id,
        FALSE,
        FALSE
    );
END;
$$;

-- Students receive quiz questions without the answer key. Correct answers remain
-- in quizzes.questions and are only read by this server-side grading function.
CREATE OR REPLACE FUNCTION public.get_student_quizzes()
RETURNS TABLE (
    id TEXT,
    quiz_id TEXT,
    title TEXT,
    course_id TEXT,
    course_name TEXT,
    quiz_date TEXT,
    duration_minutes INTEGER,
    question_count INTEGER,
    questions JSONB,
    teacher_id TEXT,
    created_at TIMESTAMPTZ
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $fn$
    SELECT
        q.id,
        COALESCE(q.quiz_id, q."quizId", q.id),
        q.title,
        COALESCE(q.course_id, q."courseId"),
        COALESCE(q.course_name, q."courseName", ''),
        q.date,
        COALESCE(q.duration_minutes, q."durationMinutes", 15),
        CASE
            WHEN jsonb_typeof(q.questions) = 'array'
                THEN jsonb_array_length(q.questions)
            ELSE 0
        END,
        CASE
            WHEN jsonb_typeof(q.questions) = 'array' THEN COALESCE(
                (
                    SELECT jsonb_agg(
                        jsonb_build_object(
                            'question', item -> 'question',
                            'options', item -> 'options'
                        )
                        ORDER BY ord
                    )
                    FROM jsonb_array_elements(q.questions)
                        WITH ORDINALITY AS x(item, ord)
                ),
                '[]'::jsonb
            )
            ELSE '[]'::jsonb
        END,
        COALESCE(q.teacher_id, q."teacherId"),
        COALESCE(q.created_at, q."createdAt")
    FROM public.quizzes q
    WHERE private.is_active_authenticated()
      AND private.current_user_role() = 'student'
      AND (
          EXISTS (
              SELECT 1
              FROM public.enrollments e
              WHERE COALESCE(e.course_id, e."courseId")
                    = COALESCE(q.course_id, q."courseId")
                AND COALESCE(e.student_id, e."studentId") = auth.uid()::text
          )
          OR EXISTS (
              SELECT 1
              FROM public.courses c
              WHERE COALESCE(c.id, c.course_id, c."courseId")
                    = COALESCE(q.course_id, q."courseId")
                AND (
                    COALESCE(c.student_ids, '[]'::jsonb) ? auth.uid()::text
                    OR COALESCE(c."studentIds", '[]'::jsonb) ? auth.uid()::text
                )
          )
      )
    ORDER BY q.date NULLS LAST, q.created_at DESC;
$fn$;

-- Score calculation happens in Postgres; clients send selected option indexes only.
CREATE OR REPLACE FUNCTION public.submit_quiz_attempt(
    p_quiz_id TEXT,
    p_answers JSONB
)
RETURNS TABLE (
    score INTEGER,
    total INTEGER,
    submitted_at TIMESTAMPTZ
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $fn$
DECLARE
    v_quiz public.quizzes%ROWTYPE;
    v_questions JSONB;
    v_total INTEGER;
    v_score INTEGER := 0;
    v_selected INTEGER;
    v_correct INTEGER;
    v_options JSONB;
    v_course_id TEXT;
    v_now TIMESTAMPTZ := NOW();
    i INTEGER;
BEGIN
    IF auth.uid() IS NULL
       OR private.current_user_role() IS DISTINCT FROM 'student'
       OR NOT private.is_active_authenticated() THEN
        RAISE EXCEPTION 'An active student account is required.'
            USING ERRCODE = '42501';
    END IF;

    IF jsonb_typeof(p_answers) IS DISTINCT FROM 'array' THEN
        RAISE EXCEPTION 'Answers must be a JSON array.'
            USING ERRCODE = '22023';
    END IF;

    SELECT q.*
    INTO v_quiz
    FROM public.quizzes q
    WHERE q.id = p_quiz_id
       OR q.quiz_id = p_quiz_id
       OR q."quizId" = p_quiz_id
    LIMIT 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Quiz not found.'
            USING ERRCODE = '22023';
    END IF;

    IF COALESCE(v_quiz.date, '') ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}' THEN
        IF v_quiz.date::timestamptz > v_now THEN
            RAISE EXCEPTION 'This quiz is not open yet.'
                USING ERRCODE = '42501';
        END IF;
    END IF;

    v_questions := v_quiz.questions;
    IF jsonb_typeof(v_questions) IS DISTINCT FROM 'array' THEN
        RAISE EXCEPTION 'Quiz questions are not configured correctly.'
            USING ERRCODE = '22023';
    END IF;

    v_total := jsonb_array_length(v_questions);
    IF jsonb_array_length(p_answers) <> v_total THEN
        RAISE EXCEPTION 'Submit one answer entry for each quiz question.'
            USING ERRCODE = '22023';
    END IF;

    v_course_id := COALESCE(v_quiz.course_id, v_quiz."courseId");
    IF NOT EXISTS (
        SELECT 1
        FROM public.enrollments e
        WHERE COALESCE(e.course_id, e."courseId") = v_course_id
          AND COALESCE(e.student_id, e."studentId") = auth.uid()::text
    ) AND NOT EXISTS (
        SELECT 1
        FROM public.courses c
        WHERE COALESCE(c.id, c.course_id, c."courseId") = v_course_id
          AND (
              COALESCE(c.student_ids, '[]'::jsonb) ? auth.uid()::text
              OR COALESCE(c."studentIds", '[]'::jsonb) ? auth.uid()::text
          )
    ) THEN
        RAISE EXCEPTION 'You are not enrolled in this quiz course.'
            USING ERRCODE = '42501';
    END IF;

    -- Serialize attempts for this student/quiz even if a legacy duplicate
    -- prevented creation of the unique index during migration.
    PERFORM pg_advisory_xact_lock(
        hashtext(v_quiz.id || ':' || auth.uid()::text)::bigint
    );
    IF EXISTS (
        SELECT 1
        FROM public.quiz_results r
        WHERE COALESCE(r.quiz_id, r."quizId") = v_quiz.id
          AND COALESCE(r.student_id, r."studentId") = auth.uid()::text
    ) THEN
        RAISE EXCEPTION 'You have already submitted this quiz.'
            USING ERRCODE = '23505';
    END IF;

    IF v_total > 0 THEN
        FOR i IN 0..(v_total - 1) LOOP
            v_selected := NULLIF(p_answers ->> i, '')::INTEGER;
            v_options := v_questions -> i -> 'options';
            v_correct := NULLIF(
                COALESCE(
                    v_questions -> i ->> 'correctIndex',
                    v_questions -> i ->> 'correct_index'
                ),
                ''
            )::INTEGER;

            IF v_selected IS NOT NULL
               AND (
                   jsonb_typeof(v_options) IS DISTINCT FROM 'array'
                   OR v_selected < 0
                   OR v_selected >= jsonb_array_length(v_options)
               ) THEN
                RAISE EXCEPTION 'An answer contains an invalid option index.'
                    USING ERRCODE = '22023';
            END IF;

            IF v_selected IS NOT NULL AND v_selected = v_correct THEN
                v_score := v_score + 1;
            END IF;
        END LOOP;
    END IF;

    INSERT INTO public.quiz_results (
        id,
        "quizId",
        quiz_id,
        "studentId",
        student_id,
        score,
        total,
        "submittedAt",
        submitted_at
    )
    VALUES (
        gen_random_uuid()::text,
        v_quiz.id,
        v_quiz.id,
        auth.uid()::text,
        auth.uid()::text,
        v_score,
        v_total,
        v_now,
        v_now
    );

    RETURN QUERY SELECT v_score, v_total, v_now;
EXCEPTION
    WHEN unique_violation THEN
        RAISE EXCEPTION 'You have already submitted this quiz.'
            USING ERRCODE = '23505';
END;
$fn$;

-- Internal helpers are executable by authenticated sessions for RLS checks,
-- but they live in the non-exposed private schema (not PostgREST RPC endpoints).
REVOKE ALL ON FUNCTION public.current_user_role() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.is_admin() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.is_active_authenticated() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION private.current_user_role() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION private.is_admin() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION private.is_active_authenticated() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION private.current_user_role() TO authenticated;
GRANT EXECUTE ON FUNCTION private.is_admin() TO authenticated;
GRANT EXECUTE ON FUNCTION private.is_active_authenticated() TO authenticated;

-- Trigger-only functions must never be callable as PostgREST RPCs.
REVOKE ALL ON FUNCTION public.handle_new_user() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.protect_profile_privileged_fields() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.protect_submission_grading() FROM PUBLIC, anon, authenticated;

-- User-facing RPCs intentionally execute with their owner's privileges after
-- validating auth.uid(), role, ownership, and enrollment in their bodies.
REVOKE ALL ON FUNCTION public.get_student_attendance() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.get_student_marks() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.notify_assignment_teacher(TEXT, TEXT, TEXT) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.get_student_quizzes() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.submit_quiz_attempt(TEXT, JSONB) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_student_attendance() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_student_marks() TO authenticated;
GRANT EXECUTE ON FUNCTION public.notify_assignment_teacher(TEXT, TEXT, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_student_quizzes() TO authenticated;
GRANT EXECUTE ON FUNCTION public.submit_quiz_attempt(TEXT, JSONB) TO authenticated;

DO $do$
BEGIN
    IF to_regprocedure('public.rls_auto_enable()') IS NOT NULL THEN
        EXECUTE 'REVOKE ALL ON FUNCTION public.rls_auto_enable() FROM PUBLIC, anon, authenticated';
    END IF;
END;
$do$;

-- 4. HARDENED ROW LEVEL SECURITY POLICIES
-- -----------------------------------------------------------------------------
ALTER TABLE public.semesters ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subjects ENABLE ROW LEVEL SECURITY;
-- 4.1 PROFILES
DROP POLICY IF EXISTS "Profiles are readable by authenticated users" ON public.profiles;
DROP POLICY IF EXISTS "Users can insert their own profile" ON public.profiles;
DROP POLICY IF EXISTS "Users can update their own profile" ON public.profiles;
DROP POLICY IF EXISTS "Admins can manage all profiles" ON public.profiles;
DROP POLICY IF EXISTS "Profiles scoped read" ON public.profiles;
DROP POLICY IF EXISTS "Profiles self insert" ON public.profiles;
DROP POLICY IF EXISTS "Profiles self update" ON public.profiles;
DROP POLICY IF EXISTS "Admins manage all profiles" ON public.profiles;
CREATE POLICY "Profiles scoped read"
ON public.profiles FOR SELECT
TO authenticated
USING (
    auth.uid() = id
    OR (private.is_active_authenticated() AND lower(role) = 'teacher')
    OR private.current_user_role() IN ('teacher', 'administrator', 'admin')
);
CREATE POLICY "Profiles self insert"
ON public.profiles FOR INSERT
TO authenticated
WITH CHECK (
    (auth.uid() = id AND lower(COALESCE(role, 'student')) IN ('student', 'teacher'))
    OR private.is_admin()
);
CREATE POLICY "Profiles self update"
ON public.profiles FOR UPDATE
TO authenticated
USING (auth.uid() = id)  -- role, status and email are guarded by trigger
WITH CHECK (auth.uid() = id);
CREATE POLICY "Admins manage all profiles"
ON public.profiles FOR ALL
TO authenticated
USING (private.is_admin())
WITH CHECK (private.is_admin());
-- 4.2 DEPARTMENTS, SEMESTERS, SUBJECTS
-- Note: Departments are non-PII academic reference data needed on RegisterScreen BEFORE sign-in.
DROP POLICY IF EXISTS "Departments readable by authenticated users" ON public.departments;
DROP POLICY IF EXISTS "Departments readable by active users" ON public.departments;
DROP POLICY IF EXISTS "Departments readable for registration and active users" ON public.departments;
DROP POLICY IF EXISTS "Admins & Teachers can manage departments" ON public.departments;
DROP POLICY IF EXISTS "Admins only manage departments" ON public.departments;
CREATE POLICY "Departments readable for registration and active users"
ON public.departments FOR SELECT
TO anon, authenticated
USING (TRUE);
CREATE POLICY "Admins only manage departments"
ON public.departments FOR ALL
TO authenticated
USING (private.is_admin())
WITH CHECK (private.is_admin());
DROP POLICY IF EXISTS "Semesters readable by active users" ON public.semesters;
DROP POLICY IF EXISTS "Admins only manage semesters" ON public.semesters;
CREATE POLICY "Semesters readable by active users"
ON public.semesters FOR SELECT
TO authenticated
USING (private.is_active_authenticated());
CREATE POLICY "Admins only manage semesters"
ON public.semesters FOR ALL
TO authenticated
USING (private.is_admin())
WITH CHECK (private.is_admin());
DROP POLICY IF EXISTS "Subjects readable by active users" ON public.subjects;
DROP POLICY IF EXISTS "Admins only manage subjects" ON public.subjects;
CREATE POLICY "Subjects readable by active users"
ON public.subjects FOR SELECT
TO authenticated
USING (private.is_active_authenticated());
CREATE POLICY "Admins only manage subjects"
ON public.subjects FOR ALL
TO authenticated
USING (private.is_admin())
WITH CHECK (private.is_admin());
-- 4.3 COURSES
DROP POLICY IF EXISTS "Courses readable by all authenticated users" ON public.courses;
DROP POLICY IF EXISTS "Teachers and Admins can create courses" ON public.courses;
DROP POLICY IF EXISTS "Teachers can update own courses" ON public.courses;
DROP POLICY IF EXISTS "Teachers can delete own courses" ON public.courses;
DROP POLICY IF EXISTS "Courses readable by active users" ON public.courses;
DROP POLICY IF EXISTS "Teachers and Admins create courses" ON public.courses;
DROP POLICY IF EXISTS "Teachers update own courses or Admins" ON public.courses;
DROP POLICY IF EXISTS "Teachers delete own courses or Admins" ON public.courses;
CREATE POLICY "Courses readable by active users"
ON public.courses FOR SELECT
TO authenticated
USING (private.is_active_authenticated());
CREATE POLICY "Teachers and Admins create courses"
ON public.courses FOR INSERT
TO authenticated
WITH CHECK (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
);
CREATE POLICY "Teachers update own courses or Admins"
ON public.courses FOR UPDATE
TO authenticated
USING (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
)
WITH CHECK (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
);
CREATE POLICY "Teachers delete own courses or Admins"
ON public.courses FOR DELETE
TO authenticated
USING (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
);
-- 4.4 CLASSES / TIMETABLE
DROP POLICY IF EXISTS "Classes readable by authenticated users" ON public.classes;
DROP POLICY IF EXISTS "Teachers and Admins can manage classes" ON public.classes;
DROP POLICY IF EXISTS "Classes readable by active users" ON public.classes;
DROP POLICY IF EXISTS "Teachers create own classes or Admins" ON public.classes;
DROP POLICY IF EXISTS "Teachers update own classes or Admins" ON public.classes;
DROP POLICY IF EXISTS "Teachers delete own classes or Admins" ON public.classes;
CREATE POLICY "Classes readable by active users"
ON public.classes FOR SELECT
TO authenticated
USING (private.is_active_authenticated());
CREATE POLICY "Teachers create own classes or Admins"
ON public.classes FOR INSERT
TO authenticated
WITH CHECK (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
);
CREATE POLICY "Teachers update own classes or Admins"
ON public.classes FOR UPDATE
TO authenticated
USING (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
)
WITH CHECK (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
);
CREATE POLICY "Teachers delete own classes or Admins"
ON public.classes FOR DELETE
TO authenticated
USING (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
);
-- 4.5 ASSIGNMENTS
DROP POLICY IF EXISTS "Assignments readable by authenticated users" ON public.assignments;
DROP POLICY IF EXISTS "Teachers and Admins can manage assignments" ON public.assignments;
DROP POLICY IF EXISTS "StudyMate assignments access" ON public.assignments;
DROP POLICY IF EXISTS "Assignments readable by active users" ON public.assignments;
DROP POLICY IF EXISTS "Teachers create own assignments or Admins" ON public.assignments;
DROP POLICY IF EXISTS "Teachers update own assignments or Admins" ON public.assignments;
DROP POLICY IF EXISTS "Teachers delete own assignments or Admins" ON public.assignments;
CREATE POLICY "Assignments readable by active users"
ON public.assignments FOR SELECT
TO authenticated
USING (private.is_active_authenticated());
CREATE POLICY "Teachers create own assignments or Admins"
ON public.assignments FOR INSERT
TO authenticated
WITH CHECK (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
);
CREATE POLICY "Teachers update own assignments or Admins"
ON public.assignments FOR UPDATE
TO authenticated
USING (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
)
WITH CHECK (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
);
CREATE POLICY "Teachers delete own assignments or Admins"
ON public.assignments FOR DELETE
TO authenticated
USING (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
);
-- 4.6 ASSIGNMENT SUBMISSIONS
DROP POLICY IF EXISTS "Students can view own submissions, Teachers view course submissions" ON public.assignment_submissions;
DROP POLICY IF EXISTS "Students can create submissions" ON public.assignment_submissions;
DROP POLICY IF EXISTS "Teachers and students can update submissions" ON public.assignment_submissions;
DROP POLICY IF EXISTS "Submissions scoped read" ON public.assignment_submissions;
DROP POLICY IF EXISTS "Students submit own assignments" ON public.assignment_submissions;
DROP POLICY IF EXISTS "Students update own ungraded fields, Teachers grade own assignments" ON public.assignment_submissions;
DROP POLICY IF EXISTS "Admins and owning teachers delete submissions" ON public.assignment_submissions;
CREATE POLICY "Submissions scoped read"
ON public.assignment_submissions FOR SELECT
TO authenticated
USING (
    private.is_admin()
    OR COALESCE(student_id, "studentId") = auth.uid()::text
    OR (
        private.current_user_role() = 'teacher'
        AND EXISTS (
            SELECT 1 FROM public.assignments a
            WHERE (
                a.id = COALESCE(assignment_submissions.assignment_id, assignment_submissions."assignmentId")
                OR a.assignment_id = COALESCE(assignment_submissions.assignment_id, assignment_submissions."assignmentId")
                OR a."assignmentId" = COALESCE(assignment_submissions.assignment_id, assignment_submissions."assignmentId")
            )
              AND COALESCE(a.teacher_id, a."teacherId") = auth.uid()::text
        )
    )
);
CREATE POLICY "Students submit own assignments"
ON public.assignment_submissions FOR INSERT
TO authenticated
WITH CHECK (
    private.current_user_role() = 'student'
    AND COALESCE(student_id, "studentId") = auth.uid()::text
    AND marks IS NULL
    AND feedback IS NULL
);
CREATE POLICY "Students update own ungraded fields, Teachers grade own assignments"
ON public.assignment_submissions FOR UPDATE
TO authenticated
USING (
    private.is_admin()
    OR (
        private.current_user_role() = 'student'
        AND COALESCE(student_id, "studentId") = auth.uid()::text
    )
    OR (
        private.current_user_role() = 'teacher'
        AND EXISTS (
            SELECT 1 FROM public.assignments a
            WHERE (
                a.id = COALESCE(assignment_submissions.assignment_id, assignment_submissions."assignmentId")
                OR a.assignment_id = COALESCE(assignment_submissions.assignment_id, assignment_submissions."assignmentId")
                OR a."assignmentId" = COALESCE(assignment_submissions.assignment_id, assignment_submissions."assignmentId")
            )
              AND COALESCE(a.teacher_id, a."teacherId") = auth.uid()::text
        )
    )
)
WITH CHECK (
    private.is_admin()
    OR (
        private.current_user_role() = 'student'
        AND COALESCE(student_id, "studentId") = auth.uid()::text
    )
    OR (
        private.current_user_role() = 'teacher'
        AND EXISTS (
            SELECT 1 FROM public.assignments a
            WHERE (
                a.id = COALESCE(assignment_submissions.assignment_id, assignment_submissions."assignmentId")
                OR a.assignment_id = COALESCE(assignment_submissions.assignment_id, assignment_submissions."assignmentId")
                OR a."assignmentId" = COALESCE(assignment_submissions.assignment_id, assignment_submissions."assignmentId")
            )
              AND COALESCE(a.teacher_id, a."teacherId") = auth.uid()::text
        )
    )
);
CREATE POLICY "Admins and owning teachers delete submissions"
ON public.assignment_submissions FOR DELETE
TO authenticated
USING (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND EXISTS (
            SELECT 1 FROM public.assignments a
            WHERE (
                a.id = COALESCE(assignment_submissions.assignment_id, assignment_submissions."assignmentId")
                OR a.assignment_id = COALESCE(assignment_submissions.assignment_id, assignment_submissions."assignmentId")
                OR a."assignmentId" = COALESCE(assignment_submissions.assignment_id, assignment_submissions."assignmentId")
            )
              AND COALESCE(a.teacher_id, a."teacherId") = auth.uid()::text
        )
    )
);
-- 4.7 ATTENDANCE (Strict cross-student isolation; legacy JSONB read via get_student_attendance())
DROP POLICY IF EXISTS "Attendance readable by authenticated users" ON public.attendance;
DROP POLICY IF EXISTS "Teachers and Admins can manage attendance" ON public.attendance;
DROP POLICY IF EXISTS "StudyMate attendance access" ON public.attendance;
DROP POLICY IF EXISTS "Attendance scoped read" ON public.attendance;
DROP POLICY IF EXISTS "Teachers create own attendance or Admins" ON public.attendance;
DROP POLICY IF EXISTS "Teachers update own attendance or Admins" ON public.attendance;
DROP POLICY IF EXISTS "Teachers delete own attendance or Admins" ON public.attendance;
CREATE POLICY "Attendance scoped read"
ON public.attendance FOR SELECT
TO authenticated
USING (
    private.is_admin()
    OR COALESCE(student_id, "studentId") = auth.uid()::text
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
);
CREATE POLICY "Teachers create own attendance or Admins"
ON public.attendance FOR INSERT
TO authenticated
WITH CHECK (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
);
CREATE POLICY "Teachers update own attendance or Admins"
ON public.attendance FOR UPDATE
TO authenticated
USING (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
)
WITH CHECK (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
);
CREATE POLICY "Teachers delete own attendance or Admins"
ON public.attendance FOR DELETE
TO authenticated
USING (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
);
-- 4.8 MARKS (Raw sheets readable only by owning teacher/admin; students use get_student_marks())
DROP POLICY IF EXISTS "Marks readable by authenticated users" ON public.marks;
DROP POLICY IF EXISTS "Teachers and Admins can manage marks" ON public.marks;
DROP POLICY IF EXISTS "Marks scoped read for owning teachers and Admins" ON public.marks;
DROP POLICY IF EXISTS "Teachers create own marks or Admins" ON public.marks;
DROP POLICY IF EXISTS "Teachers update own marks or Admins" ON public.marks;
DROP POLICY IF EXISTS "Teachers delete own marks or Admins" ON public.marks;
CREATE POLICY "Marks scoped read for owning teachers and Admins"
ON public.marks FOR SELECT
TO authenticated
USING (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
);
CREATE POLICY "Teachers create own marks or Admins"
ON public.marks FOR INSERT
TO authenticated
WITH CHECK (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
);
CREATE POLICY "Teachers update own marks or Admins"
ON public.marks FOR UPDATE
TO authenticated
USING (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
)
WITH CHECK (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
);
CREATE POLICY "Teachers delete own marks or Admins"
ON public.marks FOR DELETE
TO authenticated
USING (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
);
-- 4.9 NOTES
DROP POLICY IF EXISTS "Notes readable by authenticated users" ON public.notes;
DROP POLICY IF EXISTS "Teachers and Admins can manage notes" ON public.notes;
DROP POLICY IF EXISTS "Notes readable by active users" ON public.notes;
DROP POLICY IF EXISTS "Teachers create own notes or Admins" ON public.notes;
DROP POLICY IF EXISTS "Teachers update own notes or Admins" ON public.notes;
DROP POLICY IF EXISTS "Teachers delete own notes or Admins" ON public.notes;
CREATE POLICY "Notes readable by active users"
ON public.notes FOR SELECT
TO authenticated
USING (private.is_active_authenticated());
CREATE POLICY "Teachers create own notes or Admins"
ON public.notes FOR INSERT
TO authenticated
WITH CHECK (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
);
CREATE POLICY "Teachers update own notes or Admins"
ON public.notes FOR UPDATE
TO authenticated
USING (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
)
WITH CHECK (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
);
CREATE POLICY "Teachers delete own notes or Admins"
ON public.notes FOR DELETE
TO authenticated
USING (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
);
-- 4.10 QUIZZES
-- Students must use get_student_quizzes() so correctIndex is never returned.
DROP POLICY IF EXISTS "Quizzes readable by authenticated users" ON public.quizzes;
DROP POLICY IF EXISTS "StudyMate quizzes access" ON public.quizzes;
DROP POLICY IF EXISTS "Teachers and Admins can manage quizzes" ON public.quizzes;
DROP POLICY IF EXISTS "Quizzes readable by active users" ON public.quizzes;
DROP POLICY IF EXISTS "Teachers create own quizzes or Admins" ON public.quizzes;
DROP POLICY IF EXISTS "Teachers update own quizzes or Admins" ON public.quizzes;
DROP POLICY IF EXISTS "Teachers delete own quizzes or Admins" ON public.quizzes;
CREATE POLICY "Quizzes visible to owners and admins"
ON public.quizzes FOR SELECT
TO authenticated
USING (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
);
CREATE POLICY "Teachers create own quizzes or Admins"
ON public.quizzes FOR INSERT
TO authenticated
WITH CHECK (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
);
CREATE POLICY "Teachers update own quizzes or Admins"
ON public.quizzes FOR UPDATE
TO authenticated
USING (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
)
WITH CHECK (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
);
CREATE POLICY "Teachers delete own quizzes or Admins"
ON public.quizzes FOR DELETE
TO authenticated
USING (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
    )
);
-- 4.11 QUIZ RESULTS (students submit answers to server-side grading RPC)
DROP POLICY IF EXISTS "Quiz results readable by student or teachers" ON public.quiz_results;
DROP POLICY IF EXISTS "Students can insert own quiz result" ON public.quiz_results;
DROP POLICY IF EXISTS "Students and teachers can update quiz results" ON public.quiz_results;
DROP POLICY IF EXISTS "Quiz results scoped read" ON public.quiz_results;
DROP POLICY IF EXISTS "Students insert own quiz result" ON public.quiz_results;
DROP POLICY IF EXISTS "Teachers and Admins update quiz results" ON public.quiz_results;
DROP POLICY IF EXISTS "Teachers and Admins delete quiz results" ON public.quiz_results;
DROP POLICY IF EXISTS "Teachers and Admins insert quiz results" ON public.quiz_results;
CREATE POLICY "Quiz results scoped read"
ON public.quiz_results FOR SELECT
TO authenticated
USING (
    private.is_admin()
    OR COALESCE(student_id, "studentId") = auth.uid()::text
    OR (
        private.current_user_role() = 'teacher'
        AND EXISTS (
            SELECT 1 FROM public.quizzes q
            WHERE (
                q.id = COALESCE(quiz_results.quiz_id, quiz_results."quizId")
                OR q.quiz_id = COALESCE(quiz_results.quiz_id, quiz_results."quizId")
                OR q."quizId" = COALESCE(quiz_results.quiz_id, quiz_results."quizId")
            )
              AND COALESCE(q.teacher_id, q."teacherId") = auth.uid()::text
        )
    )
);
CREATE POLICY "Teachers and Admins insert quiz results"
ON public.quiz_results FOR INSERT
TO authenticated
WITH CHECK (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND EXISTS (
            SELECT 1 FROM public.quizzes q
            WHERE (
                q.id = COALESCE(quiz_results.quiz_id, quiz_results."quizId")
                OR q.quiz_id = COALESCE(quiz_results.quiz_id, quiz_results."quizId")
                OR q."quizId" = COALESCE(quiz_results.quiz_id, quiz_results."quizId")
            )
              AND COALESCE(q.teacher_id, q."teacherId") = auth.uid()::text
        )
    )
);
CREATE POLICY "Teachers and Admins update quiz results"
ON public.quiz_results FOR UPDATE
TO authenticated
USING (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND EXISTS (
            SELECT 1 FROM public.quizzes q
            WHERE (
                q.id = COALESCE(quiz_results.quiz_id, quiz_results."quizId")
                OR q.quiz_id = COALESCE(quiz_results.quiz_id, quiz_results."quizId")
                OR q."quizId" = COALESCE(quiz_results.quiz_id, quiz_results."quizId")
            )
              AND COALESCE(q.teacher_id, q."teacherId") = auth.uid()::text
        )
    )
)
WITH CHECK (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND EXISTS (
            SELECT 1 FROM public.quizzes q
            WHERE (
                q.id = COALESCE(quiz_results.quiz_id, quiz_results."quizId")
                OR q.quiz_id = COALESCE(quiz_results.quiz_id, quiz_results."quizId")
                OR q."quizId" = COALESCE(quiz_results.quiz_id, quiz_results."quizId")
            )
              AND COALESCE(q.teacher_id, q."teacherId") = auth.uid()::text
        )
    )
);
CREATE POLICY "Teachers and Admins delete quiz results"
ON public.quiz_results FOR DELETE
TO authenticated
USING (
    private.is_admin()
    OR (
        private.current_user_role() = 'teacher'
        AND EXISTS (
            SELECT 1 FROM public.quizzes q
            WHERE (
                q.id = COALESCE(quiz_results.quiz_id, quiz_results."quizId")
                OR q.quiz_id = COALESCE(quiz_results.quiz_id, quiz_results."quizId")
                OR q."quizId" = COALESCE(quiz_results.quiz_id, quiz_results."quizId")
            )
              AND COALESCE(q.teacher_id, q."teacherId") = auth.uid()::text
        )
    )
);
-- 4.12 NOTIFICATIONS (Remove open WITH CHECK (true); students notify teacher via RPC)
DROP POLICY IF EXISTS "Users can read own notifications" ON public.notifications;
DROP POLICY IF EXISTS "Users or teachers can insert notifications" ON public.notifications;
DROP POLICY IF EXISTS "Users can update own notifications" ON public.notifications;
DROP POLICY IF EXISTS "Users can delete own notifications" ON public.notifications;
DROP POLICY IF EXISTS "Users read own notifications" ON public.notifications;
DROP POLICY IF EXISTS "Teachers and Admins insert notifications" ON public.notifications;
DROP POLICY IF EXISTS "Users update own notifications" ON public.notifications;
DROP POLICY IF EXISTS "Users delete own notifications" ON public.notifications;
CREATE POLICY "Users read own notifications"
ON public.notifications FOR SELECT
TO authenticated
USING (
    COALESCE(user_id, "userId") = auth.uid()::text
    OR private.is_admin()
);
CREATE POLICY "Teachers and Admins insert notifications"
ON public.notifications FOR INSERT
TO authenticated
WITH CHECK (
    private.is_admin()
    OR private.current_user_role() = 'teacher'
    OR COALESCE(user_id, "userId") = auth.uid()::text
);
CREATE POLICY "Users update own notifications"
ON public.notifications FOR UPDATE
TO authenticated
USING (COALESCE(user_id, "userId") = auth.uid()::text OR private.is_admin())
WITH CHECK (COALESCE(user_id, "userId") = auth.uid()::text OR private.is_admin());
CREATE POLICY "Users delete own notifications"
ON public.notifications FOR DELETE
TO authenticated
USING (COALESCE(user_id, "userId") = auth.uid()::text OR private.is_admin());
-- 4.13 ENROLLMENTS (Fix camelCase "studentId" + restrict cross-student reads)
DROP POLICY IF EXISTS "Enrollments readable by authenticated users" ON public.enrollments;
DROP POLICY IF EXISTS "Users can enroll themselves or teachers manage" ON public.enrollments;
DROP POLICY IF EXISTS "Enrollments scoped read" ON public.enrollments;
DROP POLICY IF EXISTS "Students enroll themselves" ON public.enrollments;
DROP POLICY IF EXISTS "Students unenroll themselves or owning Teacher/Admin deletes" ON public.enrollments;
CREATE POLICY "Enrollments scoped read"
ON public.enrollments FOR SELECT
TO authenticated
USING (
    private.is_admin()
    OR COALESCE(student_id, "studentId") = auth.uid()::text
    OR (
        private.current_user_role() = 'teacher'
        AND EXISTS (
            SELECT 1 FROM public.courses c
            WHERE (
                c.id = COALESCE(enrollments.course_id, enrollments."courseId")
                OR c.course_id = COALESCE(enrollments.course_id, enrollments."courseId")
                OR c."courseId" = COALESCE(enrollments.course_id, enrollments."courseId")
            )
              AND COALESCE(c.teacher_id, c."teacherId") = auth.uid()::text
        )
    )
);
CREATE POLICY "Students enroll themselves"
ON public.enrollments FOR INSERT
TO authenticated
WITH CHECK (
    private.is_admin()
    OR (
        private.current_user_role() = 'student'
        AND COALESCE(student_id, "studentId") = auth.uid()::text
    )
    OR (
        private.current_user_role() = 'teacher'
        AND EXISTS (
            SELECT 1 FROM public.courses c
            WHERE (
                c.id = COALESCE(enrollments.course_id, enrollments."courseId")
                OR c.course_id = COALESCE(enrollments.course_id, enrollments."courseId")
                OR c."courseId" = COALESCE(enrollments.course_id, enrollments."courseId")
            )
              AND COALESCE(c.teacher_id, c."teacherId") = auth.uid()::text
        )
    )
);
CREATE POLICY "Students unenroll themselves or owning Teacher/Admin deletes"
ON public.enrollments FOR DELETE
TO authenticated
USING (
    private.is_admin()
    OR COALESCE(student_id, "studentId") = auth.uid()::text
    OR (
        private.current_user_role() = 'teacher'
        AND EXISTS (
            SELECT 1 FROM public.courses c
            WHERE (
                c.id = COALESCE(enrollments.course_id, enrollments."courseId")
                OR c.course_id = COALESCE(enrollments.course_id, enrollments."courseId")
                OR c."courseId" = COALESCE(enrollments.course_id, enrollments."courseId")
            )
              AND COALESCE(c.teacher_id, c."teacherId") = auth.uid()::text
        )
    )
);
-- -----------------------------------------------------------------------------
-- 5. STORAGE POLICY HARDENING (storage.objects)
-- Note: database/004_storage_policies.sql created these buckets as public.
-- Private buckets are required for object SELECT policies to protect downloads.
-- Existing public object URLs will stop working; clients must use authenticated
-- downloads or short-lived signed URLs after this migration.
UPDATE storage.buckets
SET public = FALSE
WHERE name IN ('profile-images', 'assignment-files', 'study-materials');

-- The Flutter storage adapter now uses authenticated signed URLs.
-- Existing public object URLs will stop working after this migration; clients
-- must request a fresh signed URL for each private object download.
-- -----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Authenticated users can upload profile images" ON storage.objects;
DROP POLICY IF EXISTS "Profile images are publicly accessible" ON storage.objects;
DROP POLICY IF EXISTS "Users can update their own profile images" ON storage.objects;
DROP POLICY IF EXISTS "Users can delete their own profile images" ON storage.objects;
DROP POLICY IF EXISTS "Users upload own profile image" ON storage.objects;
DROP POLICY IF EXISTS "Users update own profile image" ON storage.objects;
DROP POLICY IF EXISTS "Users delete own profile image" ON storage.objects;
CREATE POLICY "Active users read profile images"
ON storage.objects FOR SELECT
TO authenticated
USING (
    bucket_id = 'profile-images'
    AND private.is_active_authenticated()
);
CREATE POLICY "Users upload own profile image"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (
    bucket_id = 'profile-images'
    AND (storage.foldername(name))[1] = auth.uid()::text
);
CREATE POLICY "Users update own profile image"
ON storage.objects FOR UPDATE
TO authenticated
USING (
    bucket_id = 'profile-images'
    AND ((storage.foldername(name))[1] = auth.uid()::text OR owner = auth.uid()::text OR private.is_admin())
)
WITH CHECK (
    bucket_id = 'profile-images'
    AND ((storage.foldername(name))[1] = auth.uid()::text OR owner = auth.uid() OR private.is_admin())
);
CREATE POLICY "Users delete own profile image"
ON storage.objects FOR DELETE
TO authenticated
USING (
    bucket_id = 'profile-images'
    AND ((storage.foldername(name))[1] = auth.uid()::text OR owner = auth.uid() OR private.is_admin())
);
DROP POLICY IF EXISTS "Assignment files are accessible by authenticated users" ON storage.objects;
DROP POLICY IF EXISTS "Authenticated users can upload assignment files" ON storage.objects;
DROP POLICY IF EXISTS "Users can delete their assignment files" ON storage.objects;
DROP POLICY IF EXISTS "Assignment files read by owner, teachers, admins" ON storage.objects;
DROP POLICY IF EXISTS "Assignment files read by owner, assigned teacher, admins" ON storage.objects;
DROP POLICY IF EXISTS "Authenticated users upload own assignment files" ON storage.objects;
DROP POLICY IF EXISTS "Owners or Admins delete assignment files" ON storage.objects;
CREATE POLICY "Assignment files read by owner, assigned teacher, admins"
ON storage.objects FOR SELECT
TO authenticated
USING (
    bucket_id = 'assignment-files'
    AND (
        owner = auth.uid()::text
        OR private.is_admin()
        OR (
            private.current_user_role() = 'teacher'
            AND EXISTS (
                SELECT 1
                FROM public.assignment_submissions AS submission
                JOIN public.assignments AS assignment
                  ON assignment.id = submission.assignment_id
                WHERE submission.file_path = storage.objects.name
                  AND assignment.teacher_id = auth.uid()::text
            )
        )
    )
);
CREATE POLICY "Authenticated users upload own assignment files"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (
    bucket_id = 'assignment-files'
    AND private.is_active_authenticated()
    AND (storage.foldername(name))[1] = auth.uid()::text
);
CREATE POLICY "Owners or Admins delete assignment files"
ON storage.objects FOR DELETE
TO authenticated
USING (
    bucket_id = 'assignment-files'
    AND (owner = auth.uid()::text OR private.is_admin())
);
DROP POLICY IF EXISTS "Study materials accessible by authenticated users" ON storage.objects;
DROP POLICY IF EXISTS "Teachers and Admins can upload study materials" ON storage.objects;
DROP POLICY IF EXISTS "Teachers and Admins can delete study materials" ON storage.objects;
DROP POLICY IF EXISTS "Study materials read by active users" ON storage.objects;
DROP POLICY IF EXISTS "Only Teachers and Admins upload study materials" ON storage.objects;
DROP POLICY IF EXISTS "Teachers delete own study materials or Admins" ON storage.objects;
CREATE POLICY "Study materials read by active users"
ON storage.objects FOR SELECT
TO authenticated
USING (
    bucket_id = 'study-materials'
    AND private.is_active_authenticated()
);
CREATE POLICY "Only Teachers and Admins upload study materials"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (
    bucket_id = 'study-materials'
    AND private.current_user_role() IN ('teacher', 'administrator', 'admin')
);
CREATE POLICY "Teachers delete own study materials or Admins"
ON storage.objects FOR DELETE
TO authenticated
USING (
    bucket_id = 'study-materials'
    AND (
        private.is_admin()
        OR (private.current_user_role() = 'teacher' AND owner = auth.uid())
    )
);
-- -----------------------------------------------------------------------------
-- 6. ENABLE REALTIME FOR NEW ACADEMIC HIERARCHY TABLES
-- -----------------------------------------------------------------------------
DO $$
DECLARE
    tbl TEXT;
    new_tables TEXT[] := ARRAY['departments', 'semesters', 'subjects'];
BEGIN
    FOREACH tbl IN ARRAY new_tables LOOP
        BEGIN
            EXECUTE format('ALTER PUBLICATION supabase_realtime ADD TABLE public.%I', tbl);
        EXCEPTION
            WHEN duplicate_object THEN NULL;
            WHEN others THEN NULL;
        END;
    END LOOP;
END $$;
COMMIT;
-- =============================================================================
-- ROLLBACK & MANUAL DATA MIGRATION NOTES (DO NOT RUN WITH MAIN MIGRATION)
-- =============================================================================
-- Rollback: see database/rollback/006_rollback.sql
--
-- Data migration / post-check steps (run manually AFTER applying migration 006):
--   1. Provision an Administrator test account safely via SQL Editor (replace email):
--      UPDATE auth.users
--      SET raw_app_meta_data = COALESCE(raw_app_meta_data, '{}'::jsonb) || '{"role":"administrator"}'::jsonb
--      WHERE email = '<admin-email>';
--      UPDATE public.profiles
--      SET role = 'administrator', is_active = TRUE, "isActive" = TRUE
--      WHERE email = '<admin-email>';
--   2. Inspect any orphaned legacy child rows before validating NOT VALID foreign keys:
--      SELECT id, course_id FROM public.enrollments WHERE course_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.courses c WHERE c.id = course_id);
--      SELECT id, assignment_id FROM public.assignment_submissions WHERE assignment_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.assignments a WHERE a.id = assignment_id);
--      SELECT id, quiz_id FROM public.quiz_results WHERE quiz_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.quizzes q WHERE q.id = quiz_id);
--   3. Once orphaned rows are cleaned/reassigned, validate foreign keys safely:
--      ALTER TABLE public.classes VALIDATE CONSTRAINT fk_classes_course;
--      ALTER TABLE public.assignments VALIDATE CONSTRAINT fk_assignments_course;
--      ALTER TABLE public.assignment_submissions VALIDATE CONSTRAINT fk_submissions_assignment;
--      ALTER TABLE public.attendance VALIDATE CONSTRAINT fk_attendance_course;
--      ALTER TABLE public.marks VALIDATE CONSTRAINT fk_marks_course;
--      ALTER TABLE public.notes VALIDATE CONSTRAINT fk_notes_course;
--      ALTER TABLE public.quizzes VALIDATE CONSTRAINT fk_quizzes_course;
--      ALTER TABLE public.quiz_results VALIDATE CONSTRAINT fk_quiz_results_quiz;
--      ALTER TABLE public.enrollments VALIDATE CONSTRAINT fk_enrollments_course;
-- =============================================================================
