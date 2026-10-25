import 'package:flutter/material.dart';

import 'motion.dart';

/// 10 ekspresi Kiko sesuai desain Kuisin v3.
enum KikoMood {
  semangat,
  senang,
  kagum,
  terkejut,
  pikir,
  sedih,
  marah,
  malu,
  lelah,
  senyum,
}

/// Maskot Kiko berbasis gambar. Aset: `assets/images/kiko/kiko_{mood}.png`
///
/// Secara bawaan Kiko muncul dengan efek pop lalu bergoyang pelan, seperti di
/// desain. Matikan dengan `animate: false` bila sudah dianimasikan di luar.
class KikoView extends StatelessWidget {
  const KikoView({
    super.key,
    this.mood = KikoMood.semangat,
    this.size = 96,
    this.animate = true,
  });

  final KikoMood mood;
  final double size;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final img = Image.asset(
      'assets/images/kiko/kiko_${mood.name}.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      semanticLabel: 'Maskot ${mood.name}',
    );
    if (!animate) return img;
    return PopIn(always: true,
      delay: const Duration(milliseconds: 150),
      child: Bob(child: img),
    );
  }
}
