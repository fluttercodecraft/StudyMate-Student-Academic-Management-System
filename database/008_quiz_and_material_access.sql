-- =============================================================================
-- StudyMate Migration 008: server-side quiz grading and course-scoped materials
-- Run after 006 and 007. No user rows or stored files are deleted.
-- =============================================================================
BEGIN;

-- 1. Quizzes: students must not SELECT the source JSON because it contains
-- correctIndex. They receive a sanitized projection through an RPC instead.
DROP POLICY IF EXISTS "Quizzes readable by active users" ON public.quizzes;
DROP POLICY IF EXISTS "Quizzes readable by authenticated users" ON public.quizzes;
DROP POLICY IF EXISTS "Quizzes visible to course staff only" ON public.quizzes;
CREATE POLICY "Quizzes visible to course staff only"
ON public.quizzes FOR SELECT
TO authenticated
USING (
    public.is_active_authenticated()
    AND (
        public.is_admin()
        OR (
            public.current_user_role() = 'teacher'
            AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
        )
    )
);

-- Students can read only sanitized question content for courses they are
-- enrolled in. correctIndex and every other answer-key field are omitted.
CREATE OR REPLACE FUNCTION public.get_student_quizzes()
RETURNS SETOF jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
    IF auth.uid() IS NULL
       OR NOT public.is_active_authenticated()
       OR public.current_user_role() <> 'student' THEN
        RAISE EXCEPTION 'Not authorized' USING ERRCODE = '42501';
    END IF;

    RETURN QUERY
    SELECT jsonb_build_object(
        'id', q.id,
        'title', q.title,
        'courseId', COALESCE(q.course_id, q."courseId"),
        'courseName', COALESCE(q.course_name, q."courseName"),
        'date', q.date,
        'durationMinutes', COALESCE(q.duration_minutes, q."durationMinutes", 15),
        'questions', COALESCE((
            SELECT jsonb_agg(
                jsonb_build_object(
                    'question', item.question->'question',
                    'options', item.question->'options'
                ) ORDER BY item.ordinality
            )
            FROM jsonb_array_elements(COALESCE(q.questions, '[]'::jsonb))
                 WITH ORDINALITY AS item(question, ordinality)
        ), '[]'::jsonb)
    )
    FROM public.quizzes q
    WHERE EXISTS (
        SELECT 1
        FROM public.enrollments e
        WHERE COALESCE(e.course_id, e."courseId") =
              COALESCE(q.course_id, q."courseId")
          AND COALESCE(e.student_id, e."studentId") = auth.uid()::text
    );
END;
$$;

