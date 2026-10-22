-- ============================================================
-- Kuisin — Migration 026: Cek apakah email sudah terdaftar
--
-- Dipakai aplikasi agar bisa memberi tahu "email belum terdaftar" di
-- Lupa Kata Sandi dan layar Masuk. Supabase Auth sengaja tidak
-- membocorkan hal ini; untuk aplikasi sekolah, kejelasan bagi siswa
-- dinilai lebih penting. Fungsi hanya mengembalikan true/false, tanpa
-- data akun apa pun.
--
-- (Versi Idempotent: Aman dijalankan berulang kali di SQL Editor)
-- ============================================================

CREATE OR REPLACE FUNCTION public.email_terdaftar(p_email text)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM auth.users
    WHERE lower(email) = lower(trim(p_email))
      AND deleted_at IS NULL
  );
$$;

REVOKE ALL ON FUNCTION public.email_terdaftar(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.email_terdaftar(text) TO anon, authenticated, service_role;
