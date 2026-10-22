import 'package:flutter/material.dart';

import '../../../core/theme/warna_kuisin.dart';

import '../../../domain/entities/ml.dart';

/// Label kecil tingkat kesulitan soal (hijau / kuning / merah).
class KesulitanChip extends StatelessWidget {
  const KesulitanChip({super.key, required this.tingkat, this.awalan});

  final TingkatKesulitan tingkat;

  /// Mis. "AI: " untuk menandai bahwa ini tebakan, bukan hasil asli.
  final String? awalan;

  static (Color, Color) warna(BuildContext context, TingkatKesulitan t) =>
      switch (t) {
        TingkatKesulitan.mudah => (context.latarNada(const Color(0xFFE7F8EF)), context.teksNada(const Color(0xFF065F46))),
        TingkatKesulitan.sedang => (context.latarNada(const Color(0xFFFFF3CD)), context.teksNada(const Color(0xFF92400E))),
        TingkatKesulitan.sulit => (context.latarNada(const Color(0xFFFDECEC)), context.teksNada(const Color(0xFF991B1B))),
      };

  @override
  Widget build(BuildContext context) {
    final (latar, teks) = warna(context, tingkat);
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
