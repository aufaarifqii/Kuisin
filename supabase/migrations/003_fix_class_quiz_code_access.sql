-- ============================================================
-- Migration 003: RPC Functions & RLS Fix for Code Access
-- Mengizinkan siswa bergabung ke kelas & membuka kuis via kode secara aman.
-- ============================================================

-- 1. RPC: Siswa bergabung ke kelas via join_code (SECURITY DEFINER bypasses RLS)
CREATE OR REPLACE FUNCTION public.join_class_by_code(p_join_code text)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_class record;
  v_student_id uuid;
BEGIN
  v_student_id := auth.uid();
  IF v_student_id IS NULL THEN
    RAISE EXCEPTION 'Tidak terautentikasi.';
  END IF;

  -- Cari kelas berdasarkan join_code
  SELECT * INTO v_class
  FROM public.classes
  WHERE upper(trim(join_code)) = upper(trim(p_join_code));

  IF v_class.id IS NULL THEN
    RAISE EXCEPTION 'Kode kelas tidak valid atau kelas tidak ditemukan.';
  END IF;

  -- Tambahkan siswa ke class_members (on conflict do nothing)
  INSERT INTO public.class_members (class_id, student_id)
  VALUES (v_class.id, v_student_id)
  ON CONFLICT (class_id, student_id) DO NOTHING;

  RETURN row_to_json(v_class);
END;
$$;

-- 2. RPC: Siswa mencari/buka kuis via access_code (SECURITY DEFINER bypasses RLS)
CREATE OR REPLACE FUNCTION public.get_quiz_by_access_code(p_access_code text)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_quiz record;
  v_question_count int;
  v_res json;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Tidak terautentikasi.';
  END IF;

  SELECT * INTO v_quiz
  FROM public.quizzes
  WHERE upper(trim(access_code)) = upper(trim(p_access_code))
    AND status = 'published';

  IF v_quiz.id IS NULL THEN
    RAISE EXCEPTION 'Kode kuis tidak ditemukan atau kuis belum dipublikasikan.';
  END IF;

  SELECT count(*) INTO v_question_count
  FROM public.questions
  WHERE quiz_id = v_quiz.id;

  SELECT json_build_object(
    'id', v_quiz.id,
    'title', v_quiz.title,
    'description', v_quiz.description,
    'owner_id', v_quiz.owner_id,
    'status', v_quiz.status,
    'access_method', v_quiz.access_method,
    'access_code', v_quiz.access_code,
    'time_limit_minutes', v_quiz.time_limit_minutes,
    'max_attempts', v_quiz.max_attempts,
    'created_at', v_quiz.created_at,
    'question_count', v_question_count
  ) INTO v_res;

  RETURN v_res;
END;
$$;

-- 3. Policy RLS untuk quizzes: siswa dapat membaca kuis publik yang menggunakan access_code
DROP POLICY IF EXISTS "quizzes: student read published code" ON public.quizzes;

CREATE POLICY "quizzes: student read published code"
  ON public.quizzes FOR SELECT
  USING (
    status = 'published'
    AND access_method IN ('code', 'both')
  );
