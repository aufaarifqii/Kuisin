-- ============================================================
-- Kuisin — Migration 016: Rekap Nilai Semester (TAHAP 1)
-- Spesifikasi: REKAP.md bagian 4 dan 5.
-- (Versi Idempotent: Aman dijalankan berulang kali di SQL Editor)
--
-- PEMETAAN NAMA (REKAP.md -> skema yang sudah ada di project):
--   kelas                  -> public.classes          (teacher_id = wali kelas)
--   wali_kelas             -> classes.teacher_id      (tidak perlu tabel baru)
--   mapel + kelas_mapel    -> public.subjects         (class_id, teacher_id, name)
--   siswa_kelas            -> public.class_members    (class_id, student_id)
--   quiz.kelas_mapel_id    -> public.quiz_subjects    (relasi many-to-many)
--   quiz_attempt.attempt_ke-> quiz_attempts.attempt_number
--   quiz_attempt.siswa_id  -> quiz_attempts.student_id
--
-- CATATAN PENTING: tidak ada kolom `persentase` di quiz_attempts.
-- Persentase dihitung dari score / max_score * 100 pada Tahap 2.
--
-- Tabel baru memakai nama dari REKAP.md, tetapi kolom yang menunjuk
-- ke tabel lama memakai konvensi project (class_id, subject_id, student_id).
-- ============================================================

-- ────────────────────────────────────────────────
-- 1. PERIODE: tahun ajaran & semester pada tabel classes
--    Satu kelas = satu semester (keputusan desain REKAP.md bagian 2).
-- ────────────────────────────────────────────────
ALTER TABLE public.classes
  ADD COLUMN IF NOT EXISTS tahun_ajaran text NOT NULL DEFAULT '2026/2027',
  ADD COLUMN IF NOT EXISTS semester     text NOT NULL DEFAULT 'ganjil';

ALTER TABLE public.classes DROP CONSTRAINT IF EXISTS classes_semester_valid;
ALTER TABLE public.classes ADD CONSTRAINT classes_semester_valid
  CHECK (semester IN ('ganjil', 'genap'));

-- Format '2026/2027'
ALTER TABLE public.classes DROP CONSTRAINT IF EXISTS classes_tahun_ajaran_format;
ALTER TABLE public.classes ADD CONSTRAINT classes_tahun_ajaran_format
  CHECK (tahun_ajaran ~ '^[0-9]{4}/[0-9]{4}$');

-- Catatan: UNIQUE(name, tahun_ajaran, semester) dari REKAP.md TIDAK dipasang,
-- karena data kelas yang sudah ada boleh bernama sama (identitas kelas = join_code).

-- ────────────────────────────────────────────────
-- 2. BOBOT JENIS QUIZ (REKAP.md bagian 2)
-- ────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.bobot_jenis (
  jenis text PRIMARY KEY,
  label text NOT NULL,
  bobot numeric(5,2) NOT NULL CHECK (bobot >= 0)
);

INSERT INTO public.bobot_jenis (jenis, label, bobot) VALUES
  ('ulangan_harian', 'Ulangan Harian', 30),
  ('latihan',        'Latihan / Tugas', 20),
  ('uts',            'UTS', 25),
  ('uas',            'UAS', 25)
ON CONFLICT (jenis) DO UPDATE
  SET label = EXCLUDED.label,
      bobot = EXCLUDED.bobot;

-- ────────────────────────────────────────────────
-- 3. JENIS QUIZ pada tabel quizzes
--    NULL = quiz lama; tidak ikut rekap sampai guru mengisinya.
-- ────────────────────────────────────────────────
ALTER TABLE public.quizzes
  ADD COLUMN IF NOT EXISTS jenis text REFERENCES public.bobot_jenis(jenis);

CREATE INDEX IF NOT EXISTS idx_quizzes_jenis
  ON public.quizzes(jenis) WHERE jenis IS NOT NULL;

-- ────────────────────────────────────────────────
-- 4. REKAP MAPEL (dibuat guru mapel, per subject = mapel di satu kelas)
-- ────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.rekap_mapel (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  subject_id   uuid NOT NULL REFERENCES public.subjects(id) ON DELETE CASCADE,
  status       text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'dikirim')),
  dibuat_oleh  uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  dibuat_pada  timestamptz NOT NULL DEFAULT now(),
  dikirim_pada timestamptz,
  UNIQUE (subject_id)   -- satu rekap per mapel; periode ikut kelas
);

CREATE TABLE IF NOT EXISTS public.rekap_mapel_detail (
  rekap_id    uuid NOT NULL REFERENCES public.rekap_mapel(id) ON DELETE CASCADE,
  student_id  uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  rata_rata   numeric(6,3),                 -- NULL = siswa belum punya nilai
  jumlah_quiz int NOT NULL DEFAULT 0,
  PRIMARY KEY (rekap_id, student_id)
);

