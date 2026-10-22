-- ============================================================
-- Migration 002: Perbaikan Policy RLS Infinite Recursion (42P17)
-- Menggunakan helper functions SECURITY DEFINER untuk memutus
-- siklus evaluasi RLS antara classes <-> class_members <-> quizzes.
-- ============================================================

-- 1. FUNGSI HELPER SECURITY DEFINER (Bypass RLS saat pengecekan relasi internal)

CREATE OR REPLACE FUNCTION public.is_class_teacher(p_class_id uuid, p_user_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.classes
    WHERE id = p_class_id AND teacher_id = p_user_id
  );
$$;

CREATE OR REPLACE FUNCTION public.is_class_member(p_class_id uuid, p_user_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.class_members
    WHERE class_id = p_class_id AND student_id = p_user_id
  );
$$;

CREATE OR REPLACE FUNCTION public.is_teacher_of_student(p_teacher_id uuid, p_student_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.class_members cm
    JOIN public.classes c ON c.id = cm.class_id
    WHERE cm.student_id = p_student_id AND c.teacher_id = p_teacher_id
  );
$$;

CREATE OR REPLACE FUNCTION public.is_quiz_owner(p_quiz_id uuid, p_user_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.quizzes
    WHERE id = p_quiz_id AND owner_id = p_user_id
  );
$$;

CREATE OR REPLACE FUNCTION public.is_quiz_accessible_to_student(p_quiz_id uuid, p_student_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.quiz_classes qc
    JOIN public.class_members cm ON cm.class_id = qc.class_id
    WHERE qc.quiz_id = p_quiz_id AND cm.student_id = p_student_id
  );
$$;

CREATE OR REPLACE FUNCTION public.has_student_attempt(p_quiz_id uuid, p_student_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.quiz_attempts
    WHERE quiz_id = p_quiz_id AND student_id = p_student_id
  );
$$;

CREATE OR REPLACE FUNCTION public.is_question_owner(p_question_id uuid, p_user_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.questions q
    JOIN public.quizzes qz ON qz.id = q.quiz_id
    WHERE q.id = p_question_id AND qz.owner_id = p_user_id
  );
$$;

CREATE OR REPLACE FUNCTION public.is_question_accessible_to_student(p_question_id uuid, p_student_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.questions q
    JOIN public.quizzes qz ON qz.id = q.quiz_id
    WHERE q.id = p_question_id
      AND qz.status = 'published'
      AND (
        EXISTS (
          SELECT 1 FROM public.quiz_classes qc
          JOIN public.class_members cm ON cm.class_id = qc.class_id
          WHERE qc.quiz_id = qz.id AND cm.student_id = p_student_id
        )
        OR EXISTS (
          SELECT 1 FROM public.quiz_attempts
          WHERE quiz_id = qz.id AND student_id = p_student_id
        )
      )
  );
$$;

-- 2. HAPUS POLICY LAMA YANG BERPOTENSI REKURSIF

DROP POLICY IF EXISTS "profiles: teacher read class members" ON public.profiles;
DROP POLICY IF EXISTS "classes: student read joined" ON public.classes;
DROP POLICY IF EXISTS "class_members: teacher read own class" ON public.class_members;
DROP POLICY IF EXISTS "quizzes: student read published via class" ON public.quizzes;
DROP POLICY IF EXISTS "quizzes: student read if has attempt" ON public.quizzes;
DROP POLICY IF EXISTS "quiz_classes: owner manage" ON public.quiz_classes;
DROP POLICY IF EXISTS "quiz_classes: student read accessible" ON public.quiz_classes;
DROP POLICY IF EXISTS "questions: owner full access" ON public.questions;
DROP POLICY IF EXISTS "questions: student read published" ON public.questions;
DROP POLICY IF EXISTS "answer_options: owner full access" ON public.answer_options;
DROP POLICY IF EXISTS "answer_options: student read" ON public.answer_options;
DROP POLICY IF EXISTS "question_answer_keys: owner only" ON public.question_answer_keys;
DROP POLICY IF EXISTS "quiz_attempts: teacher read own quiz" ON public.quiz_attempts;
DROP POLICY IF EXISTS "attempt_answers: teacher read grading" ON public.attempt_answers;

-- 3. BUAT ULANG POLICY DENGAN MENGGUNAKAN HELPER FUNCTIONS SECURITY DEFINER

-- profiles
CREATE POLICY "profiles: teacher read class members"
  ON public.profiles FOR SELECT
  USING (public.is_teacher_of_student(auth.uid(), profiles.id));

-- classes
CREATE POLICY "classes: student read joined"
  ON public.classes FOR SELECT
  USING (public.is_class_member(classes.id, auth.uid()));

-- class_members
CREATE POLICY "class_members: teacher read own class"
  ON public.class_members FOR SELECT
  USING (public.is_class_teacher(class_members.class_id, auth.uid()));

-- quizzes
CREATE POLICY "quizzes: student read published via class"
  ON public.quizzes FOR SELECT
  USING (
    status = 'published'
    AND access_method IN ('class', 'both')
    AND public.is_quiz_accessible_to_student(quizzes.id, auth.uid())
  );

CREATE POLICY "quizzes: student read if has attempt"
  ON public.quizzes FOR SELECT
  USING (
    status = 'published'
    AND public.has_student_attempt(quizzes.id, auth.uid())
  );

-- quiz_classes
CREATE POLICY "quiz_classes: owner manage"
  ON public.quiz_classes FOR ALL
  USING (public.is_quiz_owner(quiz_classes.quiz_id, auth.uid()));

CREATE POLICY "quiz_classes: student read accessible"
  ON public.quiz_classes FOR SELECT
  USING (public.is_class_member(quiz_classes.class_id, auth.uid()));

-- questions
CREATE POLICY "questions: owner full access"
  ON public.questions FOR ALL
  USING (public.is_quiz_owner(questions.quiz_id, auth.uid()));

CREATE POLICY "questions: student read published"
  ON public.questions FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.quizzes q
      WHERE q.id = questions.quiz_id
        AND q.status = 'published'
        AND (
          public.is_quiz_accessible_to_student(q.id, auth.uid())
          OR public.has_student_attempt(q.id, auth.uid())
        )
    )
  );

-- answer_options
CREATE POLICY "answer_options: owner full access"
  ON public.answer_options FOR ALL
  USING (public.is_question_owner(answer_options.question_id, auth.uid()));

CREATE POLICY "answer_options: student read"
  ON public.answer_options FOR SELECT
  USING (public.is_question_accessible_to_student(answer_options.question_id, auth.uid()));

-- question_answer_keys
CREATE POLICY "question_answer_keys: owner only"
  ON public.question_answer_keys FOR ALL
  USING (public.is_question_owner(question_answer_keys.question_id, auth.uid()));

-- quiz_attempts
CREATE POLICY "quiz_attempts: teacher read own quiz"
  ON public.quiz_attempts FOR SELECT
  USING (public.is_quiz_owner(quiz_attempts.quiz_id, auth.uid()));

-- attempt_answers
CREATE POLICY "attempt_answers: teacher read grading"
  ON public.attempt_answers FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.quiz_attempts qa
      WHERE qa.id = attempt_answers.attempt_id
        AND public.is_quiz_owner(qa.quiz_id, auth.uid())
    )
  );
