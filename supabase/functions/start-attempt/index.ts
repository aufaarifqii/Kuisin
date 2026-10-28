// Edge Function: start-attempt
// Dijalankan di Supabase Edge Functions (Deno runtime)
// Menggunakan service_role untuk bypass RLS saat membuat percobaan baru.
//
// KEAMANAN:
// - Verifikasi JWT pengguna (Supabase otomatis inject Authorization header)
// - Validasi: kuis published, akses (kode/kelas), batas percobaan, kuis tidak terkunci
// - Buat record quiz_attempts baru jika semua validasi lulus
// - Return: attempt_id dan data attempt

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

import {
  lewatBatasWaktu,
  selesaikanPercobaan,
  TOLERANSI_WAKTU_MS,
} from "../_shared/penilaian.ts";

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
    // ── 1. Verifikasi pengguna via JWT ──────────────────────────
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return errorResponse(401, "Tidak ada token autentikasi.");
    }

    // Client dengan anon key — untuk verifikasi JWT pengguna
    const supabaseUser = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_ANON_KEY")!,
      { global: { headers: { Authorization: authHeader } } }
    );

    const { data: { user }, error: userError } = await supabaseUser.auth.getUser();
    if (userError || !user) {
      return errorResponse(401, "Token tidak valid atau sesi telah berakhir.");
    }

    // ── 2. Client dengan service_role untuk operasi backend ─────
    const supabaseAdmin = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!  // HANYA di server!
    );

    // ── 3. Validasi peran: hanya siswa yang boleh memulai percobaan
    const { data: profile, error: profileError } = await supabaseAdmin
      .from("profiles")
      .select("role")
      .eq("id", user.id)
      .single();

    if (profileError || !profile) {
      return errorResponse(403, "Profil pengguna tidak ditemukan.");
    }
    if (profile.role !== "student") {
      return errorResponse(403, "Hanya siswa yang dapat memulai percobaan.");
    }

    // ── 4. Ambil body request ────────────────────────────────────
    const body = await req.json();
    const { quiz_id, access_code } = body;

    if (!quiz_id) {
      return errorResponse(400, "quiz_id diperlukan.");
    }

    // ── 5. Cek kuis: harus published ────────────────────────────
    const { data: quiz, error: quizError } = await supabaseAdmin
      .from("quizzes")
      .select("id, status, access_method, access_code, time_limit_minutes, max_attempts, tampilkan_pembahasan")
      .eq("id", quiz_id)
      .single();

    if (quizError || !quiz) {
      return errorResponse(404, "Kuis tidak ditemukan.");
    }
    if (quiz.status !== "published") {
      return errorResponse(403, "Kuis belum dipublikasikan atau sudah ditutup.");
    }

    // ── 6. Validasi metode akses ─────────────────────────────────
    const accessGranted = await checkAccess(supabaseAdmin, quiz, user.id, access_code);
    if (!accessGranted) {
      return errorResponse(403, "Kode akses tidak valid atau Anda tidak terdaftar di kelas yang berhak.");
    }

    // ── 7. Cek apakah ada percobaan in_progress yang masih aktif ─
    const { data: activeAttempt } = await supabaseAdmin
      .from("quiz_attempts")
      .select("id, quiz_id, expires_at")
      .eq("quiz_id", quiz_id)
      .eq("student_id", user.id)
      .eq("status", "in_progress")
      .maybeSingle();

    if (activeAttempt) {
      if (lewatBatasWaktu(activeAttempt.expires_at, TOLERANSI_WAKTU_MS)) {
        // Waktunya habis tanpa dikirim — nilai dari jawaban yang tersimpan.
        // Percobaan ini tetap terhitung, jadi siswa tidak bisa melihat soal
        // lalu membiarkan waktunya habis untuk mengulang.
        await selesaikanPercobaan(supabaseAdmin, activeAttempt);
      } else {
        // Masih aktif — kembalikan attempt yang ada
        return successResponse({ attempt_id: activeAttempt.id, resumed: true });
      }
    }

    // ── 7b. Pembahasan sudah dibuka guru → tidak ada percobaan baru ─
    // Siswa sudah bisa melihat kunci & pembahasan, jadi mengulang kuis
    // tidak lagi mengukur apa-apa. Percobaan aktif di atas tetap boleh
    // dilanjutkan (dan selama itu pembahasan tertutup untuknya).
    if (quiz.tampilkan_pembahasan) {
      return errorResponse(
        403,
        "Pembahasan kuis ini sudah dibuka guru, jadi kuis tidak bisa dikerjakan lagi.",
      );
    }

    // ── 8. Cek batas percobaan ───────────────────────────────────
    const { count: attemptCount } = await supabaseAdmin
      .from("quiz_attempts")
      .select("id", { count: "exact", head: true })
      .eq("quiz_id", quiz_id)
      .eq("student_id", user.id)
      .neq("status", "expired");  // expired (data lama) tidak dihitung

    if ((attemptCount ?? 0) >= quiz.max_attempts) {
      return errorResponse(403, "Anda telah mencapai batas percobaan untuk kuis ini.");
    }

    // ── 9. Hitung nomor percobaan baru ───────────────────────────
    const { count: totalCount } = await supabaseAdmin
      .from("quiz_attempts")
      .select("id", { count: "exact", head: true })
      .eq("quiz_id", quiz_id)
      .eq("student_id", user.id);

    const newAttemptNumber = (totalCount ?? 0) + 1;

    // ── 10. Hitung expires_at ────────────────────────────────────
    let expiresAt: string | null = null;
    if (quiz.time_limit_minutes) {
      const expiry = new Date();
      expiry.setMinutes(expiry.getMinutes() + quiz.time_limit_minutes);
      expiresAt = expiry.toISOString();
    }

    // ── 11. Buat percobaan baru ──────────────────────────────────
    const { data: newAttempt, error: insertError } = await supabaseAdmin
      .from("quiz_attempts")
      .insert({
        quiz_id,
        student_id: user.id,
        attempt_number: newAttemptNumber,
        status: "in_progress",
        expires_at: expiresAt,
      })
      .select("id, attempt_number, started_at, expires_at, status")
      .single();

    if (insertError || !newAttempt) {
      console.error("Error creating attempt:", insertError);
      return errorResponse(500, "Gagal memulai percobaan. Silakan coba lagi.");
    }

    return successResponse({ ...newAttempt, resumed: false });

  } catch (err) {
    console.error("Unexpected error:", err);
    return errorResponse(500, "Terjadi kesalahan internal.");
  }
});

// ── Helper: cek akses kuis ────────────────────────────────────
async function checkAccess(
  supabase: ReturnType<typeof createClient>,
  quiz: { id: string; access_method: string; access_code: string | null },
  userId: string,
  providedCode?: string
): Promise<boolean> {
  if (quiz.access_method === "code" || quiz.access_method === "both") {
    if (quiz.access_code && providedCode === quiz.access_code) {
      return true;
    }
  }

  if (quiz.access_method === "class" || quiz.access_method === "both") {
    const { count } = await supabase
      .from("quiz_subjects")
      .select("id, subjects!inner(class_id)", { count: "exact", head: true })
      .eq("quiz_id", quiz.id)
      .in(
        "subjects.class_id",
        (
          await supabase
            .from("class_members")
            .select("class_id")
            .eq("student_id", userId)
        ).data?.map((m: { class_id: string }) => m.class_id) ?? []
      );

    if ((count ?? 0) > 0) return true;
  }

  return false;
}

// ── Helper functions ──────────────────────────────────────────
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
