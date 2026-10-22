-- ============================================================
-- Kuisin — Migration 001: Skema Database Awal
-- Versi: 1.0.0
-- Status kanonis: gunakan nama enum ini secara konsisten di
--   seluruh lapisan: SQL, Edge Functions, dan Flutter.
-- ============================================================

-- ────────────────────────────────────────────────
-- EXTENSIONS
-- ────────────────────────────────────────────────
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ────────────────────────────────────────────────
-- ENUM TYPES — kanonis untuk seluruh sistem
-- ────────────────────────────────────────────────
CREATE TYPE user_role AS ENUM ('teacher', 'student');

CREATE TYPE quiz_status AS ENUM ('draft', 'published', 'closed');

CREATE TYPE quiz_access_method AS ENUM ('code', 'class', 'both');

CREATE TYPE question_type AS ENUM ('multiple_choice', 'essay');

-- Status percobaan — WAJIB konsisten dengan Flutter AppEnums & Edge Functions
CREATE TYPE attempt_status AS ENUM (
  'in_progress',
  'submitted',
  'pending_grading',
  'graded',
  'expired'
);

-- ────────────────────────────────────────────────
-- TABEL: profiles
-- Diperluas dari auth.users Supabase.
-- Peran hanya bisa diubah melalui proses admin/tepercaya.
-- ────────────────────────────────────────────────
CREATE TABLE public.profiles (
  id          uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name   text NOT NULL,
  role        user_role NOT NULL DEFAULT 'student',
  created_at  timestamptz NOT NULL DEFAULT now()
);

-- Trigger: otomatis buat profil saat user baru mendaftar via Supabase Auth
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.profiles (id, full_name, role)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'full_name', 'Pengguna Baru'),
    'student'  -- default: semua pendaftar baru adalah siswa
  );
  RETURN NEW;
