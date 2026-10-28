import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kuisin/presentation/shared/widgets/button_3d.dart';

void main() {
  testWidgets('Tekan3D: ketukan cepat tetap terlihat turun, lalu naik lagi',
      (tester) async {
    var diketuk = 0;
    final turun = <bool>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView(
          children: [
            Tekan3D(
              onTap: () => diketuk++,
              builder: (context, down) {
                turun.add(down);
                return const SizedBox(height: 56, child: Text('Buat Soal'));
              },
            ),
          ],
        ),
      ),
    ));

    await tester.tap(find.text('Buat Soal'));
    await tester.pump();
    expect(diketuk, 1);
    expect(turun.last, isTrue, reason: 'efek tekan harus terlihat');

    await tester.pump(const Duration(milliseconds: 100));
    expect(turun.last, isFalse, reason: 'tombol kembali naik');
  });

  testWidgets('Tekan3D tanpa onTap: redup dan tidak bereaksi', (tester) async {
    final turun = <bool>[];
    await tester.pumpWidget(MaterialApp(
      home: Tekan3D(
        onTap: null,
        builder: (context, down) {
          turun.add(down);
          return const SizedBox(width: 100, height: 56);
        },
      ),
    ));

    await tester.tap(find.byType(Tekan3D));
    await tester.pump();
    expect(turun.every((d) => !d), isTrue);
    expect(
        tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
        .45);
  });

  testWidgets('Tekan3D depth 0: meredup saat ditekan, bukan turun',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Tekan3D(
        depth: 0,
        onTap: () {},
        builder: (context, down) => const SizedBox(width: 100, height: 40),
      ),
    ));

    double redup() =>
        tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity;
    expect(redup(), 1);
    await tester.tap(find.byType(Tekan3D));
    await tester.pump();
    expect(redup(), .5);
    await tester.pump(const Duration(milliseconds: 100));
    expect(redup(), 1);
  });
}
