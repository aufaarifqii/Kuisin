-- ============================================================
-- Kuisin — Migration 020: Rekap Rinci per Kuis
--
-- Tiga perubahan, semuanya untuk membuat rekap mapel tampil seperti
-- buku rekap sekolah (No | Nama | JK | UH1..UHn | ... | Jumlah | Rata2):
--
--   1. profiles.gender      — kolom JK (L/P) pada tabel rekap.
--   2. quizzes.bobot        — bobot ditentukan guru pembuat kuis.
--                             NULL = pakai bobot bawaan dari bobot_jenis,
--                             supaya kuis lama tetap terhitung seperti dulu.
--   3. nilai per kuis       — sebelumnya hanya rata-rata yang disimpan,
--                             jadi kolom per-ulangan mustahil ditampilkan.
--
-- (Versi Idempotent: Aman dijalankan berulang kali di SQL Editor)
-- ============================================================

-- ────────────────────────────────────────────────
-- 1. JENIS KELAMIN SISWA
-- ────────────────────────────────────────────────
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS gender text;

ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS profiles_gender_valid;
ALTER TABLE public.profiles ADD CONSTRAINT profiles_gender_valid
  CHECK (gender IS NULL OR gender IN ('L', 'P'));

-- Guru mengisi JK siswa lewat RPC ini, bukan UPDATE langsung ke profiles.
-- Alasannya: policy UPDATE di profiles hanya mengizinkan pemilik baris,
-- dan melonggarkannya berarti guru bisa menimpa kolom lain (mis. role).
CREATE OR REPLACE FUNCTION public.set_gender_siswa(
  p_student_id uuid,
  p_gender     text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF p_gender IS NOT NULL AND p_gender NOT IN ('L', 'P') THEN
    RAISE EXCEPTION 'Jenis kelamin harus L atau P.' USING ERRCODE = '22023';
  END IF;

  -- Boleh diisi wali kelas ATAU guru mapel yang mengajar di kelas siswa itu.
  IF NOT EXISTS (
    SELECT 1
    FROM public.class_members cm
    JOIN public.classes c ON c.id = cm.class_id
    LEFT JOIN public.subjects s ON s.class_id = c.id
    WHERE cm.student_id = p_student_id
      AND (c.teacher_id = auth.uid() OR s.teacher_id = auth.uid())
  ) THEN
    RAISE EXCEPTION 'Anda bukan guru dari siswa ini.' USING ERRCODE = '42501';
  END IF;

  UPDATE public.profiles SET gender = p_gender WHERE id = p_student_id;
END;
$$;

REVOKE ALL ON FUNCTION public.set_gender_siswa(uuid, text) FROM public;
GRANT EXECUTE ON FUNCTION public.set_gender_siswa(uuid, text) TO authenticated;

-- ────────────────────────────────────────────────
-- 2. BOBOT PER KUIS (diatur guru pembuat kuis)
--    bobot_jenis tetap dipakai sebagai nilai bawaan, jadi kuis yang
--    sudah terlanjur dibuat tidak berubah nilainya setelah migrasi ini.
-- ────────────────────────────────────────────────
ALTER TABLE public.quizzes
  ADD COLUMN IF NOT EXISTS bobot numeric(5,2);

ALTER TABLE public.quizzes DROP CONSTRAINT IF EXISTS quizzes_bobot_valid;
ALTER TABLE public.quizzes ADD CONSTRAINT quizzes_bobot_valid
  CHECK (bobot IS NULL OR (bobot >= 0 AND bobot <= 100));

-- ────────────────────────────────────────────────
-- 3. PENYIMPANAN NILAI PER KUIS
--    nilai_per_quiz: { "<quiz_id>": persen }  — isi kolom UH1..UHn
--    jumlah        : SUM(persen) — kolom "Jumlah" di buku rekap
--    kolom_quiz    : snapshot urutan & label kolom saat rekap dibuat,
--                    supaya rekap yang sudah dikirim tetap terbaca sama
--                    walaupun kuisnya kemudian dihapus atau diganti judul.
-- ────────────────────────────────────────────────
ALTER TABLE public.rekap_mapel_detail
  ADD COLUMN IF NOT EXISTS nilai_per_quiz jsonb NOT NULL DEFAULT '{}'::jsonb,
  ADD COLUMN IF NOT EXISTS jumlah         numeric(10,3);

ALTER TABLE public.rekap_mapel
  ADD COLUMN IF NOT EXISTS kolom_quiz jsonb NOT NULL DEFAULT '[]'::jsonb;

-- ────────────────────────────────────────────────
-- 4. HITUNG REKAP MAPEL — versi rinci
--    Return type berubah, jadi fungsi lama harus dibuang dulu
--    (CREATE OR REPLACE tidak bisa mengubah RETURNS TABLE).
--
--    Aturan nilai yang ikut dihitung TIDAK berubah dari migration 017:
--      * attempt_number = 1 saja
--      * status = 'graded' saja
--      * kuis harus punya `jenis` (dipakai untuk mengelompokkan kolom)
--      * max_score > 0
--
--    Yang berubah: bobot diambil dari quizzes.bobot bila guru mengisinya,
--    dan nilai tiap kuis ikut dikembalikan untuk kolom per-ulangan.
-- ────────────────────────────────────────────────
DROP FUNCTION IF EXISTS public.hitung_rekap_mapel(uuid);

CREATE FUNCTION public.hitung_rekap_mapel(p_subject_id uuid)
RETURNS TABLE (
  student_id     uuid,
  rata_rata      numeric,
  jumlah         numeric,
  jumlah_quiz    int,
  belum_dinilai  int,
  nilai_per_quiz jsonb
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- Dipanggil pengguna lewat RPC (ada JWT): hanya guru pengampu.
  -- Dipanggil Edge Function (service_role): auth.uid() NULL, izin sudah
  -- diverifikasi di Edge Function sebelum fungsi ini dipanggil.
  IF auth.uid() IS NOT NULL
     AND NOT public.is_subject_teacher(p_subject_id, auth.uid()) THEN
    RAISE EXCEPTION 'Anda bukan guru pengampu mapel ini.' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  WITH siswa AS (
    SELECT cm.student_id AS sid
    FROM public.subjects s
    JOIN public.class_members cm ON cm.class_id = s.class_id
    WHERE s.id = p_subject_id
  ),
  quiz_mapel AS (
    -- Bobot guru (quizzes.bobot) menang; bobot_jenis jadi cadangan.
    SELECT q.id AS quiz_id, COALESCE(q.bobot, bj.bobot) AS bobot
    FROM public.quiz_subjects qs
    JOIN public.quizzes q      ON q.id = qs.quiz_id
    JOIN public.bobot_jenis bj ON bj.jenis = q.jenis
    WHERE qs.subject_id = p_subject_id
  ),
  nilai AS (
    SELECT
      sw.sid     AS sid,
      qm.quiz_id AS quiz_id,
      qm.bobot   AS bobot,
      CASE
        WHEN qa.status = 'graded' AND qa.max_score > 0
        THEN qa.score / qa.max_score * 100
      END AS persen,
      (qa.id IS NOT NULL AND qa.status <> 'graded') AS menunggu
    FROM siswa sw
    -- LEFT JOIN ... ON true: siswa tetap muncul walau mapel belum punya kuis
    LEFT JOIN quiz_mapel qm ON true
    LEFT JOIN public.quiz_attempts qa
           ON qa.quiz_id        = qm.quiz_id
          AND qa.student_id     = sw.sid
          AND qa.attempt_number = 1
  )
  SELECT
    n.sid,
    -- Rata-rata berbobot; NULL jika siswa belum punya satu pun nilai.
    SUM(n.persen * n.bobot)
      / NULLIF(SUM(n.bobot) FILTER (WHERE n.persen IS NOT NULL), 0),
    -- Jumlah mentah seluruh nilai (kolom "Jumlah" di buku rekap).
    SUM(n.persen),
    COUNT(n.persen)::int,
    COUNT(*) FILTER (WHERE n.menunggu)::int,
    COALESCE(
      jsonb_object_agg(n.quiz_id::text, round(n.persen, 2))
        FILTER (WHERE n.persen IS NOT NULL),
      '{}'::jsonb
    )
  FROM nilai n
  GROUP BY n.sid;
END;
$$;

REVOKE ALL ON FUNCTION public.hitung_rekap_mapel(uuid) FROM public;
GRANT EXECUTE ON FUNCTION public.hitung_rekap_mapel(uuid) TO authenticated, service_role;

NOTIFY pgrst, 'reload schema';
