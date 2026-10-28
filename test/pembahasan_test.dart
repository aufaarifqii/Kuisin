import 'package:flutter_test/flutter_test.dart';

import 'package:kuisin/core/constants/app_enums.dart';
import 'package:kuisin/data/models/pembahasan_model.dart';

void main() {
  test('pembahasan tertutup tidak membawa soal', () {
    final p = pembahasanDariJson({'dibuka': false});
    expect(p.dibuka, isFalse);
    expect(p.soal, isEmpty);
  });

  test('pembahasan terbuka: status benar/salah/kosong dan esai', () {
    final p = pembahasanDariJson({
      'dibuka': true,
      'soal': [
        {
          'question_id': 'q1',
          'type': 'multiple_choice',
          'text': 'Luas persegi panjang 8 x 5?',
          'points': 1,
          'options': [
            {'id': 'a', 'text': '26'},
            {'id': 'b', 'text': '40'},
          ],
          'correct_option_id': 'b',
          'selected_option_id': 'a',
          'explanation': '8 x 5 = 40. 26 adalah keliling.',
        },
        {
          'question_id': 'q2',
          'type': 'multiple_choice',
          'text': '2 + 2?',
          'points': 1,
          'options': [
            {'id': 'c', 'text': '4'},
          ],
          'correct_option_id': 'c',
          'selected_option_id': 'c',
        },
        {
          'question_id': 'q3',
          'type': 'multiple_choice',
          'text': 'Tidak dijawab',
          'points': 1,
          'options': [],
          'correct_option_id': null,
          'selected_option_id': null,
        },
        {
          'question_id': 'q4',
          'type': 'essay',
          'text': 'Jelaskan fotosintesis.',
          'points': 10,
          'options': [],
          'essay_text': 'Tumbuhan membuat makanan.',
          'score': 7.5,
        },
      ],
    });

    expect(p.dibuka, isTrue);
    expect(p.soal, hasLength(4));
    expect(p.soal[0].benar, isFalse);
    expect(p.soal[0].dijawab, isTrue);
    expect(p.soal[0].options, hasLength(2));
    expect(p.soal[0].explanation, contains('keliling'));
    expect(p.soal[1].benar, isTrue);
    expect(p.soal[2].dijawab, isFalse);
    expect(p.soal[3].type, QuestionType.essay);
    expect(p.soal[3].benar, isFalse);
    expect(p.soal[3].dijawab, isTrue);
    expect(p.soal[3].score, 7.5);
  });
}