-- The client submits answer indexes only. The database reads the answer key,
-- grades the attempt, and creates the result. A transaction-scoped advisory
-- lock plus the existing unique index (when present) prevents double submits.
CREATE OR REPLACE FUNCTION public.submit_quiz_answers(
    p_quiz_id text,
    p_answers jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_quiz public.quizzes%ROWTYPE;
    v_total integer;
    v_score integer;
    v_existing public.quiz_results%ROWTYPE;
BEGIN
    IF auth.uid() IS NULL
       OR NOT public.is_active_authenticated()
       OR public.current_user_role() <> 'student' THEN
        RAISE EXCEPTION 'Not authorized' USING ERRCODE = '42501';
    END IF;

    IF p_answers IS NULL OR jsonb_typeof(p_answers) <> 'array' THEN
        RAISE EXCEPTION 'Invalid answers' USING ERRCODE = '22023';
    END IF;

    PERFORM pg_advisory_xact_lock(
        hashtextextended(auth.uid()::text || ':' || COALESCE(p_quiz_id, ''), 0)
    );

    SELECT * INTO v_quiz
    FROM public.quizzes q
    WHERE q.id = p_quiz_id
    FOR SHARE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Quiz not found' USING ERRCODE = 'P0002';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.enrollments e
        WHERE COALESCE(e.course_id, e."courseId") =
              COALESCE(v_quiz.course_id, v_quiz."courseId")
          AND COALESCE(e.student_id, e."studentId") = auth.uid()::text
    ) THEN
        RAISE EXCEPTION 'Not enrolled in this course' USING ERRCODE = '42501';
    END IF;

    IF NULLIF(v_quiz.date, '') IS NOT NULL
       AND v_quiz.date::timestamptz > now() THEN
        RAISE EXCEPTION 'Quiz is not open yet' USING ERRCODE = '22023';
    END IF;

    IF EXISTS (
        SELECT 1 FROM public.quiz_results r
        WHERE COALESCE(r.quiz_id, r."quizId") = v_quiz.id
          AND COALESCE(r.student_id, r."studentId") = auth.uid()::text
    ) THEN
        RAISE EXCEPTION 'Quiz already submitted' USING ERRCODE = '23505';
    END IF;

    v_total := jsonb_array_length(COALESCE(v_quiz.questions, '[]'::jsonb));
    IF v_total = 0 OR jsonb_array_length(p_answers) <> v_total THEN
        RAISE EXCEPTION 'Answer count does not match quiz' USING ERRCODE = '22023';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM jsonb_array_elements(p_answers) AS answer(value)
        WHERE jsonb_typeof(answer.value) <> 'number'
           OR (answer.value::text)::numeric <> trunc((answer.value::text)::numeric)
    ) THEN
        RAISE EXCEPTION 'Answers must be integer option indexes' USING ERRCODE = '22023';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM jsonb_array_elements(COALESCE(v_quiz.questions, '[]'::jsonb))
             WITH ORDINALITY AS question(value, ordinality)
        JOIN jsonb_array_elements(p_answers)
             WITH ORDINALITY AS answer(value, ordinality)
          USING (ordinality)
        WHERE (answer.value::text)::integer < -1
           OR (answer.value::text)::integer >=
              jsonb_array_length(COALESCE(question.value->'options', '[]'::jsonb))
    ) THEN
        RAISE EXCEPTION 'Answer option is out of range' USING ERRCODE = '22023';
    END IF;

    SELECT count(*)::integer INTO v_score
    FROM jsonb_array_elements(COALESCE(v_quiz.questions, '[]'::jsonb))
         WITH ORDINALITY AS question(value, ordinality)
    JOIN jsonb_array_elements(p_answers)
         WITH ORDINALITY AS answer(value, ordinality)
      USING (ordinality)
    WHERE (answer.value::text)::integer =
          (question.value->>'correctIndex')::integer;

    INSERT INTO public.quiz_results (
        id, quiz_id, "quizId", student_id, "studentId",
        score, total, submitted_at, "submittedAt"
    )
    VALUES (
        gen_random_uuid()::text, v_quiz.id, v_quiz.id,
        auth.uid()::text, auth.uid()::text,
        v_score, v_total, now(), now()
    );

    RETURN jsonb_build_object('score', v_score, 'total', v_total);
END;
$$;

