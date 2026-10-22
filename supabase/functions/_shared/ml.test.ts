// Uji modul ml.ts. Jalankan:  node --test supabase/functions/_shared/ml.test.ts
import { test } from "node:test";
import assert from "node:assert/strict";

import {
  argmaks,
  buatAcak,
  evaluasiKlasifikasi,
  evaluasiMultikelas,
  evaluasiRegresi,
  hitungTren,
  labelKesulitan,
  latihLinear,
  latihLogistik,
  latihModelCurang,
  latihModelKesulitan,
  latihModelSiswa,
  latihNBTeks,
  latihSVM,
  peluangLogistik,
  penebakNBTeks,
  prediksiLinear,
  prediksiSiswa,
  skorCurang,
  skorSVM,
  susunFitur,
  susunFiturPercobaan,
  tokenSoal,
  type AttemptInfo,
} from "./ml.ts";
import { dataSintetis, percobaanSintetis, soalSintetis } from "./ml_data_uji.ts";

const dekat = (a: number, b: number, toleransi: number) =>
  assert.ok(Math.abs(a - b) < toleransi, `${a} tidak dekat dengan ${b}`);

/** Dua awan titik 2D yang terpisah jelas: kelas 1 di kanan atas. */
function duaAwan(n: number, seed: number) {
  const acak = buatAcak(seed);
  const X: number[][] = [];
  const y: number[] = [];
  for (let i = 0; i < n; i++) {
    const kelas = i % 2;
    const pusat = kelas ? 1.5 : -1.5;
    X.push([pusat + (acak() - 0.5), pusat + (acak() - 0.5)]);
    y.push(kelas);
  }
  return { X, y };
}

test("hitungTren: nilai naik 10 tiap kuis -> kemiringan 10", () => {
  assert.equal(hitungTren([60, 70, 80]), 10);
  assert.equal(hitungTren([80]), 0);
});

test("regresi linear menemukan kembali koefisien aslinya", () => {
  // y = 3·x0 − 2·x1 + 5, tanpa derau. Kolom X dibuat berpusat di 0.
  const X: number[][] = [];
  const y: number[] = [];
  for (let a = -2; a <= 2; a++) {
    for (let b = -2; b <= 2; b++) {
      X.push([a, b]);
      y.push(3 * a - 2 * b + 5);
    }
  }
  const m = latihLinear(X, y, 0);
  dekat(m.bobot[0], 3, 1e-9);
  dekat(m.bobot[1], -2, 1e-9);
  dekat(m.bias, 5, 1e-9);
  dekat(prediksiLinear(m, [1, 1]), 6, 1e-9);
});

test("regresi logistik memisahkan dua kelompok", () => {
  const { X, y } = duaAwan(100, 1);
  const m = latihLogistik(X, y);
  assert.ok(peluangLogistik(m, [1.5, 1.5]) > 0.9);
  assert.ok(peluangLogistik(m, [-1.5, -1.5]) < 0.1);
});

test("naive bayes teks: kata khas menentukan kelas", () => {
  const dok = [
    ["apa", "sebutkan"], ["apa", "nama"], ["sebutkan", "nama"],
    ["hitunglah", "tentukan"], ["hitunglah", "nilai"], ["tentukan", "nilai"],
    ["analisislah", "evaluasilah"], ["analisislah", "buktikan"], ["buktikan", "evaluasilah"],
  ];
  const y = [0, 0, 0, 1, 1, 1, 2, 2, 2];
  const tebak = penebakNBTeks(latihNBTeks(dok, y));
  assert.equal(argmaks(tebak(["sebutkan", "apa"])), 0);
  assert.equal(argmaks(tebak(["hitunglah"])), 1);
  assert.equal(argmaks(tebak(["analisislah", "kata_asing"])), 2);
  const p = tebak(["buktikan"]);
  dekat(p.reduce((a, b) => a + b, 0), 1, 1e-9);
});

test("tokenSoal membuang kata sambung, menyimpan kata kerja & penanda", () => {
  const t = tokenSoal("Jelaskan hubungan antara 2 gaya dan energi!", "essay");
  assert.ok(t.includes("jelaskan") && t.includes("energi"));
  assert.ok(!t.includes("dan"));
  assert.ok(t.includes("_tipe_essay") && t.includes("_ada_angka"));
});

test("labelKesulitan mengikuti ambang analisis butir soal", () => {
  assert.deepEqual([0.9, 0.71, 0.7, 0.3, 0.29, 0].map(labelKesulitan), [0, 0, 1, 1, 2, 2]);
});

test("svm memisahkan dua kelompok dengan margin", () => {
  const { X, y } = duaAwan(100, 3);
  const m = latihSVM(X, y);
  assert.ok(skorSVM(m, [1.5, 1.5]) > 1 - 1e-6);
  assert.ok(skorSVM(m, [-1.5, -1.5]) < -1 + 1e-6);
});

