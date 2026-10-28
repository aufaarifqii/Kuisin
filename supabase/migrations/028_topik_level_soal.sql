-- ============================================================
-- Kuisin — Migration 028: Topik & level kognitif per soal
--
-- Dua label opsional di setiap soal, supaya analitik bisa berkata
-- "kelas lemah di Pecahan, level penerapan", bukan hanya "soal no. 7 sulit".
--   - topik          : teks bebas singkat (mis. "Pecahan", "Hukum Newton").
--   - level_kognitif : 1 = Pemahaman (C1–C2), 2 = Penerapan (C3),
--                      3 = Penalaran (C4–C6). Mengikuti level AKM.
--
-- Bukan data rahasia (tidak menyebut kunci jawaban), jadi cukup ikut RLS
-- dan GRANT tabel questions yang sudah ada (lihat 024). Tidak ada tabel baru.
--
-- (Versi Idempotent: Aman dijalankan berulang kali di SQL Editor)
-- ============================================================

ALTER TABLE public.questions
  ADD COLUMN IF NOT EXISTS topik text,
  ADD COLUMN IF NOT EXISTS level_kognitif smallint;

ALTER TABLE public.questions DROP CONSTRAINT IF EXISTS questions_topik_check;
ALTER TABLE public.questions
  ADD CONSTRAINT questions_topik_check
  CHECK (topik IS NULL OR length(trim(topik)) BETWEEN 1 AND 60);

ALTER TABLE public.questions DROP CONSTRAINT IF EXISTS questions_level_kognitif_check;
ALTER TABLE public.questions
  ADD CONSTRAINT questions_level_kognitif_check
  CHECK (level_kognitif IS NULL OR level_kognitif BETWEEN 1 AND 3);
