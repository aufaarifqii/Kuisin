import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import 'app_icon.dart';

/// Tombol 3D oranye: menekan = turun ke bawah, bayangan menipis.
class Button3D extends StatefulWidget {
  const Button3D({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.fontSize = 16,
    this.height = 56,
    this.radius = 24,
    this.color = AppColors.primary,
    this.shadowColor = const Color(0xFFC24A00),
    this.textColor = Colors.white,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double fontSize;
  final double height;
  final double radius;
  final Color color;
  final Color shadowColor;
  final Color textColor;

  @override
  State<Button3D> createState() => _Button3DState();
}

class _Button3DState extends State<Button3D> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    const depth = 5.0;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: enabled
            ? (_) {
                setState(() => _down = false);
                widget.onPressed!();
              }
            : null,
        child: Opacity(
          opacity: enabled ? 1 : .45,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 80),
            height: widget.height,
            margin: EdgeInsets.only(top: _down ? depth : 0),
            decoration: BoxDecoration(
              color: widget.color,
              borderRadius: BorderRadius.circular(widget.radius),
              boxShadow: [
                BoxShadow(
                  color: widget.shadowColor,
                  offset: Offset(0, _down ? 0 : depth),
                ),
              ],
            ),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.icon != null) ...[
                  AppIcon(widget.icon, color: widget.textColor, size: 22),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    color: widget.textColor,
                    fontSize: widget.fontSize,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