test("metrik klasifikasi dihitung dari confusion matrix", () => {
  //            asli: 1 1 1 0 0 0 0
  //           tebak: 1 1 0 1 0 0 0   -> tp2 fn1 fp1 tn3
  const m = evaluasiKlasifikasi([1, 1, 1, 0, 0, 0, 0], [1, 1, 0, 1, 0, 0, 0]);
  assert.deepEqual([m.tp, m.fn, m.fp, m.tn], [2, 1, 1, 3]);
  dekat(m.akurasi, 5 / 7, 1e-12);
  dekat(m.presisi, 2 / 3, 1e-12);
  dekat(m.recall, 2 / 3, 1e-12);
  dekat(m.f1, 2 / 3, 1e-12);
});

test("metrik multikelas: confusion matrix 3x3 dan F1 makro", () => {
  const m = evaluasiMultikelas([0, 0, 1, 1, 2, 2], [0, 1, 1, 1, 2, 0], 3);
  assert.deepEqual(m.matriks, [[1, 1, 0], [0, 2, 0], [1, 0, 1]]);
  dekat(m.akurasi, 4 / 6, 1e-12);
  dekat(m.perKelas[1].presisi, 2 / 3, 1e-12);
  dekat(m.perKelas[1].recall, 1, 1e-12);
});

test("svm seimbang tetap menemukan kelas yang jarang", () => {
  const acak = buatAcak(5);
  const X: number[][] = [];
  const y: number[] = [];
  for (let i = 0; i < 200; i++) {
    const jarang = i % 10 === 0;
    X.push([(jarang ? 1.2 : -0.3) + (acak() - 0.5), acak() - 0.5]);
    y.push(jarang ? 1 : 0);
  }
  const m = latihSVM(X, y, { seimbang: true });
  const tebak = X.map((x) => (skorSVM(m, x) >= 0 ? 1 : 0));
  assert.ok(evaluasiKlasifikasi(y, tebak).recall > 0.8);
});

test("metrik regresi: tebakan sempurna -> MAE 0, R² 1", () => {
  const m = evaluasiRegresi([60, 70, 80], [60, 70, 80]);
  assert.equal(m.mae, 0);
  assert.equal(m.rmse, 0);
  assert.equal(m.r2, 1);
});

test("susunFitur: fitur harian benar, ujian jadi target bukan fitur", () => {
  const quizzes = [
    { id: "uh1", jenis: "ulangan_harian", created_at: "2026-01-01T00:00:00Z" },
    { id: "uh2", jenis: "ulangan_harian", created_at: "2026-01-08T00:00:00Z" },
    { id: "lat", jenis: "latihan", created_at: "2026-01-15T00:00:00Z" },
    { id: "uts", jenis: "uts", created_at: "2026-02-01T00:00:00Z" },
    { id: "lain", jenis: null, created_at: "2026-01-02T00:00:00Z" },
  ];
  const coba = (
    quiz_id: string,
    student_id: string,
    score: number,
    menit: number,
    violation_count = 0,
  ): AttemptInfo => ({
    quiz_id,
    student_id,
    status: "graded",
    score,
    max_score: 100,
    started_at: "2026-01-01T10:00:00Z",
    submitted_at: new Date(Date.parse("2026-01-01T10:00:00Z") + menit * 60000).toISOString(),
    violation_count,
  });

  const attempts = [
    coba("uh1", "ani", 60, 10),
    coba("uh2", "ani", 80, 10, 2),
    coba("uts", "ani", 90, 30),
    coba("uh1", "budi", 50, 20),
    // budi melewatkan uh2 dan latihan, belum UTS
  ];

  const [ani, budi, caca] = susunFitur(quizzes, ["ani", "budi", "caca"], attempts);

  // ani: rata 70, tren +20, min 60, mengerjakan 2 dari 3 kuis harian.
  assert.deepEqual(ani.x!.slice(0, 4), [70, 20, 60, 2 / 3]);
  dekat(ani.x![5], 1, 1e-12); // (0 + 2) / 2 pelanggaran
  assert.equal(ani.nilaiUjian, 90);

  // Median durasi uh1 = 15 menit; budi 20 menit -> rasio 4/3.
  dekat(budi.x![4], 20 / 15, 1e-12);
  assert.equal(budi.nilaiUjian, null);

  // caca belum mengerjakan apa pun -> tidak bisa diprediksi.
  assert.equal(caca.x, null);
});

