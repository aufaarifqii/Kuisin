// Edge Function: prediksi-ml
// Memakai model terbaru milik guru pemanggil. Tiga jenis prediksi:
//
//   { subject_id }                    -> per siswa: perkiraan nilai ujian
//                                        (regresi linear) & peluang tidak
//                                        tuntas (regresi logistik)
//   { quiz_id, jenis: "soal" }        -> per soal: tingkat kesulitan (naive bayes)
//   { quiz_id, jenis: "percobaan" }   -> per percobaan: mencurigakan atau tidak (SVM)
//
// KEAMANAN:
// - Verifikasi JWT
// - Mapel: hanya guru pengampu atau wali kelas dari kelas mapel itu
// - Kuis : hanya pembuat kuis
//
// Model yang belum bisa dilatih (data nyata belum cukup) bernilai null:
// hasilnya dikembalikan kosong beserta alasannya. Percobaan tetap dikirim
// tanpa skor supaya guru bisa menandainya — tanda itulah data latih SVM.

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

import {
  argmaks,
  KELAS_KESULITAN,
  labelKesulitan,
  MIN_JAWABAN_SOAL,
  penebakNBTeks,
  prediksiSiswa,
  skorCurang,
  susunFiturPercobaan,
  tokenSoal,
  type ModelCurang,
  type ModelNBTeks,
  type ModelSiswa,
} from "../_shared/ml.ts";
import { ambilFiturMapel, ambilPercobaanGuru, ambilStatSoal } from "../_shared/data_ml.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

