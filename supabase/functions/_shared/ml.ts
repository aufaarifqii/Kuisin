// Modul machine learning Kuisin — ditulis dari nol tanpa library.
//
// Empat algoritma, masing-masing untuk KEGUNAAN YANG BERBEDA:
//
//   Regresi Linear    -> perkiraan nilai ujian (UTS/UAS) seorang siswa
//   Regresi Logistik  -> peluang siswa tidak tuntas (peringatan dini)
//   Naive Bayes       -> tingkat kesulitan soal, ditebak dari teks soalnya
//   SVM Linear        -> percobaan kuis yang mencurigakan (indikasi menyontek)
//
// Bagian A (linear & logistik) memakai fitur kebiasaan siswa di kuis harian.
// Bagian B (naive bayes) memakai kata-kata di teks soal.
// Bagian C (SVM) memakai pola satu percobaan kuis.
//
// Modul ini sengaja tidak memakai API Deno maupun Supabase supaya bisa
// diuji langsung dengan Node (lihat ml.test.ts).

// ── Fitur siswa (Bagian A) ───────────────────────────────────────

export const NAMA_FITUR = [
  "rata_harian",
  "tren",
  "nilai_min",
  "rasio_dikerjakan",
  "rasio_durasi",
  "rata_pelanggaran",
];

export const LABEL_FITUR: Record<string, string> = {
  rata_harian: "Rata-rata nilai harian",
  tren: "Tren nilai (naik/turun per kuis)",
  nilai_min: "Nilai harian terendah",
  rasio_dikerjakan: "Rasio kuis yang dikerjakan",
  rasio_durasi: "Lama mengerjakan dibanding teman sekelas",
  rata_pelanggaran: "Rata-rata pelanggaran anti-curang",
};

export const JENIS_HARIAN = ["ulangan_harian", "latihan"];
export const JENIS_UJIAN = ["uts", "uas"];

/** Satu contoh data: fitur seorang siswa di satu mapel + nilai ujiannya. */
export type Sampel = { x: number[]; nilaiUjian: number };

// ── Bilangan acak ber-seed ───────────────────────────────────────
// Seed tetap membuat pembagian data latih/uji selalu sama,
// sehingga angka di laporan bisa diulang persis oleh penguji.

