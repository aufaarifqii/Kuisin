import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kuisin/domain/entities/rekap_kelas.dart';
import 'package:kuisin/domain/entities/rekap_mapel.dart';
import 'package:kuisin/presentation/teacher/rekap/rekap_excel.dart';

// ── Data contoh ────────────────────────────────────────────────────

RekapMapel _rekapMapel() {
  RekapKolomQuiz kuis(String id, String jenis, String label, int urutan) =>
      RekapKolomQuiz(
        quizId: id,
        title: '$label $urutan',
        jenis: jenis,
        jenisLabel: label,
        urutan: urutan,
        bobot: 25,
      );

  return RekapMapel(
    rekapId: 'r',
    subjectId: 'mtk',
    status: RekapStatus.draft,
    subjectName: 'Matematika',
    className: 'VII A',
    tahunAjaran: '2025/2026',
    semester: 'ganjil',
    kolom: [
      kuis('q1', 'ulangan_harian', 'Ulangan Harian', 1),
      kuis('q2', 'ulangan_harian', 'Ulangan Harian', 2),
      kuis('q3', 'uts', 'UTS', 1),
    ],
    siswa: const [
      RekapMapelSiswa(
        studentId: 's2',
        fullName: 'Siswa Contoh 2',
        gender: Gender.perempuan,
        nilaiPerQuiz: {'q1': 75, 'q2': 80, 'q3': 82.5},
        jumlah: 237.5,
        rataRata: 79.1666,
      ),
      RekapMapelSiswa(
        studentId: 's1',
        fullName: 'Siswa Contoh 1',
        gender: Gender.lakiLaki,
        nilaiPerQuiz: {'q1': 70, 'q2': 70, 'q3': 80},
        jumlah: 220,
        rataRata: 73.75,
      ),
    ],
  );
}

RekapKelas _rekapKelas({List<RekapKolomMapel> belum = const []}) {
  // Sengaja tidak urut baku: Matematika lebih dulu dari Agama.
  const mtk = RekapKolomMapel(subjectId: 'mtk', nama: 'Matematika', guru: 'A');
  const agm =
      RekapKolomMapel(subjectId: 'agm', nama: 'Pendidikan Agama', guru: 'B');
  const bin =
      RekapKolomMapel(subjectId: 'bin', nama: 'Bahasa Indonesia', guru: 'C');

  return RekapKelas(
    rekapId: 'r',
    classId: 'c',
    className: 'VII A',
    tahunAjaran: '2010/2011',
    semester: 'ganjil',
    mapel: const [mtk, agm, bin],
    mapelBelumDikirim: belum,
    siswa: const [
      RekapKelasSiswa(
        studentId: '2',
        fullName: 'Apriyanti Y',
        nilaiPerMapel: {'mtk': 55, 'agm': 72, 'bin': 66},
        jumlah: 193,
        rataRata: 64.333,
        rank: 2,
      ),
      RekapKelasSiswa(
        studentId: '1',
        fullName: 'Agustinus T.W',
        nilaiPerMapel: {'mtk': 50, 'agm': 60, 'bin': 62},
        jumlah: 172,
        rataRata: 57.333,
        rank: 3,
      ),
      RekapKelasSiswa(
        studentId: '3',
        fullName: 'chris bonjovi',
        nilaiPerMapel: {'mtk': 90, 'agm': 67, 'bin': 67},
        jumlah: 224,
        rataRata: 74.666,
        rank: 1,
      ),
    ],
    barisJumlah: const {'mtk': 195, 'agm': 199, 'bin': 195},
    barisRataRata: const {'mtk': 65, 'agm': 66.333, 'bin': 65},
  );
}

// ── Pembaca sel ────────────────────────────────────────────────────

Object? _isi(Data? c) => switch (c?.value) {
      null => null,
      TextCellValue(:final value) => value.text,
      IntCellValue(:final value) => value,
      DoubleCellValue(:final value) => value,
      final v => v.toString(),
    };

List<List<Object?>> _baris(Sheet sheet) =>
    [for (final r in sheet.rows) [for (final c in r) _isi(c)]];

/// Baris mulai dari kepala tabel (sel pertama "No").
List<List<Object?>> _tabel(Sheet sheet) {
  final semua = _baris(sheet);
  final mulai = semua.indexWhere((r) => r.isNotEmpty && r.first == 'No');
  expect(mulai, isNot(-1), reason: 'kepala tabel tidak ditemukan');
  return semua.sublist(mulai);
}

List<String> _gabungan(Sheet sheet) => sheet.spannedItems.toList()..sort();

// ── Tes ────────────────────────────────────────────────────────────