type ModelV3 = {
  versi: 3;
  siswa: ModelSiswa | null;
  kesulitan: ModelNBTeks | null;
  curang: ModelCurang | null;
};
type MetrikV3 = Record<"siswa" | "kesulitan" | "curang", { alasan?: string | null }>;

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

    const body = await req.json().catch(() => ({}));
    const { subject_id, quiz_id, jenis } = body;
    if (!subject_id && !quiz_id) return errorResponse(400, "subject_id atau quiz_id diperlukan.");

    // ── 2. Izin ──────────────────────────────────────────────────
    let pemilikKuis: string | null = null;
    if (subject_id) {
      const { data: subject } = await supabaseAdmin
        .from("subjects")
        .select("id, teacher_id, classes(teacher_id)")
        .eq("id", subject_id)
        .single();
      if (!subject) return errorResponse(404, "Mata pelajaran tidak ditemukan.");

      const kelas = subject.classes as { teacher_id: string } | null;
      if (subject.teacher_id !== user.id && kelas?.teacher_id !== user.id) {
        return errorResponse(403, "Anda bukan guru pengampu atau wali kelas mapel ini.");
      }
    } else {
      if (jenis !== "soal" && jenis !== "percobaan") {
        return errorResponse(400, 'jenis harus "soal" atau "percobaan".');
      }
      const { data: kuis } = await supabaseAdmin
        .from("quizzes")
        .select("owner_id")
        .eq("id", quiz_id)
        .single();
      if (!kuis) return errorResponse(404, "Kuis tidak ditemukan.");
      if (kuis.owner_id !== user.id) return errorResponse(403, "Hanya pembuat kuis yang bisa melihat ini.");
      pemilikKuis = kuis.owner_id;
    }

    // ── 3. Model terbaru milik guru ini ──────────────────────────
    const { data: pelatihan } = await supabaseAdmin
      .from("pelatihan_ml")
      .select("id, model, metrik, kkm, dilatih_pada")
      .eq("guru_id", user.id)
      .order("dilatih_pada", { ascending: false })
      .limit(1)
      .maybeSingle();

    // Model versi lama (≤ 2) sebagian dilatih dengan data sintetis: tidak dipakai.
    const model = (pelatihan?.model as { versi?: number } | undefined)?.versi === 3
      ? pelatihan!.model as ModelV3
      : null;
    const metrik = model ? pelatihan!.metrik as MetrikV3 : null;
    const infoPelatihan = pelatihan && {
      id: pelatihan.id,
      kkm: pelatihan.kkm,
      dilatih_pada: pelatihan.dilatih_pada,
    };
    const alasanTanpaModel = (bagian: keyof MetrikV3) =>
      !pelatihan
        ? "Belum ada model. Buka Rekap → Prediksi lalu tekan Mulai."
        : !model
        ? 'Model perlu diperbarui. Buka Rekap → Prediksi lalu tekan "Perbarui tebakan".'
        : metrik?.[bagian]?.alasan ?? "Data siswa belum cukup untuk dipelajari.";

    // ── 4a. Siswa: regresi linear + regresi logistik ─────────────
    if (subject_id) {
      if (!pelatihan) return errorResponse(404, alasanTanpaModel("siswa"));
      if (!model?.siswa) {
        return successResponse({ pelatihan: infoPelatihan, siswa: [], alasan: alasanTanpaModel("siswa") });
      }
      const modelSiswa = model.siswa;
      let fitur;
      try {
        fitur = await ambilFiturMapel(supabaseAdmin, subject_id);
      } catch (err) {
        return errorResponse(500, (err as Error).message);
      }
      const perSiswa = new Map(fitur.baris.map((b) => [b.studentId, b]));

      const siswa = fitur.siswa.map((s) => {
        const b = perSiswa.get(s.id);
        const dasar = { student_id: s.id, full_name: s.nama, nilai_ujian_aktual: b?.nilaiUjian ?? null };
        // Belum ada nilai harian sama sekali -> tidak ada yang bisa dijadikan dasar.
        if (!b?.x) return { ...dasar, cukup_data: false };
        const p = prediksiSiswa(modelSiswa, b.x);
        return {
          ...dasar,
          cukup_data: true,
          fitur: b.x,
          prediksi_nilai: p.nilaiUjian,
          peluang_berisiko: p.peluangBerisiko,
        };
      });
      return successResponse({ pelatihan: infoPelatihan, siswa });
    }

    // ── 4b. Soal: naive bayes ────────────────────────────────────
    if (jenis === "soal") {
      if (!model?.kesulitan) {
        return successResponse({ pelatihan: infoPelatihan, soal: [], alasan: alasanTanpaModel("kesulitan") });
      }
      const tebak = penebakNBTeks(model.kesulitan);
      const soal = (await ambilStatSoal(supabaseAdmin, [quiz_id])).map((s) => {
        const peluang = tebak(tokenSoal(s.teks, s.tipe));
        const sudahCukup = s.jumlahJawaban >= MIN_JAWABAN_SOAL && s.rasioSkor !== null;
        return {
          question_id: s.id,
          peluang,
          tebakan: KELAS_KESULITAN[argmaks(peluang)],
          jumlah_jawaban: s.jumlahJawaban,
          rasio_skor: s.rasioSkor,
          kesulitan_asli: sudahCukup ? KELAS_KESULITAN[labelKesulitan(s.rasioSkor!)] : null,
        };
      });
      return successResponse({ pelatihan: infoPelatihan, soal });
    }

    // ── 4c. Percobaan: SVM ───────────────────────────────────────
    // Fitur "lonjakan nilai" butuh nilai siswa di kuis lain, jadi semua
    // percobaan di kuis milik guru ini ikut diambil.
    const modelCurang = model?.curang ?? null;
    const semua = await ambilPercobaanGuru(supabaseAdmin, pemilikKuis!);
    const fitur = susunFiturPercobaan(semua);
    const percobaan = semua
      .filter((p) => p.quiz_id === quiz_id && fitur.has(p.id))
      .map((p) => {
        const x = fitur.get(p.id)!;
        // Tanpa model: skor null, tetap dikirim supaya bisa ditandai guru.
        const skor = modelCurang ? skorCurang(modelCurang, x) : null;
        return {
          attempt_id: p.id,
          student_id: p.student_id,
          fitur: x,
          skor,
          perlu_dicek: skor !== null && skor >= 0,
          ditandai_curang: p.ditandai_curang,
        };
      })
      .sort((a, b) => (b.skor ?? 0) - (a.skor ?? 0));
    return successResponse({
      pelatihan: infoPelatihan,
      percobaan,
      ...(modelCurang ? {} : { alasan: alasanTanpaModel("curang") }),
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
