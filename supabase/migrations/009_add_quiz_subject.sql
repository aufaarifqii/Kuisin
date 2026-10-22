-- ============================================================
-- Migration 009: Tambah Kolom Mata Pelajaran (subject) ke Quizzes
-- ============================================================

ALTER TABLE public.quizzes
ADD COLUMN IF NOT EXISTS subject text NOT NULL DEFAULT 'Umum';