void main() {
  group('Excel guru mapel (FORM REKAP NILAI)', () {
    late Sheet sheet;
    late Excel excel;

    setUp(() {
      excel = Excel.decodeBytes(
        buatExcelRekapMapel(_rekapMapel(), namaSekolah: 'SMP Kuisin'),
      );
      sheet = excel.tables['Rekap Nilai']!;
    });

    test('judul, nama sekolah, dan identitas mapel', () {
      final b = _baris(sheet);
      expect(b[0].first, 'FORM REKAP NILAI');
      expect(b[1].first, 'SMP KUISIN');

      final info = b.where((r) => r.isNotEmpty && r.first is String).toList();
      List<Object?> barisInfo(String label) =>
          info.firstWhere((r) => r.first == label).take(4).toList();
      expect(barisInfo('MATA PELAJARAN'),
          ['MATA PELAJARAN', null, ':', 'Matematika']);
      expect(barisInfo('KELAS/SEMESTER'),
          ['KELAS/SEMESTER', null, ':', 'VII A / Ganjil']);
      expect(barisInfo('TAHUN PELAJARAN'),
          ['TAHUN PELAJARAN', null, ':', '2025/2026']);
    });

    test('kepala tabel: Jenis Kelamin, grup per jenis bernomor, Rata-rata',
        () {
      final t = _tabel(sheet);
      expect(t[0], [
        'No', 'Nama Siswa', 'Jenis Kelamin', 'ULANGAN HARIAN', null, 'UTS', //
        'Jumlah', 'Rata-rata',
      ]);
      expect(t[1], [null, null, null, 1, 2, 1, null, null]);
      expect(_gabungan(sheet),
          containsAll(['A9:A10', 'C9:C10', 'D9:E9', 'H9:H10']));
    });

    test('siswa urut abjad, nilai berupa angka dibulatkan 2 desimal', () {
      final t = _tabel(sheet);
      expect(t[2], [1, 'Siswa Contoh 1', 'Laki-laki', 70, 70, 80, 220, 73.75]);
      expect(t[3],
          [2, 'Siswa Contoh 2', 'Perempuan', 75, 80, 82.5, 237.5, 79.17]);
      expect(t.length, 4, reason: 'contoh 1 tidak punya baris kaki');
    });

    test('lembar keterangan menjelaskan nomor kuis', () {
      final k = _baris(excel.tables['Keterangan Kuis']!);
      expect(k[0], ['Jenis', 'No', 'Judul Kuis', 'Bobot']);
      expect(k[3], ['UTS', 1, 'UTS 1', 25]);
    });

    test('nama file', () {
      expect(namaFileRekapMapel(_rekapMapel()),
          'Rekap_Nilai_Matematika_VII_A_2025-2026_Ganjil.xlsx');
    });
  });

  group('Excel wali kelas (REKAP NILAI SEMESTER)', () {
    late Excel excel;
    late Sheet sheet;

    setUp(() {
      excel = Excel.decodeBytes(
        buatExcelRekapKelas(_rekapKelas(), namaSekolah: 'SMP Eben Haezer'),
      );
      sheet = excel.tables['Rekap Kelas']!;
    });

    test('judul, tahun ajaran, dan kelas', () {
      expect(excel.tables.keys, isNot(contains('Sheet1')));
      final b = _baris(sheet);
      expect(b[0].first, 'REKAP NILAI SEMESTER GANJIL SMP EBEN HAEZER');
      expect(b[1].first, 'TAHUN AJARAN 2010/2011');
      expect(b.any((r) => r.length > 1 && r[1] == 'KELAS  : VII A'), isTrue);
    });

    test('kepala tabel: nama mapel lengkap urut baku, Rank, Kehadiran', () {
      final t = _tabel(sheet);
      expect(t[0], [
        'No', 'Nama', 'Mata Pelajaran', null, null, //
        'Jumlah', 'Rata-rata', 'Rank', 'Kehadiran', null, null,
      ]);
      expect(t[1], [
        null, null, 'Pendidikan Agama', 'Bahasa Indonesia', 'Matematika', //
        null, null, null, 'Sakit', 'Izin', 'Alpa',
      ]);
      expect(_gabungan(sheet), containsAll(['C5:E5', 'I5:K5', 'H5:H6']));
    });

    test('siswa urut abjad berhuruf besar, tanpa kolom JK', () {
      final t = _tabel(sheet);
      expect(t[2], [1, 'AGUSTINUS T.W', 60, 62, 50, 172, 57.33, 3,
          null, null, null]);
      expect(t[3], [2, 'APRIYANTI Y', 72, 66, 55, 193, 64.33, 2,
          null, null, null]);
      expect(t[4], [3, 'CHRIS BONJOVI', 67, 67, 90, 224, 74.67, 1,
          null, null, null]);
    });

    test('baris JUMLAH dan RATA-RATA di bawah', () {
      final t = _tabel(sheet);
      expect(t[5].sublist(1, 5), ['JUMLAH', 199, 195, 195]);
      expect(t[6].sublist(1, 5), ['RATA-RATA', 66.33, 65, 65]);
      expect(t[6][6], 65.44);
    });

    test('kolom mapel cukup lebar untuk kata terpanjangnya', () {
      for (var kol = 2; kol <= 4; kol++) {
        expect(sheet.getColumnWidth(kol), greaterThanOrEqualTo(10));
      }
    });

    test('lembar keterangan mapel: nama, guru, status', () {
      const ipa = RekapKolomMapel(subjectId: 'ipa', nama: 'IPA', guru: 'D');
      final e = Excel.decodeBytes(
        buatExcelRekapKelas(_rekapKelas(belum: const [ipa])),
      );
      final k = _baris(e.tables['Keterangan Mapel']!);
      expect(k.skip(1).toList(), [
        [1, 'Pendidikan Agama', 'B', 'Sudah dikirim'],
        [2, 'Bahasa Indonesia', 'C', 'Sudah dikirim'],
        [3, 'Matematika', 'A', 'Sudah dikirim'],
        [4, 'IPA', 'D', 'Belum dikirim'],
      ]);
    });

    test('tanpa nama sekolah judul tetap rapi', () {
      final e = Excel.decodeBytes(buatExcelRekapKelas(_rekapKelas()));
      expect(_baris(e.tables['Rekap Kelas']!)[0].first,
          'REKAP NILAI SEMESTER GANJIL');
    });

    test('nama file', () {
      expect(namaFileRekapKelas(_rekapKelas()),
          'Rekap_Kelas_VII_A_2010-2011_Ganjil.xlsx');
    });
  });
}