test("susunFiturPercobaan: cepat, keluar aplikasi, dan nilai melonjak", () => {
  const coba = (id: string, quiz_id: string, student_id: string, score: number, menit: number, v = 0) => ({
    id,
    quiz_id,
    student_id,
    status: "graded",
    score,
    max_score: 100,
    started_at: "2026-01-01T10:00:00Z",
    submitted_at: new Date(Date.parse("2026-01-01T10:00:00Z") + menit * 60000).toISOString(),
    violation_count: v,
  });
  const fitur = susunFiturPercobaan([
    coba("a1", "k1", "ani", 95, 5, 3),
    coba("b1", "k1", "budi", 70, 20),
    coba("c1", "k1", "caca", 72, 20),
    coba("a0", "k0", "ani", 55, 20),
  ]);
  // Median durasi k1 = 20 menit; ani 5 menit -> 0,25. Nilai biasanya 55 -> lonjak 40.
  const [rasio, keluar, lonjak] = fitur.get("a1")!;
  dekat(rasio, 0.25, 1e-12);
  assert.equal(keluar, 3);
  dekat(lonjak, 40, 1e-9);
  // budi belum punya kuis lain -> lonjakan 0.
  assert.deepEqual(fitur.get("b1"), [1, 0, 0]);
});

test("pelatihan dengan seed sama memberi hasil yang persis sama", () => {
  const a = latihModelSiswa(dataSintetis(400, 42), 75, 42);
  const b = latihModelSiswa(dataSintetis(400, 42), 75, 42);
  assert.deepEqual(a.metrik, b.metrik);
  assert.equal(a.jumlahLatih + a.jumlahUji, 400);
  const k1 = latihModelKesulitan(soalSintetis(450, 42), 42);
  const k2 = latihModelKesulitan(soalSintetis(450, 42), 42);
  assert.deepEqual(k1.metrik, k2.metrik);
  const c1 = latihModelCurang(percobaanSintetis(400, 42), 42);
  const c2 = latihModelCurang(percobaanSintetis(400, 42), 42);
  assert.deepEqual(c1.metrik, c2.metrik);
});

test("regresi logistik lebih baik daripada menebak 'aman' untuk semua", () => {
  const { metrik } = latihModelSiswa(dataSintetis(400, 7), 75, 7);
  const tebakAman = 1 - metrik.proporsiBerisiko;
  assert.ok(metrik.logistik.akurasi > tebakAman, `akurasi ${metrik.logistik.akurasi} <= ${tebakAman}`);
  assert.ok(metrik.logistik.recall > 0.5, `recall ${metrik.logistik.recall}`);
  assert.ok(metrik.linear.r2 > 0.5, `R² ${metrik.linear.r2}`);
});

test("naive bayes kesulitan jauh lebih baik dari menebak kelas terbanyak", () => {
  const { metrik } = latihModelKesulitan(soalSintetis(450, 7), 7);
  assert.ok(metrik.akurasi > metrik.akurasiTebakTerbanyak + 0.3, `akurasi ${metrik.akurasi}`);
  assert.ok(metrik.kataPenentu[2].length > 0);
});

test("svm curang menangkap sebagian besar percobaan curang", () => {
  const { metrik } = latihModelCurang(percobaanSintetis(400, 7), 7);
  assert.ok(metrik.recall > 0.7, `recall ${metrik.recall}`);
  assert.ok(metrik.akurasi > 1 - metrik.proporsiCurang, `akurasi ${metrik.akurasi}`);
});

test("prediksi: siswa kuat aman, siswa lemah berisiko", () => {
  const { model } = latihModelSiswa(dataSintetis(400, 11), 75, 11);
  const kuat = prediksiSiswa(model, [92, 1, 85, 1, 1.1, 0]);
  const lemah = prediksiSiswa(model, [55, -2, 40, 0.5, 0.6, 3]);
  assert.ok(kuat.nilaiUjian > lemah.nilaiUjian + 15);
  assert.ok(kuat.peluangBerisiko < 0.2);
  assert.ok(lemah.peluangBerisiko > 0.8);
});

test("prediksi: soal analisis -> sulit, percobaan kilat + keluar aplikasi -> dicek", () => {
  const nb = latihModelKesulitan(soalSintetis(450, 3), 3);
  const tebak = penebakNBTeks(nb.model);
  assert.equal(argmaks(tebak(tokenSoal("Apa yang dimaksud dengan ekosistem?", "multiple_choice"))), 0);
  assert.equal(
    argmaks(tebak(tokenSoal("Analisislah hubungan antara energi dan gaya beserta alasannya.", "essay"))),
    2,
  );
  const svm = latihModelCurang(percobaanSintetis(400, 3), 3);
  assert.ok(skorCurang(svm.model, [0.3, 4, 35]) > 0);
  assert.ok(skorCurang(svm.model, [1, 0, 0]) < 0);
});

test("menolak data yang hanya berisi satu kelompok", () => {
  const semuaTuntas = dataSintetis(50, 3).map((s) => ({ ...s, nilaiUjian: 95 }));
  assert.throws(() => latihModelSiswa(semuaTuntas, 75, 1), /satu kelompok/);
  assert.throws(() => latihModelSiswa(dataSintetis(5, 1), 75, 1), /terlalu sedikit/);
  const semuaWajar = percobaanSintetis(60, 1).map((s) => ({ ...s, curang: 0 }));
  assert.throws(() => latihModelCurang(semuaWajar, 1), /curang dan wajar/);
});
