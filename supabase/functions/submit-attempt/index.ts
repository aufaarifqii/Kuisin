// Edge Function: submit-attempt
// Mengirimkan percobaan kuis siswa.
//
// KEAMANAN:
// - Verifikasi JWT
// - Cek percobaan milik pengguna dan masih in_progress
// - Nilai pilihan ganda di server menggunakan kunci jawaban privat
// - Jika ada esai, status -> pending_grading
// - Idempoten: jika sudah submitted/graded, kembalikan data yang ada
// - Lewat batas waktu tetap dinilai dari jawaban yang sudah tersimpan

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

import { selesaikanPercobaan } from "../_shared/penilaian.ts";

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
    const { attempt_id } = body;
    if (!attempt_id) return errorResponse(400, "attempt_id diperlukan.");

    // ── 1. Cek percobaan ─────────────────────────────────────────
    const { data: attempt } = await supabaseAdmin
      .from("quiz_attempts")
      .select("id, student_id, quiz_id, status, expires_at")
      .eq("id", attempt_id)
      .single();

    if (!attempt) return errorResponse(404, "Percobaan tidak ditemukan.");
    if (attempt.student_id !== user.id) {
      return errorResponse(403, "Percobaan ini bukan milik Anda.");
    }

    // Idempoten: sudah submitted/graded
    if (["submitted", "pending_grading", "graded"].includes(attempt.status)) {
      return successResponse({ status: attempt.status, already_submitted: true });
    }

    if (attempt.status === "expired") {
      return errorResponse(409, "Percobaan ini sudah kedaluwarsa.");
    }

    // Waktu yang sudah lewat tidak membuat jawaban dibuang: save-answer
    // menolak jawaban baru setelah batas waktu, jadi yang dinilai di sini
    // hanya jawaban yang tersimpan tepat waktu.
    try {
      return successResponse(await selesaikanPercobaan(supabaseAdmin, attempt));
    } catch (err) {
      return errorResponse(500, (err as Error).message);
    }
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
