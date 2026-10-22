import 'package:equatable/equatable.dart';

/// Nama fitur siswa yang mudah dibaca guru. Urutannya harus sama dengan
/// `NAMA_FITUR` di supabase/functions/_shared/ml.ts.
const labelFiturMl = <String, String>{
  'rata_harian': 'Rata-rata nilai harian',
  'tren': 'Tren nilai (naik/turun)',
  'nilai_min': 'Nilai harian terendah',
  'rasio_dikerjakan': 'Rasio kuis dikerjakan',
  'rasio_durasi': 'Lama mengerjakan vs teman',
  'rata_pelanggaran': 'Pelanggaran anti-curang',
};

/// Sama dengan `NAMA_FITUR_PERCOBAAN` di ml.ts.
const labelFiturPercobaan = <String, String>{
  'rasio_durasi': 'Lama mengerjakan vs teman',
  'pelanggaran': 'Keluar aplikasi saat kuis',
  'lonjakan_nilai': 'Nilai di atas biasanya',
};

double _angka(dynamic v) => (v as num?)?.toDouble() ?? 0;

List<double> _daftar(dynamic v) =>
    v is List ? v.map(_angka).toList() : const <double>[];

Map<String, dynamic> _peta(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : const <String, dynamic>{};

/// Data latih satu model. Model hanya belajar dari data siswa sungguhan;
/// bila datanya belum cukup, model itu tidak dilatih dan [alasan] terisi.
class InfoDataMl extends Equatable {
  const InfoDataMl({
    required this.jumlahData,
    required this.jumlahLatih,
    required this.jumlahUji,
    this.alasan,
  });

  /// Banyak contoh nyata yang tersedia (siswa / soal / percobaan).
  final int jumlahData;
  final int jumlahLatih;
  final int jumlahUji;

  /// Kenapa model belum dilatih; null bila sudah terlatih.
  final String? alasan;

  bool get terlatih => alasan == null;

  factory InfoDataMl.fromJson(Map<String, dynamic> j) => InfoDataMl(
        jumlahData: _angka(j['jumlahData']).round(),
        jumlahLatih: _angka(j['jumlahLatih']).round(),
        jumlahUji: _angka(j['jumlahUji']).round(),
        alasan: j['alasan'] as String?,
      );

  @override
  List<Object?> get props => [jumlahData, jumlahLatih, jumlahUji, alasan];
}

class MetrikKlasifikasi extends Equatable {
  const MetrikKlasifikasi({
    required this.akurasi,
    required this.presisi,
    required this.recall,
    required this.f1,
    required this.tp,
    required this.fp,
    required this.tn,
    required this.fn,
  });

  final double akurasi;
  final double presisi;
  final double recall;
  final double f1;

  // Kelas positif = berisiko tidak tuntas (logistik) / curang (SVM).
  final int tp;
  final int fp;
  final int tn;
  final int fn;

  factory MetrikKlasifikasi.fromJson(Map<String, dynamic> j) {
    return MetrikKlasifikasi(
      akurasi: _angka(j['akurasi']),
      presisi: _angka(j['presisi']),
      recall: _angka(j['recall']),
      f1: _angka(j['f1']),
      tp: _angka(j['tp']).round(),
      fp: _angka(j['fp']).round(),
      tn: _angka(j['tn']).round(),
      fn: _angka(j['fn']).round(),
    );
  }

  @override
  List<Object?> get props => [akurasi, presisi, recall, f1, tp, fp, tn, fn];
}

class MetrikRegresi extends Equatable {
  const MetrikRegresi({required this.mae, required this.rmse, required this.r2});

  /// Rata-rata selisih mutlak tebakan dengan nilai asli (poin).
  final double mae;
  final double rmse;

  /// Proporsi variasi nilai ujian yang bisa dijelaskan model (0–1).
  final double r2;

  factory MetrikRegresi.fromJson(Map<String, dynamic> j) => MetrikRegresi(
        mae: _angka(j['mae']),
        rmse: _angka(j['rmse']),
        r2: _angka(j['r2']),
      );

  @override
  List<Object?> get props => [mae, rmse, r2];
}

enum TingkatKesulitan {
  mudah('Mudah'),
  sedang('Sedang'),
  sulit('Sulit');

  const TingkatKesulitan(this.label);
  final String label;

  static TingkatKesulitan? fromString(String? v) =>
      TingkatKesulitan.values.where((t) => t.name == v).firstOrNull;
}

/// Evaluasi naive bayes tingkat kesulitan soal (3 kelas).
class MetrikKesulitan extends Equatable {
  const MetrikKesulitan({
    required this.akurasi,
    required this.f1Makro,
    required this.f1PerKelas,
    required this.matriks,
    required this.kataPenentu,
    required this.akurasiTebakTerbanyak,
  });

  final double akurasi;
  final double f1Makro;
  final List<double> f1PerKelas;

  /// matriks[asli][tebakan], urutan [mudah, sedang, sulit].
  final List<List<int>> matriks;

  /// Kata paling khas tiap kelas, urutan [mudah, sedang, sulit].
  final List<List<String>> kataPenentu;
  final double akurasiTebakTerbanyak;

  factory MetrikKesulitan.fromJson(Map<String, dynamic> j) => MetrikKesulitan(
        akurasi: _angka(j['akurasi']),
        f1Makro: _angka(j['f1Makro']),
        f1PerKelas: (j['perKelas'] as List? ?? const [])
            .map((k) => _angka(_peta(k)['f1']))
            .toList(),
        matriks: (j['matriks'] as List? ?? const [])
            .map((b) => _daftar(b).map((v) => v.round()).toList())
            .toList(),
        kataPenentu: (j['kataPenentu'] as List? ?? const [])
            .map((b) => (b as List).cast<String>())
            .toList(),
        akurasiTebakTerbanyak: _angka(j['akurasiTebakTerbanyak']),
      );

  @override
  List<Object?> get props => [akurasi, f1Makro, matriks];
}

/// Hasil satu kali pelatihan: tiap algoritma dengan kegunaannya sendiri.
///
/// - Regresi linear  : perkiraan nilai ujian siswa
/// - Regresi logistik: peluang siswa tidak tuntas
/// - Naive bayes     : tingkat kesulitan soal
/// - SVM             : percobaan kuis yang mencurigakan
///
/// Model yang datanya belum cukup tidak dilatih; cek `terlatih` pada
/// [dataSiswa], [dataKesulitan], dan [dataCurang] sebelum membaca metriknya.
class PelatihanMl extends Equatable {
  const PelatihanMl({
    required this.id,
    required this.dilatihPada,
    required this.kkm,
    required this.seed,
    required this.dataSiswa,
    required this.fitur,
    required this.bobotLinear,
    required this.bobotLogistik,
    required this.linear,
    required this.logistik,
    required this.proporsiBerisiko,
    required this.dataKesulitan,
    required this.kesulitan,
    required this.dataCurang,
    required this.curang,
    required this.proporsiCurang,
    required this.fiturCurang,
    required this.bobotCurang,
  });

  final String id;
  final DateTime dilatihPada;
  final double kkm;
  final int seed;

  // ── Siswa: regresi linear & logistik ─────────────
  final InfoDataMl dataSiswa;
  final List<String> fitur;

  /// Bobot pada skala terstandarisasi, jadi besarnya bisa dibandingkan
  /// antar fitur. Positif pada logistik = menaikkan risiko.
  final List<double> bobotLinear;
  final List<double> bobotLogistik;
  final MetrikRegresi linear;
  final MetrikKlasifikasi logistik;

  /// Porsi siswa berisiko di data uji. 1 − nilai ini = akurasi bila
  /// menebak "aman" untuk semua siswa — batas bawah yang harus dikalahkan.
  final double proporsiBerisiko;

  // ── Soal: naive bayes ────────────────────────────
  final InfoDataMl dataKesulitan;
  final MetrikKesulitan kesulitan;

  // ── Percobaan: SVM ───────────────────────────────
  final InfoDataMl dataCurang;
  final MetrikKlasifikasi curang;
  final double proporsiCurang;
  final List<String> fiturCurang;

  /// Positif = membuat percobaan makin mencurigakan.
  final List<double> bobotCurang;

  double get akurasiTebakAman => 1 - proporsiBerisiko;

  /// Baris versi lama (≤ 2) sebagian dilatih dengan data sintetis, jadi
  /// tidak dipakai lagi dan harus dilatih ulang dengan data nyata.
  static bool versiDidukung(Map<String, dynamic> j) =>
      _peta(j['model'])['versi'] == 3;

  factory PelatihanMl.fromJson(Map<String, dynamic> j) {
    final model = _peta(j['model']);
    final metrik = _peta(j['metrik']);
    final mSiswa = _peta(model['siswa']);
    final kSiswa = _peta(metrik['siswa']);
    final kKesulitan = _peta(metrik['kesulitan']);
    final mCurang = _peta(model['curang']);
    final kCurang = _peta(metrik['curang']);

    return PelatihanMl(
      id: j['id'] as String,
      dilatihPada: DateTime.parse(j['dilatih_pada'] as String).toLocal(),
      kkm: _angka(j['kkm']),
      seed: _angka(j['seed']).round(),
      dataSiswa: InfoDataMl.fromJson(kSiswa),
      fitur: (mSiswa['fitur'] as List? ?? const []).cast<String>(),
      bobotLinear: _daftar(_peta(mSiswa['linear'])['bobot']),
      bobotLogistik: _daftar(_peta(mSiswa['logistik'])['bobot']),
      linear: MetrikRegresi.fromJson(_peta(kSiswa['linear'])),
      logistik: MetrikKlasifikasi.fromJson(_peta(kSiswa['logistik'])),
      proporsiBerisiko: _angka(kSiswa['proporsiBerisiko']),
      dataKesulitan: InfoDataMl.fromJson(kKesulitan),
      kesulitan: MetrikKesulitan.fromJson(kKesulitan),
      dataCurang: InfoDataMl.fromJson(kCurang),
      curang: MetrikKlasifikasi.fromJson(kCurang),
      proporsiCurang: _angka(kCurang['proporsiCurang']),
      fiturCurang: (mCurang['fitur'] as List? ?? const []).cast<String>(),
      bobotCurang: _daftar(_peta(mCurang['svm'])['bobot']),
    );
  }

  @override
  List<Object?> get props => [id, dilatihPada, kkm, dataSiswa];
}

/// Status siswa dalam bahasa sehari-hari, untuk guru yang tidak perlu
/// tahu cara kerja tiap algoritma.
enum StatusRisiko {
  perluDibantu('Perlu dibantu'),
  perhatikan('Perhatikan'),
  aman('Aman'),
  belumAdaData('Belum bisa ditebak');

  const StatusRisiko(this.label);
  final String label;
}

/// Perkiraan untuk satu siswa di satu mapel.
class PrediksiSiswa extends Equatable {
  const PrediksiSiswa({
    required this.studentId,
    required this.fullName,
    required this.cukupData,
    this.rataHarian,
    this.fitur = const [],
    this.nilaiUjianAktual,
    this.prediksiNilai,
    this.peluangBerisiko,
  });

  final String studentId;
  final String fullName;

  /// False bila siswa belum punya satu pun nilai harian.
  final bool cukupData;

  final double? rataHarian;

  /// Fitur mentah dengan urutan [labelFiturMl]; kosong bila belum cukup data.
  final List<double> fitur;
  final double? nilaiUjianAktual;

  /// Regresi linear: perkiraan nilai ujian (0–100).
  final double? prediksiNilai;

  /// Regresi logistik: peluang tidak tuntas (0–1).
  final double? peluangBerisiko;

  /// Ambang peluang tidak tuntas.
  static const ambangPerluDibantu = .5;
  static const ambangPerhatikan = .3;

  factory PrediksiSiswa.fromJson(Map<String, dynamic> j) {
    final fitur = _daftar(j['fitur']);
    double? opsional(String k) => (j[k] as num?)?.toDouble();
    return PrediksiSiswa(
      studentId: j['student_id'] as String,
      fullName: j['full_name'] as String? ?? '(tanpa nama)',
      cukupData: j['cukup_data'] as bool? ?? false,
      rataHarian: fitur.isEmpty ? null : fitur.first,
      fitur: fitur,
      nilaiUjianAktual: opsional('nilai_ujian_aktual'),
      prediksiNilai: opsional('prediksi_nilai'),
      peluangBerisiko: opsional('peluang_berisiko'),
    );
  }

  /// Peluang ≥ 50% = perlu dibantu. Peluang ≥ 30%, atau perkiraan nilai
  /// di bawah KKM, cukup untuk diperhatikan.
  StatusRisiko status(double kkm) {
    if (!cukupData) return StatusRisiko.belumAdaData;
    final p = peluangBerisiko ?? 0;
    if (p >= ambangPerluDibantu) return StatusRisiko.perluDibantu;
    if (p >= ambangPerhatikan || (prediksiNilai ?? 100) < kkm) {
      return StatusRisiko.perhatikan;
    }
    return StatusRisiko.aman;
  }

  /// Alasan yang bisa ditindaklanjuti guru, dibaca langsung dari fitur.
  /// Ambangnya sengaja sederhana supaya mudah dijelaskan.
  List<String> alasan(double kkm) {
    if (fitur.length < 6) return const [];
    final [rata, tren, minimum, rasioKerja, rasioDurasi, pelanggaran] = fitur;
    String bulat(double v) => v.round().toString();
    return [
      if (rata < kkm) 'Rata-rata nilai harian ${bulat(rata)}, di bawah KKM',
      if (tren <= -3) 'Nilainya turun dari kuis ke kuis',
      if (minimum < kkm - 25 && rata >= kkm)
        'Pernah mendapat nilai sangat rendah (${bulat(minimum)})',
      if (rasioKerja < .75)
        'Baru mengerjakan ${bulat(rasioKerja * 100)}% kuis harian',
      if (rasioDurasi < .6) 'Mengerjakan jauh lebih cepat dari teman sekelas',
      if (pelanggaran >= 1) 'Sering keluar aplikasi saat mengerjakan kuis',
    ];
  }

  @override
  List<Object?> get props => [studentId, prediksiNilai, peluangBerisiko];
}

class HasilPrediksi extends Equatable {
  const HasilPrediksi({
    required this.kkm,
    required this.dilatihPada,
    required this.siswa,
    this.alasan,
  });

  final double kkm;
  final DateTime dilatihPada;
  final List<PrediksiSiswa> siswa;

  /// Terisi bila model siswa belum bisa dilatih (data nyata belum cukup);
  /// [siswa] kosong dalam kasus ini.
  final String? alasan;

  /// Paling berisiko di atas: peluang terbesar dulu, lalu prediksi nilai terendah.
  List<PrediksiSiswa> get urutRisiko {
    final urut = siswa.toList()
      ..sort((a, b) {
        if (a.cukupData != b.cukupData) return a.cukupData ? -1 : 1;
        final p = (b.peluangBerisiko ?? 0).compareTo(a.peluangBerisiko ?? 0);
        if (p != 0) return p;
        return (a.prediksiNilai ?? 101).compareTo(b.prediksiNilai ?? 101);
      });
    return urut;
  }

  @override
  List<Object?> get props => [kkm, dilatihPada, siswa, alasan];
}

/// Tebakan naive bayes untuk satu soal.
class PrediksiSoal extends Equatable {
  const PrediksiSoal({
    required this.questionId,
    required this.peluang,
    required this.tebakan,
    required this.jumlahJawaban,
    this.rasioSkor,
    this.kesulitanAsli,
  });

  final String questionId;

  /// Peluang [mudah, sedang, sulit].
  final List<double> peluang;
  final TingkatKesulitan tebakan;
  final int jumlahJawaban;

  /// Rata-rata skor ÷ poin soal (0–1), dari jawaban yang sudah dinilai.
  final double? rasioSkor;

  /// Hasil analisis butir soal; null bila jawaban belum cukup.
  final TingkatKesulitan? kesulitanAsli;

  double get keyakinan =>
      peluang.length > tebakan.index ? peluang[tebakan.index] : 0;

  factory PrediksiSoal.fromJson(Map<String, dynamic> j) => PrediksiSoal(
        questionId: j['question_id'] as String,
        peluang: _daftar(j['peluang']),
        tebakan: TingkatKesulitan.fromString(j['tebakan'] as String?) ??
            TingkatKesulitan.sedang,
        jumlahJawaban: _angka(j['jumlah_jawaban']).round(),
        rasioSkor: (j['rasio_skor'] as num?)?.toDouble(),
        kesulitanAsli: TingkatKesulitan.fromString(j['kesulitan_asli'] as String?),
      );

  @override
  List<Object?> get props => [questionId, tebakan, kesulitanAsli];
}

/// Penilaian SVM untuk satu percobaan kuis.
class PrediksiPercobaan extends Equatable {
  const PrediksiPercobaan({
    required this.attemptId,
    required this.studentId,
    required this.rasioDurasi,
    required this.pelanggaran,
    required this.lonjakanNilai,
    required this.perluDicek,
    this.skor,
    this.ditandaiCurang,
  });

  final String attemptId;
  final String studentId;

  /// Lama mengerjakan ÷ median teman (1 = sama seperti biasanya).
  final double rasioDurasi;
  final int pelanggaran;

  /// Nilai kuis ini dikurangi rata-rata nilai siswa itu di kuis lain (poin).
  final double lonjakanNilai;

  /// Jarak ke garis pemisah SVM; positif = mencurigakan. Null bila SVM
  /// belum terlatih — percobaan tetap tampil supaya bisa ditandai guru.
  final double? skor;
  final bool perluDicek;

  /// Tanda dari guru: true curang, false wajar, null belum ditinjau.
  final bool? ditandaiCurang;

  factory PrediksiPercobaan.fromJson(Map<String, dynamic> j) {
    final x = _daftar(j['fitur']);
    return PrediksiPercobaan(
      attemptId: j['attempt_id'] as String,
      studentId: j['student_id'] as String,
      rasioDurasi: x.isNotEmpty ? x[0] : 1,
      pelanggaran: x.length > 1 ? x[1].round() : 0,
      lonjakanNilai: x.length > 2 ? x[2] : 0,
      skor: (j['skor'] as num?)?.toDouble(),
      perluDicek: j['perlu_dicek'] as bool? ?? false,
      ditandaiCurang: j['ditandai_curang'] as bool?,
    );
  }

  bool get dinilai => skor != null;

  /// Penjelasan dalam bahasa sehari-hari.
  List<String> get alasan => [
        if (rasioDurasi < .6)
          'Selesai jauh lebih cepat dari teman '
              '(${(rasioDurasi * 100).round()}% dari waktu biasanya)',
        if (pelanggaran >= 1) 'Keluar aplikasi $pelanggaran kali',
        if (lonjakanNilai >= 15)
          'Nilainya ${lonjakanNilai.round()} poin di atas biasanya',
      ];

  @override
  List<Object?> get props => [attemptId, skor, ditandaiCurang];
}