END;
$$;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- ────────────────────────────────────────────────
-- TABEL: classes
-- Kelas yang dikelola guru. Siswa bergabung via join_code.
-- ────────────────────────────────────────────────
CREATE TABLE public.classes (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name        text NOT NULL,
  description text,
  teacher_id  uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  join_code   text NOT NULL UNIQUE DEFAULT upper(substring(gen_random_uuid()::text, 1, 6)),
  created_at  timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_classes_teacher_id ON public.classes(teacher_id);

-- ────────────────────────────────────────────────
-- TABEL: class_members
-- Relasi siswa ↔ kelas
-- ────────────────────────────────────────────────
CREATE TABLE public.class_members (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  class_id    uuid NOT NULL REFERENCES public.classes(id) ON DELETE CASCADE,
  student_id  uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  joined_at   timestamptz NOT NULL DEFAULT now(),
  UNIQUE(class_id, student_id)
);

CREATE INDEX idx_class_members_student_id ON public.class_members(student_id);
CREATE INDEX idx_class_members_class_id   ON public.class_members(class_id);

-- ────────────────────────────────────────────────
-- TABEL: quizzes
-- ────────────────────────────────────────────────
CREATE TABLE public.quizzes (
  id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title                text NOT NULL,
  description          text,
  owner_id             uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  status               quiz_status NOT NULL DEFAULT 'draft',
  access_method        quiz_access_method NOT NULL DEFAULT 'code',
  access_code          text UNIQUE,
  time_limit_minutes   int CHECK (time_limit_minutes IS NULL OR time_limit_minutes > 0),
  max_attempts         int NOT NULL DEFAULT 1 CHECK (max_attempts >= 1),
  created_at           timestamptz NOT NULL DEFAULT now(),
  updated_at           timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_quizzes_owner_id ON public.quizzes(owner_id);
CREATE INDEX idx_quizzes_access_code ON public.quizzes(access_code) WHERE access_code IS NOT NULL;

-- Trigger: auto-update updated_at
CREATE OR REPLACE FUNCTION public.update_updated_at()
RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

CREATE TRIGGER quizzes_updated_at
  BEFORE UPDATE ON public.quizzes
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();

-- ────────────────────────────────────────────────
-- TABEL: quiz_classes
-- Relasi kuis ↔ kelas (satu kuis bisa di banyak kelas)
-- ────────────────────────────────────────────────
CREATE TABLE public.quiz_classes (
  id       uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  quiz_id  uuid NOT NULL REFERENCES public.quizzes(id) ON DELETE CASCADE,
  class_id uuid NOT NULL REFERENCES public.classes(id) ON DELETE CASCADE,
  UNIQUE(quiz_id, class_id)
);

CREATE INDEX idx_quiz_classes_quiz_id  ON public.quiz_classes(quiz_id);
CREATE INDEX idx_quiz_classes_class_id ON public.quiz_classes(class_id);

-- ────────────────────────────────────────────────
-- TABEL: questions
-- Soal kuis; urutan ditentukan oleh order_index
-- ────────────────────────────────────────────────
CREATE TABLE public.questions (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  quiz_id      uuid NOT NULL REFERENCES public.quizzes(id) ON DELETE CASCADE,
  order_index  int NOT NULL,
  type         question_type NOT NULL,
  text         text NOT NULL,
  points       numeric(6,2) NOT NULL DEFAULT 1 CHECK (points >= 0),
  created_at   timestamptz NOT NULL DEFAULT now(),
  UNIQUE(quiz_id, order_index)
);

CREATE INDEX idx_questions_quiz_id ON public.questions(quiz_id);

-- ────────────────────────────────────────────────
-- TABEL: answer_options
-- Pilihan jawaban untuk soal pilihan ganda.
-- TIDAK menyimpan informasi mana yang benar (ada di question_answer_keys).
-- ────────────────────────────────────────────────
CREATE TABLE public.answer_options (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  question_id  uuid NOT NULL REFERENCES public.questions(id) ON DELETE CASCADE,
  text         text NOT NULL,
  order_index  int NOT NULL,
  UNIQUE(question_id, order_index)
);

CREATE INDEX idx_answer_options_question_id ON public.answer_options(question_id);

-- ────────────────────────────────────────────────
-- TABEL: question_answer_keys
-- PRIVAT — kunci jawaban pilihan ganda.
-- TIDAK boleh diakses oleh role siswa melalui RLS.
-- ────────────────────────────────────────────────
CREATE TABLE public.question_answer_keys (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  question_id        uuid NOT NULL REFERENCES public.questions(id) ON DELETE CASCADE UNIQUE,
  correct_option_id  uuid NOT NULL REFERENCES public.answer_options(id) ON DELETE CASCADE,
  created_at         timestamptz NOT NULL DEFAULT now()
);

-- ────────────────────────────────────────────────
-- TABEL: quiz_attempts
-- Satu percobaan siswa terhadap satu kuis.
-- Backend (Edge Functions / RPC) adalah satu-satunya
-- yang boleh membuat dan memperbarui baris di tabel ini.
-- ────────────────────────────────────────────────
CREATE TABLE public.quiz_attempts (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  quiz_id         uuid NOT NULL REFERENCES public.quizzes(id) ON DELETE CASCADE,
  student_id      uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  attempt_number  int NOT NULL CHECK (attempt_number >= 1),
  status          attempt_status NOT NULL DEFAULT 'in_progress',
  started_at      timestamptz NOT NULL DEFAULT now(),
  submitted_at    timestamptz,
  expires_at      timestamptz,  -- NULL = tanpa batas waktu
  score           numeric(8,2),
  max_score       numeric(8,2),
  created_at      timestamptz NOT NULL DEFAULT now(),
  UNIQUE(quiz_id, student_id, attempt_number)
);

CREATE INDEX idx_quiz_attempts_quiz_id    ON public.quiz_attempts(quiz_id);
CREATE INDEX idx_quiz_attempts_student_id ON public.quiz_attempts(student_id);
CREATE INDEX idx_quiz_attempts_status     ON public.quiz_attempts(status);

-- ────────────────────────────────────────────────
-- TABEL: attempt_answers
-- Jawaban siswa per soal dalam satu percobaan.
-- ────────────────────────────────────────────────
CREATE TABLE public.attempt_answers (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  attempt_id          uuid NOT NULL REFERENCES public.quiz_attempts(id) ON DELETE CASCADE,
  question_id         uuid NOT NULL REFERENCES public.questions(id) ON DELETE CASCADE,
  selected_option_id  uuid REFERENCES public.answer_options(id) ON DELETE SET NULL,
  essay_text          text,
  score               numeric(8,2),     -- NULL = belum dinilai (esai)
  graded_by           uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  graded_at           timestamptz,
  updated_at          timestamptz NOT NULL DEFAULT now(),
  UNIQUE(attempt_id, question_id)
);

CREATE INDEX idx_attempt_answers_attempt_id  ON public.attempt_answers(attempt_id);
CREATE INDEX idx_attempt_answers_question_id ON public.attempt_answers(question_id);

CREATE TRIGGER attempt_answers_updated_at
  BEFORE UPDATE ON public.attempt_answers
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();

-- ────────────────────────────────────────────────
-- FUNGSI HELPER: hitung max_score kuis berdasarkan total poin soal
-- ────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.get_quiz_max_score(p_quiz_id uuid)
RETURNS numeric
LANGUAGE sql
STABLE
SECURITY DEFINER
AS $$
  SELECT COALESCE(SUM(points), 0)
  FROM public.questions
  WHERE quiz_id = p_quiz_id;
$$;

-- ────────────────────────────────────────────────
-- FUNGSI: cek apakah percobaan masih aktif dan belum expired
-- Digunakan oleh Edge Functions untuk validasi
-- ────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.is_attempt_active(p_attempt_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.quiz_attempts
    WHERE id = p_attempt_id
      AND status = 'in_progress'
      AND (expires_at IS NULL OR expires_at > now())
  );
$$;

-- ────────────────────────────────────────────────
-- FUNGSI: auto-expire percobaan yang sudah lewat deadline
-- Bisa dijalankan via pg_cron atau dipanggil dari Edge Function
-- ────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.expire_overdue_attempts()
RETURNS int
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  affected_count int;
BEGIN
  UPDATE public.quiz_attempts
  SET status = 'expired'
  WHERE status = 'in_progress'
    AND expires_at IS NOT NULL
    AND expires_at <= now();

  GET DIAGNOSTICS affected_count = ROW_COUNT;
  RETURN affected_count;
END;
$$;

-- ────────────────────────────────────────────────
-- RLS — Row Level Security
-- WAJIB untuk semua tabel yang bisa diakses via API.
-- ────────────────────────────────────────────────

ALTER TABLE public.profiles          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.classes           ENABLE ROW LEVEL SECURITY;
-- ────────────────────────────────────────────────
-- HELPER FUNCTIONS UNTUK RLS (SECURITY DEFINER untuk cegah 42P17 recursion)
-- ────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.is_class_teacher(p_class_id uuid, p_user_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.classes
    WHERE id = p_class_id AND teacher_id = p_user_id
  );
$$;

CREATE OR REPLACE FUNCTION public.is_class_member(p_class_id uuid, p_user_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.class_members
    WHERE class_id = p_class_id AND student_id = p_user_id
  );
$$;

CREATE OR REPLACE FUNCTION public.is_teacher_of_student(p_teacher_id uuid, p_student_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.class_members cm
    JOIN public.classes c ON c.id = cm.class_id
    WHERE cm.student_id = p_student_id AND c.teacher_id = p_teacher_id
  );
$$;

CREATE OR REPLACE FUNCTION public.is_quiz_owner(p_quiz_id uuid, p_user_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.quizzes
    WHERE id = p_quiz_id AND owner_id = p_user_id
  );
$$;

CREATE OR REPLACE FUNCTION public.is_quiz_accessible_to_student(p_quiz_id uuid, p_student_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.quiz_classes qc
    JOIN public.class_members cm ON cm.class_id = qc.class_id
    WHERE qc.quiz_id = p_quiz_id AND cm.student_id = p_student_id
  );
$$;

CREATE OR REPLACE FUNCTION public.has_student_attempt(p_quiz_id uuid, p_student_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.quiz_attempts
    WHERE quiz_id = p_quiz_id AND student_id = p_student_id
  );
$$;

CREATE OR REPLACE FUNCTION public.is_question_owner(p_question_id uuid, p_user_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.questions q
    JOIN public.quizzes qz ON qz.id = q.quiz_id
    WHERE q.id = p_question_id AND qz.owner_id = p_user_id
  );
$$;

CREATE OR REPLACE FUNCTION public.is_question_accessible_to_student(p_question_id uuid, p_student_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.questions q
    JOIN public.quizzes qz ON qz.id = q.quiz_id
    WHERE q.id = p_question_id
      AND qz.status = 'published'
      AND (
        EXISTS (
          SELECT 1 FROM public.quiz_classes qc
          JOIN public.class_members cm ON cm.class_id = qc.class_id
          WHERE qc.quiz_id = qz.id AND cm.student_id = p_student_id
        )
        OR EXISTS (
          SELECT 1 FROM public.quiz_attempts
          WHERE quiz_id = qz.id AND student_id = p_student_id
        )
      )
  );
$$;

-- ────────────────────────────────────────────────
-- RLS — Row Level Security
-- WAJIB untuk semua tabel yang bisa diakses via API.
-- ────────────────────────────────────────────────

ALTER TABLE public.profiles          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.classes           ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.class_members     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.quizzes           ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.quiz_classes      ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.questions         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.answer_options    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.question_answer_keys ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.quiz_attempts     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.attempt_answers   ENABLE ROW LEVEL SECURITY;

-- ──────── profiles ────────────────────────────────────────────

CREATE POLICY "profiles: read own"
  ON public.profiles FOR SELECT
  USING (auth.uid() = id);

CREATE POLICY "profiles: teacher read class members"
  ON public.profiles FOR SELECT
  USING (public.is_teacher_of_student(auth.uid(), profiles.id));

CREATE POLICY "profiles: update own"
  ON public.profiles FOR UPDATE
  USING (auth.uid() = id)
  WITH CHECK (
    auth.uid() = id
    AND role = (SELECT role FROM public.profiles WHERE id = auth.uid())
  );

-- ──────── classes ──────────────────────────────────────────────

CREATE POLICY "classes: teacher full access"
  ON public.classes FOR ALL
  USING (teacher_id = auth.uid())
  WITH CHECK (teacher_id = auth.uid());

CREATE POLICY "classes: student read joined"
  ON public.classes FOR SELECT
  USING (public.is_class_member(classes.id, auth.uid()));

-- ──────── class_members ────────────────────────────────────────

CREATE POLICY "class_members: teacher read own class"
  ON public.class_members FOR SELECT
  USING (public.is_class_teacher(class_members.class_id, auth.uid()));

CREATE POLICY "class_members: student read own"
  ON public.class_members FOR SELECT
  USING (student_id = auth.uid());

CREATE POLICY "class_members: student join"
  ON public.class_members FOR INSERT
  WITH CHECK (student_id = auth.uid());

CREATE POLICY "class_members: student leave"
  ON public.class_members FOR DELETE
  USING (student_id = auth.uid());

-- ──────── quizzes ──────────────────────────────────────────────

CREATE POLICY "quizzes: owner full access"
  ON public.quizzes FOR ALL
  USING (owner_id = auth.uid())
  WITH CHECK (owner_id = auth.uid());

CREATE POLICY "quizzes: student read published via class"
  ON public.quizzes FOR SELECT
  USING (
    status = 'published'
    AND access_method IN ('class', 'both')
    AND public.is_quiz_accessible_to_student(quizzes.id, auth.uid())
  );

CREATE POLICY "quizzes: student read if has attempt"
  ON public.quizzes FOR SELECT
  USING (
    status = 'published'
    AND public.has_student_attempt(quizzes.id, auth.uid())
  );

-- ──────── quiz_classes ─────────────────────────────────────────

CREATE POLICY "quiz_classes: owner manage"
  ON public.quiz_classes FOR ALL
  USING (public.is_quiz_owner(quiz_classes.quiz_id, auth.uid()));

CREATE POLICY "quiz_classes: student read accessible"
  ON public.quiz_classes FOR SELECT
  USING (public.is_class_member(quiz_classes.class_id, auth.uid()));

-- ──────── questions ────────────────────────────────────────────

CREATE POLICY "questions: owner full access"
  ON public.questions FOR ALL
  USING (public.is_quiz_owner(questions.quiz_id, auth.uid()));

CREATE POLICY "questions: student read published"
  ON public.questions FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.quizzes q
      WHERE q.id = questions.quiz_id
        AND q.status = 'published'
        AND (
          public.is_quiz_accessible_to_student(q.id, auth.uid())
          OR public.has_student_attempt(q.id, auth.uid())
        )
    )
  );

