// Edge Function: save-answer
// Menyimpan/memperbarui jawaban siswa untuk percobaan yang aktif.
//
// KEAMANAN:
// - Verifikasi JWT pengguna
// - Cek percobaan masih in_progress dan belum lewat batas waktu (+ toleransi)
// - Cek percobaan milik pengguna
// - Gunakan UPSERT untuk idempoten

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

import { lewatBatasWaktu, TOLERANSI_WAKTU_MS } from "../_shared/penilaian.ts";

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

    const body = await req.json();
    const { attempt_id, question_id, selected_option_id, essay_text, attachment_url } = body;

    if (!attempt_id || !question_id) {
      return errorResponse(400, "attempt_id dan question_id diperlukan.");
    }

    // ── Verifikasi percobaan milik pengguna dan masih aktif ──────
    const { data: attempt } = await supabaseAdmin
      .from("quiz_attempts")
      .select("id, student_id, status, expires_at")
      .eq("id", attempt_id)
      .single();

    if (!attempt) return errorResponse(404, "Percobaan tidak ditemukan.");
    if (attempt.student_id !== user.id) {
      return errorResponse(403, "Percobaan ini bukan milik Anda.");
    }
    if (attempt.status !== "in_progress") {
      return errorResponse(409, "Percobaan sudah dikirim atau kedaluwarsa.");
    }
    // Status dibiarkan in_progress supaya submit-attempt tetap menilai
    // jawaban yang sudah tersimpan.
    if (lewatBatasWaktu(attempt.expires_at, TOLERANSI_WAKTU_MS)) {
      return errorResponse(409, "Waktu pengerjaan kuis telah habis.");
    }

    // ── UPSERT jawaban (idempoten) ───────────────────────────────
    const { error: upsertError } = await supabaseAdmin
      .from("attempt_answers")
      .upsert(
        {
          attempt_id,
          question_id,
          selected_option_id: selected_option_id ?? null,
          essay_text: essay_text ?? null,
          attachment_url: attachment_url ?? null,
          updated_at: new Date().toISOString(),
        },
        { onConflict: "attempt_id,question_id" }
      );

    if (upsertError) {
      console.error("Upsert error:", upsertError);
      return errorResponse(500, "Gagal menyimpan jawaban.");
    }

    return successResponse({ saved: true });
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
