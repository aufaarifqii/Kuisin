-- ============================================================
-- Kuisin — Migration 017: Fungsi Hitung Rekap Mapel (TAHAP 2)
-- Spesifikasi: REKAP.md bagian 3.1 dan 4.4.
-- (Versi Idempotent: Aman dijalankan berulang kali di SQL Editor)
--
-- PERBEDAAN DARI SQL CONTOH DI REKAP.md 4.4 (disengaja):
--
-- 1. Penyebut difilter. Contoh di dokumen memakai sum(bj.bobot) tanpa filter,
--    sehingga bobot quiz yang BELUM dikerjakan ikut masuk penyebut
--    (contoh 3.1 jadi 5350/100 = 53,5, bukan 71,33). Teks dokumen menyatakan
--    bobot quiz yang belum dikerjakan tidak masuk penyebut — itu yang dipakai.
--
-- 2. Tidak ada kolom `persentase` di quiz_attempts, jadi dihitung
--    score / max_score * 100.
--
-- 3. Relasi quiz -> mapel lewat quiz_subjects (many-to-many), bukan
--    kolom quiz.kelas_mapel_id.
--
-- ATURAN NILAI YANG IKUT DIHITUNG:
--   * attempt_number = 1 saja (percobaan ke-1)
--   * status = 'graded' saja. Percobaan 'pending_grading' (esai belum
--     dinilai guru) skornya masih parsial, jadi dikeluarkan dan dilaporkan
--     terpisah lewat kolom belum_dinilai.
--   * quiz harus punya `jenis` yang terdaftar di bobot_jenis.
--   * max_score harus > 0.
-- ============================================================

CREATE OR REPLACE FUNCTION public.hitung_rekap_mapel(p_subject_id uuid)
RETURNS TABLE (
  student_id    uuid,
  rata_rata     numeric,
  jumlah_quiz   int,
  belum_dinilai int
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
    -- Semua siswa di kelas yang menaungi mapel ini
    SELECT cm.student_id AS sid
    FROM public.subjects s
    JOIN public.class_members cm ON cm.class_id = s.class_id
    WHERE s.id = p_subject_id
  ),
  quiz_mapel AS (
    -- Quiz mapel ini yang sudah diberi jenis (quiz tanpa jenis diabaikan)
    SELECT q.id AS quiz_id, bj.bobot AS bobot
    FROM public.quiz_subjects qs
    JOIN public.quizzes q      ON q.id = qs.quiz_id
    JOIN public.bobot_jenis bj ON bj.jenis = q.jenis
    WHERE qs.subject_id = p_subject_id
  ),
  nilai AS (
    SELECT
      sw.sid AS sid,
      qm.bobot AS bobot,
      CASE
        WHEN qa.status = 'graded' AND qa.max_score > 0
        THEN qa.score / qa.max_score * 100
      END AS persen,
      (qa.id IS NOT NULL AND qa.status <> 'graded') AS menunggu
    FROM siswa sw
    -- LEFT JOIN ... ON true: siswa tetap muncul walau mapel belum punya quiz
    LEFT JOIN quiz_mapel qm ON true
    LEFT JOIN public.quiz_attempts qa
           ON qa.quiz_id        = qm.quiz_id
          AND qa.student_id     = sw.sid
          AND qa.attempt_number = 1
  )
  SELECT
    n.sid,
    -- Rata-rata berbobot; NULL jika siswa belum punya satu pun nilai
    SUM(n.persen * n.bobot)
      / NULLIF(SUM(n.bobot) FILTER (WHERE n.persen IS NOT NULL), 0),
    COUNT(n.persen)::int,
    COUNT(*) FILTER (WHERE n.menunggu)::int
  FROM nilai n
  GROUP BY n.sid;
END;
$$;

-- Hanya pengguna terautentikasi yang boleh memanggil (guru dicek di dalam fungsi).
REVOKE ALL ON FUNCTION public.hitung_rekap_mapel(uuid) FROM public;
GRANT EXECUTE ON FUNCTION public.hitung_rekap_mapel(uuid) TO authenticated, service_role;

NOTIFY pgrst, 'reload schema';
