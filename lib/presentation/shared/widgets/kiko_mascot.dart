import 'package:flutter/material.dart';

/// Ekspresi Maskot Kiko sesuai Brand Guide Kuisin
enum KikoExpression {
  semangat, // Winking cheerful + pencil (default)
  thinking, // Hmm... thinking
  yeay, // Celebrating with confetti
  encouraging, // Semangat lagi!
  idea, // Lightbulb idea!
}

/// Widget Vector Maskot Kiko
class KikoMascot extends StatelessWidget {
  const KikoMascot({
    super.key,
    this.size = 100,
    this.expression = KikoExpression.semangat,
    this.showPencil = true,
  });

  final double size;
  final KikoExpression expression;
  final bool showPencil;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        size: Size(size, size),
        painter: _KikoPainter(
          expression: expression,
          showPencil: showPencil,
        ),
      ),
    );
  }
}

class _KikoPainter extends CustomPainter {
  final KikoExpression expression;
  final bool showPencil;

  _KikoPainter({required this.expression, required this.showPencil});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h * 0.52);

    // Paints
    final mainOrange = Paint()
      ..color = const Color(0xFFFF6B00)
      ..style = PaintingStyle.fill;

    final darkOrange = Paint()
      ..color = const Color(0xFFD95200)
      ..style = PaintingStyle.fill;

    final lightOrange = Paint()
      ..color = const Color(0xFFFF914D)
      ..style = PaintingStyle.fill;

    final creamFace = Paint()
      ..color = const Color(0xFFFFFDF9)
      ..style = PaintingStyle.fill;

    final darkBrown = Paint()
      ..color = const Color(0xFF2E1E17)
      ..style = PaintingStyle.fill;

    final strokeDark = Paint()
      ..color = const Color(0xFF2E1E17)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w * 0.045;

    final blushPaint = Paint()
      ..color = const Color(0xFFFF9E80).withAlpha(180)
      ..style = PaintingStyle.fill;

    final pencilYellow = Paint()
      ..color = const Color(0xFFFFB800)
      ..style = PaintingStyle.fill;

    final pencilWood = Paint()
      ..color = const Color(0xFFFFE082)
      ..style = PaintingStyle.fill;

    final pencilTip = Paint()
      ..color = const Color(0xFF3E2723)
      ..style = PaintingStyle.fill;

    // ── 1. Hiasan Kepala Kiko (Orange leaves / antenna) ──
    final antennaPath = Path()
      ..moveTo(center.dx - w * 0.06, h * 0.2)
      ..cubicTo(
        center.dx - w * 0.15,
        h * 0.05,
        center.dx,
        h * 0.02,
        center.dx - w * 0.02,
        h * 0.18,
      )
      ..cubicTo(
        center.dx + w * 0.05,
        h * 0.02,
        center.dx + w * 0.16,
        h * 0.06,
        center.dx + w * 0.06,
        h * 0.2,
      )
      ..close();
    canvas.drawPath(antennaPath, mainOrange);

    // Lightbulb for 'idea'
    if (expression == KikoExpression.idea) {
      final bulbCenter = Offset(center.dx + w * 0.28, h * 0.12);
      canvas.drawCircle(bulbCenter, w * 0.08, Paint()..color = const Color(0xFFFFD54F));
      final rayPaint = Paint()
        ..color = const Color(0xFFFFA000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.025;
      canvas.drawLine(Offset(bulbCenter.dx, bulbCenter.dy - w * 0.12), Offset(bulbCenter.dx, bulbCenter.dy - w * 0.09), rayPaint);
      canvas.drawLine(Offset(bulbCenter.dx + w * 0.1, bulbCenter.dy - w * 0.06), Offset(bulbCenter.dx + w * 0.07, bulbCenter.dy - w * 0.04), rayPaint);
      canvas.drawLine(Offset(bulbCenter.dx - w * 0.1, bulbCenter.dy - w * 0.06), Offset(bulbCenter.dx - w * 0.07, bulbCenter.dy - w * 0.04), rayPaint);
    }

    // ── 2. Badan / Kepala TV (Outer Head) ──
    final headRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center,
        width: w * 0.78,
        height: h * 0.62,
      ),
      Radius.circular(w * 0.22),
    );
    canvas.drawRRect(headRect, mainOrange);

    // Highlight top head
    final highlightPath = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(center.dx - w * 0.32, center.dy - h * 0.28, w * 0.64, h * 0.12),
        Radius.circular(w * 0.1),
      ));
    canvas.drawPath(highlightPath, lightOrange);

    // ── 3. Layar Muka Krem (Screen Face) ──
    final faceRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + h * 0.01),
        width: w * 0.62,
        height: h * 0.46,
      ),
      Radius.circular(w * 0.16),
    );
    canvas.drawRRect(faceRect, creamFace);

    // ── 4. Pipi Merah Merekah (Blush) ──
    canvas.drawOval(
      Rect.fromCenter(center: Offset(center.dx - w * 0.2, center.dy + h * 0.08), width: w * 0.1, height: h * 0.06),
      blushPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(center.dx + w * 0.2, center.dy + h * 0.08), width: w * 0.1, height: h * 0.06),
      blushPaint,
    );

    // ── 5. Mata & Ekspresi Wajah ──
    final leftEyeCenter = Offset(center.dx - w * 0.13, center.dy - h * 0.03);
    final rightEyeCenter = Offset(center.dx + w * 0.13, center.dy - h * 0.03);

    switch (expression) {
      case KikoExpression.semangat:
        // Left eye: open dot with catchlight
        canvas.drawCircle(leftEyeCenter, w * 0.045, darkBrown);
        canvas.drawCircle(Offset(leftEyeCenter.dx - w * 0.012, leftEyeCenter.dy - h * 0.012), w * 0.015, Paint()..color = Colors.white);

        // Right eye: cheerful wink '<'
        final winkPath = Path()
          ..moveTo(rightEyeCenter.dx + w * 0.04, rightEyeCenter.dy - h * 0.03)
          ..lineTo(rightEyeCenter.dx - w * 0.03, rightEyeCenter.dy)
          ..lineTo(rightEyeCenter.dx + w * 0.04, rightEyeCenter.dy + h * 0.03);
        canvas.drawPath(winkPath, strokeDark);
        break;

      case KikoExpression.thinking:
        // Both eyes looking up right
        canvas.drawCircle(leftEyeCenter, w * 0.04, darkBrown);
        canvas.drawCircle(rightEyeCenter, w * 0.04, darkBrown);
        break;

      case KikoExpression.yeay:
        // Both eyes happy curves '^ ^'
        final happyLeft = Path()
          ..moveTo(leftEyeCenter.dx - w * 0.04, leftEyeCenter.dy + h * 0.01)
          ..quadraticBezierTo(leftEyeCenter.dx, leftEyeCenter.dy - h * 0.04, leftEyeCenter.dx + w * 0.04, leftEyeCenter.dy + h * 0.01);
        final happyRight = Path()
          ..moveTo(rightEyeCenter.dx - w * 0.04, rightEyeCenter.dy + h * 0.01)
          ..quadraticBezierTo(rightEyeCenter.dx, rightEyeCenter.dy - h * 0.04, rightEyeCenter.dx + w * 0.04, rightEyeCenter.dy + h * 0.01);
        canvas.drawPath(happyLeft, strokeDark);
        canvas.drawPath(happyRight, strokeDark);
        break;

      case KikoExpression.encouraging:
      case KikoExpression.idea:
        canvas.drawCircle(leftEyeCenter, w * 0.045, darkBrown);
        canvas.drawCircle(rightEyeCenter, w * 0.045, darkBrown);
        canvas.drawCircle(Offset(leftEyeCenter.dx - w * 0.01, leftEyeCenter.dy - h * 0.01), w * 0.015, Paint()..color = Colors.white);
        canvas.drawCircle(Offset(rightEyeCenter.dx - w * 0.01, rightEyeCenter.dy - h * 0.01), w * 0.015, Paint()..color = Colors.white);
        break;
    }

    // ── 6. Mulut Senyum (Smile) ──
    final mouthCenter = Offset(center.dx, center.dy + h * 0.07);
    final mouthPath = Path()
      ..moveTo(mouthCenter.dx - w * 0.06, mouthCenter.dy)
      ..quadraticBezierTo(mouthCenter.dx, mouthCenter.dy + h * 0.06, mouthCenter.dx + w * 0.06, mouthCenter.dy);
    canvas.drawPath(mouthPath, strokeDark);

    // ── 7. Pensil (Pencil in hand) ──
    if (showPencil) {
      final pencilCenter = Offset(center.dx + w * 0.32, center.dy + h * 0.1);
      canvas.save();
      canvas.translate(pencilCenter.dx, pencilCenter.dy);
      canvas.rotate(0.35);

      // Pencil Body
      final pBody = Rect.fromLTWH(-w * 0.05, -h * 0.18, w * 0.1, h * 0.22);
      canvas.drawRRect(RRect.fromRectAndRadius(pBody, Radius.circular(w * 0.02)), pencilYellow);

      // Pencil Wood tip
      final pWood = Path()
        ..moveTo(-w * 0.05, h * 0.04)
        ..lineTo(w * 0.05, h * 0.04)
        ..lineTo(0, h * 0.12)
        ..close();
      canvas.drawPath(pWood, pencilWood);

      // Pencil Lead tip
      final pTip = Path()
        ..moveTo(-w * 0.02, h * 0.08)
        ..lineTo(w * 0.02, h * 0.08)
        ..lineTo(0, h * 0.12)
        ..close();
      canvas.drawPath(pTip, pencilTip);

      // Eraser top
      final pEraser = Rect.fromLTWH(-w * 0.05, -h * 0.22, w * 0.1, h * 0.04);
      canvas.drawRect(pEraser, Paint()..color = const Color(0xFFFF8A80));

      canvas.restore();
    }

    // ── 8. Kaki Kiko (Cute feet) ──
    final footLeft = RRect.fromRectAndRadius(
      Rect.fromLTWH(center.dx - w * 0.2, center.dy + h * 0.3, w * 0.12, h * 0.08),
      Radius.circular(w * 0.04),
    );
    final footRight = RRect.fromRectAndRadius(
      Rect.fromLTWH(center.dx + w * 0.08, center.dy + h * 0.3, w * 0.12, h * 0.08),
      Radius.circular(w * 0.04),
    );
    canvas.drawRRect(footLeft, darkOrange);
    canvas.drawRRect(footRight, darkOrange);
  }

  @override
  bool shouldRepaint(covariant _KikoPainter oldDelegate) {
    return oldDelegate.expression != expression || oldDelegate.showPencil != showPencil;
  }
}
