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

/// Efek tekan ala [Button3D] untuk tombol berdesain khusus. [builder]
/// menerima `down` agar bayangan tombol bisa ikut menipis saat ditekan.
/// [depth] 0 untuk tombol tanpa bayangan (teks, ikon): tombol meredup
/// sesaat alih-alih turun.
class Tekan3D extends StatefulWidget {
  const Tekan3D({
    super.key,
    required this.onTap,
    required this.builder,
    this.depth = 5,
    this.label,
  });

  final VoidCallback? onTap;
  final Widget Function(BuildContext context, bool down) builder;
  final double depth;
  final String? label;

  @override
  State<Tekan3D> createState() => _Tekan3DState();
}

class _Tekan3DState extends State<Tekan3D> {
  bool _down = false;

  void _lepas() {
    setState(() => _down = true);
    widget.onTap!();
    // Di dalam daftar yang bisa digeser, onTapDown baru datang bersamaan
    // dengan onTapUp untuk ketukan cepat. Tahan sebentar agar efeknya terlihat.
    Future.delayed(const Duration(milliseconds: 90), () {
      if (mounted) setState(() => _down = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: enabled ? (_) => _lepas() : null,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 80),
          opacity: !enabled
              ? .45
              : (_down && widget.depth == 0 ? .5 : 1),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 80),
            transform:
                Matrix4.translationValues(0, _down ? widget.depth : 0, 0),
            child: widget.builder(context, _down),
          ),
        ),
      ),
    );
  }
}
