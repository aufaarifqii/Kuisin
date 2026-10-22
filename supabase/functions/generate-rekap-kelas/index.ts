// Edge Function: generate-rekap-kelas
// Menyusun rekap lengkap satu kelas untuk wali kelas (REKAP.md bagian 6.3).
//
// KEAMANAN:
// - Verifikasi JWT
// - Hanya wali kelas (classes.teacher_id) yang boleh menjalankan
// - Hanya rekap mapel berstatus 'dikirim' yang ikut dihitung
//
// Keluaran mengikuti bentuk buku rekap sekolah:
//   No | Nama | <kolom tiap mapel> | Jumlah | Rata2 | Rank
// ditambah baris JUMLAH dan RATA-RATA di bawah tabel.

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
    const { class_id } = body;
    if (!class_id) return errorResponse(400, "class_id diperlukan.");

    // ── 3. Validasi peran: harus wali kelas ──────────────────────
    const { data: kelas, error: kelasError } = await supabaseAdmin
      .from("classes")
      .select("id, name, teacher_id, tahun_ajaran, semester")
      .eq("id", class_id)
      .single();

    if (kelasError || !kelas) return errorResponse(404, "Kelas tidak ditemukan.");
    if (kelas.teacher_id !== user.id) {
      return errorResponse(403, "Hanya wali kelas yang bisa membuat rekap kelas.");
    }

    // ── 4. Daftar mapel kelas ini beserta status rekapnya ────────
    const { data: mapelRows, error: mapelError } = await supabaseAdmin
      .from("subjects")
      .select("id, name, teacher_id, rekap_mapel(status)")
      .eq("class_id", class_id)
      .order("name");

    if (mapelError) {
      console.error("Ambil mapel error:", mapelError);
      return errorResponse(500, "Gagal mengambil daftar mata pelajaran.");
    }

    const idGuru = [...new Set((mapelRows ?? []).map((m) => m.teacher_id))];
    const namaGuru = new Map<string, string>();
    if (idGuru.length > 0) {
      const { data: guru } = await supabaseAdmin
        .from("profiles").select("id, full_name").in("id", idGuru);
      for (const g of guru ?? []) namaGuru.set(g.id, g.full_name);
    }

    const mapel = (mapelRows ?? []).map((m) => {
      // rekap_mapel dibatasi UNIQUE(subject_id), jadi paling banyak satu baris.
      const r = m.rekap_mapel as unknown;
      const status = Array.isArray(r)
        ? (r[0] as { status?: string } | undefined)?.status
        : (r as { status?: string } | null)?.status;
      return {
        subject_id: m.id as string,
        nama: m.name as string,
        guru: namaGuru.get(m.teacher_id as string) ?? "(tanpa nama)",
        status: status === "dikirim" ? "dikirim" : "belum_dikirim",
      };
    });

    const mapelDikirim = mapel.filter((m) => m.status === "dikirim");
    const mapelBelum = mapel.filter((m) => m.status !== "dikirim");

    // ── 5. Hitung di server ──────────────────────────────────────
    const { data: hasil, error: hitungError } = await supabaseAdmin
      .rpc("hitung_rekap_kelas", { p_class_id: class_id });

    if (hitungError) {
      console.error("Hitung error:", hitungError);
      return errorResponse(500, "Gagal menghitung rekap kelas.");
    }

    const baris = (hasil ?? []) as Array<{
      student_id: string;
      nilai_per_mapel: Record<string, number>;
      jumlah: number | null;
      rata_rata: number | null;
      rank: number | null;
    }>;

    // ── 6. Simpan rekap kelas ────────────────────────────────────
    const { data: rekapLama } = await supabaseAdmin
      .from("rekap_kelas")
      .select("id")
      .eq("class_id", class_id)
      .maybeSingle();

    let rekapId = rekapLama?.id as string | undefined;

    if (!rekapId) {
      const { data: rekapBaru, error: insertError } = await supabaseAdmin
        .from("rekap_kelas")
        .insert({ class_id, dibuat_oleh: user.id })
        .select("id")
        .single();

      if (insertError || !rekapBaru) {
        console.error("Insert rekap kelas error:", insertError);
        return errorResponse(500, "Gagal membuat rekap kelas.");
      }
      rekapId = rekapBaru.id;
    } else {
      await supabaseAdmin
        .from("rekap_kelas")
        .update({ dibuat_pada: new Date().toISOString(), dibuat_oleh: user.id })
        .eq("id", rekapId);
    }

    const { error: deleteError } = await supabaseAdmin
      .from("rekap_kelas_detail")
      .delete()
      .eq("rekap_id", rekapId);

    if (deleteError) {
      console.error("Delete detail error:", deleteError);
      return errorResponse(500, "Gagal membersihkan rekap kelas lama.");
    }

    if (baris.length > 0) {
      const { error: detailError } = await supabaseAdmin
        .from("rekap_kelas_detail")
        .insert(
          baris.map((r) => ({
            rekap_id: rekapId,
            student_id: r.student_id,
            nilai_per_mapel: r.nilai_per_mapel ?? {},
            jumlah: r.jumlah,
            rata_rata: r.rata_rata,
            rank: r.rank,
          }))
        );

      if (detailError) {
        console.error("Insert detail error:", detailError);
        return errorResponse(500, "Gagal menyimpan isi rekap kelas.");
      }
    }

    // ── 7. Lengkapi nama siswa, urutkan, beri nomor ──────────────
    const idSiswa = baris.map((r) => r.student_id);
    const namaSiswa = new Map<string, string>();
    if (idSiswa.length > 0) {
      const { data: profil } = await supabaseAdmin
        .from("profiles").select("id, full_name").in("id", idSiswa);
      for (const p of profil ?? []) namaSiswa.set(p.id, p.full_name);
    }

    const siswa = baris
      .map((r) => ({
        student_id: r.student_id,
        full_name: namaSiswa.get(r.student_id) ?? "(tanpa nama)",
        nilai_per_mapel: r.nilai_per_mapel ?? {},
        jumlah: r.jumlah,
        rata_rata: r.rata_rata,
        rank: r.rank,
      }))
      .sort((a, b) => a.full_name.localeCompare(b.full_name, "id"))
      .map((s, i) => ({ no: i + 1, ...s }));

    // ── 8. Baris JUMLAH dan RATA-RATA per kolom mapel ────────────
    // Rata-rata kolom hanya dari siswa yang punya nilai di mapel itu.
    const barisJumlah: Record<string, number> = {};
    const barisRataRata: Record<string, number> = {};

    for (const m of mapelDikirim) {
      let total = 0;
      let n = 0;
      for (const s of siswa) {
        const v = s.nilai_per_mapel[m.subject_id];
        if (v !== undefined && v !== null) {
          total += Number(v);
          n += 1;
        }
      }
      if (n > 0) {
        barisJumlah[m.subject_id] = total;
        barisRataRata[m.subject_id] = total / n;
      }
    }

    return successResponse({
      rekap_id: rekapId,
      kelas: {
        id: kelas.id,
        name: kelas.name,
        tahun_ajaran: kelas.tahun_ajaran,
        semester: kelas.semester,
      },
      // Kolom tabel: hanya mapel yang rekapnya sudah dikirim.
      mapel: mapelDikirim,
      // Supaya wali kelas tahu rekapnya belum lengkap (REKAP.md 6.3).
      mapel_belum_dikirim: mapelBelum,
      lengkap: mapelBelum.length === 0,
      siswa,
      baris_jumlah: barisJumlah,
      baris_rata_rata: barisRataRata,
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
