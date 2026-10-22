-- ============================================================
-- Kuisin — Migration 018: Penunjang Notifikasi Rekap (TAHAP 3)
-- Spesifikasi: REKAP.md bagian 6.2 dan 7 (badge notifikasi wali kelas).
-- (Versi Idempotent: Aman dijalankan berulang kali di SQL Editor)
-- ============================================================

-- ────────────────────────────────────────────────
-- 1. Cegah notifikasi ganda untuk rekap yang sama
--    Memenuhi uji "kirim kedua kali tidak membuat duplikat".
--    Edge Function sudah idempoten; indeks ini jaring pengaman terakhir
--    kalau dua permintaan kirim datang bersamaan.
-- ────────────────────────────────────────────────
CREATE UNIQUE INDEX IF NOT EXISTS uq_notifikasi_rekap_per_user
  ON public.notifikasi (user_id, rekap_mapel_id)
  WHERE rekap_mapel_id IS NOT NULL;

-- ────────────────────────────────────────────────
-- 2. RPC: tandai notifikasi sudah dibaca
--    Tabel notifikasi sengaja tidak punya policy UPDATE (REKAP.md bagian 5),
--    jadi menandai "sudah dibaca" lewat fungsi ini — pengguna hanya bisa
--    menyentuh notifikasi miliknya sendiri.
--
--    p_notifikasi_id NULL = tandai semua notifikasi pengguna sebagai dibaca.
--    Mengembalikan jumlah baris yang berubah.
-- ────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.tandai_notifikasi_dibaca(p_notifikasi_id uuid DEFAULT NULL)
RETURNS int
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user  uuid;
  v_count int;
BEGIN
  v_user := auth.uid();
  IF v_user IS NULL THEN
    RAISE EXCEPTION 'Tidak terautentikasi.';
  END IF;

  UPDATE public.notifikasi
  SET dibaca = true
  WHERE user_id = v_user
    AND dibaca = false
    AND (p_notifikasi_id IS NULL OR id = p_notifikasi_id);

  GET DIAGNOSTICS v_count = ROW_COUNT;
  RETURN v_count;
END;
$$;

REVOKE ALL ON FUNCTION public.tandai_notifikasi_dibaca(uuid) FROM public;
GRANT EXECUTE ON FUNCTION public.tandai_notifikasi_dibaca(uuid) TO authenticated;

NOTIFY pgrst, 'reload schema';
