-- ============================================================
-- Migration 014: Perbaikan Kebijakan RLS Write (INSERT, UPDATE, DELETE) pada Tabel Classes
-- Mengatasi Error 42501 (Forbidden) saat Guru membuat kelas baru.
-- ============================================================

-- 1. Izin Guru membuat (INSERT) kelas baru
DROP POLICY IF EXISTS "classes: teacher insert" ON public.classes;
CREATE POLICY "classes: teacher insert"
  ON public.classes FOR INSERT
  WITH CHECK (teacher_id = auth.uid());

-- 2. Izin Wali Kelas memperbarui (UPDATE) kelas miliknya
DROP POLICY IF EXISTS "classes: owner update" ON public.classes;
CREATE POLICY "classes: owner update"
  ON public.classes FOR UPDATE
  USING (teacher_id = auth.uid())
  WITH CHECK (teacher_id = auth.uid());

-- 3. Izin Wali Kelas menghapus (DELETE) kelas miliknya
DROP POLICY IF EXISTS "classes: owner delete" ON public.classes;
CREATE POLICY "classes: owner delete"
  ON public.classes FOR DELETE
  USING (teacher_id = auth.uid());
