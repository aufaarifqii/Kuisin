import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kuisin/core/constants/app_enums.dart';
import 'package:kuisin/presentation/teacher/quiz_management/quiz_form_parts.dart';

void main() {
  // Dulu `_tile(context, ...)` tanpa tipe membuat `context.warna` jadi
  // panggilan dynamic: lolos analyze, tapi layar Buat Kuis merah saat jalan.
  testWidgets('JenisQuizPicker tampil tanpa galat, sebelum dan sesudah memilih',
      (tester) async {
    QuizJenis? jenis;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: StatefulBuilder(
            builder: (context, setState) => JenisQuizPicker(
              value: jenis,
              onChanged: (j) => setState(() => jenis = j),
            ),
          ),
        ),
      ),
    ));

    expect(tester.takeException(), isNull);
    expect(find.text(QuizJenis.values.first.label), findsOneWidget);

    await tester.tap(find.text(QuizJenis.values.first.label));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(jenis, QuizJenis.values.first);
  });
}
