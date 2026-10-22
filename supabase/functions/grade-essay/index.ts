// Edge Function: grade-essay
// Guru memasukkan nilai untuk jawaban esai siswa.
//
// KEAMANAN:
// - Verifikasi JWT guru
// - Cek guru adalah pemilik kuis dari percobaan tersebut
// - Validasi rentang nilai (0 ≤ score ≤ max_points)
// - Jika semua esai sudah dinilai, hitung total dan set status 'graded'
// - Rekam graded_by dan graded_at untuk audit

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) return errorResponse(401, "Tidak ada token autentikasi.");

    const supabaseUser = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_ANON_KEY")!,
      { global: { headers: { Authorization: authHeader } } }
    );
    const { data: { user }, error: userError } = await supabaseUser.auth.getUser();
    if (userError || !user) return errorResponse(401, "Token tidak valid.");

    const supabaseAdmin = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
    );

    // ── 1. Verifikasi peran guru ─────────────────────────────────
    const { data: profile } = await supabaseAdmin
      .from("profiles")
      .select("role")
      .eq("id", user.id)
      .single();

    if (!profile || profile.role !== "teacher") {
      return errorResponse(403, "Hanya guru yang dapat menilai esai.");
    }

    const body = await req.json();
    const { answer_id, score } = body;

    if (!answer_id || score === undefined || score === null) {
      return errorResponse(400, "answer_id dan score diperlukan.");
    }
    if (typeof score !== "number" || score < 0) {
      return errorResponse(400, "Nilai harus berupa angka ≥ 0.");
    }

    // ── 2. Ambil jawaban dan validasi kepemilikan ───────────────
    const { data: answer } = await supabaseAdmin
      .from("attempt_answers")
      .select(`
        id, attempt_id, question_id, essay_text,
        quiz_attempts!inner (
          id, quiz_id, status,
          quizzes!inner (
            id, owner_id
          )
        )
      `)
      .eq("id", answer_id)
      .single();

    if (!answer) return errorResponse(404, "Jawaban tidak ditemukan.");

    const attempt = answer.quiz_attempts as {
      id: string;
      quiz_id: string;
      status: string;
      quizzes: { id: string; owner_id: string };
    };

    if (attempt.quizzes.owner_id !== user.id) {
      return errorResponse(403, "Anda tidak berwenang menilai jawaban ini.");
    }

    if (!["submitted", "pending_grading", "graded"].includes(attempt.status)) {
      return errorResponse(409, "Percobaan tidak dalam status yang dapat dinilai.");
    }

    // ── 3. Validasi skor terhadap poin maksimal soal ─────────────
    const { data: question } = await supabaseAdmin
      .from("questions")
      .select("points")
      .eq("id", answer.question_id)
      .single();

    if (!question) return errorResponse(404, "Soal tidak ditemukan.");
    if (score > Number(question.points)) {
      return errorResponse(
        400,
        `Nilai maksimal untuk soal ini adalah ${question.points}.`
      );
    }

    // ── 4. Simpan nilai ───────────────────────────────────────────
    const { error: updateError } = await supabaseAdmin
      .from("attempt_answers")
      .update({
        score,
        graded_by: user.id,
        graded_at: new Date().toISOString(),
      })
      .eq("id", answer_id);

    if (updateError) {
      console.error("Update answer error:", updateError);
      return errorResponse(500, "Gagal menyimpan nilai.");
    }

    // ── 5. Cek apakah semua esai sudah dinilai ───────────────────
    const { data: pendingEssays } = await supabaseAdmin
      .from("attempt_answers")
      .select(`
        id, score,
        questions!inner (type)
      `)
      .eq("attempt_id", attempt.id)
      .eq("questions.type", "essay")
      .is("score", null);

    const allGraded = !pendingEssays || pendingEssays.length === 0;

    if (allGraded) {
      // ── 6. Hitung total skor final ──────────────────────────────
      const { data: allAnswers } = await supabaseAdmin
        .from("attempt_answers")
        .select("score")
        .eq("attempt_id", attempt.id);

      const totalScore = (allAnswers ?? []).reduce(
        (sum, a) => sum + (Number(a.score) || 0),
        0
      );

      await supabaseAdmin
        .from("quiz_attempts")
        .update({
          status: "graded",
          score: totalScore,
        })
        .eq("id", attempt.id);
    }

    return successResponse({
      graded: true,
      all_essays_graded: allGraded,
      attempt_status: allGraded ? "graded" : "pending_grading",
    });
  } catch (err) {
    console.error("Unexpected error:", err);
    return errorResponse(500, "Terjadi kesalahan internal.");
  }
});

function errorResponse(status: number, message: string) {
  return new Response(JSON.stringify({ error: message }), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function successResponse(data: unknown) {
  return new Response(JSON.stringify(data), {
    status: 200,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}
