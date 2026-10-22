import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Generate App Launcher Icons for Kuisin', () async {
    final sizes = {
      'mipmap-mdpi': 48,
      'mipmap-hdpi': 72,
      'mipmap-xhdpi': 96,
      'mipmap-xxhdpi': 144,
      'mipmap-xxxhdpi': 192,
    };

    for (final entry in sizes.entries) {
      final folder = entry.key;
      final dimension = entry.value.toDouble();

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);

      // Draw background: Warm Orange squircle / rounded rect
      final bgPaint = Paint()..color = const Color(0xFFFF6B00);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, dimension, dimension),
          Radius.circular(dimension * 0.22),
        ),
        bgPaint,
      );

      // Draw Kiko Mascot Face on top
      final w = dimension;
      final h = dimension;
      final center = Offset(w / 2, h * 0.52);

      final creamFace = Paint()..color = const Color(0xFFFFFDF9);
      final darkBrown = Paint()..color = const Color(0xFF2E1E17);
      final strokeDark = Paint()
        ..color = const Color(0xFF2E1E17)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w * 0.048;
      final blushPaint = Paint()..color = const Color(0xFFFF9E80).withAlpha(180);
      final pencilYellow = Paint()..color = const Color(0xFFFFB800);
      final pencilWood = Paint()..color = const Color(0xFFFFE082);
      final pencilTip = Paint()..color = const Color(0xFF3E2723);

      // Antenna
      final antennaPath = Path()
        ..moveTo(center.dx - w * 0.06, h * 0.2)
        ..cubicTo(center.dx - w * 0.15, h * 0.05, center.dx, h * 0.02, center.dx - w * 0.02, h * 0.18)
        ..cubicTo(center.dx + w * 0.05, h * 0.02, center.dx + w * 0.16, h * 0.06, center.dx + w * 0.06, h * 0.2)
        ..close();
      canvas.drawPath(antennaPath, Paint()..color = const Color(0xFFFFFDF9));

      // Screen Face (White/Cream)
      final faceRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center.dx, center.dy),
          width: w * 0.66,
          height: h * 0.50,
        ),
        Radius.circular(w * 0.18),
      );
      canvas.drawRRect(faceRect, creamFace);

      // Blush
      canvas.drawOval(
        Rect.fromCenter(center: Offset(center.dx - w * 0.21, center.dy + h * 0.09), width: w * 0.11, height: h * 0.07),
        blushPaint,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(center.dx + w * 0.21, center.dy + h * 0.09), width: w * 0.11, height: h * 0.07),
        blushPaint,
      );

      // Left Eye: open dot
      final leftEyeCenter = Offset(center.dx - w * 0.14, center.dy - h * 0.03);
      canvas.drawCircle(leftEyeCenter, w * 0.048, darkBrown);
      canvas.drawCircle(Offset(leftEyeCenter.dx - w * 0.012, leftEyeCenter.dy - h * 0.012), w * 0.016, Paint()..color = Colors.white);

      // Right Eye: winking '<'
      final rightEyeCenter = Offset(center.dx + w * 0.14, center.dy - h * 0.03);
      final winkPath = Path()
        ..moveTo(rightEyeCenter.dx + w * 0.045, rightEyeCenter.dy - h * 0.035)
        ..lineTo(rightEyeCenter.dx - w * 0.035, rightEyeCenter.dy)
        ..lineTo(rightEyeCenter.dx + w * 0.045, rightEyeCenter.dy + h * 0.035);
      canvas.drawPath(winkPath, strokeDark);

      // Smile
      final mouthCenter = Offset(center.dx, center.dy + h * 0.08);
      final mouthPath = Path()
        ..moveTo(mouthCenter.dx - w * 0.065, mouthCenter.dy)
        ..quadraticBezierTo(mouthCenter.dx, mouthCenter.dy + h * 0.065, mouthCenter.dx + w * 0.065, mouthCenter.dy);
      canvas.drawPath(mouthPath, strokeDark);

      // Pencil
      final pencilCenter = Offset(center.dx + w * 0.3, center.dy + h * 0.08);
      canvas.save();
      canvas.translate(pencilCenter.dx, pencilCenter.dy);
      canvas.rotate(0.35);

      final pBody = Rect.fromLTWH(-w * 0.05, -h * 0.18, w * 0.1, h * 0.22);
      canvas.drawRRect(RRect.fromRectAndRadius(pBody, Radius.circular(w * 0.02)), pencilYellow);

      final pWood = Path()
        ..moveTo(-w * 0.05, h * 0.04)
        ..lineTo(w * 0.05, h * 0.04)
        ..lineTo(0, h * 0.12)
        ..close();
      canvas.drawPath(pWood, pencilWood);

      final pTip = Path()
        ..moveTo(-w * 0.02, h * 0.08)
        ..lineTo(w * 0.02, h * 0.08)
        ..lineTo(0, h * 0.12)
        ..close();
      canvas.drawPath(pTip, pencilTip);

      canvas.restore();

      // Convert to Image -> PNG Bytes
      final picture = recorder.endRecording();
      final img = await picture.toImage(entry.value, entry.value);
      final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
      final buffer = byteData!.buffer.asUint8List();

      final file = File('android/app/src/main/res/$folder/ic_launcher.png');
      file.writeAsBytesSync(buffer);
      debugPrint('Generated launcher icon: ${file.path} (${entry.value}x${entry.value})');
    }
  });
}
