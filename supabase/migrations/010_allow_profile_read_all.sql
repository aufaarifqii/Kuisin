-- ============================================================
-- Migration 010: Izinkan Semua Pengguna Terautentikasi Membaca Profil (Nama Guru & Siswa)
-- Mengatasi RLS yang memblokir siswa membaca nama asli Wali Kelas & Guru Mapel.
-- ============================================================

-- 1. Hapus policy RLS lama pada tabel profiles
DROP POLICY IF EXISTS "profiles: read own" ON public.profiles;
DROP POLICY IF EXISTS "profiles: teacher read class members" ON public.profiles;
DROP POLICY IF EXISTS "profiles: authenticated read all" ON public.profiles;

-- 2. Buat policy baru: Semua pengguna terautentikasi (Siswa & Guru) dapat membaca profil pengguna lain
CREATE POLICY "profiles: authenticated read all"
  ON public.profiles FOR SELECT
  TO authenticated
  USING (true);
