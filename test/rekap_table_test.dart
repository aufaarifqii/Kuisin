import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kuisin/domain/entities/rekap_kelas.dart';
import 'package:kuisin/domain/entities/rekap_mapel.dart';
import 'package:kuisin/presentation/teacher/rekap/rekap_table.dart';

/// Layar HP tersempit yang realistis — tabel rekap harus tetap muat di sini.
const _layarSempit = Size(320, 640);

Widget _bungkus(Widget child, {double lebar = 320}) {
  return MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: SizedBox(width: lebar, child: child),
      ),
    ),
  );
}

RekapTable _tabelContoh({int jumlahKuis = 4, int jumlahSiswa = 3}) {
  final kolomKuis = [
    for (var i = 1; i <= jumlahKuis; i++)
      RekapKolom(id: 'q$i', label: '$i', judul: 'Ulangan $i', lebar: 46),
  ];

  return RekapTable(
    pakaiJk: true,
    grup: [
      RekapGrup(label: 'ULANGAN HARIAN', kolom: kolomKuis),
      const RekapGrup(
        label: 'HASIL',
        kolom: [
          RekapKolom(id: 'jml', label: 'Jumlah', lebar: 56),
          RekapKolom(id: 'rata', label: 'Rata-rata', lebar: 72, tebal: true),
        ],
      ),
    ],
    baris: [
      for (var s = 1; s <= jumlahSiswa; s++)
        RekapBaris(
          id: 'siswa$s',
          no: s,
          nama: 'Siswa Nomor $s',
          jk: s.isEven ? 'P' : 'L',
          sel: {
            for (var i = 1; i <= jumlahKuis; i++) 'q$i': '8$i,0',
            'jml': '33$s,0',
            // Dibuat khas per siswa supaya pencarian teks di test tidak
            // tertukar dengan baris lain.
            'rata': '7$s,50',
          },
        ),
    ],
    kaki: const [
      RekapKaki(label: 'JUMLAH', sel: {'q1': '240,0'}),
      RekapKaki(label: 'RATA-RATA', sel: {'q1': '80,0', 'rata': '69,00'}),
    ],
  );
}

