-- ============================================================
-- Kuisin — Migration 022: Akun siswa tetap bisa dihapus setelah rekap dikirim
--
-- MASALAH
--   Migration 007 membuat penghapusan akun merambat ke semua data miliknya.
--   Migration 016 mengunci isi rekap_mapel_detail begitu rekap 'dikirim'.
--   Keduanya bertabrakan: menghapus akun siswa yang rekapnya sudah dikirim
--   merambat ke rekap_mapel_detail, lalu ditolak trigger penguncinya —
--   seluruh penghapusan akun gagal (error 500 di dashboard Supabase).
--
-- PERBAIKAN
--   DELETE diizinkan bila profil siswanya sudah tidak ada, yaitu saat
--   penghapusan itu sendiri berasal dari akun siswa yang sedang dihapus.
--   Pola ini sama dengan pengecualian yang sudah ada untuk rekap induk
--   yang ikut terhapus (penghapusan kelas/mapel).
--
--   Semua perubahan lain tetap terkunci: INSERT, UPDATE, dan DELETE biasa
--   pada rekap yang sudah dikirim masih ditolak seperti sebelumnya.
-- (Versi Idempotent: Aman dijalankan berulang kali di SQL Editor)
-- ============================================================

CREATE OR REPLACE FUNCTION public.guard_rekap_mapel_detail()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_rekap_id uuid;
  v_status   text;
BEGIN
  IF TG_OP = 'DELETE' THEN
    v_rekap_id := OLD.rekap_id;
  ELSE
    v_rekap_id := NEW.rekap_id;
  END IF;

  SELECT status INTO v_status
  FROM public.rekap_mapel
  WHERE id = v_rekap_id;

  -- Induk rekap sudah hilang (penghapusan berantai dari subjects/classes):
  -- biarkan baris anak terhapus, jangan blokir hapus kelas/mapel.
  IF v_status IS NULL THEN
    IF TG_OP = 'DELETE' THEN RETURN OLD; ELSE RETURN NEW; END IF;
  END IF;

  -- Akun siswa sedang dihapus (penghapusan berantai dari profiles):
  -- profilnya sudah tidak terlihat di sini, jadi barisnya boleh ikut hilang.
  IF TG_OP = 'DELETE'
     AND NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = OLD.student_id) THEN
    RETURN OLD;
  END IF;

  IF v_status = 'dikirim' THEN
    RAISE EXCEPTION
      'Rekap mapel sudah dikirim ke wali kelas dan tidak bisa diubah lagi.';
  END IF;

  IF TG_OP = 'DELETE' THEN RETURN OLD; ELSE RETURN NEW; END IF;
END;
$$;

NOTIFY pgrst, 'reload schema';
