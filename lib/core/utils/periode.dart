import '../constants/app_enums.dart';

/// Tahun ajaran dan semester sebuah kelas, misalnya "2026/2027" ganjil.
///
/// Tahun ajaran dimulai bulan Juli: Juli–Desember = semester ganjil,
/// Januari–Juni = semester genap dari tahun ajaran yang dimulai Juli lalu.
class Periode {
  const Periode(this.tahunAjaran, this.semester);

  /// Format "2026/2027", sama dengan constraint `classes_tahun_ajaran_format`.
  final String tahunAjaran;
  final Semester semester;

  factory Periode.dari(DateTime tanggal) {
    final ganjil = tanggal.month >= 7;
    final awal = ganjil ? tanggal.year : tanggal.year - 1;
    return Periode(
      '$awal/${awal + 1}',
      ganjil ? Semester.ganjil : Semester.genap,
    );
  }

  static Periode get sekarang => Periode.dari(DateTime.now());

  /// Contoh: "Ganjil 2026/2027".
  String get label => '${semester.label} $tahunAjaran';

  /// Pilihan tahun ajaran: tahun lalu, tahun ini, dan tahun depan.
  /// [tetap] (nilai kelas yang sedang diedit) selalu ikut walau di luar
  /// rentang itu, supaya nilai lama tidak hilang dari pilihan.
  static List<String> pilihanTahunAjaran({String? tetap}) {
    final awal = int.parse(sekarang.tahunAjaran.substring(0, 4));
    final pilihan = [
      for (var t = awal - 1; t <= awal + 1; t++) '$t/${t + 1}',
    ];
    if (tetap != null && !pilihan.contains(tetap)) {
      pilihan
        ..add(tetap)
        ..sort();
    }
    return pilihan;
  }
}
