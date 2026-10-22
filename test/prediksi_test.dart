import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kuisin/data/datasources/ml_remote_datasource.dart';
import 'package:kuisin/domain/entities/ml.dart';
import 'package:kuisin/domain/entities/subject.dart';
import 'package:kuisin/presentation/teacher/class_management/class_providers.dart';
import 'package:kuisin/presentation/teacher/rekap/prediksi_providers.dart';
import 'package:kuisin/presentation/teacher/rekap/prediksi_screen.dart';

/// Baris pelatihan_ml versi 3 seperti yang disimpan latih-model-ml. Angka
/// model & metriknya keluaran supabase/functions/_shared/ml.ts (seed 42)
/// dengan data uji dari ml_data_uji.ts, jadi test ini sekaligus memastikan
/// Dart membaca bentuk JSON yang benar-benar dikeluarkan server.
Map<String, dynamic> _fixture() => jsonDecode(
      File('test/fixtures/pelatihan_ml.json').readAsStringSync(),
    ) as Map<String, dynamic>;

/// Fixture yang sama, tetapi model soal & percobaan belum bisa dilatih
/// karena datanya belum cukup — kasus yang paling sering di awal pemakaian.
Map<String, dynamic> _fixtureSebagian() {
  final j = _fixture();
  final model = j['model'] as Map<String, dynamic>;
  final metrik = j['metrik'] as Map<String, dynamic>;
  model['kesulitan'] = null;
  model['curang'] = null;
  metrik['kesulitan'] = {
    'alasan': 'Baru 4 soal yang sudah dijawab minimal 5 siswa. Minimal 15 soal.',
    'jumlahData': 4,
  };
  metrik['curang'] = {
    'alasan': 'Baru 0 percobaan yang ditandai guru (0 curang, 0 wajar).',
    'jumlahData': 0,
  };
  return j;
}

PrediksiSiswa _siswa(String nama, {List<num>? fitur, num? pred, num? peluang}) =>
    PrediksiSiswa.fromJson({
      'student_id': nama,
      'full_name': nama,
      'cukup_data': fitur != null,
      if (fitur != null) 'fitur': fitur,
      if (pred != null) 'prediksi_nilai': pred,
      if (peluang != null) 'peluang_berisiko': peluang,
    });

HasilPrediksi _hasil(List<PrediksiSiswa> siswa) => HasilPrediksi(
      kkm: 75,
      dilatihPada: DateTime(2026),
      siswa: siswa,
    );

final _mapel = Subject(
  id: 'm1',
  classId: 'k1',
  teacherId: 'g1',
  name: 'Biologi',
  createdAt: DateTime(2026),
);

class _SumberPalsu implements MlRemoteDataSource {
  _SumberPalsu(this.pelatihan, [this.hasil]);
  final PelatihanMl pelatihan;
  final HasilPrediksi? hasil;

  @override
  Future<PelatihanMl> latih({required double kkm, int seed = 42}) async =>
      pelatihan;

  @override
  Future<PelatihanMl?> pelatihanTerbaru() async => pelatihan;

  @override
  Future<HasilPrediksi> prediksi(String subjectId) async =>
      hasil ?? (throw UnimplementedError());

  @override
  Future<List<PrediksiSoal>> prediksiSoal(String quizId) async => const [];

  @override
  Future<List<PrediksiPercobaan>> prediksiPercobaan(String quizId) async =>
      const [];

  @override
  Future<void> tandaiPercobaan(String attemptId, bool? curang) async {}
}