void main() {
  group('RekapTable', () {
    testWidgets('render di layar sempit tanpa overflow', (tester) async {
      tester.view.physicalSize = _layarSempit;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_bungkus(_tabelContoh()));
      await tester.pumpAndSettle();

      // Overflow pada Flutter muncul sebagai exception saat frame dibangun.
      expect(tester.takeException(), isNull);
    });

    testWidgets('kolom identitas tetap terlihat tanpa digeser', (tester) async {
      tester.view.physicalSize = _layarSempit;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_bungkus(_tabelContoh()));
      await tester.pumpAndSettle();

      // Blok beku: No, Nama, Jenis Kelamin selalu tampak, ditulis lengkap.
      expect(find.text('Nama'), findsOneWidget);
      expect(find.text('Jenis Kelamin'), findsOneWidget);
      expect(find.text('Siswa Nomor 1'), findsOneWidget);
      expect(find.text('Siswa Nomor 3'), findsOneWidget);
      expect(find.text('Laki-laki'), findsNWidgets(2)); // siswa 1 dan 3
      expect(find.text('Perempuan'), findsOneWidget); // siswa 2
    });

    testWidgets('baris beku dan baris nilai punya tinggi yang sama',
        (tester) async {
      tester.view.physicalSize = _layarSempit;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_bungkus(_tabelContoh()));
      await tester.pumpAndSettle();

      // Kalau tinggi keduanya berbeda, nama siswa tidak lagi sebaris dengan
      // nilainya — justru kesalahan yang paling merusak tabel rekap.
      final namaY = tester.getCenter(find.text('Siswa Nomor 2')).dy;
      final rataY = tester.getCenter(find.text('72,50')).dy;
      expect((namaY - rataY).abs(), lessThan(0.5));
    });

    testWidgets('kolom kanan terjangkau dengan menggeser', (tester) async {
      tester.view.physicalSize = _layarSempit;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_bungkus(_tabelContoh(jumlahKuis: 8)));
      await tester.pumpAndSettle();

      // Digeser dari sel yang memang terlihat di layar sempit.
      await tester.drag(find.text('81,0').first, const Offset(-400, 0));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      // Nama tetap menempel di kiri setelah tabel digeser.
      expect(find.text('Siswa Nomor 1'), findsOneWidget);
    });

    testWidgets('ketukan baris memanggil onTap', (tester) async {
      String? ditekan;

      await tester.pumpWidget(_bungkus(
        RekapTable(
          pakaiJk: true,
          grup: const [
            RekapGrup(
              label: 'HASIL',
              kolom: [RekapKolom(id: 'rata', label: 'Rata2', lebar: 60)],
            ),
          ],
          baris: [
            RekapBaris(
              id: 'a',
              no: 1,
              nama: 'Asek',
              sel: const {'rata': '82,50'},
              onTap: () => ditekan = 'a',
            ),
          ],
        ),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Asek'));
      expect(ditekan, 'a');
    });
  });

  group('Urutan baku mapel', () {
    RekapKolomMapel mapel(String nama) =>
        RekapKolomMapel(subjectId: nama, nama: nama, guru: 'A');

    test('mengikuti urutan buku rekap sekolah', () {
      final hasil = urutkanMapelBaku([
        mapel('IPS'),
        mapel('Astronomi'),
        mapel('Matematika'),
        mapel('Bahasa Inggris'),
        mapel('Bahasa Indonesia'),
        mapel('PPKn'),
        mapel('Pendidikan Agama Islam'),
        mapel('IPA'),
      ]);
      expect(hasil.map((m) => m.nama), [
        'Pendidikan Agama Islam',
        'PPKn',
        'Bahasa Indonesia',
        'Bahasa Inggris',
        'Matematika',
        'IPA',
        'IPS',
        'Astronomi',
      ]);
    });

    test('mapel di luar daftar baku tetap pada urutan aslinya', () {
      final hasil = urutkanMapelBaku(
        [mapel('Statistika'), mapel('Astronomi'), mapel('Bimbingan Konseling')],
      );
      expect(hasil.map((m) => m.nama),
          ['Statistika', 'Astronomi', 'Bimbingan Konseling']);
    });
  });

  group('RekapKelas.siswaByRank', () {
    test('urut menurut peringkat, tanpa nilai ditaruh paling bawah', () {
      const rekap = RekapKelas(
        rekapId: 'r',
        classId: 'c',
        siswa: [
          RekapKelasSiswa(studentId: '1', fullName: 'Budi', rataRata: 70, rank: 2),
          RekapKelasSiswa(studentId: '2', fullName: 'Ani', rataRata: 90, rank: 1),
          RekapKelasSiswa(studentId: '3', fullName: 'Caca'),
        ],
      );

      expect(
        rekap.siswaByRank.map((s) => s.fullName).toList(),
        ['Ani', 'Budi', 'Caca'],
      );
    });
  });

  group('RekapMapel.kolomPerJenis', () {
    test('kolom dikelompokkan menurut jenis kuisnya', () {
      const rekap = RekapMapel(
        rekapId: 'r',
        subjectId: 's',
        status: RekapStatus.draft,
        kolom: [
          RekapKolomQuiz(
            quizId: 'q1',
            title: 'UH 1',
            jenis: 'ulangan_harian',
            jenisLabel: 'Ulangan Harian',
            urutan: 1,
            bobot: 30,
          ),
          RekapKolomQuiz(
            quizId: 'q2',
            title: 'UH 2',
            jenis: 'ulangan_harian',
            jenisLabel: 'Ulangan Harian',
            urutan: 2,
            bobot: 30,
          ),
          RekapKolomQuiz(
            quizId: 'q3',
            title: 'Ujian Tengah',
            jenis: 'uts',
            jenisLabel: 'UTS',
            urutan: 1,
            bobot: 25,
          ),
        ],
      );

      final grup = rekap.kolomPerJenis;
      expect(grup.length, 2);
      expect(grup[0].key, 'Ulangan Harian');
      expect(grup[0].value.length, 2);
      expect(grup[1].key, 'UTS');
      expect(grup[1].value.length, 1);
    });
  });
}
