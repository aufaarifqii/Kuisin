-- ============================================================
-- Kuisin — Migration 023: Tanda Curang dari Guru (label untuk SVM)
--
-- Setiap algoritma ML kini punya kegunaan sendiri. SVM dipakai untuk
-- menandai percobaan kuis yang mencurigakan; supaya SVM bisa belajar
-- dari kasus nyata, guru perlu menandai percobaan sebagai
-- "memang curang" (true) atau "wajar" (false). NULL = belum ditinjau.
--
-- Penanda hanya bisa diubah lewat RPC tandai_percobaan, dan hanya oleh
-- pembuat kuis.
-- (Versi Idempotent: Aman dijalankan berulang kali di SQL Editor)
-- ============================================================

ALTER TABLE public.quiz_attempts
  ADD COLUMN IF NOT EXISTS ditandai_curang boolean,
  ADD COLUMN IF NOT EXISTS ditandai_oleh uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS ditandai_pada timestamptz;

CREATE INDEX IF NOT EXISTS idx_quiz_attempts_ditandai
  ON public.quiz_attempts (quiz_id)
  WHERE ditandai_curang IS NOT NULL;

-- p_curang: true = curang, false = wajar, NULL = hapus penanda.
CREATE OR REPLACE FUNCTION public.tandai_percobaan(p_attempt_id uuid, p_curang boolean)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_quiz_id uuid;
BEGIN
  SELECT quiz_id INTO v_quiz_id FROM quiz_attempts WHERE id = p_attempt_id;
  IF v_quiz_id IS NULL THEN
    RAISE EXCEPTION 'Percobaan tidak ditemukan.';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM quizzes WHERE id = v_quiz_id AND owner_id = auth.uid()
  ) THEN
    RAISE EXCEPTION 'Hanya pembuat kuis yang boleh menandai percobaan.';
  END IF;

  UPDATE quiz_attempts
  SET ditandai_curang = p_curang,
      ditandai_oleh   = CASE WHEN p_curang IS NULL THEN NULL ELSE auth.uid() END,
      ditandai_pada   = CASE WHEN p_curang IS NULL THEN NULL ELSE now() END
  WHERE id = p_attempt_id;
END;
$$;

REVOKE ALL ON FUNCTION public.tandai_percobaan(uuid, boolean) FROM public;
GRANT EXECUTE ON FUNCTION public.tandai_percobaan(uuid, boolean) TO authenticated;

NOTIFY pgrst, 'reload schema';
