import 'package:flutter_test/flutter_test.dart';
import 'package:kuisin/core/constants/app_enums.dart';
import 'package:kuisin/core/utils/periode.dart';

void main() {
  test('Juli–Desember = semester ganjil tahun ajaran yang baru dimulai', () {
    final juli = Periode.dari(DateTime(2026, 7, 1));
    expect(juli.tahunAjaran, '2026/2027');
    expect(juli.semester, Semester.ganjil);

    final desember = Periode.dari(DateTime(2026, 12, 31));
    expect(desember.tahunAjaran, '2026/2027');
    expect(desember.semester, Semester.ganjil);
  });

  test('Januari–Juni = semester genap tahun ajaran yang dimulai Juli lalu', () {
    final januari = Periode.dari(DateTime(2027, 1, 1));
    expect(januari.tahunAjaran, '2026/2027');
    expect(januari.semester, Semester.genap);

    final juni = Periode.dari(DateTime(2027, 6, 30));
    expect(juni.tahunAjaran, '2026/2027');
    expect(juni.semester, Semester.genap);
  });

  test('label mudah dibaca', () {
    expect(const Periode('2026/2027', Semester.genap).label, 'Genap 2026/2027');
  });

  test('pilihan tahun ajaran: tahun lalu, ini, depan, plus nilai lama kelas', () {
    final sekarang = Periode.sekarang.tahunAjaran;
    final pilihan = Periode.pilihanTahunAjaran();
    expect(pilihan, hasLength(3));
    expect(pilihan[1], sekarang);

    final denganLama = Periode.pilihanTahunAjaran(tetap: '2020/2021');
    expect(denganLama.first, '2020/2021');
    expect(denganLama, hasLength(4));

    // Nilai yang sudah ada di rentang tidak digandakan.
    expect(Periode.pilihanTahunAjaran(tetap: sekarang), hasLength(3));
  });

  test('semester tak dikenal mengikuti default database (ganjil)', () {
    expect(Semester.fromString(null), Semester.ganjil);
    expect(Semester.fromString('genap'), Semester.genap);
  });
}
