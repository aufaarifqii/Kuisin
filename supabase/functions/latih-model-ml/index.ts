// Edge Function: latih-model-ml
// Melatih keempat algoritma ML, masing-masing untuk kegunaannya sendiri:
//   - Regresi linear & regresi logistik -> nilai ujian & risiko tidak tuntas siswa
//   - Naive bayes                       -> tingkat kesulitan soal dari teksnya
//   - SVM                               -> percobaan kuis yang mencurigakan
// Tiap model dievaluasi pada data uji, lalu parameter dan metriknya disimpan
// bersama di satu baris pelatihan_ml.
//
// Hanya data kuis siswa sungguhan yang dipakai. Model yang datanya belum
// cukup dilewati (disimpan null beserta alasannya); model lain tetap dilatih.
//
// KEAMANAN:
// - Verifikasi JWT
// - Data nyata hanya diambil dari mapel yang diampu / kuis milik guru pemanggil
// - Hanya Edge Function ini (service_role) yang menulis pelatihan_ml
//
// Body: { kkm?: number, seed?: number }

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

import {
  type HasilLatih,
  labelKesulitan,
  latihModelCurang,
  latihModelKesulitan,
  latihModelSiswa,
  MIN_JAWABAN_SOAL,
  susunFiturPercobaan,
  tokenSoal,
  type Sampel,
  type SampelPercobaan,
  type SampelSoal,
} from "../_shared/ml.ts";
import {
  ambilFiturMapel,
  ambilPercobaanGuru,
  ambilStatSoal,
  idKuisGuru,
} from "../_shared/data_ml.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

type HasilModel<M, K> = {
  hasil: HasilLatih<M, K> | null;
  alasan: string | null;
  jumlahData: number;
};

/**
 * Latih satu model bila datanya cukup. Bila belum, kembalikan alasannya
 * supaya model lain tetap bisa dilatih dan guru tahu apa yang kurang.
 */
