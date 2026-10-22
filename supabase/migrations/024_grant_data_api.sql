-- ============================================================
-- Kuisin — Migration 024: GRANT Data API eksplisit untuk semua tabel
--
-- Mulai 30 Oktober 2026 Supabase tidak lagi otomatis memberi akses
-- Data API (supabase-js/PostgREST) ke tabel baru di schema public.
-- Tabel di proyek yang sudah berjalan tetap punya grant lamanya, tapi
-- proyek baru, preview branch, dan `supabase db reset` membangun ulang
-- schema dari migration ini, sehingga tanpa GRANT aplikasi akan kena
-- "permission denied".
--
-- Akses baris tetap dijaga RLS; GRANT hanya membuka pintu tabelnya.
-- Tabel baru di migration berikutnya WAJIB menambahkan GRANT serupa.
--
-- Tabel yang tidak ada di database ini (mis. app_settings yang sudah
-- tidak dipakai di production) dilewati, bukan menggagalkan migration.
-- (Versi Idempotent: Aman dijalankan berulang kali di SQL Editor)
-- ============================================================

DO $$
DECLARE
  v_tabel text;
BEGIN
  FOREACH v_tabel IN ARRAY ARRAY[
    'profiles',
    'classes',
    'class_members',
    'class_teachers',
    'subjects',
    'quizzes',
    'quiz_subjects',
    'questions',
    'answer_options',
    'question_answer_keys',
    'quiz_attempts',
    'attempt_answers',
    'app_settings',
    'bobot_jenis',
    'rekap_mapel',
    'rekap_mapel_detail',
    'rekap_kelas',
    'rekap_kelas_detail',
    'notifikasi',
    'pelatihan_ml'
  ] LOOP
    IF to_regclass('public.' || v_tabel) IS NULL THEN
      RAISE NOTICE 'Tabel public.% tidak ada, dilewati', v_tabel;
      CONTINUE;
    END IF;

    EXECUTE format('GRANT SELECT ON public.%I TO anon', v_tabel);
    EXECUTE format(
      'GRANT SELECT, INSERT, UPDATE, DELETE ON public.%I TO authenticated, service_role',
      v_tabel
    );
  END LOOP;
END;
$$;
