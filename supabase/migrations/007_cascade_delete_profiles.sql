-- ============================================================
-- Migration 007: Cascade Delete untuk Tabel Profiles
-- Agar saat sebuah akun (Guru/Siswa) dihapus, seluruh data yang
-- terkait dengan akun tersebut (kelas, kuis, nilai, dll.) ikut terhapus otomatis.
-- ============================================================

-- ============================================================
-- 1. Tabel CLASSES (Kelas milik Guru)
-- ============================================================
ALTER TABLE public.classes
  DROP CONSTRAINT IF EXISTS classes_teacher_id_fkey;

ALTER TABLE public.classes
  ADD CONSTRAINT classes_teacher_id_fkey
  FOREIGN KEY (teacher_id)
  REFERENCES public.profiles(id)
  ON DELETE CASCADE;

-- ============================================================
-- 2. Tabel QUIZZES (Kuis milik Guru)
-- ============================================================
ALTER TABLE public.quizzes
  DROP CONSTRAINT IF EXISTS quizzes_owner_id_fkey;

ALTER TABLE public.quizzes
  ADD CONSTRAINT quizzes_owner_id_fkey
  FOREIGN KEY (owner_id)
  REFERENCES public.profiles(id)
  ON DELETE CASCADE;

-- ============================================================
-- 3. Tabel CLASS_MEMBERS (Keanggotaan Siswa di Kelas)
-- ============================================================
-- a. Keterkaitan dengan siswa
ALTER TABLE public.class_members
  DROP CONSTRAINT IF EXISTS class_members_student_id_fkey;

ALTER TABLE public.class_members
  ADD CONSTRAINT class_members_student_id_fkey
  FOREIGN KEY (student_id)
  REFERENCES public.profiles(id)
  ON DELETE CASCADE;

-- b. Keterkaitan dengan kelas (Jika kelas dihapus, membernya terhapus)
ALTER TABLE public.class_members
  DROP CONSTRAINT IF EXISTS class_members_class_id_fkey;

ALTER TABLE public.class_members
  ADD CONSTRAINT class_members_class_id_fkey
  FOREIGN KEY (class_id)
  REFERENCES public.classes(id)
  ON DELETE CASCADE;

-- ============================================================
-- 4. Tabel QUIZ_CLASSES (Penugasan kuis ke kelas)
-- ============================================================
-- a. Jika kuis dihapus
ALTER TABLE public.quiz_classes
  DROP CONSTRAINT IF EXISTS quiz_classes_quiz_id_fkey;

ALTER TABLE public.quiz_classes
  ADD CONSTRAINT quiz_classes_quiz_id_fkey
  FOREIGN KEY (quiz_id)
  REFERENCES public.quizzes(id)
  ON DELETE CASCADE;

-- b. Jika kelas dihapus
ALTER TABLE public.quiz_classes
  DROP CONSTRAINT IF EXISTS quiz_classes_class_id_fkey;

ALTER TABLE public.quiz_classes
  ADD CONSTRAINT quiz_classes_class_id_fkey
  FOREIGN KEY (class_id)
  REFERENCES public.classes(id)
  ON DELETE CASCADE;

-- ============================================================
-- 5. Tabel QUESTIONS & ANSWER_OPTIONS
-- ============================================================
-- a. Jika kuis dihapus, soalnya ikut terhapus
ALTER TABLE public.questions
  DROP CONSTRAINT IF EXISTS questions_quiz_id_fkey;

ALTER TABLE public.questions
  ADD CONSTRAINT questions_quiz_id_fkey
  FOREIGN KEY (quiz_id)
  REFERENCES public.quizzes(id)
  ON DELETE CASCADE;

-- b. Jika soal dihapus, opsi jawabannya ikut terhapus
ALTER TABLE public.answer_options
  DROP CONSTRAINT IF EXISTS answer_options_question_id_fkey;

ALTER TABLE public.answer_options
  ADD CONSTRAINT answer_options_question_id_fkey
  FOREIGN KEY (question_id)
  REFERENCES public.questions(id)
  ON DELETE CASCADE;

-- ============================================================
-- 6. Tabel QUIZ_ATTEMPTS & ATTEMPT_ANSWERS (Pekerjaan Siswa)
-- ============================================================
-- a. Jika siswa dihapus, pekerjaannya ikut terhapus
ALTER TABLE public.quiz_attempts
  DROP CONSTRAINT IF EXISTS quiz_attempts_student_id_fkey;

ALTER TABLE public.quiz_attempts
  ADD CONSTRAINT quiz_attempts_student_id_fkey
  FOREIGN KEY (student_id)
  REFERENCES public.profiles(id)
  ON DELETE CASCADE;

-- b. Jika kuis dihapus (karena gurunya dihapus), pekerjaannya ikut terhapus
ALTER TABLE public.quiz_attempts
  DROP CONSTRAINT IF EXISTS quiz_attempts_quiz_id_fkey;

ALTER TABLE public.quiz_attempts
  ADD CONSTRAINT quiz_attempts_quiz_id_fkey
  FOREIGN KEY (quiz_id)
  REFERENCES public.quizzes(id)
  ON DELETE CASCADE;

-- c. Jika attempt (pekerjaan) dihapus, jawaban detailnya ikut terhapus
ALTER TABLE public.attempt_answers
  DROP CONSTRAINT IF EXISTS attempt_answers_attempt_id_fkey;

ALTER TABLE public.attempt_answers
  ADD CONSTRAINT attempt_answers_attempt_id_fkey
  FOREIGN KEY (attempt_id)
  REFERENCES public.quiz_attempts(id)
  ON DELETE CASCADE;

-- d. Jika soal dihapus, jawaban detail siswa atas soal itu ikut terhapus
ALTER TABLE public.attempt_answers
  DROP CONSTRAINT IF EXISTS attempt_answers_question_id_fkey;

ALTER TABLE public.attempt_answers
  ADD CONSTRAINT attempt_answers_question_id_fkey
  FOREIGN KEY (question_id)
  REFERENCES public.questions(id)
  ON DELETE CASCADE;
