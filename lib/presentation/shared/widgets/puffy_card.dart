import 'package:flutter/material.dart';
import '../../../core/theme/warna_kuisin.dart';

/// Kartu "puffy": sudut besar, border krem, bayangan solid di bawah.
class PuffyCard extends StatelessWidget {
  const PuffyCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 26,
    this.color,
    this.borderColor,
    this.shadowColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  /// Null = warna tema (permukaan, tepi, bayangan kartu).
  final Color? color;
  final Color? borderColor;
  final Color? shadowColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return Container(
      decoration: BoxDecoration(
        color: color ?? context.warna.permukaan,
        borderRadius: r,
        border: Border.all(color: borderColor ?? context.warna.tepi, width: 2),
        boxShadow: [
          BoxShadow(
            color: shadowColor ?? context.warna.bayanganKartu,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: r,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
