import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:kuisin/core/constants/app_enums.dart';
import 'package:kuisin/data/datasources/ai_generator_service.dart';
import 'package:kuisin/data/models/question_model.dart';
import 'package:kuisin/domain/entities/quiz_analytics.dart';

QuestionAccuracyItem _butir(
  String id, {
  String? topik,
  LevelKognitif? level,
  double poin = 10,
  double rataRata = 5,
  int dijawab = 4,
}) =>
    QuestionAccuracyItem(
      questionId: id,
      orderIndex: 0,
      text: 'Soal $id',
      type: 'multiple_choice',
      points: poin,
      totalAnswers: dijawab,
      correctAnswers: 0,
      averageScore: rataRata,
      topik: topik,
      level: level,
    );

void main() {
  test('level kognitif dibaca dari angka atau teks, selain 1–3 jadi null', () {
    expect(LevelKognitif.dariNilai(2), LevelKognitif.penerapan);
    expect(LevelKognitif.dariNilai('3'), LevelKognitif.penalaran);
    expect(LevelKognitif.dariNilai(1.0), LevelKognitif.pemahaman);
    expect(LevelKognitif.dariNilai(0), isNull);
    expect(LevelKognitif.dariNilai(null), isNull);
    expect(LevelKognitif.penalaran.kode, 'L3');
  });

  test('topik dirapikan: kosong jadi null, spasi dirapatkan, maks 60', () {
    expect(rapikanTopik('   '), isNull);
    expect(rapikanTopik(null), isNull);
    expect(rapikanTopik('  Pecahan   Senilai '), 'Pecahan Senilai');
    expect(rapikanTopik('pH larutan'), 'pH larutan');
    expect(rapikanTopik('a' * 80)!.length, 60);
  });

  test('QuestionModel membaca dan menulis topik & level', () {
    final q = QuestionModel.fromJson({
      'id': 'q1',
      'quiz_id': 'k1',
      'order_index': 0,
      'type': 'multiple_choice',
      'text': 'Berapa 1/2 + 1/4?',
      'points': 10,
      'topik': ' Pecahan ',
      'level_kognitif': 2,
    });
    expect(q.topik, 'Pecahan');
    expect(q.level, LevelKognitif.penerapan);
    expect(q.toJson()['level_kognitif'], 2);

    final lama = QuestionModel.fromJson({
      'id': 'q2',
      'quiz_id': 'k1',
      'type': 'essay',
      'text': 'Jelaskan.',
    });
    expect(lama.topik, isNull);
    expect(lama.level, isNull);
  });

  test('soal AI membawa topic & level; nilai aneh diabaikan', () {
    final q = AiGeneratorService.soalDariJson({
      'type': 'multiple_choice',
      'question': r'Hasil $2 \times 3$?',
      'options': ['5', '6', '7', '8'],
      'correct_answer': '6',
      'topic': 'Perkalian',
      'level': 1,
    });
    expect(q.topik, 'Perkalian');
    expect(q.level, LevelKognitif.pemahaman);

    final aneh = AiGeneratorService.soalDariJson({
      'question': 'Soal',
      'options': ['a', 'b'],
      'correct_answer': 'a',
      'topic': '',
      'level': 'tinggi',
    });
    expect(aneh.topik, isNull);
    expect(aneh.level, isNull);
  });

  test('kunci AI tidak selalu A, dan tetap menunjuk jawaban yang benar', () {
    final posisi = <int>{};
    for (var benih = 0; benih < 40; benih++) {
      final q = AiGeneratorService.soalDariJson({
        'question': 'Hasil 2 + 2?',
        'options': ['4', '3', '5', '6'],
        'correct_answer': '4',
      }, acak: Random(benih));
      expect(q.options[q.correctOptionIndex!], '4');
      expect(q.options.toSet(), {'3', '4', '5', '6'});
      posisi.add(q.correctOptionIndex!);
    }
    expect(posisi.length, greaterThan(1));
  });

  test('opsi "Semua benar" tetap di belakang saat diacak', () {
    final urutan = urutanAcak(
        ['Semua jawaban benar', 'Merah', 'Biru', 'Hijau'], Random(3));
    expect(urutan.last, 0);
  });

  test('penguasaan per topik: ditimbang poin, tanpa beda huruf, terlemah dulu',
      () {
    final hasil = penguasaanPerTopik([
      _butir('1', topik: 'Pecahan', poin: 10, rataRata: 8),
      _butir('2', topik: 'pecahan', poin: 30, rataRata: 6),
      _butir('3', topik: 'Desimal', poin: 10, rataRata: 9),
      _butir('4', topik: 'Desimal', dijawab: 0, rataRata: 0),
      _butir('5'),
    ]);
    expect(hasil.map((k) => k.label), ['Pecahan', 'Desimal']);
    // (8 + 6) / (10 + 30) = 35%
    expect(hasil.first.persen, closeTo(35, 0.001));
    expect(hasil.first.jumlahSoal, 2);
    expect(hasil.first.lemah, isTrue);
    // Soal yang belum dijawab tidak ikut dihitung.
    expect(hasil.last.jumlahSoal, 1);
    expect(hasil.last.persen, closeTo(90, 0.001));
  });

  test('penguasaan per level urut L1 → L3 dan melewati level kosong', () {
    final hasil = penguasaanPerLevel([
      _butir('1', level: LevelKognitif.penalaran, rataRata: 2),
      _butir('2', level: LevelKognitif.pemahaman, rataRata: 9),
      _butir('3'),
    ]);
    expect(hasil.map((k) => k.level),
        [LevelKognitif.pemahaman, LevelKognitif.penalaran]);
    expect(hasil.last.persen, closeTo(20, 0.001));
  });

  test('tanpa label sama sekali, kedua daftar kosong', () {
    final soal = [_butir('1'), _butir('2')];
    expect(penguasaanPerTopik(soal), isEmpty);
    expect(penguasaanPerLevel(soal), isEmpty);
  });
}