-- ──────── answer_options ──────────────────────────────────────

CREATE POLICY "answer_options: owner full access"
  ON public.answer_options FOR ALL
  USING (public.is_question_owner(answer_options.question_id, auth.uid()));

CREATE POLICY "answer_options: student read"
  ON public.answer_options FOR SELECT
  USING (public.is_question_accessible_to_student(answer_options.question_id, auth.uid()));

-- ──────── question_answer_keys ─────────────────────────────────

CREATE POLICY "answer_keys: owner only"
  ON public.question_answer_keys FOR ALL
  USING (public.is_question_owner(question_answer_keys.question_id, auth.uid()));

-- ──────── quiz_attempts ────────────────────────────────────────

CREATE POLICY "quiz_attempts: student read own"
  ON public.quiz_attempts FOR SELECT
  USING (student_id = auth.uid());

CREATE POLICY "quiz_attempts: teacher read own quiz"
  ON public.quiz_attempts FOR SELECT
  USING (public.is_quiz_owner(quiz_attempts.quiz_id, auth.uid()));

-- ──────── attempt_answers ─────────────────────────────────────

CREATE POLICY "attempt_answers: student read own"
  ON public.attempt_answers FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.quiz_attempts
      WHERE id = attempt_answers.attempt_id AND student_id = auth.uid()
    )
  );

CREATE POLICY "attempt_answers: teacher read grading"
  ON public.attempt_answers FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.quiz_attempts qa
      WHERE qa.id = attempt_answers.attempt_id
        AND public.is_quiz_owner(qa.quiz_id, auth.uid())
    )
  );

-- Siswa tidak bisa INSERT/UPDATE attempt_answers langsung.
-- Semua operasi jawaban dilakukan via Edge Function save-answer (service_role).
