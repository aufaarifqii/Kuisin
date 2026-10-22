-- ============================================================
-- Kuisin — Migration 019: Fungsi Hitung Rekap Kelas (TAHAP 4)
-- Spesifikasi: REKAP.md bagian 3.2 dan 4.5.
-- (Versi Idempotent: Aman dijalankan berulang kali di SQL Editor)
--
-- ATURAN (REKAP.md 3.2):
--   Jumlah = SUM(rata_rata tiap mapel yang rekapnya sudah 'dikirim')
--   Rata2  = Jumlah / banyak mapel yang punya nilai untuk siswa itu
--   Rank   = RANK() dari Rata2 tertinggi; nilai sama -> rank sama
--   Mapel tanpa nilai untuk siswa itu dikeluarkan dari pembagi, bukan 0.
--
-- PERBEDAAN DARI SQL CONTOH DI REKAP.md 4.5 (disengaja):
--   Contoh di dokumen memakai JOIN ke rekap_mapel, sehingga siswa yang
--   belum punya nilai di mapel mana pun hilang dari hasil. Di sini
--   dipakai LEFT JOIN supaya semua siswa kelas tetap muncul dengan
--   Jumlah/Rata2/Rank NULL — mereka harus tetap ada di buku rekap.
-- ============================================================

CREATE OR REPLACE FUNCTION public.hitung_rekap_kelas(p_class_id uuid)
RETURNS TABLE (
  student_id      uuid,
  nilai_per_mapel jsonb,
  jumlah          numeric,
  rata_rata       numeric,
  rank            int
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- Dipanggil pengguna lewat RPC (ada JWT): hanya wali kelas.
  -- Dipanggil Edge Function (service_role): auth.uid() NULL, izin sudah
  -- diverifikasi di Edge Function.
  IF auth.uid() IS NOT NULL
     AND NOT public.is_class_owner_sd(p_class_id, auth.uid()) THEN
    RAISE EXCEPTION 'Anda bukan wali kelas dari kelas ini.' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  WITH dasar AS (
    SELECT
      cm.student_id AS sid,
      s.id          AS subject_id,
      d.rata_rata   AS nilai
    FROM public.class_members cm
    -- Semua LEFT JOIN: siswa tetap muncul walau belum ada rekap mapel
    -- yang dikirim, dan mapel yang masih 'draft' menghasilkan nilai NULL.
    LEFT JOIN public.subjects s
           ON s.class_id = cm.class_id
    LEFT JOIN public.rekap_mapel rm
           ON rm.subject_id = s.id
          AND rm.status = 'dikirim'
    LEFT JOIN public.rekap_mapel_detail d
           ON d.rekap_id = rm.id
          AND d.student_id = cm.student_id
    WHERE cm.class_id = p_class_id
  ),
  agg AS (
    SELECT
      dasar.sid AS sid,
      COALESCE(
        jsonb_object_agg(dasar.subject_id::text, dasar.nilai)
          FILTER (WHERE dasar.nilai IS NOT NULL),
        '{}'::jsonb
      ) AS nilai_mapel,
      SUM(dasar.nilai) AS jml,
      SUM(dasar.nilai) / NULLIF(COUNT(dasar.nilai), 0) AS rata
    FROM dasar
    GROUP BY dasar.sid
  )
  SELECT
    agg.sid,
    agg.nilai_mapel,
    agg.jml,
    agg.rata,
    -- Siswa tanpa nilai sama sekali tidak diberi rank.
    CASE
      WHEN agg.rata IS NULL THEN NULL
      ELSE RANK() OVER (ORDER BY agg.rata DESC NULLS LAST)::int
    END
  FROM agg;
END;
$$;

REVOKE ALL ON FUNCTION public.hitung_rekap_kelas(uuid) FROM public;
GRANT EXECUTE ON FUNCTION public.hitung_rekap_kelas(uuid) TO authenticated, service_role;

NOTIFY pgrst, 'reload schema';