void main() {
  group('PelatihanMl.fromJson', () {
    test('membaca keluaran asli modul TypeScript: empat algoritma', () {
      final j = _fixture();
      expect(PelatihanMl.versiDidukung(j), isTrue);
      final p = PelatihanMl.fromJson(j);

      // Regresi linear & logistik (siswa)
      expect(p.dataSiswa.terlatih, isTrue);
      expect(p.dataSiswa.jumlahLatih + p.dataSiswa.jumlahUji, p.dataSiswa.jumlahData);
      expect(p.fitur, hasLength(6));
      expect(p.bobotLogistik, hasLength(6));
      expect(p.bobotLinear, hasLength(6));
      final l = p.logistik;
      expect(l.tp + l.fp + l.tn + l.fn, p.dataSiswa.jumlahUji);
      // Semua nama fitur dari server punya label bahasa Indonesia.
      expect(p.fitur.every(labelFiturMl.containsKey), isTrue);

      // Naive bayes (soal)
      expect(p.dataKesulitan.terlatih, isTrue);
      expect(p.kesulitan.matriks, hasLength(3));
      final totalMatriks =
          p.kesulitan.matriks.expand((b) => b).fold<int>(0, (a, b) => a + b);
      expect(totalMatriks, p.dataKesulitan.jumlahUji);
      expect(p.kesulitan.kataPenentu, hasLength(3));
      expect(p.kesulitan.akurasi, greaterThan(p.kesulitan.akurasiTebakTerbanyak));

      // SVM (percobaan)
      expect(p.dataCurang.terlatih, isTrue);
      final c = p.curang;
      expect(c.tp + c.fp + c.tn + c.fn, p.dataCurang.jumlahUji);
      expect(p.fiturCurang.every(labelFiturPercobaan.containsKey), isTrue);
      expect(p.bobotCurang, hasLength(3));
    });

    test('model yang datanya belum cukup terbaca beserta alasannya', () {
      final p = PelatihanMl.fromJson(_fixtureSebagian());

      expect(p.dataSiswa.terlatih, isTrue);
      expect(p.dataKesulitan.terlatih, isFalse);
      expect(p.dataKesulitan.jumlahData, 4);
      expect(p.dataKesulitan.alasan, contains('Minimal 15 soal'));
      expect(p.dataCurang.terlatih, isFalse);
      expect(p.fiturCurang, isEmpty);
      expect(p.bobotCurang, isEmpty);
    });

    test('baris pelatihan versi lama ditolak', () {
      expect(
        PelatihanMl.versiDidukung({'model': {'linear': {}, 'naiveBayes': {}}}),
        isFalse,
      );
      // Versi 2 sebagian dilatih dengan data sintetis.
      expect(PelatihanMl.versiDidukung({'model': {'versi': 2}}), isFalse);
    });
  });

  group('HasilPrediksi.urutRisiko', () {
    test('peluang terbesar di atas, siswa tanpa data di bawah', () {
      final h = _hasil([
        _siswa('Aman', fitur: [90, 0, 85, 1, 1, 0], pred: 88, peluang: .05),
        _siswa('Baru'),
        _siswa('Cemas', fitur: [55, -2, 40, .5, .6, 3], pred: 58, peluang: .91),
      ]);

      expect(h.urutRisiko.map((s) => s.fullName), ['Cemas', 'Aman', 'Baru']);
      expect(h.urutRisiko.first.rataHarian, 55);
      expect(h.urutRisiko.last.cukupData, isFalse);
    });
  });

  group('PrediksiSiswa.status & alasan', () {
    test('status mengikuti peluang regresi logistik', () {
      expect(_siswa('a', fitur: [90, 0, 85, 1, 1, 0], pred: 88, peluang: .1).status(75),
          StatusRisiko.aman);
      expect(_siswa('b', fitur: [70, 0, 60, 1, 1, 0], pred: 78, peluang: .35).status(75),
          StatusRisiko.perhatikan);
      // Peluang kecil pun, perkiraan di bawah KKM tetap perlu diperhatikan.
      expect(_siswa('c', fitur: [76, 0, 70, 1, 1, 0], pred: 73, peluang: .2).status(75),
          StatusRisiko.perhatikan);
      expect(_siswa('d', fitur: [55, -4, 40, .5, .5, 2], pred: 58, peluang: .5).status(75),
          StatusRisiko.perluDibantu);
      expect(_siswa('e').status(75), StatusRisiko.belumAdaData);
    });

    test('alasan dibaca dari fitur dengan bahasa sehari-hari', () {
      final alasan = _siswa('d', fitur: [55, -4, 40, .5, .5, 2]).alasan(75);
      expect(alasan, [
        'Rata-rata nilai harian 55, di bawah KKM',
        'Nilainya turun dari kuis ke kuis',
        'Baru mengerjakan 50% kuis harian',
        'Mengerjakan jauh lebih cepat dari teman sekelas',
        'Sering keluar aplikasi saat mengerjakan kuis',
      ]);
      expect(_siswa('a', fitur: [90, 0, 85, 1, 1, 0]).alasan(75), isEmpty);
      expect(_siswa('e').alasan(75), isEmpty);
    });
  });

  group('PrediksiSoal & PrediksiPercobaan', () {
    test('tebakan kesulitan dan hasil asli dibaca dari server', () {
      final s = PrediksiSoal.fromJson(const {
        'question_id': 'q1',
        'peluang': [.1, .2, .7],
        'tebakan': 'sulit',
        'jumlah_jawaban': 8,
        'rasio_skor': .25,
        'kesulitan_asli': 'sulit',
      });
      expect(s.tebakan, TingkatKesulitan.sulit);
      expect(s.keyakinan, .7);
      expect(s.kesulitanAsli, TingkatKesulitan.sulit);

      final baru = PrediksiSoal.fromJson(const {
        'question_id': 'q2',
        'peluang': [.6, .3, .1],
        'tebakan': 'mudah',
        'jumlah_jawaban': 0,
      });
      expect(baru.kesulitanAsli, isNull);
    });

    test('alasan percobaan mencurigakan', () {
      final p = PrediksiPercobaan.fromJson(const {
        'attempt_id': 'a1',
        'student_id': 's1',
        'fitur': [.3, 4, 32.4],
        'skor': 1.8,
        'perlu_dicek': true,
        'ditandai_curang': null,
      });
      expect(p.alasan, [
        'Selesai jauh lebih cepat dari teman (30% dari waktu biasanya)',
        'Keluar aplikasi 4 kali',
        'Nilainya 32 poin di atas biasanya',
      ]);
      expect(p.ditandaiCurang, isNull);

      final wajar = PrediksiPercobaan.fromJson(const {
        'attempt_id': 'a2',
        'student_id': 's2',
        'fitur': [1.1, 0, -3],
        'skor': -1.2,
        'perlu_dicek': false,
        'ditandai_curang': false,
      });
      expect(wajar.alasan, isEmpty);
      expect(wajar.ditandaiCurang, isFalse);
    });
  });

  Future<void> pasang(
    WidgetTester tester,
    PelatihanMl p,
    HasilPrediksi h, {
    bool admin = false,
  }) async {
    tester.view.physicalSize = const Size(320, 3200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mlRemoteDataSourceProvider.overrideWithValue(_SumberPalsu(p, h)),
          teacherSubjectsProvider.overrideWith((ref) async => [_mapel]),
          isAdminProvider.overrideWith((ref) async => admin),
        ],
        child: const MaterialApp(home: Scaffold(body: PrediksiView())),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('tampilan sederhana: ringkasan, kartu siswa, dan alasannya',
      (tester) async {
    final p = PelatihanMl.fromJson(_fixture());
    await pasang(tester, p, _hasil([
      _siswa('Ani', fitur: [90, 0, 85, 1, 1, 0], pred: 88, peluang: .04),
      _siswa('Budi', fitur: [55, -4, 40, .5, .5, 2], pred: 58, peluang: .93),
      _siswa('Citra'),
    ]));

    expect(tester.takeException(), isNull);
    // Mapel satu-satunya langsung dipilih, tanpa perlu diketuk.
    expect(find.text('Ani'), findsOneWidget);
    expect(find.text('Budi'), findsOneWidget);
    expect(find.text('Perlu dibantu'), findsWidgets);
    expect(find.text('Nilainya turun dari kuis ke kuis'), findsOneWidget);
    expect(find.textContaining('1 siswa belum punya nilai harian'), findsOneWidget);
    // Guru biasa hanya melihat hasilnya, tanpa evaluasi & detail teknis.
    expect(find.text('Seberapa tepat tebakannya?'.toUpperCase()), findsNothing);
    expect(find.text('Detail teknis (untuk laporan)'), findsNothing);
    expect(find.text('R²'), findsNothing);
  });

  testWidgets('model siswa belum terlatih: alasan ditampilkan, bukan tebakan',
      (tester) async {
    final p = PelatihanMl.fromJson(_fixture());
    await pasang(
      tester,
      p,
      HasilPrediksi(
        kkm: 75,
        dilatihPada: DateTime(2026),
        siswa: const [],
        alasan: 'Baru 3 siswa yang punya nilai harian sekaligus nilai UTS/UAS.',
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Belum bisa menebak nilai'), findsOneWidget);
    expect(find.textContaining('Baru 3 siswa'), findsOneWidget);
  });

  testWidgets('tidak ada yang bisa ditebak: tidak mengaku semua aman',
      (tester) async {
    final p = PelatihanMl.fromJson(_fixture());
    await pasang(tester, p, _hasil([_siswa('Asek')]));

    expect(find.text('Belum ada nilai harian'), findsOneWidget);
    expect(find.text('Aman'), findsNothing);
  });

  testWidgets('detail teknis: empat algoritma dengan kegunaan masing-masing',
      (tester) async {
    final p = PelatihanMl.fromJson(_fixture());
    await pasang(
      tester,
      p,
      _hasil([
        _siswa('Ani', fitur: [90, 0, 85, 1, 1, 0], pred: 88, peluang: .04),
      ]),
      admin: true,
    );

    expect(find.text('Seberapa tepat tebakannya?'.toUpperCase()), findsOneWidget);
    await tester.tap(find.text('Detail teknis (untuk laporan)'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Latih Model'), findsOneWidget);
    for (final nama in ['Regresi Linear', 'Regresi Logistik', 'Naive Bayes', 'SVM']) {
      expect(find.text(nama), findsOneWidget, reason: nama);
    }
    expect(find.text('R²'), findsOneWidget);
    expect(find.textContaining('tingkat kesulitan soal'), findsWidgets);
    expect(find.textContaining('mencurigakan'), findsWidgets);
    expect(find.textContaining('Data nyata:'), findsNWidgets(4));
    expect(find.textContaining('sintetis'), findsNothing);
    // Tabel prediksi lengkap ikut muncul untuk mapel yang otomatis terpilih.
    expect(find.text('Tabel prediksi siswa lengkap'.toUpperCase()), findsOneWidget);
  });

  testWidgets('detail teknis: model yang belum terlatih menampilkan alasannya',
      (tester) async {
    final p = PelatihanMl.fromJson(_fixtureSebagian());
    await pasang(
      tester,
      p,
      _hasil([
        _siswa('Ani', fitur: [90, 0, 85, 1, 1, 0], pred: 88, peluang: .04),
      ]),
      admin: true,
    );

    await tester.tap(find.text('Detail teknis (untuk laporan)'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.textContaining('Belum dilatih. Baru 4 soal'), findsOneWidget);
    expect(find.textContaining('Belum dilatih. Baru 0 percobaan'), findsOneWidget);
    // Regresi linear & logistik tetap terlatih.
    expect(find.textContaining('Data nyata:'), findsNWidgets(2));
  });
}