function latihAtauLewati<M, K>(
  jumlahData: number,
  syarat: string | null,
  latih: () => HasilLatih<M, K>,
): HasilModel<M, K> {
  if (syarat) return { hasil: null, alasan: syarat, jumlahData };
  try {
    return { hasil: latih(), alasan: null, jumlahData };
  } catch (err) {
    return { hasil: null, alasan: (err as Error).message, jumlahData };
  }
}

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

    // ── 2. Parameter ─────────────────────────────────────────────
    const body = await req.json().catch(() => ({}));
    const kkm = Number(body.kkm ?? 75);
    const seed = Number.isInteger(body.seed) ? body.seed : 42;

    if (!(kkm > 0 && kkm <= 100)) return errorResponse(400, "KKM harus 1–100.");

    // ── 3. Kumpulkan data siswa sungguhan ────────────────────────
    const siswaNyata: Sampel[] = [];
    const soalNyata: SampelSoal[] = [];
    const percobaanNyata: SampelPercobaan[] = [];

    // Siswa: punya nilai harian DAN nilai ujian (jawaban yang benar).
    const { data: mapel } = await supabaseAdmin
      .from("subjects")
      .select("id")
      .eq("teacher_id", user.id);
    for (const m of mapel ?? []) {
      const { baris } = await ambilFiturMapel(supabaseAdmin, m.id);
      for (const b of baris) {
        if (b.x && b.nilaiUjian !== null) siswaNyata.push({ x: b.x, nilaiUjian: b.nilaiUjian });
      }
    }

    // Soal: sudah cukup dijawab sehingga tingkat kesulitannya diketahui.
    const quizIds = await idKuisGuru(supabaseAdmin, user.id);
    for (const s of await ambilStatSoal(supabaseAdmin, quizIds)) {
      if (s.jumlahJawaban >= MIN_JAWABAN_SOAL && s.rasioSkor !== null) {
        soalNyata.push({ token: tokenSoal(s.teks, s.tipe), label: labelKesulitan(s.rasioSkor) });
      }
    }

    // Percobaan: sudah ditandai guru sebagai curang atau wajar.
    const percobaan = await ambilPercobaanGuru(supabaseAdmin, user.id);
    const fitur = susunFiturPercobaan(percobaan);
    for (const p of percobaan) {
      const x = fitur.get(p.id);
      if (x && p.ditandai_curang !== null) {
        percobaanNyata.push({ x, curang: p.ditandai_curang ? 1 : 0 });
      }
    }

    // ── 4. Latih & evaluasi tiap model ───────────────────────────
    const siswa = latihAtauLewati(
      siswaNyata.length,
      siswaNyata.length < 10
        ? `Baru ${siswaNyata.length} siswa yang punya nilai harian sekaligus nilai ` +
          "UTS/UAS. Minimal 10 siswa."
        : null,
      () => latihModelSiswa(siswaNyata, kkm, seed),
    );

    const kelasSoal = new Set(soalNyata.map((s) => s.label)).size;
    const kesulitan = latihAtauLewati(
      soalNyata.length,
      soalNyata.length < 15
        ? `Baru ${soalNyata.length} soal yang sudah dijawab minimal ` +
          `${MIN_JAWABAN_SOAL} siswa. Minimal 15 soal.`
        : kelasSoal < 2
        ? "Semua soal yang sudah dijawab tingkat kesulitannya sama. " +
          "Butuh soal dari minimal dua tingkat (mudah/sedang/sulit)."
        : null,
      () => latihModelKesulitan(soalNyata, seed),
    );

    const jumlahCurang = percobaanNyata.filter((p) => p.curang === 1).length;
    const jumlahWajar = percobaanNyata.length - jumlahCurang;
    const curang = latihAtauLewati(
      percobaanNyata.length,
      percobaanNyata.length < 15 || jumlahCurang < 2 || jumlahWajar < 2
        ? `Baru ${percobaanNyata.length} percobaan yang ditandai guru ` +
          `(${jumlahCurang} curang, ${jumlahWajar} wajar). Minimal 15, ` +
          "dengan sedikitnya 2 curang dan 2 wajar."
        : null,
      () => latihModelCurang(percobaanNyata, seed),
    );

    if (!siswa.hasil && !kesulitan.hasil && !curang.hasil) {
      return errorResponse(
        422,
        "Data siswa belum cukup untuk dipelajari.\n" +
          `• Perkiraan nilai: ${siswa.alasan}\n` +
          `• Kesulitan soal: ${kesulitan.alasan}\n` +
          `• Percobaan mencurigakan: ${curang.alasan}`,
      );
    }

    const info = <M, K>(r: HasilModel<M, K>) =>
      r.hasil
        ? {
          ...r.hasil.metrik,
          jumlahData: r.jumlahData,
          jumlahLatih: r.hasil.jumlahLatih,
          jumlahUji: r.hasil.jumlahUji,
        }
        : { alasan: r.alasan, jumlahData: r.jumlahData };

    // versi 3: hanya data nyata; model yang datanya belum cukup bernilai null.
    const model = {
      versi: 3,
      siswa: siswa.hasil?.model ?? null,
      kesulitan: kesulitan.hasil?.model ?? null,
      curang: curang.hasil?.model ?? null,
    };
    const metrik = {
      versi: 3,
      siswa: info(siswa),
      kesulitan: info(kesulitan),
      curang: info(curang),
    };

    // ── 5. Simpan ────────────────────────────────────────────────
    // Kolom jumlah_* menggambarkan model siswa; jumlah data model soal &
    // percobaan ada di dalam metrik.
    const baris = {
      guru_id: user.id,
      sumber_data: "nyata",
      kkm,
      seed,
      jumlah_nyata: siswaNyata.length,
      jumlah_sintetis: 0,
      jumlah_latih: siswa.hasil?.jumlahLatih ?? 0,
      jumlah_uji: siswa.hasil?.jumlahUji ?? 0,
      model,
      metrik,
    };
    const { data: simpan, error: simpanError } = await supabaseAdmin
      .from("pelatihan_ml")
      .insert(baris)
      .select("id, dilatih_pada")
      .single();

    if (simpanError || !simpan) {
      console.error("Simpan pelatihan error:", simpanError);
      return errorResponse(500, "Gagal menyimpan hasil pelatihan.");
    }

    const { guru_id: _, ...tanpaGuru } = baris;
    return successResponse({ id: simpan.id, dilatih_pada: simpan.dilatih_pada, ...tanpaGuru });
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
