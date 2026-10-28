// Edge Function: generate-quiz
// Membuat soal kuis dengan Google Gemini.
//
// Aplikasi memanggil fungsi ini BERTAHAP untuk jumlah soal yang banyak
// (maks. UKURAN_TAHAP soal per panggilan) dan mengirim soal yang sudah
// jadi lewat `hindari`, supaya tahap berikutnya tidak mengulangnya.
// Satu panggilan besar berisiko melewati batas waktu Edge Function dan
// keluaran JSON-nya terpotong.
//
// Secrets:
//   GEMINI_API_KEY          wajib
//   GEMINI_MODEL            opsional, model utama (bawaan: gemini-3.1-flash-lite)
//   GEMINI_MODEL_CADANGAN   opsional, dipakai bila model utama terus sibuk atau
//                           tidak tersedia untuk key ini
//
// Jangan pakai model yang "berpikir" lama (mis. gemini-3.8-flash): 20 soal
// memakan >150 detik dan Supabase memutus fungsinya (HTTP 546).

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const UKURAN_TAHAP = 20;
const MODEL_BAWAAN = "gemini-3.1-flash-lite";

// Supabase memutus Edge Function di 150 detik tanpa pesan yang jelas.
// Hentikan sendiri lebih awal supaya guru dapat pesan yang bisa dipahami.
const BATAS_WAKTU_MS = 110_000;

// Jeda sebelum mencoba ulang saat Gemini sibuk. Totalnya dijaga kecil
// supaya masih jauh di bawah batas waktu Edge Function.
const JEDA_ULANG_MS = [2000, 5000];

type Lampiran = { base64_data?: string; mime_type?: string };

type HasilGemini =
  | { ok: true; teks: string }
  | { ok: false; status: number; detail: string };

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    // ── 1. Autentikasi ───────────────────────────────────────────
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) return jsonError(401, "Unauthorized: Token tidak ditemukan");

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_ANON_KEY") ?? "",
      { global: { headers: { Authorization: authHeader } } }
    );
    const { data: { user }, error: authError } = await supabase.auth.getUser();
    if (authError || !user) return jsonError(401, "Unauthorized: Token JWT tidak valid");

    // ── 2. Parameter ─────────────────────────────────────────────
    const body = await req.json();
    const { topic, difficulty, include_multiple_choice, include_essay } = body;
    const total = Math.min(Number(body.total) || 0, UKURAN_TAHAP);

    if (!topic || !difficulty || total < 1) {
      return jsonError(400, "Bad Request: Parameter topic, difficulty, dan total diwajibkan");
    }

    const typesAllowed: string[] = [];
    if (include_multiple_choice) typesAllowed.push("Pilihan Ganda");
    if (include_essay) typesAllowed.push("Esai");
    if (typesAllowed.length === 0) {
      return jsonError(400, "Bad Request: Harus memilih setidaknya satu tipe soal");
    }

    // Soal yang sudah dibuat di tahap sebelumnya (dipotong agar prompt tetap ringkas).
    const hindari: string[] = Array.isArray(body.hindari)
      ? body.hindari
          .filter((s: unknown) => typeof s === "string" && s.trim())
          .slice(-80)
          .map((s: string) => s.trim().slice(0, 160))
      : [];

    // ── 3. API key dari Supabase Secrets (bukan dari database/aplikasi) ──
    const geminiApiKey = (Deno.env.get("GEMINI_API_KEY") || "")
      .replace(/^</, "").replace(/>$/, "").trim();
    if (!geminiApiKey) {
      return jsonError(500, "Server Error: GEMINI_API_KEY belum dikonfigurasi di Supabase Secrets");
    }

    // ── 4. Susun prompt & lampiran ───────────────────────────────
    const lampiran: Lampiran[] = Array.isArray(body.attachments)
      ? body.attachments
      : (body.attachment ? [body.attachment] : []);
    const lampiranSah = lampiran.filter((a) => a?.base64_data && a?.mime_type);

    const prompt = susunPrompt({
      topic,
      difficulty,
      total,
      typesAllowed,
      adaLampiran: lampiranSah.length > 0,
      hindari,
    });

    const parts: unknown[] = [{ text: prompt }];
    for (const a of lampiranSah) {
      parts.push({ inlineData: { data: a.base64_data, mimeType: a.mime_type } });
    }

    // ── 5. Panggil Gemini, coba ulang bila sedang sibuk ──────────
    const modelUtama = Deno.env.get("GEMINI_MODEL")?.trim() || MODEL_BAWAAN;
    const cadanganEnv = Deno.env.get("GEMINI_MODEL_CADANGAN")?.trim();
    const modelCadangan = cadanganEnv && cadanganEnv !== modelUtama ? cadanganEnv : undefined;
    const tenggat = Date.now() + BATAS_WAKTU_MS;

    // Bila ada cadangan, model utama cukup dicoba sekali: saat Google
    // "high demand", tiap penolakan memakan ±10 detik dan lonjakannya
    // bertahan beberapa menit, jadi mengulang hanya membuang waktu.
    let hasil = modelCadangan
      ? await panggilGemini(modelUtama, parts, geminiApiKey, tenggat)
      : await panggilDenganUlang(modelUtama, parts, geminiApiKey, tenggat);
    // 403/404: model tidak tersedia untuk key ini, cadangan mungkin bisa.
    const perluCadangan = bisaDiulang(hasil.status) || hasil.status === 403 || hasil.status === 404;
    if (!hasil.ok && perluCadangan && modelCadangan) {
      console.warn(`Model ${modelUtama} gagal (${hasil.status}), beralih ke ${modelCadangan}`);
      hasil = await panggilDenganUlang(modelCadangan, parts, geminiApiKey, tenggat);
    }

    if (!hasil.ok) {
      console.error(`Gemini gagal (${hasil.status}):`, hasil.detail);
      return pesanGagalGemini(hasil.status);
    }

    // ── 6. Baca keluaran JSON ────────────────────────────────────
    const questions = bacaSoal(hasil.teks);
    if (questions === null) {
      console.error("Keluaran Gemini bukan JSON yang valid:", hasil.teks.slice(0, 500));
      return jsonError(502, "AI mengirim jawaban yang tidak bisa dibaca. Silakan coba lagi.", {
        kode: "ai_format",
        bisa_diulang: true,
      });
    }

    return new Response(JSON.stringify({ questions }), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (err) {
    console.error("Unexpected Edge Function Error:", err);
    return jsonError(500, "Terjadi kesalahan internal saat membuat soal.");
  }
});

