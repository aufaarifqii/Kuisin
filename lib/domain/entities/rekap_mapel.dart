import 'package:equatable/equatable.dart';

import '../../core/constants/app_enums.dart';

/// Status rekap. Sekali `dikirim`, isinya terkunci di database.
enum RekapStatus {
  draft('draft'),
  dikirim('dikirim');

  const RekapStatus(this.value);
  final String value;

  static RekapStatus fromString(String? value) =>
      value == 'dikirim' ? RekapStatus.dikirim : RekapStatus.draft;

  bool get isTerkirim => this == RekapStatus.dikirim;

  String get label => this == RekapStatus.dikirim ? 'Sudah dikirim' : 'Draft';
}

/// Jenis kelamin siswa untuk kolom JK di buku rekap.
enum Gender {
  lakiLaki('L'),
  perempuan('P');

  const Gender(this.value);
  final String value;

  static Gender? fromString(String? value) {
    if (value == 'L') return Gender.lakiLaki;
    if (value == 'P') return Gender.perempuan;
    return null;
  }

  String get label => this == Gender.lakiLaki ? 'Laki-laki' : 'Perempuan';
}

/// Satu kolom nilai pada rekap mapel — mewakili satu kuis.
///
/// [urutan] dihitung per jenis, jadi kuis ulangan harian ketiga tampil
/// sebagai "3" di bawah judul grup "Ulangan Harian".
class RekapKolomQuiz extends Equatable {
  const RekapKolomQuiz({
    required this.quizId,
    required this.title,
    required this.jenis,
    required this.jenisLabel,
    required this.urutan,
    required this.bobot,
    this.bobotBawaan = true,
  });

  final String quizId;
  final String title;
  final String jenis;
  final String jenisLabel;
  final int urutan;

  /// Bobot yang benar-benar dipakai saat menghitung rata-rata.
  final double bobot;

  /// True bila guru belum mengisi bobot kuis ini, jadi memakai bawaan jenisnya.
  final bool bobotBawaan;

  factory RekapKolomQuiz.fromJson(Map<String, dynamic> json) {
    final jenis = json['jenis'] as String? ?? '';
    return RekapKolomQuiz(
      quizId: json['quiz_id'] as String,
      title: json['title'] as String? ?? '(tanpa judul)',
      jenis: jenis,
      jenisLabel: json['jenis_label'] as String? ??
          QuizJenis.fromString(jenis)?.label ??
          jenis,
      urutan: (json['urutan'] as num?)?.toInt() ?? 1,
      bobot: (json['bobot'] as num?)?.toDouble() ?? 0,
      bobotBawaan: json['bobot_bawaan'] as bool? ?? true,
    );
  }

  @override
  List<Object?> get props =>
      [quizId, title, jenis, jenisLabel, urutan, bobot, bobotBawaan];
}

/// Satu baris nilai siswa dalam rekap mapel.
class RekapMapelSiswa extends Equatable {
  const RekapMapelSiswa({
    required this.studentId,
    required this.fullName,
    this.gender,
    this.rataRata,
    this.jumlah,
    this.jumlahQuiz = 0,
    this.belumDinilai = 0,
    this.nilaiPerQuiz = const {},
  });

  final String studentId;
  final String fullName;
  final Gender? gender;

  /// Null berarti siswa belum punya satu pun nilai di mapel ini.
  final double? rataRata;

  /// Penjumlahan mentah semua nilai kuis — kolom "Jumlah" di buku rekap.
  final double? jumlah;

  /// Banyak quiz yang ikut dihitung (percobaan ke-1 dan sudah dinilai).
  final int jumlahQuiz;

  /// Percobaan ke-1 yang esainya belum dinilai guru, jadi belum ikut hitungan.
  final int belumDinilai;

  /// Nilai tiap kuis: { quizId: persen }. Kuis yang belum dikerjakan absen.
  final Map<String, double> nilaiPerQuiz;

  bool get adaNilai => rataRata != null;

  double? nilai(String quizId) => nilaiPerQuiz[quizId];

  @override
  List<Object?> get props => [
        studentId,
        fullName,
        gender,
        rataRata,
        jumlah,
        jumlahQuiz,
        belumDinilai,
        nilaiPerQuiz,
      ];
}

/// Ringkasan quiz yang dipakai (atau terlewat) dalam rekap.
class RekapQuizInfo extends Equatable {
  const RekapQuizInfo({required this.id, required this.title, this.jenis});

  final String id;
  final String title;
  final QuizJenis? jenis;

  @override
  List<Object?> get props => [id, title, jenis];
}

/// Rekap nilai satu mapel pada satu kelas.
class RekapMapel extends Equatable {
  const RekapMapel({
    required this.rekapId,
    required this.subjectId,
    required this.status,
    this.subjectName,
    this.classId,
    this.className,
    this.tahunAjaran,
    this.semester,
    this.dikirimPada,
    this.kolom = const [],
    this.siswa = const [],
    this.barisJumlah = const {},
    this.barisRataRata = const {},
    this.quizDihitung = const [],
    this.quizTanpaJenis = const [],
  });

  final String rekapId;
  final String subjectId;
  final RekapStatus status;
  final String? subjectName;
  final String? classId;
  final String? className;
  final String? tahunAjaran;

  /// 'ganjil' atau 'genap'.
  final String? semester;
  final DateTime? dikirimPada;

  /// Kolom nilai, sudah terurut per jenis lalu per tanggal pembuatan kuis.
  final List<RekapKolomQuiz> kolom;

  final List<RekapMapelSiswa> siswa;

  /// Baris kaki tabel: total nilai seluruh siswa per kuis.
  final Map<String, double> barisJumlah;

  /// Baris kaki tabel: rata-rata kelas per kuis.
  final Map<String, double> barisRataRata;

  /// Quiz mapel ini yang sudah diberi jenis dan ikut perhitungan.
  final List<RekapQuizInfo> quizDihitung;

  /// Quiz mapel ini yang belum diberi jenis — penyebab nilai terlihat kosong.
  final List<RekapQuizInfo> quizTanpaJenis;

  bool get terkunci => status.isTerkirim;

  int get siswaBernilai => siswa.where((s) => s.adaNilai).length;

  /// Kolom dikelompokkan per jenis, urutan grup mengikuti urutan [kolom].
  List<MapEntry<String, List<RekapKolomQuiz>>> get kolomPerJenis {
    final grup = <String, List<RekapKolomQuiz>>{};
    for (final k in kolom) {
      grup.putIfAbsent(k.jenisLabel, () => []).add(k);
    }
    return grup.entries.toList();
  }

  @override
  List<Object?> get props => [
        rekapId,
        subjectId,
        status,
        subjectName,
        classId,
        className,
        tahunAjaran,
        semester,
        dikirimPada,
        kolom,
        siswa,
        barisJumlah,
        barisRataRata,
        quizDihitung,
        quizTanpaJenis,
      ];
}
