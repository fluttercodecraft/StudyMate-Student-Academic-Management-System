\set QUIET 1
\pset tuples_only on
\pset footer off
-- t(label, user, sql, expected): runs sql as that user (RLS applies). expected 'ERR' = any error.
CREATE OR REPLACE FUNCTION public.t(label text, who text, q text, want text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE got text;
BEGIN
  IF who = 'anon' THEN EXECUTE 'SET LOCAL ROLE anon'; PERFORM set_config('request.jwt.claim.sub','',true);
  ELSE PERFORM set_config('request.jwt.claim.sub','00000000-0000-0000-0000-00000000000'||who,true); EXECUTE 'SET LOCAL ROLE authenticated'; END IF;
  BEGIN EXECUTE q INTO got; EXCEPTION WHEN others THEN got := 'ERR '||SQLSTATE; END;
  EXECUTE 'RESET ROLE'; PERFORM set_config('request.jwt.claim.sub','',true);
  RETURN CASE WHEN got IS NOT DISTINCT FROM want OR got = ANY(string_to_array(want,'|')) OR (want LIKE '%ERR%' AND got LIKE 'ERR%') THEN 'PASS ' ELSE 'FAIL(got '||coalesce(got,'null')||') ' END || label;
END $$;
-- users: 1 admin (server-side metadata) 2 teacher1 3 studentA 4 studentB 5 teacher2 6 forged-admin signup 7 pending teacher
INSERT INTO auth.users VALUES
('00000000-0000-0000-0000-000000000001','ad@x','{"name":"Ad"}','{"role":"administrator"}'),
('00000000-0000-0000-0000-000000000002','t1@x','{"name":"T1","role":"teacher"}','{}'),
('00000000-0000-0000-0000-000000000003','a@x','{"name":"A","role":"student"}','{}'),
('00000000-0000-0000-0000-000000000004','b@x','{"name":"B","role":"student"}','{}'),
('00000000-0000-0000-0000-000000000005','t2@x','{"name":"T2","role":"teacher"}','{}'),
('00000000-0000-0000-0000-000000000006','h@x','{"name":"H","role":"administrator"}','{}'),
('00000000-0000-0000-0000-000000000007','t3@x','{"name":"T3","role":"teacher"}','{}');
UPDATE public.profiles SET is_active = TRUE WHERE email IN ('t1@x','t2@x');   -- admin approval
-- fixtures (inserted as superuser, bypassing RLS)
INSERT INTO courses(id,"courseName","courseCode","teacherId") VALUES ('c1','Math','M1','00000000-0000-0000-0000-000000000002');
INSERT INTO assignments(id,title,"courseId","teacherId") VALUES ('as1','HW','c1','00000000-0000-0000-0000-000000000002');
INSERT INTO assignment_submissions(id,"assignmentId","studentId",submission_text) VALUES ('s1','as1','00000000-0000-0000-0000-000000000003','mine');
INSERT INTO marks(id,"courseId","teacherId",type,title,records) VALUES ('m1','c1','00000000-0000-0000-0000-000000000002','quiz','q','{"00000000-0000-0000-0000-000000000003":{"obtained":9},"00000000-0000-0000-0000-000000000004":{"obtained":4}}');
INSERT INTO attendance(id,"courseId","teacherId",records) VALUES ('at1','c1','00000000-0000-0000-0000-000000000002','{"00000000-0000-0000-0000-000000000003":{"status":"present"}}');
INSERT INTO quizzes(id,title,"courseId","teacherId") VALUES ('q1','Quiz','c1','00000000-0000-0000-0000-000000000002');
INSERT INTO storage.objects(bucket_id,name,owner) VALUES ('assignment-files','00000000-0000-0000-0000-000000000003/a.pdf','00000000-0000-0000-0000-000000000003');
\echo === 1. anonymous visitors
SELECT t('anon cannot read profiles','anon','select count(*)::text from profiles','ERR|0');
SELECT t('anon cannot read courses','anon','select count(*)::text from courses','ERR|0');
SELECT t('anon CAN read department names (register screen)','anon','select count(*)::text from departments','6');
SELECT t('anon cannot call helper functions','anon','select current_user_role()','ERR');
SELECT t('anon cannot call handle_new_user via API','anon','select handle_new_user()','ERR');
\echo === 2-3. profiles and roles
SELECT t('forged admin signup becomes student','6','select current_user_role()','student');
SELECT t('student B cannot read student A profile','4',$q$select count(*)::text from profiles where email='a@x'$q$,'0');
SELECT t('student cannot promote self to administrator','3',$q$update profiles set role='administrator' where id=auth.uid() returning id::text$q$,'ERR');
SELECT t('student cannot re-activate/alter status flags','3','update profiles set is_active=false where id=auth.uid() returning id::text','ERR');
SELECT t('student can edit own name','3',$q$update profiles set name='A2' where id=auth.uid() returning name$q$,'A2');
SELECT t('pending teacher cannot create a course','7',$q$insert into courses(id,"courseName","courseCode","teacherId") values('cx','x','x',auth.uid()::text) returning id$q$,'ERR');
\echo === 4-5. teachers cannot touch each other
SELECT t('teacher2 cannot see teacher1 marks','5','select count(*)::text from marks','0');
SELECT t('teacher2 cannot update teacher1 course','5',$q$update courses set "courseName"='hacked' where id='c1' returning id$q$,null);
SELECT t('teacher2 cannot update teacher1 assignment','5',$q$update assignments set title='hacked' where id='as1' returning id$q$,null);
SELECT t('teacher2 cannot delete teacher1 assignment','5',$q$delete from assignments where id='as1' returning id$q$,null);
SELECT t('teacher2 cannot grade teacher1 submission','5',$q$update assignment_submissions set marks=1 where id='s1' returning id$q$,null);
SELECT t('teacher1 can update own assignment','2',$q$update assignments set title='HW2' where id='as1' returning title$q$,'HW2');
\echo === 6-7. students and grades
SELECT t('student cannot write marks','3',$q$update marks set records='{}' where id='m1' returning id$q$,null);
SELECT t('student cannot read marks table (classmates)','4','select count(*)::text from marks','0');
SELECT t('student A sees only own mark via RPC','3','select obtained::text from get_student_marks()','9');
SELECT t('student B sees only own mark via RPC','4','select obtained::text from get_student_marks()','4');
SELECT t('student cannot give self submission marks','3',$q$update assignment_submissions set marks=10 where id='s1' returning id$q$,'ERR');
SELECT t('student B cannot see A submission','4','select count(*)::text from assignment_submissions','0');
SELECT t('student A can see own submission','3','select count(*)::text from assignment_submissions','1');
SELECT t('student B cannot read raw attendance sheet','4','select count(*)::text from attendance','0');
SELECT t('student cannot create assignments','3',$q$insert into assignments(id,title,"courseId","teacherId") values('as9','x','c1',auth.uid()::text) returning id$q$,'ERR');
SELECT t('student cannot create quizzes','3',$q$insert into quizzes(id,title,"courseId","teacherId") values('q9','x','c1',auth.uid()::text) returning id$q$,'ERR');
SELECT t('student cannot edit a teacher quiz','4',$q$update quizzes set title='x' where id='q1' returning id$q$,null);
\echo === 8. administrator-only actions
SELECT t('student cannot create departments','3',$q$insert into departments(id,name) values('dz','Z') returning id$q$,'ERR');
SELECT t('teacher cannot create departments','2',$q$insert into departments(id,name) values('dz','Z') returning id$q$,'ERR');
SELECT t('admin can create departments','1',$q$insert into departments(id,name) values('dz','Z') returning id$q$,'dz');
SELECT t('admin can approve a teacher','1',$q$update profiles set is_active=true where email='t3@x' returning is_active::text$q$,'true');
\echo === 9-10. storage
SELECT t('student B cannot read student A file','4','select count(*)::text from storage.objects','0');
SELECT t('student A can read own file','3','select count(*)::text from storage.objects','1');
SELECT t('teacher can read submitted files','2','select count(*)::text from storage.objects','1');
SELECT t('student B cannot upload into A folder','4',$q$insert into storage.objects(bucket_id,name,owner) values('assignment-files','00000000-0000-0000-0000-000000000003/evil.pdf',auth.uid()) returning id::text$q$,'ERR');
SELECT t('student B can upload into own folder','4',$q$insert into storage.objects(bucket_id,name,owner) values('assignment-files',auth.uid()::text||'/ok.pdf',auth.uid()) returning 'ok'$q$,'ok');
SELECT t('student cannot upload study materials','4',$q$insert into storage.objects(bucket_id,name,owner) values('study-materials',auth.uid()::text||'/x.pdf',auth.uid()) returning id::text$q$,'ERR');
SELECT t('student B cannot delete A file','4',$q$delete from storage.objects where name like '%a.pdf' returning 'x'$q$,null);
SELECT t('buckets with documents are private','1',$q$select count(*)::text from storage.buckets where public and id<>'profile-images'$q$,'0');
\echo === 11. deactivated accounts lose access immediately
UPDATE profiles SET is_active=false WHERE email='b@x';
SELECT t('deactivated student sees nothing','4','select count(*)::text from get_student_marks()','0');
UPDATE profiles SET is_active=true WHERE email='b@x';
\echo === 12. malicious input
SELECT t('invalid role value rejected','1',$q$insert into profiles(id,name,email,role) values(gen_random_uuid(),'x','x','superuser') returning id::text$q$,'ERR');
SELECT t('SQL-looking text is stored as plain data','2',$q$insert into courses(id,"courseName","courseCode","teacherId") values('c2','x''; drop table courses;--','C2',auth.uid()::text) returning id$q$,'c2');
SELECT t('...and the courses table still exists with both rows','2','select count(*)::text from courses','2');
SELECT t('submitted_at cannot be forged','3',$q$update assignment_submissions set submission_text='v2', submitted_at='2001-01-01' where id='s1' returning (submitted_at > now()-interval '1 min')::text$q$,'true');

\echo === 13. quiz answer privacy and server-side grading
INSERT INTO public.enrollments(id, "courseId", "studentId")
VALUES ('enroll-student-a-c1','c1','00000000-0000-0000-0000-000000000003');
UPDATE public.quizzes
SET date = (now() - interval '1 hour')::text,
    questions = '[{"question":"2 + 2?","options":["3","4"],"correctIndex":1}]'::jsonb,
    "questionCount" = 1,
    question_count = 1
WHERE id = 'q1';
SELECT t('student cannot read raw quiz answer key','3','select count(*)::text from quizzes where id=''q1''','0');
SELECT t('enrolled student receives sanitized quiz','3',$q$select count(*)::text from get_student_quizzes() as q(value) where value->>'id'='q1' and not (value->'questions'->0 ? 'correctIndex')$q$,'1');
SELECT t('unenrolled student cannot fetch quiz','4',$q$select count(*)::text from get_student_quizzes() as q(value) where value->>'id'='q1'$q$,'0');
SELECT t('student cannot directly insert a forged quiz score','3',$q$insert into quiz_results(id,quiz_id,student_id,score,total) values('forged','q1',auth.uid()::text,999,1) returning id$q$,'ERR');
SELECT t('rejects an answer index above the available options','3',$q$select submit_quiz_answers('q1','[2]'::jsonb)->>'score'$q$,'ERR');
SELECT t('rejects an answer index below the unanswered sentinel','3',$q$select submit_quiz_answers('q1','[-2]'::jsonb)->>'score'$q$,'ERR');
SELECT t('rejects non-integer answer indexes','3',$q$select submit_quiz_answers('q1','[1.5]'::jsonb)->>'score'$q$,'ERR');
SELECT t('rejects an answer list with the wrong length','3',$q$select submit_quiz_answers('q1','[]'::jsonb)->>'score'$q$,'ERR');
SELECT t('invalid attempts do not create a quiz result','3',$q$select count(*)::text from quiz_results where quiz_id='q1' and student_id=auth.uid()::text$q$,'0');
SELECT t('server grades submitted answers','3',$q$select submit_quiz_answers('q1','[1]'::jsonb)->>'score'$q$,'1');
SELECT t('server prevents duplicate quiz submission','3',$q$select submit_quiz_answers('q1','[1]'::jsonb)->>'score'$q$,'ERR');
SELECT t('student cannot change a stored quiz score','3',$q$update quiz_results set score=999 where quiz_id='q1' and student_id=auth.uid()::text returning score::text$q$,null);
\echo === 14. course-scoped study materials
INSERT INTO public.notes(id,title,course_id,teacher_id,file_url)
VALUES ('note-c1','Course 1 notes','c1','00000000-0000-0000-0000-000000000002',
        'https://example.supabase.co/storage/v1/object/sign/study-materials/00000000-0000-0000-0000-000000000002/lecture.pdf?token=test');
INSERT INTO storage.objects(bucket_id,name,owner)
VALUES ('study-materials','00000000-0000-0000-0000-000000000002/lecture.pdf',
        '00000000-0000-0000-0000-000000000002');
SELECT t('enrolled student can read course notes','3',$q$select count(*)::text from notes where id='note-c1'$q$,'1');
SELECT t('unenrolled student cannot read course notes','4',$q$select count(*)::text from notes where id='note-c1'$q$,'0');
SELECT t('owning teacher can read course notes','2',$q$select count(*)::text from notes where id='note-c1'$q$,'1');
SELECT t('other teacher cannot read course notes','5',$q$select count(*)::text from notes where id='note-c1'$q$,'0');
SELECT t('enrolled student can download linked study material','3',$q$select count(*)::text from storage.objects where bucket_id='study-materials' and name like '%lecture.pdf'$q$,'1');
SELECT t('unenrolled student cannot download study material','4',$q$select count(*)::text from storage.objects where bucket_id='study-materials' and name like '%lecture.pdf'$q$,'0');
SELECT t('other teacher cannot download another course material','5',$q$select count(*)::text from storage.objects where bucket_id='study-materials' and name like '%lecture.pdf'$q$,'0');
SELECT t('other teacher cannot create quiz for this course','5',$q$insert into quizzes(id,title,course_id,teacher_id,questions) values('forged-q','Forged','c1',auth.uid()::text,'[]'::jsonb) returning id$q$,'ERR');
SELECT t('other teacher cannot create note for this course','5',$q$insert into notes(id,title,course_id,teacher_id) values('forged-note','Forged','c1',auth.uid()::text) returning id$q$,'ERR');
SELECT t('other teacher cannot update another course quiz','5',$q$update quizzes set title='changed' where id='q1' returning id$q$,null);
SELECT t('other teacher cannot delete another course quiz','5',$q$delete from quizzes where id='q1' returning id$q$,null);
SELECT t('student cannot delete a course quiz','3',$q$delete from quizzes where id='q1' returning id$q$,null);
SELECT t('other teacher cannot update another course note','5',$q$update notes set title='changed' where id='note-c1' returning id$q$,null);
SELECT t('other teacher cannot delete another course note','5',$q$delete from notes where id='note-c1' returning id$q$,null);
