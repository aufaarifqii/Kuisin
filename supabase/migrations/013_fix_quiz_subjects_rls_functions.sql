-- ============================================================
-- Migration 013: Perbaikan RLS Recursion (42P17) & Quiz Subjects (42P01)
-- ============================================================

-- 1. Helper Function SECURITY DEFINER untuk mengecek Wali Kelas tanpa memicu RLS recursion
CREATE OR REPLACE FUNCTION public.is_class_owner_sd(p_class_id uuid, p_user_id uuid)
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

-- 2. Perbarui Policy RLS pada tabel classes (Bebas Rekursi)
DROP POLICY IF EXISTS "classes: teacher full access" ON public.classes;
DROP POLICY IF EXISTS "classes: student read joined" ON public.classes;
DROP POLICY IF EXISTS "classes: teacher read joined" ON public.classes;
DROP POLICY IF EXISTS "classes: select for members and teachers" ON public.classes;

CREATE POLICY "classes: select for members and teachers"
  ON public.classes FOR SELECT
  USING (
    teacher_id = auth.uid()
    OR EXISTS (
      SELECT 1 FROM public.class_teachers ct
      WHERE ct.class_id = classes.id AND ct.teacher_id = auth.uid()
    )
    OR EXISTS (
      SELECT 1 FROM public.class_members cm
      WHERE cm.class_id = classes.id AND cm.student_id = auth.uid()
    )
  );

-- 3. Perbarui Policy RLS pada tabel class_teachers (Menggunakan is_class_owner_sd)
DROP POLICY IF EXISTS "class_teachers: select" ON public.class_teachers;
DROP POLICY IF EXISTS "class_teachers: wali kelas update permissions" ON public.class_teachers;
DROP POLICY IF EXISTS "class_teachers: delete" ON public.class_teachers;

CREATE POLICY "class_teachers: select"
  ON public.class_teachers FOR SELECT
  USING (
    teacher_id = auth.uid()
    OR public.is_class_owner_sd(class_id, auth.uid())
  );

CREATE POLICY "class_teachers: wali kelas update permissions"
  ON public.class_teachers FOR UPDATE
  USING (public.is_class_owner_sd(class_id, auth.uid()))
  WITH CHECK (public.is_class_owner_sd(class_id, auth.uid()));

CREATE POLICY "class_teachers: delete"
  ON public.class_teachers FOR DELETE
  USING (
    teacher_id = auth.uid()
    OR public.is_class_owner_sd(class_id, auth.uid())
  );

-- 4. Perbarui fungsi RLS: is_quiz_accessible_to_student
CREATE OR REPLACE FUNCTION public.is_quiz_accessible_to_student(p_quiz_id uuid, p_student_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.quiz_subjects qs
    JOIN public.subjects s ON s.id = qs.subject_id
    JOIN public.class_members cm ON cm.class_id = s.class_id
    WHERE qs.quiz_id = p_quiz_id AND cm.student_id = p_student_id
  );
$$;

-- 5. Perbarui fungsi RLS: is_question_accessible_to_student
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
          SELECT 1 FROM public.quiz_subjects qs
          JOIN public.subjects s ON s.id = qs.subject_id
          JOIN public.class_members cm ON cm.class_id = s.class_id
          WHERE qs.quiz_id = qz.id AND cm.student_id = p_student_id
        )
        OR EXISTS (
          SELECT 1 FROM public.quiz_attempts
          WHERE quiz_id = qz.id AND student_id = p_student_id
        )
      )
  );
$$;

-- 6. Hapus policy RLS quiz_classes yang usang secara aman
DO $$
BEGIN
  IF EXISTS (SELECT FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'quiz_classes') THEN
    DROP POLICY IF EXISTS "quiz_classes: owner manage" ON public.quiz_classes;
    DROP POLICY IF EXISTS "quiz_classes: student read accessible" ON public.quiz_classes;
  END IF;
END;
$$;
