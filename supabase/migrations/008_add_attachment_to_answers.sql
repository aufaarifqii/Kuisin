-- ============================================================
-- Migration 008: Menambahkan Lampiran Jawaban (Gambar/File) pada Jawaban Esai Siswa
-- ============================================================

-- 1. Tambahkan kolom attachment_url ke attempt_answers
ALTER TABLE public.attempt_answers
ADD COLUMN IF NOT EXISTS attachment_url text;

-- 2. Buat Storage Bucket "essay_attachments"
INSERT INTO storage.buckets (id, name, public)
VALUES ('essay_attachments', 'essay_attachments', true)
ON CONFLICT (id) DO NOTHING;

-- 3. RLS untuk bucket essay_attachments
-- Siswa hanya boleh mengupload ke folder berdasarkan UUID mereka (atau biarkan semua authenticated upload)
-- Di sini kita asumsikan semua user yang terautentikasi dapat mengupload dan membaca.
-- (Bisa diperketat jika diperlukan)

-- Hapus policy lama jika ada
DROP POLICY IF EXISTS "Siswa dapat upload lampiran" ON storage.objects;
DROP POLICY IF EXISTS "Semua pengguna dapat melihat lampiran" ON storage.objects;
DROP POLICY IF EXISTS "Siswa dapat update lampirannya" ON storage.objects;
DROP POLICY IF EXISTS "Siswa dapat hapus lampirannya" ON storage.objects;

CREATE POLICY "Siswa dapat upload lampiran"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'essay_attachments');

CREATE POLICY "Semua pengguna dapat melihat lampiran"
ON storage.objects FOR SELECT
TO authenticated
USING (bucket_id = 'essay_attachments');

CREATE POLICY "Siswa dapat update lampirannya"
ON storage.objects FOR UPDATE
TO authenticated
USING (bucket_id = 'essay_attachments');

CREATE POLICY "Siswa dapat hapus lampirannya"
ON storage.objects FOR DELETE
TO authenticated
USING (bucket_id = 'essay_attachments');
