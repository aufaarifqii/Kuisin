// Edge Function: kirim-rekap-mapel
// Mengirim rekap nilai mapel ke wali kelas (REKAP.md bagian 6.2).
//
// KEAMANAN:
// - Verifikasi JWT
// - Hanya guru pengampu mapel yang boleh mengirim
// - Idempoten: jika sudah 'dikirim', kembalikan sukses tanpa mengirim ulang
//   dan tanpa membuat notifikasi baru
//
// Setelah status menjadi 'dikirim', trigger database mengunci isi rekap —
// nilai tidak bisa diubah lagi oleh siapa pun, termasuk service role.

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
    // ── 1. Autentikasi ───────────────────────────────────────────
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
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!  // HANYA di server!
    );

    // ── 2. Ambil body request ────────────────────────────────────
    const body = await req.json();
    const { rekap_id } = body;
    if (!rekap_id) return errorResponse(400, "rekap_id diperlukan.");

    // ── 3. Ambil rekap beserta mapel, kelas, dan wali kelasnya ───
    const { data: rekap, error: rekapError } = await supabaseAdmin
      .from("rekap_mapel")
      .select("id, status, subject_id, subjects(id, name, class_id, teacher_id)")
      .eq("id", rekap_id)
      .single();

    if (rekapError || !rekap) return errorResponse(404, "Rekap tidak ditemukan.");

    const subject = rekap.subjects as unknown as {
      id: string; name: string; class_id: string; teacher_id: string;
    } | null;
    if (!subject) return errorResponse(404, "Mata pelajaran rekap ini tidak ditemukan.");

    // ── 4. Validasi peran: harus guru pengampu mapel ─────────────
    if (subject.teacher_id !== user.id) {
      return errorResponse(403, "Hanya guru pengampu mapel ini yang bisa mengirim rekap.");
    }

    const { data: kelas, error: kelasError } = await supabaseAdmin
      .from("classes")
      .select("id, name, teacher_id, tahun_ajaran, semester")
      .eq("id", subject.class_id)
      .single();

    if (kelasError || !kelas) return errorResponse(404, "Kelas tidak ditemukan.");

    // ── 5. Idempoten: sudah dikirim -> sukses tanpa efek samping ─
    if (rekap.status === "dikirim") {
      return successResponse({
        rekap_id: rekap.id,
        status: "dikirim",
        sudah_dikirim_sebelumnya: true,
        wali_kelas_id: kelas.teacher_id,
      });
    }

    // ── 6. Pastikan rekap tidak kosong sebelum dikirim ───────────
    const { count: jumlahBaris } = await supabaseAdmin
      .from("rekap_mapel_detail")
      .select("student_id", { count: "exact", head: true })
      .eq("rekap_id", rekap.id);

    if (!jumlahBaris) {
      return errorResponse(
        400,
        "Rekap masih kosong. Jalankan 'Generate rekap' dulu sebelum mengirim."
      );
    }

    // ── 7. Ubah status ke 'dikirim' ──────────────────────────────
    // Guard .eq("status", "draft"): kalau ada dua permintaan bersamaan,
    // hanya satu yang berhasil mengubah baris.
    const { data: terkirim, error: updateError } = await supabaseAdmin
      .from("rekap_mapel")
      .update({ status: "dikirim", dikirim_pada: new Date().toISOString() })
      .eq("id", rekap.id)
      .eq("status", "draft")
      .select("id");

    if (updateError) {
      console.error("Update status error:", updateError);
      return errorResponse(500, "Gagal mengirim rekap.");
    }

    if (!terkirim || terkirim.length === 0) {
      // Permintaan lain sudah mengirimnya lebih dulu — tetap sukses.
      return successResponse({
        rekap_id: rekap.id,
        status: "dikirim",
        sudah_dikirim_sebelumnya: true,
        wali_kelas_id: kelas.teacher_id,
      });
    }

    // ── 8. Notifikasi untuk wali kelas ───────────────────────────
    // Wali kelas yang sekaligus guru pengampu tidak perlu diberi tahu.
    let notifikasiDibuat = false;

    if (kelas.teacher_id !== user.id) {
      const { data: guru } = await supabaseAdmin
        .from("profiles")
        .select("full_name")
        .eq("id", user.id)
        .single();

      const { error: notifError } = await supabaseAdmin
        .from("notifikasi")
        .insert({
          user_id: kelas.teacher_id,
          judul: `Rekap nilai ${subject.name} sudah dikirim`,
          isi: `${guru?.full_name ?? "Guru mapel"} mengirim rekap nilai ${subject.name} ` +
               `untuk kelas ${kelas.name} (${kelas.tahun_ajaran} ${kelas.semester}).`,
          rekap_mapel_id: rekap.id,
        });

      // Kode 23505 = notifikasi untuk rekap ini sudah pernah dibuat.
      // Bukan kegagalan: pengiriman tetap sah.
      if (notifError && notifError.code !== "23505") {
        console.error("Insert notifikasi error:", notifError);
      } else {
        notifikasiDibuat = !notifError;
      }
    }

    return successResponse({
      rekap_id: rekap.id,
      status: "dikirim",
      sudah_dikirim_sebelumnya: false,
      wali_kelas_id: kelas.teacher_id,
      notifikasi_dibuat: notifikasiDibuat,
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
