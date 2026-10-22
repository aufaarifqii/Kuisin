import 'package:equatable/equatable.dart';

import 'rekap_mapel.dart';

/// Urutan baku kolom mapel di buku rekap sekolah. Pola dicocokkan ke nama
/// mapel berhuruf kecil; yang lebih spesifik harus di atas yang umum
/// (mis. Fisika sebelum IPA).
final _urutanMapelBaku = <RegExp>[
  RegExp(r'agama|\bpai\b|religi'),
  RegExp(r'\bp?pkn\b|pancasila|kewarganegaraan'),
  RegExp(r'bahasa indonesia'),
  RegExp(r'bahasa inggris|english'),
  RegExp(r'matematika|\bmath'),
  RegExp(r'fisika'),
  RegExp(r'kimia'),
  RegExp(r'biologi'),
  RegExp(r'\bipa\b|ilmu pengetahuan alam|sains|science'),
  RegExp(r'sejarah'),
  RegExp(r'geografi'),
  RegExp(r'ekonomi'),
  RegExp(r'sosiologi'),
  RegExp(r'\bips\b|ilmu pengetahuan sosial'),
  RegExp(r'\bktk\b|kerajinan tangan'),
  RegExp(r'seni|\bsbdp\b|\bsbk\b'),
  RegExp(r'prakarya'),
  RegExp(r'penjas|\bpjok\b|olahraga|jasmani'),
  RegExp(r'\btik\b|teknologi informasi'),
  RegExp(r'informatika|komputer'),
  RegExp(r'mandarin'),
  RegExp(r'conversation|percakapan'),
];

/// Mengurutkan mapel menurut [RekapKolomMapel.urutanBaku] tanpa mengacak
/// mapel yang urutan bakunya sama.
List<RekapKolomMapel> urutkanMapelBaku(List<RekapKolomMapel> mapel) {
  final posisi = {for (var i = 0; i < mapel.length; i++) mapel[i]: i};
  return mapel.toList()
    ..sort((a, b) {
      final banding = a.urutanBaku.compareTo(b.urutanBaku);
      return banding != 0 ? banding : posisi[a]!.compareTo(posisi[b]!);
    });
}

/// Satu kolom mata pelajaran pada rekap kelas.
///
/// Hanya mapel yang rekapnya sudah **dikirim** guru pengampunya yang
/// menjadi kolom; sisanya dilaporkan lewat [RekapKelas.mapelBelumDikirim].
class RekapKolomMapel extends Equatable {
  const RekapKolomMapel({
    required this.subjectId,
    required this.nama,
    required this.guru,
  });

  final String subjectId;
  final String nama;
  final String guru;

  /// Posisi kolom menurut urutan baku buku rekap (Agama, PKn, Bahasa
  /// Indonesia, ...). Mapel di luar daftar ditaruh sesudahnya.
  int get urutanBaku {
    final kecil = nama.toLowerCase();
    final i = _urutanMapelBaku.indexWhere((p) => p.hasMatch(kecil));
    return i == -1 ? _urutanMapelBaku.length : i;
  }

  factory RekapKolomMapel.fromJson(Map<String, dynamic> json) {
    return RekapKolomMapel(
      subjectId: json['subject_id'] as String,
      nama: json['nama'] as String? ?? '(tanpa nama)',
      guru: json['guru'] as String? ?? '(tanpa nama)',
    );
  }

  @override
  List<Object?> get props => [subjectId, nama, guru];
}

/// Satu baris siswa pada rekap kelas.
class RekapKelasSiswa extends Equatable {
  const RekapKelasSiswa({
    required this.studentId,
    required this.fullName,
    this.gender,
    this.nilaiPerMapel = const {},
    this.jumlah,
    this.rataRata,
    this.rank,
  });

  final String studentId;
  final String fullName;
  final Gender? gender;

  /// { subjectId: rata-rata mapel itu }. Mapel tanpa nilai tidak masuk.
  final Map<String, double> nilaiPerMapel;

  final double? jumlah;
  final double? rataRata;

  /// Null bila siswa belum punya nilai di mapel mana pun.
  final int? rank;

  bool get adaNilai => rataRata != null;

  double? nilai(String subjectId) => nilaiPerMapel[subjectId];

  @override
  List<Object?> get props =>
      [studentId, fullName, gender, nilaiPerMapel, jumlah, rataRata, rank];
}

/// Rekap satu kelas yang disusun wali kelas dari rekap seluruh guru mapel.
class RekapKelas extends Equatable {
  const RekapKelas({
    required this.rekapId,
    required this.classId,
    this.className,
    this.tahunAjaran,
    this.semester,
    this.mapel = const [],
    this.mapelBelumDikirim = const [],
    this.siswa = const [],
    this.barisJumlah = const {},
    this.barisRataRata = const {},
    this.dibuatPada,
  });

  final String rekapId;
  final String classId;
  final String? className;
  final String? tahunAjaran;
  final String? semester;

  /// Kolom tabel — mapel yang rekapnya sudah dikirim.
  final List<RekapKolomMapel> mapel;

  /// Mapel yang gurunya belum mengirim rekap, jadi kolomnya belum ada.
  final List<RekapKolomMapel> mapelBelumDikirim;

  final List<RekapKelasSiswa> siswa;

  /// Baris kaki tabel: total nilai seluruh siswa per mapel.
  final Map<String, double> barisJumlah;

  /// Baris kaki tabel: rata-rata kelas per mapel.
  final Map<String, double> barisRataRata;

  final DateTime? dibuatPada;

  /// True bila semua guru mapel sudah mengirim rekapnya.
  bool get lengkap => mapelBelumDikirim.isEmpty && mapel.isNotEmpty;

  /// True bila belum ada satu pun rekap mapel yang masuk.
  bool get kosong => mapel.isEmpty;

  /// [mapel] dalam urutan baku buku rekap; mapel di luar daftar baku
  /// mengikuti urutan aslinya.
  List<RekapKolomMapel> get mapelUrutBaku => urutkanMapelBaku(mapel);

  /// Siswa terurut peringkat; yang belum punya nilai ditaruh paling bawah.
  List<RekapKelasSiswa> get siswaByRank {
    final urut = siswa.toList()
      ..sort((a, b) {
        if (a.rank == null && b.rank == null) {
          return a.fullName.compareTo(b.fullName);
        }
        if (a.rank == null) return 1;
        if (b.rank == null) return -1;
        if (a.rank != b.rank) return a.rank!.compareTo(b.rank!);
        return a.fullName.compareTo(b.fullName);
      });
    return urut;
  }

  @override
  List<Object?> get props => [
        rekapId,
        classId,
        className,
        tahunAjaran,
        semester,
        mapel,
        mapelBelumDikirim,
        siswa,
        barisJumlah,
        barisRataRata,
        dibuatPada,
      ];
}
