// Data tiruan KHUSUS UNTUK ml.test.ts.
//
// Aplikasi hanya melatih model dari data kuis siswa sungguhan; file ini
// tidak boleh diimpor oleh Edge Function mana pun. Pembangkit di bawah
// hanya dipakai supaya unit test punya data yang cukup banyak dan
// polanya diketahui, sehingga perilaku algoritma bisa diperiksa.

import {
  buatAcak,
  hitungTren,
  tokenSoal,
  type Sampel,
  type SampelPercobaan,
  type SampelSoal,
} from "./ml.ts";

const klem = (v: number, lo: number, hi: number) =>
  Math.min(hi, Math.max(lo, v));

function normal(acak: () => number, rata: number, sd: number): number {
  // Box-Muller
  const u1 = Math.max(acak(), 1e-12);
  const u2 = acak();
  return rata + sd * Math.sqrt(-2 * Math.log(u1)) * Math.cos(2 * Math.PI * u2);
}

function poisson(acak: () => number, lambda: number): number {
  // Knuth — cukup untuk lambda kecil seperti jumlah pelanggaran.
  const batas = Math.exp(-lambda);
  let k = 0;
  let p = 1;
  do {
    k++;
    p *= acak();
  } while (p > batas);
  return k - 1;
}

/**
 * Siswa tiruan (fitur + nilai ujian) yang mengikuti pola sekolah pada umumnya.
 *
 *   kemampuan   ~ N(72, 11)
 *   kerajinan   ~ N(0.85, 0.12)       dibatasi 0.3..1
 *   tren        ~ N(0, 1.5)           poin per kuis
 *   curang      ~ Bernoulli(0.12)     nilai harian naik 8, ujian turun 6
 *   nilai ujian = 0.85·kemampuan + 17 + 2.5·tren
 *                 + 25·(kerajinan − 0.85) − 6·curang + N(0, 6)
 */
export function dataSintetis(n: number, seed: number): Sampel[] {
  const acak = buatAcak(seed);
  const hasil: Sampel[] = [];
  const jumlahKuis = 4;

  for (let i = 0; i < n; i++) {
    const kemampuan = normal(acak, 72, 11);
    const rajin = klem(normal(acak, 0.85, 0.12), 0.3, 1);
    const tren = normal(acak, 0, 1.5);
    const curang = acak() < 0.12;

    const dikerjakan = Math.max(1, Math.round(rajin * jumlahKuis));
    const nilai: number[] = [];
    for (let j = 0; j < dikerjakan; j++) {
      nilai.push(
        klem(
          kemampuan + tren * (j - 1.5) + normal(acak, 0, 7) + (curang ? 8 : 0),
          0,
          100,
        ),
      );
    }

    // Siswa yang kemampuannya rendah atau curang cenderung selesai lebih cepat.
    const rasioDurasi = klem(
      normal(acak, 1 + (kemampuan - 72) / 120, 0.25) * (curang ? 0.7 : 1),
      0.2,
      2.5,
    );
    const pelanggaran = poisson(acak, curang ? 2.5 : 0.3);

    const nilaiUjian = klem(
      0.85 * kemampuan + 17 + 2.5 * tren + 25 * (rajin - 0.85) -
        (curang ? 6 : 0) + normal(acak, 0, 6),
      0,
      100,
    );

    hasil.push({
      x: [
        nilai.reduce((a, b) => a + b, 0) / nilai.length,
        hitungTren(nilai),
        Math.min(...nilai),
        dikerjakan / jumlahKuis,
        rasioDurasi,
        pelanggaran,
      ],
      nilaiUjian,
    });
  }
  return hasil;
}

const TOPIK_SINTETIS = [
  "fotosintesis", "ekosistem", "sel hewan", "sistem pencernaan", "gaya gravitasi",
  "energi kinetik", "pecahan", "persamaan linear", "bilangan prima", "teks prosedur",
  "kalimat efektif", "proklamasi kemerdekaan", "globalisasi", "siklus air", "magnet",
  "listrik statis", "rantai makanan", "perubahan wujud zat", "teorema pythagoras",
  "sistem pernapasan", "kerajaan majapahit", "puisi rakyat", "perbandingan senilai",
];