// ── Prompt ─────────────────────────────────────────────────────────

function susunPrompt(o: {
  topic: string;
  difficulty: string;
  total: number;
  typesAllowed: string[];
  adaLampiran: boolean;
  hindari: string[];
}): string {
  // Aturan soal dokumen hanya dipakai bila memang ada lampiran. Tanpa
  // lampiran, aturan itu membingungkan AI (menyuruhnya mencari dokumen
  // yang tidak ada) dan justru memancing jawaban mengarang.
  const aturanSumber = o.adaLampiran
    ? `1. PERIKSA DENGAN TELITI seluruh gambar atau dokumen yang dilampirkan. Buat soal HANYA dari isi lampiran tersebut, dipandu oleh arahan guru di atas.
2. DILARANG mengarang fakta yang tidak ada di lampiran.`
    : `1. Tidak ada dokumen terlampir. Buat soal dari pengetahuan yang akurat dan sesuai kurikulum sekolah di Indonesia untuk topik/arahan di atas.
2. Jika arahan guru masih umum (misalnya hanya menyebut nama mata pelajaran), pilih materi yang lazim diajarkan di sekolah dan variasikan subtopiknya.
3. Pastikan setiap kunci jawaban benar. Untuk soal hitungan, periksa ulang perhitungannya.`;

  const aturanHindari = o.hindari.length
    ? `\nSoal berikut SUDAH dibuat sebelumnya. JANGAN membuat soal yang sama atau sangat mirip dengannya:\n${
        o.hindari.map((s) => `- ${s}`).join("\n")
      }\n`
    : "";

  return `Anda adalah asisten pembuat kuis edukasi berbahasa Indonesia untuk guru sekolah.
Tugas Anda: buat TEPAT ${o.total} butir soal kuis berdasarkan materi/arahan guru berikut:
"""
${o.topic}
"""

ATURAN SUMBER MATERI:
${aturanSumber}

ATURAN UMUM:
- DILARANG membuat soal yang duplikat.
- DILARANG membuat opsi jawaban yang duplikat dalam satu soal.
- RUMUS ditulis dengan LaTeX di antara tanda dolar, misalnya $\\frac{2}{3} \\times \\pi r^{3}$. Aplikasi menggambarnya seperti di buku pelajaran.
  * Pakai LaTeX untuk pecahan (\\frac), pangkat (^{}), indeks (_{}), akar (\\sqrt), Σ (\\sum), limit (\\lim), integral, vektor, dan simbol Yunani.
  * Kali pakai \\times, bukan *. DILARANG menulis rumus di luar $...$ dengan * atau ^.
  * KIMIA pakai \\ce di dalam $...$: $\\ce{H2SO4}$, $\\ce{SO4^2-}$, $\\ce{Cu^2+}$, $\\ce{NaCl(aq)}$, $\\ce{CuSO4.5H2O}$,
    reaksi $\\ce{N2 + 3H2 <=> 2NH3}$, $\\ce{CaCO3 ->[\\Delta] CaO + CO2 ^}$ (^ = gas, v = endapan).
  * SATUAN fisika pakai \\mathrm: $9{,}8\\,\\mathrm{m/s^{2}}$, $5\\,\\Omega$, $25\\,^{\\circ}\\mathrm{C}$.
  * Desimal pakai koma: $3{,}14$. Ribuan pakai titik: 19.404.
  * Angka atau satuan biasa tanpa operasi tidak perlu LaTeX: "60 cara", "12 m/s".
  * Di dalam JSON, setiap garis miring terbalik LaTeX WAJIB ditulis ganda: "\\\\frac", "\\\\times".
  * Opsi jawaban juga boleh LaTeX. "correct_answer" tetap harus sama persis dengan salah satu opsi.
  * Contoh: "Berapakah nilai $_{4}C_{2} \\times {}_{5}C_{2}$?" dengan opsi "$60$", "$30$", ...
- "explanation" adalah pembahasan yang akan dibaca SISWA setelah kuis, 2–4 kalimat, bahasa ramah siswa:
  * Pilihan ganda: jelaskan langkah/alasan kenapa kunci benar, lalu sebut satu kekeliruan umum yang membuat siswa memilih pengecoh.
  * Esai: tulis poin-poin jawaban yang diharapkan.
  * Jangan hanya mengulang kunci jawaban ("Jawabannya A karena A benar" DILARANG).
- "topic" adalah nama sub-bab materi soal itu, 1–4 kata, tanpa LaTeX, mis. "Pecahan Senilai", "Hukum Newton II", "Stoikiometri".
  * Pakai nama sub-bab yang lazim di buku pelajaran, dan nama yang PERSIS SAMA untuk soal-soal dengan sub-bab yang sama, karena guru memakainya untuk melihat penguasaan kelas per topik.
- "level" adalah level kognitif (angka): 1 = Pemahaman (mengingat/memahami konsep), 2 = Penerapan (memakai rumus/konsep pada soal rutin), 3 = Penalaran (menganalisis, membandingkan, menyimpulkan, soal tidak rutin).
  * Sesuaikan sebaran level dengan tingkat kesulitan yang diminta.
${aturanHindari}
Ketentuan Tipe Soal:
- Tingkat Kesulitan: ${o.difficulty}
- Tipe Soal yang Harus Anda Buat: HANYA ${o.typesAllowed.join(" dan ")}
- JIKA hanya "Pilihan Ganda" yang diizinkan, SEMUA ${o.total} soal WAJIB bertipe "multiple_choice".
- JIKA hanya "Esai" yang diizinkan, SEMUA ${o.total} soal WAJIB bertipe "essay".
- JIKA keduanya diizinkan, buat kombinasi proporsional.

Struktur Pilihan Ganda (multiple_choice):
- Tepat 4 opsi jawaban unik, tanpa awalan "A.", "B.", "C.", atau "D.".
- "correct_answer" harus sama persis dengan salah satu opsi.

Format Output WAJIB berupa JSON Array murni tanpa awalan/akhiran markdown dengan skema:
[
  {
    "type": "multiple_choice",
    "question": "Pertanyaan pilihan ganda di sini...",
    "options": ["Opsi Unik 1", "Opsi Unik 2", "Opsi Unik 3", "Opsi Unik 4"],
    "correct_answer": "Opsi Unik 1",
    "explanation": "Penjelasan di sini...",
    "topic": "Nama Sub-bab",
    "level": 2
  },
  {
    "type": "essay",
    "question": "Pertanyaan esai di sini...",
    "options": [],
    "correct_answer": "",
    "explanation": "Penjelasan/kunci jawaban esai...",
    "topic": "Nama Sub-bab",
    "level": 3
  }
]`;
}

