import 'package:flutter_test/flutter_test.dart';

import 'package:kuisin/core/constants/app_enums.dart';
import 'package:kuisin/domain/entities/pembahasan.dart';
import 'package:kuisin/domain/entities/question.dart';

List<Question> _kuis() => [
      for (var i = 1; i <= 10; i++)
        Question(
          id: 'soal-$i',
          quizId: 'k',
          orderIndex: i - 1,
          type: QuestionType.multipleChoice,
          text: 'Soal $i',
          points: 10,
          correctOptionId: 'soal-$i-a',
          options: [
            for (final h in ['a', 'b', 'c', 'd'])
              AnswerOption(
                id: 'soal-$i-$h',
                questionId: 'soal-$i',
                text: 'Opsi $h',
                orderIndex: 0,
              ),
          ],
        ),
    ];

List<String> _urutan(List<Question> q) => q.map((s) => s.id).toList();

void main() {
  test('dua siswa mendapat urutan soal berbeda', () {
    final a = susunUntukPercobaan(_kuis(), 'percobaan-siswa-a');
    final b = susunUntukPercobaan(_kuis(), 'percobaan-siswa-b');
    expect(_urutan(a), isNot(_urutan(b)));
    expect(_urutan(a).toSet(), _urutan(_kuis()).toSet());
  });

  test('membuka ulang kuis memberi urutan yang sama, apa pun urutan server',
      () {
    final pertama = susunUntukPercobaan(_kuis(), 'percobaan-x');
    final ulang =
        susunUntukPercobaan(_kuis().reversed.toList(), 'percobaan-x');
    expect(_urutan(ulang), _urutan(pertama));
    expect(ulang.first.options.map((o) => o.id),
        pertama.first.options.map((o) => o.id));
  });

  test('opsi diacak tapi kunci tetap opsi yang sama', () {
    final hurufKunci = <int>{};
    for (var s = 0; s < 20; s++) {
      for (final q in susunUntukPercobaan(_kuis(), 'percobaan-$s')) {
        expect(q.options.length, 4);
        final i = q.options.indexWhere((o) => o.id == q.correctOptionId);
        expect(q.options[i].text, 'Opsi a');
        hurufKunci.add(i);
      }
    }
    // Kunci tidak menumpuk di satu huruf.
    expect(hurufKunci, {0, 1, 2, 3});
  });

  test('opsi "Semua benar" tetap di posisi terakhir', () {
    final q = Question(
      id: 's',
      quizId: 'k',
      orderIndex: 0,
      type: QuestionType.multipleChoice,
      text: 'Pilih',
      points: 1,
      options: [
        for (final t in ['Semua jawaban benar', 'Merah', 'Biru', 'Hijau'])
          AnswerOption(id: t, questionId: 's', text: t, orderIndex: 0),
      ],
    );
    for (var s = 0; s < 10; s++) {
      final hasil = susunUntukPercobaan([q], 'p$s').single;
      expect(hasil.options.last.text, 'Semua jawaban benar');
    }
  });

  test('pembahasan memakai nomor & huruf yang sama seperti saat mengerjakan',
      () {
    const id = 'percobaan-siswa-a';
    final dikerjakan = susunUntukPercobaan(_kuis(), id);
    final pembahasan = susunPembahasan([
      for (final q in _kuis())
        PembahasanSoal(
          questionId: q.id,
          type: q.type,
          text: q.text,
          points: q.points,
          options: [
            for (final o in q.options)
              PilihanPembahasan(id: o.id, text: o.text),
          ],
        ),
    ], id);
    expect(pembahasan.map((s) => s.questionId), _urutan(dikerjakan));
    for (var i = 0; i < dikerjakan.length; i++) {
      expect(pembahasan[i].options.map((o) => o.id),
          dikerjakan[i].options.map((o) => o.id));
    }
  });
}
