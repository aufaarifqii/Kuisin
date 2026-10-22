// Edge Function: generate-rekap-mapel
// Membuat / memperbarui rekap nilai satu mapel (REKAP.md bagian 6.1).
//
// KEAMANAN:
// - Verifikasi JWT
// - Hanya guru pengampu mapel (subjects.teacher_id) yang boleh menjalankan
// - Rekap yang sudah berstatus 'dikirim' tidak bisa dihitung ulang
// - Semua perhitungan di server, lewat RPC hitung_rekap_mapel
//
// Keluaran mengikuti bentuk buku rekap sekolah:
//   No | Nama | JK | <kolom tiap kuis, dikelompokkan per jenis> | Jumlah | Rata2
//
// Catatan pemetaan: `kelas_mapel` di REKAP.md = tabel `subjects` di project ini.

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

// Urutan grup kolom di buku rekap: harian dulu, ujian belakangan.
const URUTAN_JENIS = ["ulangan_harian", "latihan", "uts", "uas"];

type QuizRow = {
  id: string;
  title: string;
  jenis: string | null;
  bobot: number | null;
  created_at: string;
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
    const { subject_id } = body;
    if (!subject_id) return errorResponse(400, "subject_id diperlukan.");

    // ── 3. Validasi peran: harus guru pengampu mapel ─────────────
    const { data: subject, error: subjectError } = await supabaseAdmin
      .from("subjects")
      .select("id, name, class_id, teacher_id")
      .eq("id", subject_id)
      .single();

    if (subjectError || !subject) {
      return errorResponse(404, "Mata pelajaran tidak ditemukan.");
    }
    if (subject.teacher_id !== user.id) {
      return errorResponse(403, "Hanya guru pengampu mapel ini yang bisa membuat rekap.");
    }

    // ── 4. Rekap yang sudah dikirim tidak boleh dihitung ulang ───
    const { data: rekapLama } = await supabaseAdmin
      .from("rekap_mapel")
      .select("id, status")
      .eq("subject_id", subject_id)
      .maybeSingle();

    if (rekapLama?.status === "dikirim") {
      return errorResponse(
        409,
        "Rekap mapel ini sudah dikirim ke wali kelas dan tidak bisa dihitung ulang."
      );
    }

    // ── 5. Susun kolom kuis (dikelompokkan per jenis) ────────────
    const { data: bobotJenis } = await supabaseAdmin
      .from("bobot_jenis")
      .select("jenis, label, bobot");

    const labelJenis = new Map<string, string>();
    const bobotBawaan = new Map<string, number>();
    for (const b of bobotJenis ?? []) {
      labelJenis.set(b.jenis, b.label);
      bobotBawaan.set(b.jenis, Number(b.bobot));
    }

    const { data: quizMapel } = await supabaseAdmin
      .from("quiz_subjects")
      .select("quizzes(id, title, jenis, bobot, created_at)")
      .eq("subject_id", subject_id);

    const semuaQuiz = (quizMapel ?? [])
      .map((row: Record<string, unknown>) => row.quizzes as QuizRow | null)
      .filter((q): q is QuizRow => !!q);

    const berjenis = semuaQuiz.filter((q) => q.jenis !== null);
    const tanpaJenis = semuaQuiz.filter((q) => q.jenis === null);

    // Satu kolom per kuis. Dalam satu jenis, urut dari yang dibuat lebih dulu
    // supaya penomoran (UH1, UH2, ...) stabil setiap kali dihitung ulang.
    const terurut = berjenis.slice().sort((a, b) => {
      const ja = URUTAN_JENIS.indexOf(a.jenis as string);
      const jb = URUTAN_JENIS.indexOf(b.jenis as string);
      if (ja !== jb) return ja - jb;
      const ta = Date.parse(a.created_at) || 0;
      const tb = Date.parse(b.created_at) || 0;
      if (ta !== tb) return ta - tb;
      return a.id.localeCompare(b.id);
    });

    // Nomor urut dihitung di dalam grup jenisnya sendiri: UH1, UH2, Latihan1, ...
    const nomorPerJenis = new Map<string, number>();
    const kolom = terurut.map((q) => {
      const jenis = q.jenis as string;
      const urutan = (nomorPerJenis.get(jenis) ?? 0) + 1;
      nomorPerJenis.set(jenis, urutan);

      return {
        quiz_id: q.id,
        title: q.title,
        jenis,
        jenis_label: labelJenis.get(jenis) ?? jenis,
        urutan,
        bobot: q.bobot !== null ? Number(q.bobot) : (bobotBawaan.get(jenis) ?? 0),
        // true = guru belum menetapkan bobot, jadi memakai bawaan jenisnya.
        bobot_bawaan: q.bobot === null,
      };
    });

    // ── 6. Hitung di server ──────────────────────────────────────
    const { data: hasil, error: hitungError } = await supabaseAdmin
      .rpc("hitung_rekap_mapel", { p_subject_id: subject_id });

    if (hitungError) {
      console.error("Hitung error:", hitungError);
      return errorResponse(500, "Gagal menghitung rekap nilai.");
    }

    const baris = (hasil ?? []) as Array<{
      student_id: string;
      rata_rata: number | null;
      jumlah: number | null;
      jumlah_quiz: number;
      belum_dinilai: number;
      nilai_per_quiz: Record<string, number>;
    }>;

    // ── 7. Simpan rekap (status tetap 'draft') ───────────────────
    let rekapId = rekapLama?.id as string | undefined;

    if (!rekapId) {
      const { data: rekapBaru, error: insertError } = await supabaseAdmin
        .from("rekap_mapel")
        .insert({ subject_id, dibuat_oleh: user.id, kolom_quiz: kolom })
        .select("id")
        .single();

      if (insertError || !rekapBaru) {
        console.error("Insert rekap error:", insertError);
        return errorResponse(500, "Gagal membuat rekap mapel.");
      }
      rekapId = rekapBaru.id;
    } else {
      // Kuis bisa bertambah atau berganti judul sejak rekap draft dibuat.
      const { error: kolomError } = await supabaseAdmin
        .from("rekap_mapel")
        .update({ kolom_quiz: kolom })
        .eq("id", rekapId);

      if (kolomError) {
        console.error("Update kolom error:", kolomError);
        return errorResponse(500, "Gagal memperbarui kolom rekap.");
      }
    }

    // Ganti seluruh isi detail dengan hasil hitungan terbaru.
    const { error: deleteError } = await supabaseAdmin
      .from("rekap_mapel_detail")
      .delete()
      .eq("rekap_id", rekapId);

    if (deleteError) {
      console.error("Delete detail error:", deleteError);
      return errorResponse(500, "Gagal membersihkan rekap lama.");
    }

    if (baris.length > 0) {
      const { error: detailError } = await supabaseAdmin
        .from("rekap_mapel_detail")
        .insert(
          baris.map((r) => ({
            rekap_id: rekapId,
            student_id: r.student_id,
            rata_rata: r.rata_rata,
            jumlah: r.jumlah,
            jumlah_quiz: r.jumlah_quiz,
            nilai_per_quiz: r.nilai_per_quiz ?? {},
          }))
        );

      if (detailError) {
        console.error("Insert detail error:", detailError);
        return errorResponse(500, "Gagal menyimpan isi rekap.");
      }
    }

    // ── 8. Lengkapi dengan nama & JK siswa untuk ditampilkan ─────
    const idSiswa = baris.map((r) => r.student_id);
    const profil = new Map<string, { nama: string; gender: string | null }>();

    if (idSiswa.length > 0) {
      const { data: rows } = await supabaseAdmin
        .from("profiles")
        .select("id, full_name, gender")
        .in("id", idSiswa);

      for (const p of rows ?? []) {
        profil.set(p.id, { nama: p.full_name, gender: p.gender ?? null });
      }
    }

    const siswa = baris
      .map((r) => {
        const p = profil.get(r.student_id);
        return {
          student_id: r.student_id,
          full_name: p?.nama ?? "(tanpa nama)",
          gender: p?.gender ?? null,
          rata_rata: r.rata_rata,
          jumlah: r.jumlah,
          jumlah_quiz: r.jumlah_quiz,
          belum_dinilai: r.belum_dinilai,
          nilai_per_quiz: r.nilai_per_quiz ?? {},
        };
      })
      .sort((a, b) => a.full_name.localeCompare(b.full_name, "id"))
      .map((s, i) => ({ no: i + 1, ...s }));

    // ── 9. Baris JUMLAH dan RATA-RATA per kolom kuis ─────────────
    // Hanya dari siswa yang punya nilai di kuis itu, supaya siswa yang
    // belum mengerjakan tidak menyeret rata-rata kelas ke bawah.
    const barisJumlah: Record<string, number> = {};
    const barisRataRata: Record<string, number> = {};

    for (const k of kolom) {
      let total = 0;
      let n = 0;
      for (const s of siswa) {
        const v = s.nilai_per_quiz[k.quiz_id];
        if (v !== undefined && v !== null) {
          total += Number(v);
          n += 1;
        }
      }
      if (n > 0) {
        barisJumlah[k.quiz_id] = total;
        barisRataRata[k.quiz_id] = total / n;
      }
    }

    return successResponse({
      rekap_id: rekapId,
      subject: { id: subject.id, name: subject.name, class_id: subject.class_id },
      status: "draft",
      kolom,
      siswa,
      baris_jumlah: barisJumlah,
      baris_rata_rata: barisRataRata,
      quiz_dihitung: berjenis.map((q) => ({ id: q.id, title: q.title, jenis: q.jenis })),
      // Kuis tanpa jenis tidak ikut rekap — ditampilkan agar guru tahu sebabnya.
      quiz_tanpa_jenis: tanpaJenis.map((q) => ({ id: q.id, title: q.title, jenis: null })),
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
