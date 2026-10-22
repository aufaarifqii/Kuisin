-- ============================================================
-- Migration 015: Ikon pilihan guru untuk kuis, kelas, dan mapel
-- ------------------------------------------------------------
-- Yang disimpan hanya kunci ikon (teks pendek, mis. 'calc', 'leaf').
-- NULL berarti aplikasi memakai ikon bawaan.
--
-- Aturan siapa yang boleh mengubah:
--   * Kuis  : pemilik kuis   (sudah dijaga RLS "quizzes" yang ada)
--   * Kelas : wali kelas     (sudah dijaga RLS "classes: owner update")
--   * Mapel : guru pengampu  (RLS subjects juga mengizinkan wali kelas
--             mengedit mapel, jadi khusus kolom icon dijaga trigger di bawah)
-- ============================================================

ALTER TABLE public.quizzes  ADD COLUMN IF NOT EXISTS icon text;
ALTER TABLE public.classes  ADD COLUMN IF NOT EXISTS icon text;
ALTER TABLE public.subjects ADD COLUMN IF NOT EXISTS icon text;

-- Batasi panjang kunci ikon agar tidak dipakai menyimpan teks sembarangan.
ALTER TABLE public.quizzes  DROP CONSTRAINT IF EXISTS quizzes_icon_len;
ALTER TABLE public.quizzes  ADD CONSTRAINT quizzes_icon_len  CHECK (icon IS NULL OR char_length(icon) <= 32);
ALTER TABLE public.classes  DROP CONSTRAINT IF EXISTS classes_icon_len;
ALTER TABLE public.classes  ADD CONSTRAINT classes_icon_len  CHECK (icon IS NULL OR char_length(icon) <= 32);
ALTER TABLE public.subjects DROP CONSTRAINT IF EXISTS subjects_icon_len;
ALTER TABLE public.subjects ADD CONSTRAINT subjects_icon_len CHECK (icon IS NULL OR char_length(icon) <= 32);

-- Hanya guru pengampu mapel yang boleh mengganti ikon mapelnya.
CREATE OR REPLACE FUNCTION public.guard_subject_icon()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NEW.icon IS DISTINCT FROM OLD.icon
     AND auth.uid() IS NOT NULL
     AND OLD.teacher_id <> auth.uid() THEN
    RAISE EXCEPTION 'Hanya guru pengampu mapel yang bisa mengganti ikon mapel ini.';
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_guard_subject_icon ON public.subjects;
CREATE TRIGGER trg_guard_subject_icon
  BEFORE UPDATE ON public.subjects
  FOR EACH ROW
  EXECUTE FUNCTION public.guard_subject_icon();

-- Kirim juga ikon kuis saat siswa membuka kuis lewat kode akses.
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
    'question_count', v_question_count,
    'icon', v_quiz.icon
  ) INTO v_res;

  RETURN v_res;
END;
$$;

-- Minta PostgREST memuat ulang skema supaya kolom baru langsung terbaca.
NOTIFY pgrst, 'reload schema';
