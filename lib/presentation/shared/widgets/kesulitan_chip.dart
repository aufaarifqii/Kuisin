import 'package:flutter/material.dart';

import '../../../domain/entities/ml.dart';

/// Label kecil tingkat kesulitan soal (hijau / kuning / merah).
class KesulitanChip extends StatelessWidget {
  const KesulitanChip({super.key, required this.tingkat, this.awalan});

  final TingkatKesulitan tingkat;

  /// Mis. "AI: " untuk menandai bahwa ini tebakan, bukan hasil asli.
  final String? awalan;

  static (Color, Color) warna(TingkatKesulitan t) => switch (t) {
        TingkatKesulitan.mudah => (const Color(0xFFE7F8EF), const Color(0xFF065F46)),
        TingkatKesulitan.sedang => (const Color(0xFFFFF3CD), const Color(0xFF92400E)),
        TingkatKesulitan.sulit => (const Color(0xFFFDECEC), const Color(0xFF991B1B)),
      };

  @override
  Widget build(BuildContext context) {
    final (latar, teks) = warna(tingkat);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: latar,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '${awalan ?? ''}${tingkat.label}',
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: teks),
      ),
    );
  }
}
