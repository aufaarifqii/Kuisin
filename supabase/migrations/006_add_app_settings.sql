-- ============================================================
-- Migration 006: Tabel App Settings untuk Konfigurasi AI & Sistem
-- Memungkinkan Admin memasukkan Gemini API Key satu kali untuk seluruh guru.
-- ============================================================

CREATE TABLE IF NOT EXISTS public.app_settings (
  key text PRIMARY KEY,
  value text NOT NULL,
  updated_at timestamptz DEFAULT now()
);

-- RLS: Pengguna terautentikasi (Guru/Siswa) dapat membaca settings
ALTER TABLE public.app_settings ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "app_settings: authenticated read" ON public.app_settings;

CREATE POLICY "app_settings: authenticated read"
  ON public.app_settings FOR SELECT
  TO authenticated
  USING (true);

-- Masukkan baris awal untuk gemini_api_key
INSERT INTO public.app_settings (key, value)
VALUES ('gemini_api_key', '')
ON CONFLICT (key) DO NOTHING;
