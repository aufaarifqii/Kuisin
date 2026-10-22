-- ============================================================
-- Migration 009: Hierarki Mata Pelajaran dan Multi-Guru
-- Menambahkan struktur Subjects dan daftar guru yang bergabung ke kelas.
-- (Versi Idempotent: Aman dijalankan berulang kali di SQL Editor)
-- ============================================================

-- ============================================================
-- 1. TABEL: CLASS_TEACHERS (Daftar Guru Mapel di suatu Kelas)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.class_teachers (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  class_id uuid NOT NULL REFERENCES public.classes(id) ON DELETE CASCADE,
  teacher_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  can_manage_students boolean NOT NULL DEFAULT false,
  joined_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(class_id, teacher_id)
);

ALTER TABLE public.class_teachers ENABLE ROW LEVEL SECURITY;

-- Drop policy lama jika sudah ada
DROP POLICY IF EXISTS "class_teachers: select" ON public.class_teachers;
DROP POLICY IF EXISTS "class_teachers: wali kelas update permissions" ON public.class_teachers;
DROP POLICY IF EXISTS "class_teachers: delete" ON public.class_teachers;

-- Wali kelas bisa melihat semua guru di kelasnya
-- Guru mapel bisa melihat kelas di mana dia bergabung
CREATE POLICY "class_teachers: select"
  ON public.class_teachers FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.classes c
      WHERE c.id = class_teachers.class_id AND c.teacher_id = auth.uid()
    )
    OR teacher_id = auth.uid()
  );

-- Hanya wali kelas yang bisa mengatur hak akses (UPDATE) guru lain
CREATE POLICY "class_teachers: wali kelas update permissions"
  ON public.class_teachers FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM public.classes c
      WHERE c.id = class_teachers.class_id AND c.teacher_id = auth.uid()
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.classes c
      WHERE c.id = class_teachers.class_id AND c.teacher_id = auth.uid()
    )
  );

-- Wali kelas bisa mengeluarkan guru dari kelasnya
-- Guru mapel bisa keluar sendiri dari kelas
CREATE POLICY "class_teachers: delete"
  ON public.class_teachers FOR DELETE
  USING (
    EXISTS (
      SELECT 1 FROM public.classes c
      WHERE c.id = class_teachers.class_id AND c.teacher_id = auth.uid()
    )
    OR teacher_id = auth.uid()
  );

