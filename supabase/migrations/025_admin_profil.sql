-- ============================================================
-- Kuisin — Migration 025: Penanda admin/owner
--
-- Admin tetap ber-role 'teacher' (bisa mengajar seperti biasa), hanya
-- ditambah penanda is_admin. Di aplikasi, admin melihat "Detail teknis"
-- ML (pilihan sumber data latih, metrik, bobot) dan nama algoritmanya;
-- guru biasa hanya melihat hasil tebakannya.
--
-- Penanda ini TIDAK bisa diubah dari aplikasi: policy "profiles: update
-- own" mengizinkan pengguna mengubah barisnya sendiri, jadi trigger di
-- bawah mengembalikan is_admin ke nilai lama bila diubah oleh pengguna
-- biasa. Atur admin dari SQL Editor:
--
--   UPDATE public.profiles SET is_admin = true
--   WHERE id = (SELECT id FROM auth.users WHERE email = 'email@owner.com');
--
-- (Versi Idempotent: Aman dijalankan berulang kali di SQL Editor)
-- ============================================================

ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS is_admin boolean NOT NULL DEFAULT false;

CREATE OR REPLACE FUNCTION public.jaga_is_admin()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  -- Lewat aplikasi (anon/authenticated) penanda tidak boleh berubah.
  -- SQL Editor (postgres) dan service_role tetap bisa mengaturnya.
  IF current_user IN ('anon', 'authenticated') THEN
    IF TG_OP = 'INSERT' THEN
      NEW.is_admin := false;
    ELSE
      NEW.is_admin := OLD.is_admin;
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_jaga_is_admin ON public.profiles;
CREATE TRIGGER trg_jaga_is_admin
  BEFORE INSERT OR UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.jaga_is_admin();