REVOKE ALL ON FUNCTION public.get_student_quizzes() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_student_quizzes() TO authenticated;
REVOKE ALL ON FUNCTION public.submit_quiz_answers(text, jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.submit_quiz_answers(text, jsonb) TO authenticated;

-- Students cannot forge or directly change scores. Only the grading RPC can
-- insert student results; teacher/admin policies remain for controlled review.
DROP POLICY IF EXISTS "Students insert own quiz result" ON public.quiz_results;
DROP POLICY IF EXISTS "Students can insert own quiz result" ON public.quiz_results;

-- 2. Study materials: scope note rows to enrollment or course ownership.
DROP POLICY IF EXISTS "Notes readable by active users" ON public.notes;
DROP POLICY IF EXISTS "Notes readable by enrolled students and course staff" ON public.notes;
CREATE POLICY "Notes readable by enrolled students and course staff"
ON public.notes FOR SELECT
TO authenticated
USING (
    public.is_active_authenticated()
    AND (
        public.is_admin()
        OR (
            public.current_user_role() = 'teacher'
            AND EXISTS (
                SELECT 1
                FROM public.courses c
                WHERE c.id = COALESCE(notes.course_id, notes."courseId")
                  AND COALESCE(c.teacher_id, c."teacherId") = auth.uid()::text
            )
        )
        OR (
            public.current_user_role() = 'student'
            AND EXISTS (
                SELECT 1
                FROM public.enrollments e
                WHERE COALESCE(e.course_id, e."courseId") =
                      COALESCE(notes.course_id, notes."courseId")
                  AND COALESCE(e.student_id, e."studentId") = auth.uid()::text
            )
        )
    )
);

-- Private study-material objects are readable only when they are linked from
-- a note in a course the student is enrolled in, or owned by course staff.
DROP POLICY IF EXISTS "Study materials read by active users" ON storage.objects;
DROP POLICY IF EXISTS "Study materials read by enrolled students and course staff" ON storage.objects;
CREATE POLICY "Study materials read by enrolled students and course staff"
ON storage.objects FOR SELECT
TO authenticated
USING (
    bucket_id = 'study-materials'
    AND public.is_active_authenticated()
    AND (
        public.is_admin()
        OR (
            public.current_user_role() = 'teacher'
            AND (storage.foldername(name))[1] = auth.uid()::text
        )
        OR (
            public.current_user_role() = 'student'
            AND EXISTS (
                SELECT 1
                FROM public.notes n
                JOIN public.enrollments e
                  ON COALESCE(e.course_id, e."courseId") =
                     COALESCE(n.course_id, n."courseId")
                WHERE COALESCE(e.student_id, e."studentId") = auth.uid()::text
                  AND (
                    COALESCE(n.file_url, n."fileUrl") = name
                    OR right(
                        split_part(COALESCE(n.file_url, n."fileUrl"), '?token=', 1),
                        length(name)
                    ) = name
                  )
            )
        )
    )
);


-- Tighten teacher management further: a teacher must own the referenced course,
-- not merely supply their own teacher_id on a row.
DROP POLICY IF EXISTS "Teachers create own notes or Admins" ON public.notes;
DROP POLICY IF EXISTS "Teachers update own notes or Admins" ON public.notes;
DROP POLICY IF EXISTS "Teachers delete own notes or Admins" ON public.notes;
CREATE POLICY "Teachers create notes for own courses or Admins"
ON public.notes FOR INSERT TO authenticated
WITH CHECK (
    public.is_admin()
    OR (
        public.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
        AND EXISTS (
            SELECT 1 FROM public.courses c
            WHERE c.id = COALESCE(notes.course_id, notes."courseId")
              AND COALESCE(c.teacher_id, c."teacherId") = auth.uid()::text
        )
    )
);
CREATE POLICY "Teachers update notes for own courses or Admins"
ON public.notes FOR UPDATE TO authenticated
USING (
    public.is_admin()
    OR (
        public.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
        AND EXISTS (
            SELECT 1 FROM public.courses c
            WHERE c.id = COALESCE(notes.course_id, notes."courseId")
              AND COALESCE(c.teacher_id, c."teacherId") = auth.uid()::text
        )
    )
)
WITH CHECK (
    public.is_admin()
    OR (
        public.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
        AND EXISTS (
            SELECT 1 FROM public.courses c
            WHERE c.id = COALESCE(notes.course_id, notes."courseId")
              AND COALESCE(c.teacher_id, c."teacherId") = auth.uid()::text
        )
    )
);
CREATE POLICY "Teachers delete notes for own courses or Admins"
ON public.notes FOR DELETE TO authenticated
USING (
    public.is_admin()
    OR (
        public.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
        AND EXISTS (
            SELECT 1 FROM public.courses c
            WHERE c.id = COALESCE(notes.course_id, notes."courseId")
              AND COALESCE(c.teacher_id, c."teacherId") = auth.uid()::text
        )
    )
);

DROP POLICY IF EXISTS "Quizzes visible to course staff only" ON public.quizzes;
DROP POLICY IF EXISTS "Teachers create own quizzes or Admins" ON public.quizzes;
DROP POLICY IF EXISTS "Teachers update own quizzes or Admins" ON public.quizzes;
DROP POLICY IF EXISTS "Teachers delete own quizzes or Admins" ON public.quizzes;
CREATE POLICY "Quizzes visible to course staff only"
ON public.quizzes FOR SELECT TO authenticated
USING (
    public.is_active_authenticated()
    AND (
        public.is_admin()
        OR (
            public.current_user_role() = 'teacher'
            AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
            AND EXISTS (
                SELECT 1 FROM public.courses c
                WHERE c.id = COALESCE(quizzes.course_id, quizzes."courseId")
                  AND COALESCE(c.teacher_id, c."teacherId") = auth.uid()::text
            )
        )
    )
);
CREATE POLICY "Teachers create quizzes for own courses or Admins"
ON public.quizzes FOR INSERT TO authenticated
WITH CHECK (
    public.is_admin()
    OR (
        public.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
        AND EXISTS (
            SELECT 1 FROM public.courses c
            WHERE c.id = COALESCE(quizzes.course_id, quizzes."courseId")
              AND COALESCE(c.teacher_id, c."teacherId") = auth.uid()::text
        )
    )
);
CREATE POLICY "Teachers update quizzes for own courses or Admins"
ON public.quizzes FOR UPDATE TO authenticated
USING (
    public.is_admin()
    OR (
        public.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
        AND EXISTS (
            SELECT 1 FROM public.courses c
            WHERE c.id = COALESCE(quizzes.course_id, quizzes."courseId")
              AND COALESCE(c.teacher_id, c."teacherId") = auth.uid()::text
        )
    )
)
WITH CHECK (
    public.is_admin()
    OR (
        public.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
        AND EXISTS (
            SELECT 1 FROM public.courses c
            WHERE c.id = COALESCE(quizzes.course_id, quizzes."courseId")
              AND COALESCE(c.teacher_id, c."teacherId") = auth.uid()::text
        )
    )
);
CREATE POLICY "Teachers delete quizzes for own courses or Admins"
ON public.quizzes FOR DELETE TO authenticated
USING (
    public.is_admin()
    OR (
        public.current_user_role() = 'teacher'
        AND COALESCE(teacher_id, "teacherId") = auth.uid()::text
        AND EXISTS (
            SELECT 1 FROM public.courses c
            WHERE c.id = COALESCE(quizzes.course_id, quizzes."courseId")
              AND COALESCE(c.teacher_id, c."teacherId") = auth.uid()::text
        )
    )
);

-- Teacher access to results is limited by both quiz ownership and course ownership.
DROP POLICY IF EXISTS "Quiz results scoped read" ON public.quiz_results;
DROP POLICY IF EXISTS "Teachers and Admins update quiz results" ON public.quiz_results;
DROP POLICY IF EXISTS "Teachers and Admins delete quiz results" ON public.quiz_results;
CREATE POLICY "Quiz results scoped read"
ON public.quiz_results FOR SELECT TO authenticated
USING (
    public.is_admin()
    OR COALESCE(student_id, "studentId") = auth.uid()::text
    OR (
        public.current_user_role() = 'teacher'
        AND EXISTS (
            SELECT 1
            FROM public.quizzes q
            JOIN public.courses c
              ON c.id = COALESCE(q.course_id, q."courseId")
            WHERE q.id = COALESCE(quiz_results.quiz_id, quiz_results."quizId")
              AND COALESCE(q.teacher_id, q."teacherId") = auth.uid()::text
              AND COALESCE(c.teacher_id, c."teacherId") = auth.uid()::text
        )
    )
);
CREATE POLICY "Teachers and Admins update quiz results"
ON public.quiz_results FOR UPDATE TO authenticated
USING (
    public.is_admin()
    OR (
        public.current_user_role() = 'teacher'
        AND EXISTS (
            SELECT 1
            FROM public.quizzes q
            JOIN public.courses c
              ON c.id = COALESCE(q.course_id, q."courseId")
            WHERE q.id = COALESCE(quiz_results.quiz_id, quiz_results."quizId")
              AND COALESCE(q.teacher_id, q."teacherId") = auth.uid()::text
              AND COALESCE(c.teacher_id, c."teacherId") = auth.uid()::text
        )
    )
)
WITH CHECK (
    public.is_admin()
    OR (
        public.current_user_role() = 'teacher'
        AND EXISTS (
            SELECT 1
            FROM public.quizzes q
            JOIN public.courses c
              ON c.id = COALESCE(q.course_id, q."courseId")
            WHERE q.id = COALESCE(quiz_results.quiz_id, quiz_results."quizId")
              AND COALESCE(q.teacher_id, q."teacherId") = auth.uid()::text
              AND COALESCE(c.teacher_id, c."teacherId") = auth.uid()::text
        )
    )
);
CREATE POLICY "Teachers and Admins delete quiz results"
ON public.quiz_results FOR DELETE TO authenticated
USING (
    public.is_admin()
    OR (
        public.current_user_role() = 'teacher'
        AND EXISTS (
            SELECT 1
            FROM public.quizzes q
            JOIN public.courses c
              ON c.id = COALESCE(q.course_id, q."courseId")
            WHERE q.id = COALESCE(quiz_results.quiz_id, quiz_results."quizId")
              AND COALESCE(q.teacher_id, q."teacherId") = auth.uid()::text
              AND COALESCE(c.teacher_id, c."teacherId") = auth.uid()::text
        )
    )
);

COMMIT;
