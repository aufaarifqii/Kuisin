-- ============================================================
-- Migration 005: Tambah Kolom XP ke Tabel Profiles
-- Memungkinkan Admin/Owner mengubah XP & Level siswa langsung via Supabase.
-- ============================================================

-- 1. Tambah kolom xp ke tabel profiles (default 0)
ALTER TABLE public.profiles
ADD COLUMN IF NOT EXISTS xp int NOT NULL DEFAULT 0;

-- 2. Trigger otomatis: Tambah +50 XP ke profiles.xp saat kuis siswa berstatus 'graded'
CREATE OR REPLACE FUNCTION public.add_student_xp_on_graded()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NEW.status = 'graded' AND (OLD.status IS NULL OR OLD.status <> 'graded') THEN
    UPDATE public.profiles
    SET xp = xp + 50
    WHERE id = NEW.student_id;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_add_student_xp ON public.quiz_attempts;

CREATE TRIGGER trg_add_student_xp
  AFTER UPDATE ON public.quiz_attempts
  FOR EACH ROW
  EXECUTE FUNCTION public.add_student_xp_on_graded();