export function buatAcak(seed: number): () => number {
  // mulberry32
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

const klem = (v: number, lo: number, hi: number) =>
  Math.min(hi, Math.max(lo, v));

function acakUrutan<T>(arr: T[], acak: () => number): T[] {
  const hasil = arr.slice();
  for (let i = hasil.length - 1; i > 0; i--) {
    const j = Math.floor(acak() * (i + 1));
    [hasil[i], hasil[j]] = [hasil[j], hasil[i]];
  }
  return hasil;
}

// ── Ekstraksi fitur dari data kuis ───────────────────────────────

/** Kemiringan garis kuadrat terkecil nilai terhadap urutan kuis. */
export function hitungTren(nilai: number[]): number {
  const n = nilai.length;
  if (n < 2) return 0;
  const rataX = (n - 1) / 2;
  const rataY = nilai.reduce((a, b) => a + b, 0) / n;
  let atas = 0;
  let bawah = 0;
  for (let i = 0; i < n; i++) {
    atas += (i - rataX) * (nilai[i] - rataY);
    bawah += (i - rataX) ** 2;
  }
  return bawah === 0 ? 0 : atas / bawah;
}

export type QuizInfo = { id: string; jenis: string | null; created_at: string };

export type AttemptInfo = {
  quiz_id: string;
  student_id: string;
  status: string;
  score: number | null;
  max_score: number | null;
  started_at: string | null;
  submitted_at: string | null;
  violation_count: number | null;
};

export type BarisFitur = {
  studentId: string;
  /** Null bila siswa belum punya satu pun nilai harian — tidak bisa diprediksi. */
  x: number[] | null;
  /** Rata-rata nilai UTS/UAS yang sudah dinilai; null bila belum ujian. */
  nilaiUjian: number | null;
};

function persen(a: AttemptInfo): number | null {
  if (a.status !== "graded" || a.score === null || !a.max_score) return null;
  return (Number(a.score) / Number(a.max_score)) * 100;
}

function durasiDetik(a: AttemptInfo): number | null {
  if (!a.started_at || !a.submitted_at) return null;
  const d = (Date.parse(a.submitted_at) - Date.parse(a.started_at)) / 1000;
  return Number.isFinite(d) && d > 0 ? d : null;
}

function median(arr: number[]): number | null {
  if (arr.length === 0) return null;
  const u = arr.slice().sort((a, b) => a - b);
  const m = Math.floor(u.length / 2);
  return u.length % 2 ? u[m] : (u[m - 1] + u[m]) / 2;
}

/**
 * Menyusun fitur tiap siswa di satu mapel.
 *
 * Hanya percobaan ke-1 yang dipakai (sama dengan aturan rekap). Fitur hanya
 * diambil dari kuis HARIAN; nilai UJIAN menjadi target, jadi tidak boleh
 * ikut menjadi fitur (kalau ikut, model "menyontek" jawabannya sendiri).
 */
export function susunFitur(
  quizzes: QuizInfo[],
  siswaIds: string[],
  attempts: AttemptInfo[],
): BarisFitur[] {
  const harian = quizzes
    .filter((q) => q.jenis !== null && JENIS_HARIAN.includes(q.jenis))
    .sort((a, b) => Date.parse(a.created_at) - Date.parse(b.created_at));
  const ujian = new Set(
    quizzes
      .filter((q) => q.jenis !== null && JENIS_UJIAN.includes(q.jenis))
      .map((q) => q.id),
  );

  // Median durasi per kuis, untuk membandingkan siswa dengan teman sekelasnya.
  const durasiPerKuis = new Map<string, number[]>();
  for (const a of attempts) {
    const d = durasiDetik(a);
    if (d === null) continue;
    if (!durasiPerKuis.has(a.quiz_id)) durasiPerKuis.set(a.quiz_id, []);
    durasiPerKuis.get(a.quiz_id)!.push(d);
  }
  const medianDurasi = new Map<string, number>();
  for (const [id, ds] of durasiPerKuis) {
    const m = median(ds);
    if (m !== null && m > 0) medianDurasi.set(id, m);
  }

  const perSiswa = new Map<string, Map<string, AttemptInfo>>();
  for (const a of attempts) {
    if (!perSiswa.has(a.student_id)) perSiswa.set(a.student_id, new Map());
    perSiswa.get(a.student_id)!.set(a.quiz_id, a);
  }

  return siswaIds.map((sid) => {
    const milik = perSiswa.get(sid) ?? new Map<string, AttemptInfo>();

    const nilaiHarian: number[] = [];
    const rasioDurasi: number[] = [];
    const pelanggaran: number[] = [];
    let dikerjakan = 0;

    for (const q of harian) {
      const a = milik.get(q.id);
      if (!a || a.status === "in_progress") continue;
      dikerjakan++;
      const p = persen(a);
      if (p !== null) nilaiHarian.push(p);
      const d = durasiDetik(a);
      const m = medianDurasi.get(q.id);
      if (d !== null && m) rasioDurasi.push(d / m);
      pelanggaran.push(Number(a.violation_count ?? 0));
    }

    const nilaiUjianList: number[] = [];
    for (const qid of ujian) {
      const a = milik.get(qid);
      const p = a ? persen(a) : null;
      if (p !== null) nilaiUjianList.push(p);
    }
    const nilaiUjian = nilaiUjianList.length
      ? nilaiUjianList.reduce((a, b) => a + b, 0) / nilaiUjianList.length
      : null;

    if (nilaiHarian.length === 0) {
      return { studentId: sid, x: null, nilaiUjian };
    }

    const rata = (xs: number[], cadangan: number) =>
      xs.length ? xs.reduce((a, b) => a + b, 0) / xs.length : cadangan;

    const x = [
      rata(nilaiHarian, 0),
      hitungTren(nilaiHarian),
      Math.min(...nilaiHarian),
      harian.length ? dikerjakan / harian.length : 0,
      rata(rasioDurasi, 1),
      rata(pelanggaran, 0),
    ];

    return { studentId: sid, x, nilaiUjian };
  });
}

// ── Standarisasi (z-score) ───────────────────────────────────────
// Fitur berbeda skala (nilai 0–100 vs rasio 0–1). Tanpa standarisasi,
// gradient descent lambat konvergen dan bobot tidak bisa dibandingkan.

export type Skala = { rata: number[]; sd: number[] };

export function pasSkala(X: number[][]): Skala {
  const d = X[0].length;
  const rata = new Array(d).fill(0);
  const sd = new Array(d).fill(0);
  for (const x of X) for (let j = 0; j < d; j++) rata[j] += x[j] / X.length;
  for (const x of X) {
    for (let j = 0; j < d; j++) sd[j] += (x[j] - rata[j]) ** 2 / X.length;
  }
  // Fitur yang nilainya selalu sama diberi sd 1 agar tidak membagi nol.
  return { rata, sd: sd.map((v) => (v > 1e-12 ? Math.sqrt(v) : 1)) };
}

export function terapkanSkala(s: Skala, x: number[]): number[] {
  return x.map((v, j) => (v - s.rata[j]) / s.sd[j]);
}

const titik = (w: number[], x: number[]) =>
  w.reduce((t, wj, j) => t + wj * x[j], 0);

// ── 1. Regresi Linear (ridge, solusi tertutup) ───────────────────
// Karena X sudah distandarisasi (rata-rata kolom = 0 di data latih),
// bias = rata-rata y, dan bobot memenuhi (XᵀX + λI) w = Xᵀ(y − ȳ).

export type ModelLinear = { bobot: number[]; bias: number };

function selesaikanSPL(A: number[][], b: number[]): number[] {
  // Eliminasi Gauss dengan pivot parsial.
  const n = b.length;
  const M = A.map((baris, i) => [...baris, b[i]]);
  for (let k = 0; k < n; k++) {
    let p = k;
    for (let i = k + 1; i < n; i++) {
      if (Math.abs(M[i][k]) > Math.abs(M[p][k])) p = i;
    }
    [M[k], M[p]] = [M[p], M[k]];
    const pivot = M[k][k];
    if (Math.abs(pivot) < 1e-12) throw new Error("Matriks singular.");
    for (let i = k + 1; i < n; i++) {
      const f = M[i][k] / pivot;
      for (let j = k; j <= n; j++) M[i][j] -= f * M[k][j];
    }
  }
  const w = new Array(n).fill(0);
  for (let i = n - 1; i >= 0; i--) {
    let s = M[i][n];
    for (let j = i + 1; j < n; j++) s -= M[i][j] * w[j];
    w[i] = s / M[i][i];
  }
  return w;
}

export function latihLinear(X: number[][], y: number[], lambda = 1e-3): ModelLinear {
  const d = X[0].length;
  const ybar = y.reduce((a, b) => a + b, 0) / y.length;
  const A = Array.from({ length: d }, () => new Array(d).fill(0));
  const b = new Array(d).fill(0);
  for (let i = 0; i < X.length; i++) {
    for (let j = 0; j < d; j++) {
      b[j] += X[i][j] * (y[i] - ybar);
      for (let k = 0; k < d; k++) A[j][k] += X[i][j] * X[i][k];
    }
  }
  for (let j = 0; j < d; j++) A[j][j] += lambda * X.length;
  return { bobot: selesaikanSPL(A, b), bias: ybar };
}

export function prediksiLinear(m: ModelLinear, x: number[]): number {
  return titik(m.bobot, x) + m.bias;
}

// ── 2. Regresi Logistik (batch gradient descent) ─────────────────

export type ModelLogistik = { bobot: number[]; bias: number };

function sigmoid(z: number): number {
  // Bentuk stabil: tidak meluap untuk z sangat negatif.
  if (z >= 0) return 1 / (1 + Math.exp(-z));
  const e = Math.exp(z);
  return e / (1 + e);
}

export function latihLogistik(
  X: number[][],
  y: number[],
  { iterasi = 3000, lr = 0.1, lambda = 1e-3 } = {},
): ModelLogistik {
  const n = X.length;
  const d = X[0].length;
  const w = new Array(d).fill(0);
  let b = 0;
  for (let t = 0; t < iterasi; t++) {
    const gw = new Array(d).fill(0);
    let gb = 0;
    for (let i = 0; i < n; i++) {
      const galat = sigmoid(titik(w, X[i]) + b) - y[i];
      for (let j = 0; j < d; j++) gw[j] += galat * X[i][j];
      gb += galat;
    }
    for (let j = 0; j < d; j++) w[j] -= lr * (gw[j] / n + lambda * w[j]);
    b -= lr * (gb / n);
  }
  return { bobot: w, bias: b };
}

export function peluangLogistik(m: ModelLogistik, x: number[]): number {
  return sigmoid(titik(m.bobot, x) + m.bias);
}

// ── 3. SVM Linear (hinge loss, subgradient descent) ──────────────
// Meminimumkan  λ/2·‖w‖² + (1/n)·Σ cᵢ·max(0, 1 − yᵢ(w·xᵢ + b)),  yᵢ ∈ {−1, +1}.
// cᵢ = bobot kelas. Dengan `seimbang`, kelas yang jarang (mis. curang)
// diberi bobot lebih besar supaya tidak diabaikan model.

export type ModelSVM = { bobot: number[]; bias: number };

export function latihSVM(
  X: number[][],
  y: number[],
  { iterasi = 2000, lr = 0.05, lambda = 0.01, seimbang = false } = {},
): ModelSVM {
  const n = X.length;
  const d = X[0].length;
  const nPositif = y.filter((v) => v === 1).length;
  const bobotKelas = (yi: number) =>
    !seimbang || nPositif === 0 || nPositif === n
      ? 1
      : n / (2 * (yi === 1 ? nPositif : n - nPositif));
  const w = new Array(d).fill(0);
  let b = 0;
  for (let t = 0; t < iterasi; t++) {
    const gw = w.map((wj) => lambda * wj);
    let gb = 0;
    for (let i = 0; i < n; i++) {
      const yi = y[i] === 1 ? 1 : -1;
      if (yi * (titik(w, X[i]) + b) < 1) {
        const c = bobotKelas(y[i]);
        for (let j = 0; j < d; j++) gw[j] -= (c * yi * X[i][j]) / n;
        gb -= (c * yi) / n;
      }
    }
    for (let j = 0; j < d; j++) w[j] -= lr * gw[j];
    b -= lr * gb;
  }
  return { bobot: w, bias: b };
}

/** Jarak bertanda ke hyperplane; positif berarti kelas 1. */
export function skorSVM(m: ModelSVM, x: number[]): number {
  return titik(m.bobot, x) + m.bias;
}

// ── Evaluasi ─────────────────────────────────────────────────────

export type MetrikRegresi = { mae: number; rmse: number; r2: number };

export type MetrikKlasifikasi = {
  akurasi: number;
  presisi: number;
  recall: number;
  f1: number;
  tp: number;
  fp: number;
  tn: number;
  fn: number;
};

export function evaluasiRegresi(asli: number[], tebak: number[]): MetrikRegresi {
  const n = asli.length;
  const rata = asli.reduce((a, b) => a + b, 0) / n;
  let sae = 0;
  let sse = 0;
  let sst = 0;
  for (let i = 0; i < n; i++) {
    sae += Math.abs(asli[i] - tebak[i]);
    sse += (asli[i] - tebak[i]) ** 2;
    sst += (asli[i] - rata) ** 2;
  }
  return { mae: sae / n, rmse: Math.sqrt(sse / n), r2: sst === 0 ? 0 : 1 - sse / sst };
}

export function evaluasiKlasifikasi(asli: number[], tebak: number[]): MetrikKlasifikasi {
  let tp = 0;
  let fp = 0;
  let tn = 0;
  let fn = 0;
  for (let i = 0; i < asli.length; i++) {
    if (tebak[i] === 1 && asli[i] === 1) tp++;
    else if (tebak[i] === 1) fp++;
    else if (asli[i] === 1) fn++;
    else tn++;
  }
  const presisi = tp + fp ? tp / (tp + fp) : 0;
  const recall = tp + fn ? tp / (tp + fn) : 0;
  return {
    akurasi: asli.length ? (tp + tn) / asli.length : 0,
    presisi,
    recall,
    f1: presisi + recall ? (2 * presisi * recall) / (presisi + recall) : 0,
    tp,
    fp,
    tn,
    fn,
  };
}

// ── Pembagian data latih/uji (stratified) ────────────────────────
// Proporsi tiap kelas dijaga sama di data latih dan data uji,
// penting saat datanya sedikit.

export function bagiStrata<T>(
  sampel: T[],
  label: (s: T) => number,
  rasioUji: number,
  acak: () => number,
): { latih: T[]; uji: T[] } {
  const latih: T[] = [];
  const uji: T[] = [];
  const kelasAda = [...new Set(sampel.map(label))].sort((a, b) => a - b);
  for (const kelas of kelasAda) {
    const isi = acakUrutan(
      sampel.filter((s) => label(s) === kelas),
      acak,
    );
    const nUji = Math.round(isi.length * rasioUji);
    uji.push(...isi.slice(0, nUji));
    latih.push(...isi.slice(nUji));
  }
  return { latih: acakUrutan(latih, acak), uji: acakUrutan(uji, acak) };
}

export type MetrikMultikelas = {
  akurasi: number;
  /** Rata-rata F1 semua kelas, tiap kelas berbobot sama. */
  f1Makro: number;
  perKelas: { presisi: number; recall: number; f1: number }[];
  /** matriks[asli][tebakan] */
  matriks: number[][];
};

export function evaluasiMultikelas(
  asli: number[],
  tebak: number[],
  jumlahKelas: number,
): MetrikMultikelas {
  const matriks = Array.from({ length: jumlahKelas }, () => new Array(jumlahKelas).fill(0));
  for (let i = 0; i < asli.length; i++) matriks[asli[i]][tebak[i]]++;
  const perKelas = matriks.map((_, c) => {
    const tp = matriks[c][c];
    const kolom = matriks.reduce((t, baris) => t + baris[c], 0);
    const baris = matriks[c].reduce((t, v) => t + v, 0);
    const presisi = kolom ? tp / kolom : 0;
    const recall = baris ? tp / baris : 0;
    return {
      presisi,
      recall,
      f1: presisi + recall ? (2 * presisi * recall) / (presisi + recall) : 0,
    };
  });
  const benar = matriks.reduce((t, baris, c) => t + baris[c], 0);
  return {
    akurasi: asli.length ? benar / asli.length : 0,
    f1Makro: perKelas.reduce((t, k) => t + k.f1, 0) / jumlahKelas,
    perKelas,
    matriks,
  };
}

// ════════════════════════════════════════════════════════════════
// BAGIAN A — Siswa: Regresi Linear (nilai ujian) & Regresi Logistik
// (peluang tidak tuntas). Kelas positif (1) = BERISIKO, nilai ujian < KKM.
// ════════════════════════════════════════════════════════════════

export type ModelSiswa = {
  fitur: string[];
  kkm: number;
  skala: Skala;
  linear: ModelLinear;
  logistik: ModelLogistik;
};

export type MetrikSiswa = {
  linear: MetrikRegresi;
  logistik: MetrikKlasifikasi;
  /** Porsi siswa berisiko di data uji — pembanding akurasi "tebak aman semua". */
  proporsiBerisiko: number;
};

export type HasilLatih<M, K> = {
  model: M;
  metrik: K;
  jumlahLatih: number;
  jumlahUji: number;
};

export function latihModelSiswa(
  sampel: Sampel[],
  kkm: number,
  seed: number,
): HasilLatih<ModelSiswa, MetrikSiswa> {
  if (sampel.length < 10) {
    throw new Error(`Data terlalu sedikit (${sampel.length}). Minimal 10 siswa yang sudah ujian.`);
  }

  const label = (s: Sampel) => (s.nilaiUjian < kkm ? 1 : 0);
  const { latih, uji } = bagiStrata(sampel, label, 0.2, buatAcak(seed));

  const yLatih = latih.map(label);
  const berisiko = yLatih.filter((v) => v === 1).length;
  if (berisiko === 0 || berisiko === yLatih.length) {
    throw new Error(
      "Semua siswa di data latih masuk satu kelompok saja (semua tuntas atau " +
        "semua tidak tuntas). Regresi logistik butuh contoh dari kedua kelompok.",
    );
  }
  if (uji.length === 0) throw new Error("Data uji kosong.");

  const skala = pasSkala(latih.map((s) => s.x));
  const XLatih = latih.map((s) => terapkanSkala(skala, s.x));
  const XUji = uji.map((s) => terapkanSkala(skala, s.x));

  const model: ModelSiswa = {
    fitur: NAMA_FITUR,
    kkm,
    skala,
    linear: latihLinear(XLatih, latih.map((s) => s.nilaiUjian)),
    logistik: latihLogistik(XLatih, yLatih),
  };

  const yUji = uji.map(label);
  return {
    model,
    metrik: {
      linear: evaluasiRegresi(
        uji.map((s) => s.nilaiUjian),
        XUji.map((x) => klem(prediksiLinear(model.linear, x), 0, 100)),
      ),
      logistik: evaluasiKlasifikasi(
        yUji,
        XUji.map((x) => (peluangLogistik(model.logistik, x) >= 0.5 ? 1 : 0)),
      ),
      proporsiBerisiko: yUji.filter((v) => v === 1).length / yUji.length,
    },
    jumlahLatih: latih.length,
    jumlahUji: uji.length,
  };
}

export function prediksiSiswa(
  m: ModelSiswa,
  xMentah: number[],
): { nilaiUjian: number; peluangBerisiko: number } {
  const x = terapkanSkala(m.skala, xMentah);
  return {
    nilaiUjian: klem(prediksiLinear(m.linear, x), 0, 100),
    peluangBerisiko: peluangLogistik(m.logistik, x),
  };
}

// ════════════════════════════════════════════════════════════════
// BAGIAN B — Soal: Multinomial Naive Bayes menebak tingkat kesulitan
// soal baru dari kata-kata di teksnya, sebelum ada siswa yang menjawab.
//
// Label diambil otomatis dari analisis butir soal yang sudah dijawab:
// rasio skor rata-rata (skor / poin soal)
//   > 0,7  -> mudah     0,3–0,7 -> sedang     < 0,3 -> sulit
// ════════════════════════════════════════════════════════════════

export const KELAS_KESULITAN = ["mudah", "sedang", "sulit"];

/** Soal dianggap punya kesulitan "asli" setelah dijawab sebanyak ini. */
export const MIN_JAWABAN_SOAL = 5;

export function labelKesulitan(rasioSkor: number): number {
  if (rasioSkor > 0.7) return 0;
  if (rasioSkor >= 0.3) return 1;
  return 2;
}

// Kata sambung yang muncul di hampir semua soal dan tidak membedakan
// kesulitan. Kata tanya dan kata kerja perintah sengaja TIDAK dibuang,
// karena justru itu penanda level berpikir (Taksonomi Bloom).
const KATA_UMUM = new Set([
  "yang", "dan", "dari", "ini", "itu", "adalah", "untuk", "dengan", "pada",
  "dalam", "atau", "sebuah", "suatu", "tersebut", "akan", "oleh", "para",
  "juga", "telah", "sudah", "berikut", "sebagai", "secara", "maka", "jika",
  "kalau", "tidak", "bukan", "lebih", "agar", "serta",
]);

/** Ubah teks soal menjadi kumpulan kata (bag-of-words) plus penanda tipe & panjang. */
export function tokenSoal(teks: string, tipe: string): string[] {
  const kata = teks
    .toLowerCase()
    .replace(/[^a-z0-9\s]/g, " ")
    .split(/\s+/)
    .filter((k) => k.length >= 3 && !KATA_UMUM.has(k) && !/^\d+$/.test(k));
  const panjang = kata.length <= 5 ? "pendek" : kata.length <= 12 ? "sedang" : "panjang";
  return [
    ...kata,
    `_tipe_${tipe}`,
    `_panjang_${panjang}`,
    ...(/\d/.test(teks) ? ["_ada_angka"] : []),
  ];
}

export type ModelNBTeks = {
  kosakata: string[];
  /** log P(kelas) */
  logPrior: number[];
  /** log P(kata | kelas), [kelas][indeks kosakata] */
  logPeluang: number[][];
};

/** Multinomial naive bayes dengan Laplace smoothing (alpha). */
export function latihNBTeks(
  dokumen: string[][],
  y: number[],
  jumlahKelas = 3,
  alpha = 1,
): ModelNBTeks {
  const indeks = new Map<string, number>();
  for (const d of dokumen) for (const t of d) if (!indeks.has(t)) indeks.set(t, indeks.size);
  const V = indeks.size;
  const hitung = Array.from({ length: jumlahKelas }, () => new Array(V).fill(0));
  const totalKata = new Array(jumlahKelas).fill(0);
  const jumlahDok = new Array(jumlahKelas).fill(0);
  dokumen.forEach((d, i) => {
    jumlahDok[y[i]]++;
    for (const t of d) {
      hitung[y[i]][indeks.get(t)!]++;
      totalKata[y[i]]++;
    }
  });
  // Dibulatkan 4 desimal supaya model yang disimpan di database tetap kecil.
  const bulat = (v: number) => Math.round(v * 1e4) / 1e4;
  return {
    kosakata: [...indeks.keys()],
    logPrior: jumlahDok.map((n) => bulat(Math.log((n + 1) / (dokumen.length + jumlahKelas)))),
    logPeluang: hitung.map((baris, c) =>
      baris.map((n) => bulat(Math.log((n + alpha) / (totalKata[c] + alpha * V)))),
    ),
  };
}

/** Penebak siap pakai: peta kosakata dibangun sekali untuk banyak soal. */
export function penebakNBTeks(m: ModelNBTeks): (token: string[]) => number[] {
  const indeks = new Map(m.kosakata.map((k, i) => [k, i]));
  return (token) => {
    // Kata yang tidak pernah dilihat saat latihan diabaikan.
    const logPost = m.logPrior.map((lp, c) => {
      let s = lp;
      for (const t of token) {
        const j = indeks.get(t);
        if (j !== undefined) s += m.logPeluang[c][j];
      }
      return s;
    });
    const maks = Math.max(...logPost);
    const e = logPost.map((v) => Math.exp(v - maks));
    const total = e.reduce((a, b) => a + b, 0);
    return e.map((v) => v / total);
  };
}

export const argmaks = (arr: number[]) =>
  arr.reduce((iMaks, v, i) => (v > arr[iMaks] ? i : iMaks), 0);

/** Kata yang paling khas untuk tiap kelas — untuk penjelasan di laporan. */
export function kataPenentu(m: ModelNBTeks, perKelas = 6): string[][] {
  return m.logPrior.map((_, c) => {
    const skor = m.kosakata.map((k, j) => {
      const lain = m.logPeluang.filter((_, c2) => c2 !== c).map((b) => b[j]);
      return { k, s: m.logPeluang[c][j] - lain.reduce((a, b) => a + b, 0) / lain.length };
    });
    return skor
      .filter((x) => !x.k.startsWith("_"))
      .sort((a, b) => b.s - a.s)
      .slice(0, perKelas)
      .map((x) => x.k);
  });
}

export type SampelSoal = { token: string[]; label: number };

export type MetrikKesulitan = MetrikMultikelas & {
  /** Kata paling khas per kelas [mudah, sedang, sulit]. */
  kataPenentu: string[][];
  /** Akurasi bila selalu menebak kelas terbanyak — pembanding minimum. */
  akurasiTebakTerbanyak: number;
};

export function latihModelKesulitan(
  sampel: SampelSoal[],
  seed: number,
): HasilLatih<ModelNBTeks, MetrikKesulitan> {
  if (sampel.length < 15) {
    throw new Error(`Soal terlalu sedikit (${sampel.length}). Minimal 15 soal.`);
  }
  const { latih, uji } = bagiStrata(sampel, (s) => s.label, 0.2, buatAcak(seed));
  if (uji.length === 0) throw new Error("Data uji soal kosong.");

  const model = latihNBTeks(latih.map((s) => s.token), latih.map((s) => s.label));
  const tebak = penebakNBTeks(model);
  const yUji = uji.map((s) => s.label);
  const terbanyak = argmaks([0, 1, 2].map((c) => latih.filter((s) => s.label === c).length));

  return {
    model,
    metrik: {
      ...evaluasiMultikelas(yUji, uji.map((s) => argmaks(tebak(s.token))), 3),
      kataPenentu: kataPenentu(model),
      akurasiTebakTerbanyak: yUji.filter((v) => v === terbanyak).length / yUji.length,
    },
    jumlahLatih: latih.length,
    jumlahUji: uji.length,
  };
}

// ════════════════════════════════════════════════════════════════
// BAGIAN C — Percobaan: SVM menandai percobaan kuis yang mencurigakan.
// Kelas positif (1) = CURANG. Label nyata berasal dari guru yang
// menandai percobaan "memang curang" atau "wajar".
// ════════════════════════════════════════════════════════════════

export const NAMA_FITUR_PERCOBAAN = ["rasio_durasi", "pelanggaran", "lonjakan_nilai"];

export type PercobaanInfo = AttemptInfo & { id: string };

/**
 * Fitur satu percobaan:
 *   rasio_durasi   = lama mengerjakan ÷ median lama semua siswa di kuis itu
 *   pelanggaran    = berapa kali keluar dari aplikasi saat kuis
 *   lonjakan_nilai = nilai percobaan ini − rata-rata nilai siswa itu di
 *                    kuis-kuis lain (poin, skala 0–100)
 * Hanya percobaan yang sudah dinilai yang diberi fitur.
 */
export function susunFiturPercobaan(semua: PercobaanInfo[]): Map<string, number[]> {
  const durasiPerKuis = new Map<string, number[]>();
  const nilaiPerSiswa = new Map<string, { id: string; p: number }[]>();
  for (const a of semua) {
    const d = durasiDetik(a);
    if (d !== null) {
      if (!durasiPerKuis.has(a.quiz_id)) durasiPerKuis.set(a.quiz_id, []);
      durasiPerKuis.get(a.quiz_id)!.push(d);
    }
    const p = persen(a);
    if (p !== null) {
      if (!nilaiPerSiswa.has(a.student_id)) nilaiPerSiswa.set(a.student_id, []);
      nilaiPerSiswa.get(a.student_id)!.push({ id: a.id, p });
    }
  }
  const medianDurasi = new Map<string, number>();
  for (const [id, ds] of durasiPerKuis) {
    const m = median(ds);
    if (m !== null && m > 0) medianDurasi.set(id, m);
  }

  const hasil = new Map<string, number[]>();
  for (const a of semua) {
    const p = persen(a);
    if (p === null) continue;
    const d = durasiDetik(a);
    const m = medianDurasi.get(a.quiz_id);
    const lain = (nilaiPerSiswa.get(a.student_id) ?? []).filter((x) => x.id !== a.id);
    // Belum ada kuis lain sebagai pembanding: anggap tidak ada lonjakan.
    const rataLain = lain.length ? lain.reduce((t, x) => t + x.p, 0) / lain.length : p;
    hasil.set(a.id, [d !== null && m ? d / m : 1, Number(a.violation_count ?? 0), p - rataLain]);
  }
  return hasil;
}

export type SampelPercobaan = { x: number[]; curang: number };

export type ModelCurang = { fitur: string[]; skala: Skala; svm: ModelSVM };

export type MetrikCurang = MetrikKlasifikasi & {
  /** Porsi percobaan curang di data uji. */
  proporsiCurang: number;
};

export function latihModelCurang(
  sampel: SampelPercobaan[],
  seed: number,
): HasilLatih<ModelCurang, MetrikCurang> {
  if (sampel.length < 15) {
    throw new Error(`Percobaan terlalu sedikit (${sampel.length}). Minimal 15.`);
  }
  const { latih, uji } = bagiStrata(sampel, (s) => s.curang, 0.2, buatAcak(seed));
  const yLatih = latih.map((s) => s.curang);
  const nCurang = yLatih.filter((v) => v === 1).length;
  if (nCurang === 0 || nCurang === yLatih.length) {
    throw new Error("SVM butuh contoh percobaan curang dan wajar sekaligus.");
  }
  if (uji.length === 0) throw new Error("Data uji percobaan kosong.");

  const skala = pasSkala(latih.map((s) => s.x));
  const model: ModelCurang = {
    fitur: NAMA_FITUR_PERCOBAAN,
    skala,
    svm: latihSVM(latih.map((s) => terapkanSkala(skala, s.x)), yLatih, { seimbang: true }),
  };
  const yUji = uji.map((s) => s.curang);
  return {
    model,
    metrik: {
      ...evaluasiKlasifikasi(
        yUji,
        uji.map((s) => (skorCurang(model, s.x) >= 0 ? 1 : 0)),
      ),
      proporsiCurang: yUji.filter((v) => v === 1).length / yUji.length,
    },
    jumlahLatih: latih.length,
    jumlahUji: uji.length,
  };
}

/** Positif = mencurigakan. */
export function skorCurang(m: ModelCurang, xMentah: number[]): number {
  return skorSVM(m.svm, terapkanSkala(m.skala, xMentah));
}
