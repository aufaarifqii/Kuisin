import 'package:flutter_test/flutter_test.dart';

import 'package:kuisin/core/constants/app_enums.dart';
import 'package:kuisin/data/datasources/ai_generator_service.dart';

GeneratedQuestion _soal(String teks) => GeneratedQuestion(
      type: QuestionType.multipleChoice,
      text: teks,
      points: 10,
      options: const ['a', 'b', 'c', 'd'],
      correctOptionIndex: 0,
    );

/// Pemanggil tiruan: membuat soal bernomor unik dan mencatat permintaannya.
class _AiPalsu {
  final permintaan = <int>[];
  final hindariTerakhir = <List<String>>[];
  var nomor = 0;

  Future<List<GeneratedQuestion>> panggil(int total, List<String> hindari) async {
    permintaan.add(total);
    hindariTerakhir.add(hindari);
    return [for (var i = 0; i < total; i++) _soal('Soal nomor ${++nomor}')];
  }
}

void main() {
  test('50 soal dibuat dalam tahap 20, 20, 10', () async {
    final ai = _AiPalsu();
    final progres = <int>[];

    final hasil = await AiGeneratorService.kumpulkanBertahap(
      target: 50,
      panggil: ai.panggil,
      onProgress: (selesai, _) => progres.add(selesai),
    );

    expect(hasil, hasLength(50));
    expect(ai.permintaan, [20, 20, 10]);
    expect(progres, [0, 20, 40, 50]);
  });

  test('tahap berikutnya diberi daftar soal yang sudah ada', () async {
    final ai = _AiPalsu();
    await AiGeneratorService.kumpulkanBertahap(target: 30, panggil: ai.panggil);

    expect(ai.hindariTerakhir.first, isEmpty);
    expect(ai.hindariTerakhir.last, hasLength(20));
    expect(ai.hindariTerakhir.last.first, 'Soal nomor 1');
  });

  test('soal kembar dibuang lalu kekurangannya diminta lagi', () async {
    var panggilan = 0;
    final hasil = await AiGeneratorService.kumpulkanBertahap(
      target: 5,
      panggil: (total, _) async {
        panggilan++;
        if (panggilan == 1) {
          // Dua soal sama persis (beda huruf besar & tanda baca saja).
          return [
            _soal('Berapa 2 + 2?'),
            _soal('berapa 2 + 2'),
            _soal('Ibu kota Jawa Barat?'),
          ];
        }
        return [for (var i = 0; i < total; i++) _soal('Soal tambahan $i')];
      },
    );

    expect(hasil, hasLength(5));
    expect(hasil.where((q) => q.text.toLowerCase().startsWith('berapa')), hasLength(1));
    expect(panggilan, 2);
  });

  test('gagal di tengah: soal yang sudah jadi tidak hilang', () async {
    var panggilan = 0;
    try {
      await AiGeneratorService.kumpulkanBertahap(
        target: 50,
        panggil: (total, _) async {
          panggilan++;
          if (panggilan == 3) {
            throw AiGeneratorException('Server AI Google sedang sibuk.',
                bisaDiulang: true);
          }
          return [for (var i = 0; i < total; i++) _soal('T$panggilan-$i')];
        },
      );
      fail('seharusnya melempar AiGeneratorException');
    } on AiGeneratorException catch (e) {
      expect(e.sebagian, hasLength(40));
      expect(e.message, contains('sibuk'));
      expect(e.bisaDiulang, isTrue);
    }
  });

  test('gagal di tahap pertama: dilempar apa adanya tanpa sebagian', () async {
    expect(
      () => AiGeneratorService.kumpulkanBertahap(
        target: 10,
        panggil: (_, __) async =>
            throw AiGeneratorException('Server AI Google sedang sibuk.'),
      ),
      throwsA(isA<AiGeneratorException>()
          .having((e) => e.sebagian, 'sebagian', isEmpty)),
    );
  });

  test('berhenti bila AI terus mengulang soal yang sama', () async {
    var panggilan = 0;
    final hasil = await AiGeneratorService.kumpulkanBertahap(
      target: 20,
      panggil: (_, __) async {
        panggilan++;
        return [_soal('Soal yang itu-itu saja')];
      },
    );

    expect(hasil, hasLength(1));
    expect(panggilan, 3); // 1 berhasil + 2 tahap tanpa soal baru
  });

  test('jumlah dibatasi 1 sampai maksSoal', () async {
    final ai = _AiPalsu();
    final hasil = await AiGeneratorService.kumpulkanBertahap(
      target: 500,
      panggil: ai.panggil,
    );
    expect(hasil, hasLength(AiGeneratorService.maksSoal));
  });
}
