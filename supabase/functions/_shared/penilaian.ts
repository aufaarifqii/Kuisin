// Menilai dan menutup satu percobaan kuis dari jawaban yang sudah tersimpan.
// Dipakai bersama oleh submit-attempt (siswa menekan Kirim / waktu habis) dan
// start-attempt (percobaan lama yang waktunya sudah lewat tapi belum dikirim),
// supaya jawaban yang tersimpan sebelum batas waktu tidak pernah dibuang.

// Jawaban yang tiba sedikit setelah batas waktu tetap diterima, untuk menutupi
// jeda jaringan dan simpanan esai yang masih tertunda saat timer habis.
export const TOLERANSI_WAKTU_MS = 30_000;

export function lewatBatasWaktu(expiresAt: string | null, toleransiMs = 0): boolean {
  if (!expiresAt) return false;
  return Date.now() > new Date(expiresAt).getTime() + toleransiMs;
}

export type HasilPenilaian = {
  status: "pending_grading" | "graded";
  score: number | null;
  max_score: number;
  has_essay: boolean;
};

// deno-lint-ignore no-explicit-any
type Klien = any; // SupabaseClient dengan service_role

export async function selesaikanPercobaan(
  admin: Klien,
  attempt: { id: string; quiz_id: string },
): Promise<HasilPenilaian> {
  // ── 1. Ambil soal + jawaban siswa ───────────────────────────
  const { data: questions } = await admin
    .from("questions")
    .select("id, type, points")
    .eq("quiz_id", attempt.quiz_id);

  const { data: answers } = await admin
    .from("attempt_answers")
    .select("id, question_id, selected_option_id, essay_text")
    .eq("attempt_id", attempt.id);

  const { data: answerKeys } = await admin
    .from("question_answer_keys")
    .select("question_id, correct_option_id")
    .in(
      "question_id",
      // deno-lint-ignore no-explicit-any
      (questions ?? []).filter((q: any) => q.type === "multiple_choice").map((q: any) => q.id),
    );

  // ── 2. Nilai pilihan ganda di server ─────────────────────────
  const keyMap = new Map(
    // deno-lint-ignore no-explicit-any
    (answerKeys ?? []).map((k: any) => [k.question_id, k.correct_option_id]),
  );

  let mcScore = 0;
  let hasEssay = false;

  const answerUpdates: Promise<unknown>[] = [];

  for (const q of questions ?? []) {
    // deno-lint-ignore no-explicit-any
    const answer = (answers ?? []).find((a: any) => a.question_id === q.id);

    if (q.type === "multiple_choice") {
      const correctOptionId = keyMap.get(q.id);
      const isCorrect =
        correctOptionId && answer?.selected_option_id === correctOptionId;
      const score = isCorrect ? Number(q.points) : 0;
      mcScore += score;

      // Update skor jawaban MC
      if (answer) {
        answerUpdates.push(
          admin
            .from("attempt_answers")
            .update({ score })
            .eq("id", answer.id),
        );
      }
    } else if (q.type === "essay") {
      hasEssay = true;
    }
  }

  await Promise.all(answerUpdates);

  // ── 3. Tentukan status akhir ─────────────────────────────────
  const maxScore = (questions ?? []).reduce(
    // deno-lint-ignore no-explicit-any
    (sum: number, q: any) => sum + Number(q.points),
    0,
  );

  const finalStatus = hasEssay ? "pending_grading" : "graded";
  const finalScore = hasEssay ? null : mcScore;

  // ── 4. Update percobaan ──────────────────────────────────────
  const { error: updateError } = await admin
    .from("quiz_attempts")
    .update({
      status: finalStatus,
      submitted_at: new Date().toISOString(),
      score: finalScore,
      max_score: maxScore,
    })
    .eq("id", attempt.id)
    .eq("status", "in_progress"); // Guard: hanya update jika masih in_progress

  if (updateError) {
    console.error("Update error:", updateError);
    throw new Error("Gagal mengirim percobaan.");
  }

  return {
    status: finalStatus,
    score: finalScore,
    max_score: maxScore,
    has_essay: hasEssay,
  };
}
