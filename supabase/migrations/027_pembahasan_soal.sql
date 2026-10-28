-- ============================================================
-- Kuisin — Migration 027: Pembahasan soal
--
-- 1. Tabel question_explanations: pembahasan per soal. PRIVAT seperti
--    question_answer_keys, karena pembahasan hampir selalu menyebut
--    jawaban benar. Hanya guru pemilik kuis yang bisa membaca/menulis.
-- 2. Kolom quizzes.tampilkan_pembahasan: saklar guru. Default mati.
--    Guru menyalakannya setelah siswa selesai mengerjakan.
-- 3. RPC pembahasan_percobaan(attempt_id): satu-satunya jalan siswa
--    melihat pembahasan, kunci jawaban, dan jawabannya sendiri. Syarat:
--      - percobaan milik siswa yang memanggil,
--      - percobaan sudah selesai (bukan in_progress),
--      - siswa tidak sedang punya percobaan aktif di kuis yang sama,
--      - guru sudah menyalakan tampilkan_pembahasan.
--    Edge Function start-attempt juga menolak percobaan BARU setelah
--    pembahasan dibuka, agar siswa tidak membaca kunci lalu mengulang.
--
-- (Versi Idempotent: Aman dijalankan berulang kali di SQL Editor)
-- ============================================================

-- ── 1. Tabel pembahasan ─────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.question_explanations (
  question_id  uuid PRIMARY KEY REFERENCES public.questions(id) ON DELETE CASCADE,
  explanation  text NOT NULL CHECK (length(trim(explanation)) > 0),
  updated_at   timestamptz NOT NULL DEFAULT now()
);

DROP TRIGGER IF EXISTS question_explanations_updated_at ON public.question_explanations;
CREATE TRIGGER question_explanations_updated_at
  BEFORE UPDATE ON public.question_explanations
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();

ALTER TABLE public.question_explanations ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "question_explanations: owner only" ON public.question_explanations;
CREATE POLICY "question_explanations: owner only"
  ON public.question_explanations FOR ALL
  USING (public.is_question_owner(question_explanations.question_id, auth.uid()))
  WITH CHECK (public.is_question_owner(question_explanations.question_id, auth.uid()));

-- Wajib sejak perubahan Data API Supabase (lihat 024). Tanpa SELECT untuk anon:
-- tamu tidak punya urusan dengan pembahasan.
GRANT SELECT, INSERT, UPDATE, DELETE ON public.question_explanations TO authenticated, service_role;

-- ── 2. Saklar guru ──────────────────────────────────────────────
ALTER TABLE public.quizzes
  ADD COLUMN IF NOT EXISTS tampilkan_pembahasan boolean NOT NULL DEFAULT false;

-- ── 3. RPC untuk siswa ─────────────────────────────────────────
-- Mengembalikan jsonb:
--   { "dibuka": false }                         → guru belum membuka / syarat belum terpenuhi
--   { "dibuka": true, "soal": [ {...}, ... ] }  → daftar pembahasan berurutan
CREATE OR REPLACE FUNCTION public.pembahasan_percobaan(p_attempt_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_attempt public.quiz_attempts%ROWTYPE;
  v_dibuka  boolean;
  v_soal    jsonb;
BEGIN
  SELECT * INTO v_attempt FROM public.quiz_attempts WHERE id = p_attempt_id;

  IF NOT FOUND OR v_attempt.student_id IS DISTINCT FROM auth.uid() THEN
    RAISE EXCEPTION 'Percobaan tidak ditemukan.' USING ERRCODE = '42501';
  END IF;

  SELECT tampilkan_pembahasan INTO v_dibuka
  FROM public.quizzes WHERE id = v_attempt.quiz_id;

  IF NOT coalesce(v_dibuka, false)
     OR v_attempt.status = 'in_progress'
     OR EXISTS (
       SELECT 1 FROM public.quiz_attempts
       WHERE quiz_id = v_attempt.quiz_id
         AND student_id = v_attempt.student_id
         AND status = 'in_progress'
     ) THEN
    RETURN jsonb_build_object('dibuka', false);
  END IF;

  SELECT coalesce(jsonb_agg(baris ORDER BY urutan), '[]'::jsonb) INTO v_soal
  FROM (
    SELECT
      q.order_index AS urutan,
      jsonb_build_object(
        'question_id',        q.id,
        'type',               q.type,
        'text',               q.text,
        'points',             q.points,
        'options', coalesce((
          SELECT jsonb_agg(jsonb_build_object('id', o.id, 'text', o.text)
                           ORDER BY o.order_index)
          FROM public.answer_options o WHERE o.question_id = q.id
        ), '[]'::jsonb),
        'correct_option_id',  k.correct_option_id,
        'selected_option_id', a.selected_option_id,
        'essay_text',         a.essay_text,
        'score',              a.score,
        'explanation',        e.explanation
      ) AS baris
    FROM public.questions q
    LEFT JOIN public.question_answer_keys k  ON k.question_id = q.id
    LEFT JOIN public.question_explanations e ON e.question_id = q.id
    LEFT JOIN public.attempt_answers a
           ON a.question_id = q.id AND a.attempt_id = v_attempt.id
    WHERE q.quiz_id = v_attempt.quiz_id
  ) t;

  RETURN jsonb_build_object('dibuka', true, 'soal', v_soal);
END;
$$;

-- Supabase memberi EXECUTE ke anon secara langsung (bukan lewat PUBLIC),
-- jadi anon harus dicabut terpisah. Tamu tidak punya percobaan untuk dibahas.
REVOKE ALL ON FUNCTION public.pembahasan_percobaan(uuid) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.pembahasan_percobaan(uuid) FROM anon;
GRANT EXECUTE ON FUNCTION public.pembahasan_percobaan(uuid) TO authenticated, service_role;
