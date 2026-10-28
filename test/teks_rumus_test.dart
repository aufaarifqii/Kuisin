import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kuisin/presentation/shared/widgets/teks_rumus.dart';

void main() {
  test('teks dipecah menjadi teks biasa dan rumus', () {
    final p = pecahRumus(r'Hitung $\frac{4!}{2!\,2!}$ cara.');
    expect(p.map((e) => e.rumus), [false, true, false]);
    expect(p[1].isi, r'\frac{4!}{2!\,2!}');
  });

  test(r'\$ dan $ tanpa pasangan tetap teks biasa', () {
    expect(pecahRumus(r'Harga \$5 dan $3').every((e) => !e.rumus), isTrue);
    expect(rumusKeTeks(r'Harga \$5'), r'Harga $5');
  });

  test('rumusKeTeks untuk ekspor', () {
    expect(rumusKeTeks(r'Nilai $\frac{2}{3} \times \pi \times r^3$'),
        'Nilai 2/3 × π × r³');
    expect(rumusKeTeks(r'$\sqrt{16}$'), '√16');
  });

  Future<void> pasang(WidgetTester t, String teks, {int? maxLines}) =>
      t.pumpWidget(MaterialApp(
          home: Scaffold(body: TeksRumus(teks, maxLines: maxLines))));

  testWidgets('rumus contoh guru tergambar tanpa galat', (t) async {
    for (final s in [
      r'$_4C_2 \times {}_5C_2 = \frac{4!}{(4-2)!\,2!} \times \frac{5!}{(5-2)!\,2!}$',
      r'$\bar{x} = \frac{\sum_{i=1}^{n} f_i x_i}{\sum_{i=1}^{n} f_i}$',
      r'$S = \sqrt{\frac{\sum f_i (x_i - \bar{x})^2}{\sum f_i}}$',
      r'$\lim_{x \to 0} \frac{\sin ax}{\sin bx} = \frac{a}{b}$',
      r"$e = -\frac{v_A' - v_B'}{v_A - v_B}$",
    ]) {
      await pasang(t, 'Soal: $s?');
      expect(t.takeException(), isNull, reason: s);
      expect(find.byType(Math), findsOneWidget, reason: s);
    }
  });

  testWidgets('teks tanpa rumus tetap Text biasa', (t) async {
    await pasang(t, 'Ibu kota Indonesia adalah?');
    expect(find.text('Ibu kota Indonesia adalah?'), findsOneWidget);
    expect(find.byType(Math), findsNothing);
  });

  testWidgets('LaTeX rusak tidak membuat layar merah', (t) async {
    await pasang(t, r'Rusak $\frac{1}{$ selesai');
    expect(t.takeException(), isNull);
  });

  test('rumus sederhana tidak perlu digambar', () {
    for (final s in [r'128', r'8\,\mathrm{cm}', r'x = 2', r'3, 7, 11, \ldots']) {
      expect(perluDigambar(s), isFalse, reason: s);
    }
    for (final s in [
      r'x^2',
      r'\frac{1}{2}',
      r'\sqrt{2}',
      r'\ce{H2O}',
      r'\lim_{x \to 0} x',
    ]) {
      expect(perluDigambar(s), isTrue, reason: s);
    }
  });

  testWidgets('opsi angka biasa tampil dengan huruf aplikasi', (t) async {
    await pasang(t, r'$8\,\mathrm{cm}$');
    expect(find.byType(Math), findsNothing);
    expect(find.text('8 cm'), findsOneWidget);
  });

  testWidgets('daftar ringkas memakai versi teks', (t) async {
    await pasang(t, r'Hitung $\frac{1}{2}$', maxLines: 1);
    expect(find.byType(Math), findsNothing);
    expect(find.text('Hitung 1/2'), findsOneWidget);
  });
}