CREATE INDEX IF NOT EXISTS idx_rekap_mapel_detail_student
  ON public.rekap_mapel_detail(student_id);

-- ────────────────────────────────────────────────
-- 5. REKAP KELAS (dibuat wali kelas)
-- ────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.rekap_kelas (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  class_id    uuid NOT NULL REFERENCES public.classes(id) ON DELETE CASCADE,
  dibuat_oleh uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  dibuat_pada timestamptz NOT NULL DEFAULT now(),
  UNIQUE (class_id)
);

CREATE TABLE IF NOT EXISTS public.rekap_kelas_detail (
  rekap_id        uuid NOT NULL REFERENCES public.rekap_kelas(id) ON DELETE CASCADE,
  student_id      uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  nilai_per_mapel jsonb NOT NULL DEFAULT '{}'::jsonb,  -- { "<subject_id>": rata_rata }
  jumlah          numeric(8,3),
  rata_rata       numeric(6,3),
  rank            int,
  PRIMARY KEY (rekap_id, student_id)
);

CREATE INDEX IF NOT EXISTS idx_rekap_kelas_detail_student
  ON public.rekap_kelas_detail(student_id);

-- ────────────────────────────────────────────────
-- 6. NOTIFIKASI (wali kelas diberi tahu saat rekap mapel dikirim)
-- ────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.notifikasi (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id         uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  judul           text NOT NULL,
  isi             text,
  rekap_mapel_id  uuid REFERENCES public.rekap_mapel(id) ON DELETE SET NULL,
  dibaca          boolean NOT NULL DEFAULT false,
  dibuat_pada     timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_notifikasi_user_belum_dibaca
  ON public.notifikasi(user_id) WHERE dibaca = false;

-- ────────────────────────────────────────────────
-- 7. GUARD: rekap yang sudah 'dikirim' terkunci
--    Trigger berlaku juga untuk service_role (Edge Function),
--    karena trigger tidak ikut dilewati seperti RLS.
-- ────────────────────────────────────────────────

-- 7a. Isi rekap mapel tidak boleh ditambah/diubah/dihapus setelah dikirim.
CREATE OR REPLACE FUNCTION public.guard_rekap_mapel_detail()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_rekap_id uuid;
  v_status   text;
BEGIN
  IF TG_OP = 'DELETE' THEN
    v_rekap_id := OLD.rekap_id;
  ELSE
    v_rekap_id := NEW.rekap_id;
  END IF;

  SELECT status INTO v_status
  FROM public.rekap_mapel
  WHERE id = v_rekap_id;

  -- Induk rekap sudah hilang (penghapusan berantai dari subjects/classes):
  -- biarkan baris anak terhapus, jangan blokir hapus kelas/mapel.
  IF v_status IS NULL THEN
    IF TG_OP = 'DELETE' THEN RETURN OLD; ELSE RETURN NEW; END IF;
  END IF;

  IF v_status = 'dikirim' THEN
    RAISE EXCEPTION
      'Rekap mapel sudah dikirim ke wali kelas dan tidak bisa diubah lagi.';
  END IF;

  IF TG_OP = 'DELETE' THEN RETURN OLD; ELSE RETURN NEW; END IF;
END;
$$;

DROP TRIGGER IF EXISTS trg_guard_rekap_mapel_detail ON public.rekap_mapel_detail;
CREATE TRIGGER trg_guard_rekap_mapel_detail
  BEFORE INSERT OR UPDATE OR DELETE ON public.rekap_mapel_detail
  FOR EACH ROW EXECUTE FUNCTION public.guard_rekap_mapel_detail();

-- 7b. Status 'dikirim' bersifat final: tidak bisa kembali ke 'draft',
--     dan baris rekap_mapel-nya tidak bisa diubah lagi.
CREATE OR REPLACE FUNCTION public.guard_rekap_mapel_terkirim()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  IF OLD.status = 'dikirim' AND NEW IS DISTINCT FROM OLD THEN
    RAISE EXCEPTION
      'Rekap mapel sudah dikirim dan tidak bisa diubah atau dikirim ulang.';
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_guard_rekap_mapel_terkirim ON public.rekap_mapel;
CREATE TRIGGER trg_guard_rekap_mapel_terkirim
  BEFORE UPDATE ON public.rekap_mapel
  FOR EACH ROW EXECUTE FUNCTION public.guard_rekap_mapel_terkirim();

-- ────────────────────────────────────────────────
-- 8. HELPER RLS (SECURITY DEFINER — cegah 42P17 recursion)
--    Wali kelas sudah ditangani public.is_class_owner_sd() dari migration 013.
-- ────────────────────────────────────────────────

-- Guru pengampu mapel (pengganti is_guru_mapel di REKAP.md bagian 5)
CREATE OR REPLACE FUNCTION public.is_subject_teacher(p_subject_id uuid, p_user_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.subjects
    WHERE id = p_subject_id AND teacher_id = p_user_id
  );
$$;

-- Wali kelas dari kelas yang menaungi mapel tersebut
CREATE OR REPLACE FUNCTION public.is_subject_class_owner(p_subject_id uuid, p_user_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.subjects s
    JOIN public.classes c ON c.id = s.class_id
    WHERE s.id = p_subject_id AND c.teacher_id = p_user_id
  );
$$;

-- Siapa yang boleh membaca satu rekap mapel:
--   guru pengampu (kapan saja), atau wali kelas (hanya jika sudah 'dikirim')
CREATE OR REPLACE FUNCTION public.can_read_rekap_mapel(p_rekap_id uuid, p_user_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.rekap_mapel rm
    JOIN public.subjects s ON s.id = rm.subject_id
    JOIN public.classes  c ON c.id = s.class_id
    WHERE rm.id = p_rekap_id
      AND (
        s.teacher_id = p_user_id
        OR (c.teacher_id = p_user_id AND rm.status = 'dikirim')
      )
  );
$$;

-- Rekap kelas hanya untuk wali kelas yang bersangkutan
CREATE OR REPLACE FUNCTION public.can_read_rekap_kelas(p_rekap_id uuid, p_user_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.rekap_kelas rk
    JOIN public.classes c ON c.id = rk.class_id
    WHERE rk.id = p_rekap_id AND c.teacher_id = p_user_id
  );
$$;

-- ────────────────────────────────────────────────
-- 9. RLS — semua tabel baru
--    Tidak ada policy tulis untuk pengguna biasa.
--    INSERT/UPDATE/DELETE hanya lewat Edge Function (service_role).
-- ────────────────────────────────────────────────
ALTER TABLE public.bobot_jenis         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.rekap_mapel         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.rekap_mapel_detail  ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.rekap_kelas         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.rekap_kelas_detail  ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifikasi          ENABLE ROW LEVEL SECURITY;

-- ──────── bobot_jenis: referensi publik (baca saja) ────────
DROP POLICY IF EXISTS "bobot_jenis: read authenticated" ON public.bobot_jenis;
CREATE POLICY "bobot_jenis: read authenticated"
  ON public.bobot_jenis FOR SELECT
  USING (auth.uid() IS NOT NULL);

-- ──────── rekap_mapel ────────
DROP POLICY IF EXISTS "rekap_mapel: read guru mapel & wali kelas" ON public.rekap_mapel;
CREATE POLICY "rekap_mapel: read guru mapel & wali kelas"
  ON public.rekap_mapel FOR SELECT
  USING (
    public.is_subject_teacher(subject_id, auth.uid())
    OR (
      status = 'dikirim'
      AND public.is_subject_class_owner(subject_id, auth.uid())
    )
  );

-- ──────── rekap_mapel_detail: mengikuti induknya ────────
DROP POLICY IF EXISTS "rekap_mapel_detail: read mengikuti rekap" ON public.rekap_mapel_detail;
CREATE POLICY "rekap_mapel_detail: read mengikuti rekap"
  ON public.rekap_mapel_detail FOR SELECT
  USING (public.can_read_rekap_mapel(rekap_id, auth.uid()));

-- ──────── rekap_kelas ────────
DROP POLICY IF EXISTS "rekap_kelas: read wali kelas" ON public.rekap_kelas;
CREATE POLICY "rekap_kelas: read wali kelas"
  ON public.rekap_kelas FOR SELECT
  USING (public.is_class_owner_sd(class_id, auth.uid()));

DROP POLICY IF EXISTS "rekap_kelas_detail: read wali kelas" ON public.rekap_kelas_detail;
CREATE POLICY "rekap_kelas_detail: read wali kelas"
  ON public.rekap_kelas_detail FOR SELECT
  USING (public.can_read_rekap_kelas(rekap_id, auth.uid()));

-- ──────── notifikasi: hanya pemilik ────────
DROP POLICY IF EXISTS "notifikasi: read own" ON public.notifikasi;
CREATE POLICY "notifikasi: read own"
  ON public.notifikasi FOR SELECT
  USING (user_id = auth.uid());

-- ────────────────────────────────────────────────
-- 10. REALTIME untuk badge notifikasi wali kelas (dipakai Tahap 6)
-- ────────────────────────────────────────────────
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime') THEN
    IF NOT EXISTS (
      SELECT 1 FROM pg_publication_tables
      WHERE pubname = 'supabase_realtime'
        AND schemaname = 'public'
        AND tablename = 'notifikasi'
    ) THEN
      ALTER PUBLICATION supabase_realtime ADD TABLE public.notifikasi;
    END IF;
  END IF;
END;
$$;

-- Minta PostgREST memuat ulang skema supaya tabel & kolom baru langsung terbaca.
NOTIFY pgrst, 'reload schema';
