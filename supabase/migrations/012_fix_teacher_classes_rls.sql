-- ============================================================
-- Migration 012: RLS Fix untuk Guru Mapel membaca data Kelas
-- Memungkinkan Guru Mapel yang telah bergabung ke suatu kelas untuk membaca data kelas tersebut.
-- ============================================================

DROP POLICY IF EXISTS "classes: teacher read joined" ON public.classes;

CREATE POLICY "classes: teacher read joined"
  ON public.classes FOR SELECT
  USING (
    teacher_id = auth.uid()
    OR EXISTS (
      SELECT 1 FROM public.class_teachers ct
      WHERE ct.class_id = classes.id AND ct.teacher_id = auth.uid()
    )
  );
