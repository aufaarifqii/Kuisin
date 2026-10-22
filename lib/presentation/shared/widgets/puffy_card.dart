import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

/// Kartu "puffy": sudut besar, border krem, bayangan solid di bawah.
class PuffyCard extends StatelessWidget {
  const PuffyCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 26,
    this.color = AppColors.white,
    this.borderColor = const Color(0xFFF6E3CC),
    this.shadowColor = const Color(0xFFF3DEC4),
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color color;
  final Color borderColor;
  final Color shadowColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: r,
        border: Border.all(color: borderColor, width: 2),
        boxShadow: [BoxShadow(color: shadowColor, offset: const Offset(0, 4))],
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
