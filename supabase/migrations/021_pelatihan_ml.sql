-- ============================================================
-- Kuisin — Migration 021: Hasil Pelatihan Machine Learning
--
-- Satu baris = satu kali guru menekan "Latih Model". Keempat model
-- (regresi linear, regresi logistik, naive bayes, SVM) dilatih bersama
-- pada data yang sama, lalu parameter dan metriknya disimpan di sini.
--
-- Riwayat sengaja disimpan (tidak ditimpa) supaya guru/mahasiswa bisa
-- membandingkan hasil antar pelatihan. Prediksi selalu memakai baris
-- terbaru milik guru tersebut.
--
-- Hanya Edge Function (service_role) yang menulis; guru hanya membaca
-- miliknya sendiri.
-- (Versi Idempotent: Aman dijalankan berulang kali di SQL Editor)
-- ============================================================

CREATE TABLE IF NOT EXISTS public.pelatihan_ml (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  guru_id          uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  -- 'nyata'    : hanya data kuis siswa sungguhan
  -- 'sintetis' : hanya data tiruan (rumusnya di _shared/ml.ts)
  -- 'gabungan' : data nyata ditambah data tiruan karena data nyata masih sedikit
  sumber_data      text NOT NULL CHECK (sumber_data IN ('nyata', 'sintetis', 'gabungan')),
  kkm              numeric(5,2) NOT NULL,
  seed             int NOT NULL,
  jumlah_nyata     int NOT NULL DEFAULT 0,
  jumlah_sintetis  int NOT NULL DEFAULT 0,
  jumlah_latih     int NOT NULL,
  jumlah_uji       int NOT NULL,
  model            jsonb NOT NULL,   -- parameter keempat model + skala fitur
  metrik           jsonb NOT NULL,   -- metrik evaluasi pada data uji
  dilatih_pada     timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_pelatihan_ml_guru_terbaru
  ON public.pelatihan_ml (guru_id, dilatih_pada DESC);

ALTER TABLE public.pelatihan_ml ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "pelatihan_ml: read own" ON public.pelatihan_ml;
CREATE POLICY "pelatihan_ml: read own"
  ON public.pelatihan_ml FOR SELECT
  USING (guru_id = auth.uid());

NOTIFY pgrst, 'reload schema';