// Pola soal per level mengikuti kata kerja operasional Taksonomi Bloom:
// C1–C2 (mengingat, memahami), C3 (menerapkan), C4–C6 (menganalisis,
// mengevaluasi, mencipta). {a}/{b} = topik, {n} = angka.
const POLA_SOAL = [
  [
    "Apa yang dimaksud dengan {a}?",
    "Sebutkan contoh {a}!",
    "Apa nama lain dari {a}?",
    "Siapa tokoh yang dikenal dalam {a}?",
    "{a} termasuk ke dalam golongan apa?",
    "Manakah yang merupakan contoh {a}?",
    "Pengertian {a} adalah",
    "Tuliskan definisi {a}.",
  ],
  [
    "Hitunglah {a} jika diketahui nilainya {n}.",
    "Mengapa {a} dapat memengaruhi {b}?",
    "Bedakan antara {a} dan {b}.",
    "Tentukan hasil {a} berikut ini: {n} dan {n}.",
    "Bagaimana cara kerja {a}?",
    "Gunakan konsep {a} untuk menyelesaikan soal berikut.",
    "Jelaskan proses terjadinya {a}.",
    "Ubahlah {a} menjadi bentuk {b}.",
  ],
  [
    "Analisislah hubungan antara {a} dan {b} beserta alasannya.",
    "Evaluasilah pernyataan berikut tentang {a} dan berikan argumen yang kuat.",
    "Rancanglah percobaan sederhana untuk membuktikan {a}.",
    "Bandingkan kelebihan dan kekurangan {a} dengan {b}, lalu simpulkan.",
    "Buktikan bahwa {a} berpengaruh terhadap {b} dengan menyertakan data.",
    "Kritisilah penerapan {a} dalam kehidupan sehari-hari.",
    "Susunlah strategi untuk mengatasi masalah {a} dan nilailah kelemahannya.",
    "Temukan pola dari {a} dan {b}, kemudian generalisasikan.",
  ],
];

/**
 * Soal tiruan untuk menguji naive bayes.
 *
 *   level  = bergiliran mudah, sedang, sulit
 *   teks   = pola acak dari level itu, diisi topik & angka acak
 *   tipe   = pilihan ganda dengan peluang 85% / 60% / 30% per level
 *   label  = level, kecuali 15% digeser satu tingkat (derau: soal yang
 *            "kelihatan" mudah ternyata sulit bagi siswa, dan sebaliknya)
 */
export function soalSintetis(n: number, seed: number): SampelSoal[] {
  const acak = buatAcak(seed);
  const pilih = <T>(arr: T[]) => arr[Math.floor(acak() * arr.length)];
  const hasil: SampelSoal[] = [];
  for (let i = 0; i < n; i++) {
    const level = i % 3;
    const teks = pilih(POLA_SOAL[level])
      .replace("{a}", pilih(TOPIK_SINTETIS))
      .replace("{b}", pilih(TOPIK_SINTETIS))
      .replace(/\{n\}/g, () => String(Math.floor(acak() * 90) + 2));
    const tipe = acak() < [0.85, 0.6, 0.3][level] ? "multiple_choice" : "essay";
    let label = level;
    if (acak() < 0.15) label = klem(level + (acak() < 0.5 ? -1 : 1), 0, 2);
    hasil.push({ token: tokenSoal(teks, tipe), label });
  }
  return hasil;
}

/**
 * Percobaan tiruan untuk menguji SVM.
 *
 *   curang ~ Bernoulli(0.15)
 *   wajar  : rasio_durasi ~ N(1, 0.3), pelanggaran ~ Poisson(0.25), lonjakan ~ N(0, 10)
 *            10% di antaranya "siswa cepat & pintar": rasio ~ N(0.5, 0.15),
 *            sengaja mirip pola curang supaya model tidak terlalu mudah.
 *   curang, salah satu dari tiga pola:
 *     40% buka contekan : rasio N(0.9, 0.3),  pelanggaran Poisson(3),   lonjakan N(15, 10)
 *     40% kunci bocor   : rasio N(0.4, 0.15), pelanggaran Poisson(0.3), lonjakan N(25, 10)
 *     20% campuran      : rasio N(0.6, 0.2),  pelanggaran Poisson(1.5), lonjakan N(18, 10)
 */
export function percobaanSintetis(n: number, seed: number): SampelPercobaan[] {
  const acak = buatAcak(seed);
  const hasil: SampelPercobaan[] = [];
  for (let i = 0; i < n; i++) {
    const curang = acak() < 0.15;
    let rasio: number;
    let pelanggaran: number;
    let lonjakan: number;
    if (!curang) {
      const cepat = acak() < 0.1;
      rasio = cepat ? normal(acak, 0.5, 0.15) : normal(acak, 1, 0.3);
      pelanggaran = poisson(acak, 0.25);
      lonjakan = normal(acak, 0, 10);
    } else {
      const pola = acak();
      if (pola < 0.4) {
        rasio = normal(acak, 0.9, 0.3);
        pelanggaran = poisson(acak, 3);
        lonjakan = normal(acak, 15, 10);
      } else if (pola < 0.8) {
        rasio = normal(acak, 0.4, 0.15);
        pelanggaran = poisson(acak, 0.3);
        lonjakan = normal(acak, 25, 10);
      } else {
        rasio = normal(acak, 0.6, 0.2);
        pelanggaran = poisson(acak, 1.5);
        lonjakan = normal(acak, 18, 10);
      }
    }
    hasil.push({
      x: [klem(rasio, 0.1, 3), pelanggaran, klem(lonjakan, -100, 100)],
      curang: curang ? 1 : 0,
    });
  }
  return hasil;
}