// ── Pemanggilan Gemini ─────────────────────────────────────────────

/** 429 = batas laju, 500/503 = server Google sibuk/bermasalah, 504 = kehabisan waktu. */
function bisaDiulang(status: number): boolean {
  return status === 429 || status === 500 || status === 503 || status === 504;
}

/** Sisa waktu minimum agar satu panggilan Gemini masih masuk akal dicoba. */
const SISA_MINIMUM_MS = 15_000;

// Tanpa batas, model Gemini 3 berpikir sepanjang bawaannya (model cadangan
// paling lama) sebelum menulis soal. "low" masih cukup untuk memeriksa
// kunci jawaban hitungan, tapi jauh lebih cepat.
const TINGKAT_BERPIKIR = "low";

async function panggilGemini(
  model: string,
  parts: unknown[],
  apiKey: string,
  tenggat: number,
  batasiBerpikir = true,
): Promise<HasilGemini> {
  let res: Response;
  try {
    res = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`,
      {
        method: "POST",
        // Kunci lewat header, bukan query string, supaya tidak ikut tercatat di log URL.
        headers: { "Content-Type": "application/json", "x-goog-api-key": apiKey },
        body: JSON.stringify({
          contents: [{ parts }],
          generationConfig: {
            responseMimeType: "application/json",
            temperature: 0.1, // kecil agar tidak berhalusinasi
            ...(batasiBerpikir
              ? { thinkingConfig: { thinkingLevel: TINGKAT_BERPIKIR } }
              : {}),
          },
        }),
        signal: AbortSignal.timeout(Math.max(1, tenggat - Date.now())),
      },
    );
  } catch (err) {
    if (err instanceof DOMException && err.name === "TimeoutError") {
      return { ok: false, status: 504, detail: `${model} melewati batas waktu` };
    }
    // Gangguan jaringan ke Google: perlakukan seperti server sibuk.
    return { ok: false, status: 503, detail: String(err) };
  }

  if (!res.ok) {
    const detail = await res.text();
    // Model yang tidak mengenal thinkingLevel (mis. seri 2.x) menolak dengan
    // 400. Ulangi tanpa pengaturan itu daripada gagal membuat soal.
    if (res.status === 400 && batasiBerpikir && /think/i.test(detail)) {
      console.warn(`${model} menolak thinkingConfig, diulang tanpa batas berpikir`);
      return panggilGemini(model, parts, apiKey, tenggat, false);
    }
    return { ok: false, status: res.status, detail };
  }

  const data = await res.json();
  const kandidat = data?.candidates?.[0];
  const teks = kandidat?.content?.parts?.map((p: { text?: string }) => p.text ?? "").join("") ?? "";

  if (!teks) {
    // Tidak ada teks: biasanya diblokir filter keamanan Gemini.
    const alasan = kandidat?.finishReason ?? data?.promptFeedback?.blockReason ?? "tanpa alasan";
    return { ok: false, status: 422, detail: `Keluaran kosong (${alasan})` };
  }
  return { ok: true, teks };
}

async function panggilDenganUlang(
  model: string,
  parts: unknown[],
  apiKey: string,
  tenggat: number,
): Promise<HasilGemini> {
  if (tenggat - Date.now() < SISA_MINIMUM_MS) {
    return { ok: false, status: 504, detail: "waktu habis sebelum mencoba " + model };
  }
  let hasil = await panggilGemini(model, parts, apiKey, tenggat);
  for (const jeda of JEDA_ULANG_MS) {
    if (hasil.ok || !bisaDiulang(hasil.status)) break;
    // Model yang sudah kehabisan waktu tidak akan lebih cepat bila diulang.
    if (hasil.status === 504 || tenggat - Date.now() < jeda + SISA_MINIMUM_MS) break;
    await new Promise((r) => setTimeout(r, jeda));
    hasil = await panggilGemini(model, parts, apiKey, tenggat);
  }
  return hasil;
}

function pesanGagalGemini(status: number): Response {
  if (status === 503 || status === 500) {
    return jsonError(503, "Server AI Google sedang sibuk. Tunggu sebentar lalu coba lagi.", {
      kode: "ai_sibuk",
      bisa_diulang: true,
    });
  }
  if (status === 504) {
    return jsonError(504, "AI terlalu lama merespons. Coba lagi, atau kurangi jumlah soal.", {
      kode: "ai_lambat",
      bisa_diulang: true,
    });
  }
  if (status === 429) {
    return jsonError(429, "Batas pemakaian AI sedang tercapai. Tunggu sekitar satu menit lalu coba lagi.", {
      kode: "ai_kuota",
      bisa_diulang: true,
    });
  }
  if (status === 422) {
    return jsonError(422, "AI menolak membuat soal dari materi ini. Coba ubah kata-kata arahannya.", {
      kode: "ai_diblokir",
      bisa_diulang: false,
    });
  }
  if (status === 400 || status === 403 || status === 404) {
    return jsonError(500, "Konfigurasi AI di server bermasalah (API key atau nama model). Hubungi admin.", {
      kode: "ai_konfigurasi",
      bisa_diulang: false,
    });
  }
  return jsonError(502, "Gagal menghubungi AI. Silakan coba lagi.", {
    kode: "ai_gagal",
    bisa_diulang: true,
  });
}

// ── Membaca keluaran ───────────────────────────────────────────────

function bacaSoal(teks: string): unknown[] | null {
  // Kadang Gemini tetap membungkus dengan ```json ... ``` walau diminta tidak.
  const bersih = gandakanGarisMiringRumus(
    teks.trim().replace(/^```(?:json)?\s*/i, "").replace(/\s*```$/, ""),
  );
  let data: unknown;
  try {
    data = JSON.parse(bersih);
  } catch {
    return null;
  }
  const daftar = Array.isArray(data)
    ? data
    : (data as { questions?: unknown })?.questions;
  if (!Array.isArray(daftar)) return null;

  // Buang butir yang rusak: tanpa pertanyaan, atau pilihan ganda tanpa opsi.
  return daftar
    .filter((q) => {
      const s = q as { type?: string; question?: unknown; options?: unknown };
      if (typeof s?.question !== "string" || !s.question.trim()) return false;
      if (s.type === "essay") return true;
      return Array.isArray(s.options) && s.options.length >= 2;
    })
    .map(rapikanButir);
}

// AI sering lupa menggandakan "\" LaTeX di JSON. "\frac" lalu terbaca
// sebagai \f (form feed) + "rac", "\times" sebagai tab + "imes". Di dalam
// $…$ JSON mentah, gandakan setiap "\" tunggal sebelum JSON.parse.
function gandakanGarisMiringRumus(json: string): string {
  return json.replace(/\$[^$"]*\$/g, (rumus) =>
    rumus.replace(/\\\\|\\/g, (g) => (g === "\\" ? "\\\\" : g))
  );
}

// ── Notasi rumus ───────────────────────────────────────────────────
// Model "lite" kadang tetap menulis r^3 dan 2 * 3 walau prompt melarang.
// Ubah ke notasi buku pelajaran. Opsi dan kunci jawaban dirapikan dengan
// fungsi yang sama, jadi kunci tetap sama persis dengan salah satu opsi.

const ANGKA_ATAS: Record<string, string> = {
  "0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴",
  "5": "⁵", "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹", "-": "⁻",
};

/** LaTeX di dalam $…$ dibiarkan; hanya teks di luarnya yang dirapikan. */
function rapikanRumus(teks: string): string {
  return teks
    .split(/(\$[^$]+\$)/)
    .map((bagian) => (bagian.startsWith("$") && bagian.endsWith("$") ? bagian : rapikanPolos(bagian)))
    .join("");
}

function rapikanPolos(teks: string): string {
  return teks
    // x^2, r^-1, 10^12 → x², r⁻¹, 10¹² (pangkat berupa ekspresi dibiarkan)
    .replace(/\^(-?\d+)/g, (_, p: string) => [...p].map((c) => ANGKA_ATAS[c]).join(""))
    // sqrt(…) → √(…)
    .replace(/\bsqrt\s*\(/gi, "√(")
    // a * b → a × b, hanya di antara angka/huruf/kurung/π/pangkat
    .replace(/([\p{L}\p{N}\)\]π⁰¹²³⁴⁵⁶⁷⁸⁹])\s*\*\s*(?=[\p{L}\p{N}\(\[π√])/gu, "$1 × ");
}

function rapikanButir(q: unknown): unknown {
  const s = q as Record<string, unknown>;
  const rapi = (v: unknown) => (typeof v === "string" ? rapikanRumus(v) : v);
  return {
    ...s,
    question: rapi(s.question),
    options: Array.isArray(s.options) ? s.options.map(rapi) : s.options,
    correct_answer: rapi(s.correct_answer),
    explanation: rapi(s.explanation),
  };
}

function jsonError(status: number, message: string, extra: Record<string, unknown> = {}) {
  return new Response(JSON.stringify({ error: message, ...extra }), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}
