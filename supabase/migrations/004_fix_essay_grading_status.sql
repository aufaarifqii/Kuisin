-- ============================================================
-- Migration 004: Penilaian & Pembaruan Nilai Esai Guru
-- Memungkinkan guru menilai & memperbarui nilai esai walaupun status percobaan sudah 'graded'.
-- ============================================================

-- 1. RPC: grade_essay_by_teacher
CREATE OR REPLACE FUNCTION public.grade_essay_by_teacher(p_answer_id uuid, p_score numeric)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_answer record;
  v_attempt record;
  v_question record;
  v_teacher_id uuid;
  v_pending_count int;
  v_total_score numeric := 0;
  v_res json;
BEGIN
  v_teacher_id := auth.uid();
  IF v_teacher_id IS NULL THEN
    RAISE EXCEPTION 'Tidak terautentikasi.';
  END IF;

  -- 1. Ambil jawaban
  SELECT * INTO v_answer
  FROM public.attempt_answers
  WHERE id = p_answer_id;

  IF v_answer.id IS NULL THEN
    RAISE EXCEPTION 'Jawaban tidak ditemukan.';
  END IF;

  -- 2. Ambil percobaan & kuis
  SELECT qa.*, q.owner_id
  INTO v_attempt
  FROM public.quiz_attempts qa
  JOIN public.quizzes q ON q.id = qa.quiz_id
  WHERE qa.id = v_answer.attempt_id;

  IF v_attempt.owner_id <> v_teacher_id THEN
    RAISE EXCEPTION 'Anda tidak berwenang menilai jawaban ini.';
  END IF;

  IF v_attempt.status NOT IN ('submitted', 'pending_grading', 'graded') THEN
    RAISE EXCEPTION 'Percobaan tidak dalam status yang dapat dinilai.';
  END IF;

  -- 3. Cek poin maksimal soal
  SELECT * INTO v_question
  FROM public.questions
  WHERE id = v_answer.question_id;

  IF p_score > v_question.points THEN
    RAISE EXCEPTION 'Nilai maksimal untuk soal ini adalah %.', v_question.points;
  END IF;

  -- 4. Update nilai jawaban esai
  UPDATE public.attempt_answers
  SET score = p_score,
      graded_by = v_teacher_id,
      graded_at = now()
  WHERE id = p_answer_id;

  -- 5. Cek apakah masih ada esai yang belum dinilai
  SELECT count(*) INTO v_pending_count
  FROM public.attempt_answers aa
  JOIN public.questions q ON q.id = aa.question_id
  WHERE aa.attempt_id = v_attempt.id
    AND q.type = 'essay'
    AND aa.score IS NULL;

  -- 6. Hitung total skor final
  SELECT COALESCE(SUM(score), 0) INTO v_total_score
  FROM public.attempt_answers
  WHERE attempt_id = v_attempt.id;

  IF v_pending_count = 0 THEN
    UPDATE public.quiz_attempts
    SET status = 'graded',
        score = v_total_score
    WHERE id = v_attempt.id;
  END IF;

  SELECT json_build_object(
    'graded', true,
    'all_essays_graded', (v_pending_count = 0),
    'attempt_status', CASE WHEN v_pending_count = 0 THEN 'graded' ELSE 'pending_grading' END,
    'total_score', v_total_score
  ) INTO v_res;

  RETURN v_res;
END;
$$;

-- 2. RLS Update Policies untuk Guru
DROP POLICY IF EXISTS "attempt_answers: teacher update grading" ON public.attempt_answers;

CREATE POLICY "attempt_answers: teacher update grading"
  ON public.attempt_answers FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM public.quiz_attempts qa
      WHERE qa.id = attempt_answers.attempt_id
        AND public.is_quiz_owner(qa.quiz_id, auth.uid())
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.quiz_attempts qa
      WHERE qa.id = attempt_answers.attempt_id
        AND public.is_quiz_owner(qa.quiz_id, auth.uid())
    )
  );

DROP POLICY IF EXISTS "quiz_attempts: teacher update own quiz" ON public.quiz_attempts;

CREATE POLICY "quiz_attempts: teacher update own quiz"
  ON public.quiz_attempts FOR UPDATE
  USING (public.is_quiz_owner(quiz_attempts.quiz_id, auth.uid()))
  WITH CHECK (public.is_quiz_owner(quiz_attempts.quiz_id, auth.uid()));
