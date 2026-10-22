-- ============================================================
-- Migration 011: Laporan & Deteksi Kecurangan Siswa
-- Menambahkan kolom pelanggaran/pindah aplikasi pada quiz_attempts.
-- ============================================================

-- 1. Tambah kolom violation_count dan violation_logs pada quiz_attempts
ALTER TABLE public.quiz_attempts
ADD COLUMN IF NOT EXISTS violation_count int NOT NULL DEFAULT 0,
ADD COLUMN IF NOT EXISTS violation_logs jsonb NOT NULL DEFAULT '[]'::jsonb;

-- 2. Fungsi RPC log_quiz_violation
CREATE OR REPLACE FUNCTION public.log_quiz_violation(p_attempt_id uuid, p_reason text)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_attempt record;
  v_new_logs jsonb;
  v_new_count int;
  v_log_entry jsonb;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Tidak terautentikasi.';
  END IF;

  -- Cari percobaan kuis milik siswa ini
  SELECT * INTO v_attempt
  FROM public.quiz_attempts
  WHERE id = p_attempt_id AND student_id = auth.uid();

  IF v_attempt.id IS NULL THEN
    RAISE EXCEPTION 'Percobaan tidak ditemukan atau bukan milik Anda.';
  END IF;

  v_new_count := COALESCE(v_attempt.violation_count, 0) + 1;
  v_log_entry := jsonb_build_object(
    'timestamp', now(),
    'reason', p_reason,
    'violation_number', v_new_count
  );

  v_new_logs := COALESCE(v_attempt.violation_logs, '[]'::jsonb) || v_log_entry;

  UPDATE public.quiz_attempts
  SET violation_count = v_new_count,
      violation_logs = v_new_logs
  WHERE id = p_attempt_id;

  RETURN jsonb_build_object(
    'success', true,
    'violation_count', v_new_count
  );
END;
$$;
