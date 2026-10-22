// Mengambil data kuis satu mapel dari database lalu menyusunnya jadi fitur ML.
// Dipakai bersama oleh latih-model-ml dan prediksi-ml supaya fitur saat
// melatih dan saat memprediksi dihitung dengan cara yang persis sama.

import {
  susunFitur,
  type AttemptInfo,
  type BarisFitur,
  type PercobaanInfo,
  type QuizInfo,
} from "./ml.ts";

export type SiswaRingkas = { id: string; nama: string };

export type FiturMapel = {
  siswa: SiswaRingkas[];
  baris: BarisFitur[];
};

// deno-lint-ignore no-explicit-any
type Klien = any; // SupabaseClient dengan service_role

export async function ambilFiturMapel(admin: Klien, subjectId: string): Promise<FiturMapel> {
  const { data: subject, error: subjectError } = await admin
    .from("subjects")
    .select("class_id")
    .eq("id", subjectId)
    .single();
  if (subjectError || !subject) throw new Error("Mata pelajaran tidak ditemukan.");

  const { data: anggota } = await admin
    .from("class_members")
    .select("student_id")
    .eq("class_id", subject.class_id);
  const siswaIds: string[] = (anggota ?? []).map((a: { student_id: string }) => a.student_id);
  if (siswaIds.length === 0) return { siswa: [], baris: [] };

  const { data: quizRows } = await admin
    .from("quiz_subjects")
    .select("quizzes(id, jenis, created_at)")
    .eq("subject_id", subjectId);
  const quizzes: QuizInfo[] = (quizRows ?? [])
    .map((r: { quizzes: QuizInfo | null }) => r.quizzes)
    .filter((q: QuizInfo | null): q is QuizInfo => !!q);

  let attempts: AttemptInfo[] = [];
  if (quizzes.length > 0) {
    const { data, error } = await admin
      .from("quiz_attempts")
      .select(
        "quiz_id, student_id, status, score, max_score, started_at, submitted_at, violation_count",
      )
      .in("quiz_id", quizzes.map((q) => q.id))
      .in("student_id", siswaIds)
      .eq("attempt_number", 1);
    if (error) throw new Error("Gagal mengambil data pengerjaan kuis.");
    attempts = data ?? [];
  }

  const { data: profil } = await admin
    .from("profiles")
    .select("id, full_name")
    .in("id", siswaIds);
  const nama = new Map<string, string>(
    (profil ?? []).map((p: { id: string; full_name: string }) => [p.id, p.full_name]),
  );

  return {
    siswa: siswaIds
      .map((id) => ({ id, nama: nama.get(id) ?? "(tanpa nama)" }))
      .sort((a, b) => a.nama.localeCompare(b.nama, "id")),
    baris: susunFitur(quizzes, siswaIds, attempts),
  };
}

// ── Bagian B & C: soal dan percobaan milik seorang guru ─────────

/** PostgREST membatasi 1000 baris per permintaan; ambil per halaman. */
async function semuaHalaman<T>(
  ambil: (dari: number, sampai: number) => PromiseLike<{ data: T[] | null; error: unknown }>,
): Promise<T[]> {
  const hasil: T[] = [];
  const ukuran = 1000;
  for (let dari = 0; ; dari += ukuran) {
    const { data, error } = await ambil(dari, dari + ukuran - 1);
    if (error) throw new Error("Gagal mengambil data dari database.");
    hasil.push(...(data ?? []));
    if (!data || data.length < ukuran) return hasil;
  }
}

/** Daftar id panjang dipecah supaya URL filter `in` tidak terlalu panjang. */
async function perPotongan<T>(
  ids: string[],
  ambil: (potongan: string[]) => Promise<T[]>,
): Promise<T[]> {
  const hasil: T[] = [];
  for (let i = 0; i < ids.length; i += 100) hasil.push(...(await ambil(ids.slice(i, i + 100))));
  return hasil;
}

export async function idKuisGuru(admin: Klien, guruId: string): Promise<string[]> {
  const { data } = await admin.from("quizzes").select("id").eq("owner_id", guruId);
  return (data ?? []).map((q: { id: string }) => q.id);
}

export type StatSoal = {
  id: string;
  quizId: string;
  tipe: string;
  teks: string;
  jumlahJawaban: number;
  /** Rata-rata skor ÷ poin soal (0–1); null bila belum ada jawaban yang dinilai. */
  rasioSkor: number | null;
};

/** Soal-soal dari kuis tertentu beserta hasil analisis butirnya. */
export async function ambilStatSoal(admin: Klien, quizIds: string[]): Promise<StatSoal[]> {
  type Soal = { id: string; quiz_id: string; type: string; text: string; points: number };
  const soal = await perPotongan(quizIds, (ids) =>
    semuaHalaman<Soal>((dari, sampai) =>
      admin
        .from("questions")
        .select("id, quiz_id, type, text, points")
        .in("quiz_id", ids)
        .order("id")
        .range(dari, sampai)
    ));

  type Jawaban = { question_id: string; score: number };
  const jawaban = await perPotongan(soal.map((s) => s.id), (ids) =>
    semuaHalaman<Jawaban>((dari, sampai) =>
      admin
        .from("attempt_answers")
        .select("question_id, score")
        .in("question_id", ids)
        .not("score", "is", null)
        .order("id")
        .range(dari, sampai)
    ));

  const skorPerSoal = new Map<string, number[]>();
  for (const j of jawaban) {
    if (!skorPerSoal.has(j.question_id)) skorPerSoal.set(j.question_id, []);
    skorPerSoal.get(j.question_id)!.push(Number(j.score));
  }

  return soal.map((s) => {
    const skor = skorPerSoal.get(s.id) ?? [];
    const poin = Number(s.points);
    return {
      id: s.id,
      quizId: s.quiz_id,
      tipe: s.type,
      teks: s.text,
      jumlahJawaban: skor.length,
      rasioSkor: skor.length && poin > 0
        ? Math.min(1, skor.reduce((a, b) => a + b, 0) / skor.length / poin)
        : null,
    };
  });
}

export type PercobaanBertanda = PercobaanInfo & { ditandai_curang: boolean | null };

/** Semua percobaan yang sudah dikumpulkan di kuis-kuis milik guru. */
export async function ambilPercobaanGuru(
  admin: Klien,
  guruId: string,
): Promise<PercobaanBertanda[]> {
  const quizIds = await idKuisGuru(admin, guruId);
  return perPotongan(quizIds, (ids) =>
    semuaHalaman<PercobaanBertanda>((dari, sampai) =>
      admin
        .from("quiz_attempts")
        .select(
          "id, quiz_id, student_id, status, score, max_score, started_at, submitted_at, " +
            "violation_count, ditandai_curang",
        )
        .in("quiz_id", ids)
        .neq("status", "in_progress")
        .order("id")
        .range(dari, sampai)
    ));
}