-- ============================================================
-- 2. TABEL: SUBJECTS (Mata Pelajaran)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.subjects (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  class_id uuid NOT NULL REFERENCES public.classes(id) ON DELETE CASCADE,
  teacher_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  name text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.subjects ENABLE ROW LEVEL SECURITY;

-- Drop policy lama jika sudah ada
DROP POLICY IF EXISTS "subjects: select for class members" ON public.subjects;
DROP POLICY IF EXISTS "subjects: insert" ON public.subjects;
DROP POLICY IF EXISTS "subjects: update" ON public.subjects;
DROP POLICY IF EXISTS "subjects: delete" ON public.subjects;

-- Semua orang di kelas (Wali Kelas, Guru Mapel, Siswa) bisa melihat Subject
CREATE POLICY "subjects: select for class members"
  ON public.subjects FOR SELECT
  USING (
    -- Jika dia wali kelas
    EXISTS (SELECT 1 FROM public.classes c WHERE c.id = subjects.class_id AND c.teacher_id = auth.uid())
    OR
    -- Jika dia guru mapel
    EXISTS (SELECT 1 FROM public.class_teachers ct WHERE ct.class_id = subjects.class_id AND ct.teacher_id = auth.uid())
    OR
    -- Jika dia siswa
    EXISTS (SELECT 1 FROM public.class_members cm WHERE cm.class_id = subjects.class_id AND cm.student_id = auth.uid())
  );

-- Wali Kelas bisa membuat mapel di kelasnya
-- Guru Mapel (yang sudah join class_teachers) bisa membuat mapel di kelas tersebut
CREATE POLICY "subjects: insert"
  ON public.subjects FOR INSERT
  WITH CHECK (
    EXISTS (SELECT 1 FROM public.classes c WHERE c.id = subjects.class_id AND c.teacher_id = auth.uid())
    OR
    EXISTS (SELECT 1 FROM public.class_teachers ct WHERE ct.class_id = subjects.class_id AND ct.teacher_id = auth.uid())
  );

-- Hanya pemilik mapel ATAU wali kelas yang bisa edit/delete mapel
CREATE POLICY "subjects: update"
  ON public.subjects FOR UPDATE
  USING (
    teacher_id = auth.uid()
    OR
    EXISTS (SELECT 1 FROM public.classes c WHERE c.id = subjects.class_id AND c.teacher_id = auth.uid())
  )
  WITH CHECK (
    teacher_id = auth.uid()
    OR
    EXISTS (SELECT 1 FROM public.classes c WHERE c.id = subjects.class_id AND c.teacher_id = auth.uid())
  );

CREATE POLICY "subjects: delete"
  ON public.subjects FOR DELETE
  USING (
    teacher_id = auth.uid()
    OR
    EXISTS (SELECT 1 FROM public.classes c WHERE c.id = subjects.class_id AND c.teacher_id = auth.uid())
  );

-- ============================================================
-- 3. MIGRASI: Memindahkan penugasan Kuis dari Kelas (quiz_classes) menjadi ke Mapel (quiz_subjects)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.quiz_subjects (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  quiz_id uuid NOT NULL REFERENCES public.quizzes(id) ON DELETE CASCADE,
  subject_id uuid NOT NULL REFERENCES public.subjects(id) ON DELETE CASCADE,
  assigned_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(quiz_id, subject_id)
);

ALTER TABLE public.quiz_subjects ENABLE ROW LEVEL SECURITY;

-- Drop policy lama jika sudah ada
DROP POLICY IF EXISTS "quiz_subjects: owner management" ON public.quiz_subjects;
DROP POLICY IF EXISTS "quiz_subjects: select" ON public.quiz_subjects;

-- Guru yang punya kuis bisa insert/delete relasi ini
CREATE POLICY "quiz_subjects: owner management"
  ON public.quiz_subjects FOR ALL
  USING (EXISTS (SELECT 1 FROM public.quizzes q WHERE q.id = quiz_subjects.quiz_id AND q.owner_id = auth.uid()));

-- Semua orang bisa select
CREATE POLICY "quiz_subjects: select"
  ON public.quiz_subjects FOR SELECT USING (true);


-- ------------------------------------------------------------
-- PROSES MIGRASI DATA LAMA (Dari quiz_classes ke quiz_subjects)
-- ------------------------------------------------------------
DO $$
DECLARE
  v_rec record;
  v_subject_id uuid;
BEGIN
  -- Cek apakah tabel quiz_classes masih ada sebelum memindahkan data
  IF EXISTS (SELECT FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'quiz_classes') THEN
    FOR v_rec IN SELECT * FROM public.quiz_classes LOOP
      -- Buat mata pelajaran default bernama "Umum" untuk kelas tersebut
      SELECT id INTO v_subject_id FROM public.subjects
      WHERE class_id = v_rec.class_id AND name = 'Umum' LIMIT 1;

      IF v_subject_id IS NULL THEN
        INSERT INTO public.subjects (class_id, teacher_id, name)
        SELECT v_rec.class_id, c.teacher_id, 'Umum'
        FROM public.classes c WHERE c.id = v_rec.class_id
        RETURNING id INTO v_subject_id;
      END IF;

      -- Pindahkan relasinya ke quiz_subjects
      INSERT INTO public.quiz_subjects (quiz_id, subject_id, assigned_at)
      VALUES (v_rec.quiz_id, v_subject_id, v_rec.assigned_at)
      ON CONFLICT DO NOTHING;
    END LOOP;

    -- Setelah migrasi selesai, HAPUS tabel quiz_classes lama
    DROP TABLE IF EXISTS public.quiz_classes;
  END IF;
END;
$$;


-- ============================================================
-- 4. RPC: join_class_by_code
-- Fungsi gabung kelas via Join Code sekarang mendukung
-- peran Siswa (class_members) DAN Guru Mapel (class_teachers).
-- ============================================================
CREATE OR REPLACE FUNCTION public.join_class_by_code(p_join_code text)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_class record;
  v_user_id uuid;
  v_role text;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Tidak terautentikasi.';
  END IF;

  -- Ambil peran (role) dari profil pengguna (student atau teacher)
  SELECT role INTO v_role FROM public.profiles WHERE id = v_user_id;

  -- Cari kelas berdasarkan join_code
  SELECT * INTO v_class
  FROM public.classes
  WHERE upper(trim(join_code)) = upper(trim(p_join_code));

  IF v_class.id IS NULL THEN
    RAISE EXCEPTION 'Kode kelas tidak valid atau kelas tidak ditemukan.';
  END IF;

  -- Jika Wali Kelas mencoba gabung ke kelasnya sendiri, tolak
  IF v_class.teacher_id = v_user_id THEN
    RAISE EXCEPTION 'Anda adalah Wali Kelas (pemilik) dari kelas ini.';
  END IF;

  IF v_role = 'student' THEN
    -- Masukkan ke tabel class_members
    INSERT INTO public.class_members (class_id, student_id)
    VALUES (v_class.id, v_user_id)
    ON CONFLICT (class_id, student_id) DO NOTHING;
  ELSIF v_role = 'teacher' THEN
    -- Masukkan ke tabel class_teachers (Guru Mapel)
    INSERT INTO public.class_teachers (class_id, teacher_id)
    VALUES (v_class.id, v_user_id)
    ON CONFLICT (class_id, teacher_id) DO NOTHING;
  END IF;

  RETURN row_to_json(v_class);
END;
$$;
