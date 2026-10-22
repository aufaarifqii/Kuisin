import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import '../../../core/constants/app_colors.dart';
import '../../shared/widgets/app_icon.dart';

/// Potongan UI bersama untuk halaman soal guru (sesuai desain T14).
const kCreamBorder = Color(0xFFF6E3CC);
const kCreamShadow = Color(0xFFF3DEC4);

class DesignPage extends StatelessWidget {
  const DesignPage({
    super.key,
    required this.title,
    required this.subtitle,
    this.trailing,
    required this.body,
    this.bottom,
    this.gradientTop = const Color(0xFFFFEBDC),
    this.onBack,
  });

  final String title;
  final String subtitle;
  final Widget? trailing;
  final Widget body;
  final Widget? bottom;
  final Color gradientTop;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [gradientTop, const Color(0xFFFDF8EE)],
            stops: const [0, 0.28],
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                  16, MediaQuery.viewPaddingOf(context).top + 10, 16, 0),
              child: Row(
                children: [
                  RoundIconBtn(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Kembali',
                    onTap: onBack ?? () => Navigator.maybePop(context),
                  ),
                  const Gap(12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                height: 1.2)),
                        Text(subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  if (trailing != null) trailing!,
                ],
              ),
            ),
            Expanded(child: body),
            if (bottom != null) bottom!,
          ],
        ),
      ),
    );
  }
}

class RoundIconBtn extends StatelessWidget {
  const RoundIconBtn(
      {super.key, required this.icon, required this.onTap, this.tooltip});
  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: kCreamBorder, width: 2),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(child: AppIcon(icon, size: 22)),
          ),
        ),
      ),
    );
  }
}

class TagChip extends StatelessWidget {
  const TagChip(this.text,
      {super.key,
      this.bg = const Color(0xFFFFEBDC),
      this.fg = const Color(0xFF4A1C00)});
  final String text;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Text(text,
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w800, color: fg)),
      );
}

class FormCard extends StatelessWidget {
  const FormCard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: kCreamBorder, width: 2),
          boxShadow: const [
            BoxShadow(color: kCreamShadow, offset: Offset(0, 4)),
          ],
        ),
        child: child,
      );
}

class FormLabel extends StatelessWidget {
  const FormLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: .6,
          color: AppColors.onSurfaceVariant,
        ),
      );
}

/// Kolom isian bergaya desain (.ta / .in).
class DesignField extends StatelessWidget {
  const DesignField({
    super.key,
    required this.controller,
    required this.hint,
    this.maxLines = 1,
    this.minLines,
    this.validator,
    this.focus = const Color(0xFFFF6B00),
    this.keyboardType,
  });
  final TextEditingController controller;
  final String hint;
  final int maxLines;
  final int? minLines;
  final String? Function(String?)? validator;
  final Color focus;
  final TextInputType? keyboardType;

  OutlineInputBorder _b(Color c) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c, width: 2),
      );

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        maxLines: maxLines,
        minLines: minLines ?? maxLines,
        keyboardType: keyboardType,
        validator: validator,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          hintText: hint,
          isDense: true,
          filled: true,
          fillColor: const Color(0xFFFFFCF7),
          hintStyle: const TextStyle(
              fontWeight: FontWeight.w500, color: Color(0xFFB8A89C)),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          enabledBorder: _b(kCreamBorder),
          focusedBorder: _b(focus),
          errorBorder: _b(AppColors.error),
          focusedErrorBorder: _b(AppColors.error),
        ),
      );
}

/// Tombol kecil - / + (.st).
class StepBtn extends StatelessWidget {
  const StepBtn(
      {super.key, required this.icon, required this.onTap, this.tooltip});
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip ?? '',
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: kCreamBorder, width: 2),
              boxShadow: const [
                BoxShadow(color: kCreamShadow, offset: Offset(0, 3)),
              ],
            ),
            child: Center(child: AppIcon(icon, size: 20)),
          ),
        ),
      );
}

/// Kartu stepper: label + nilai besar + tombol - / +.
class StepperCard extends StatelessWidget {
  const StepperCard({
    super.key,
    required this.label,
    required this.value,
    required this.onDown,
    required this.onUp,
  });
  final String label;
  final String value;
  final VoidCallback onDown;
  final VoidCallback onUp;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: kCreamBorder, width: 2),
          boxShadow: const [
            BoxShadow(color: kCreamShadow, offset: Offset(0, 4)),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FormLabel(label),
                  Text(value,
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          height: 1.2)),
                ],
              ),
            ),
            StepBtn(
                icon: Icons.remove_rounded,
                onTap: onDown,
                tooltip: 'Kurangi'),
            const Gap(10),
            StepBtn(
                icon: Icons.add_rounded, onTap: onUp, tooltip: 'Tambah'),
          ],
        ),
      );
}

/// Chip pilihan (jenis soal / kesulitan) bergaya desain.
class PickChip extends StatelessWidget {
  const PickChip(
      {super.key,
      required this.label,
      required this.selected,
      required this.onTap,
      this.icon});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFFF6B00) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color:
                    selected ? const Color(0xFFD95200) : kCreamBorder,
                width: 2),
            boxShadow: [
              BoxShadow(
                  color: selected
                      ? const Color(0xFFC24A00)
                      : kCreamShadow,
                  offset: const Offset(0, 3)),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                AppIcon(icon!,
                    size: 18,
                    color: selected ? Colors.white : AppColors.onSurface),
                const Gap(6),
              ],
              Text(label,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: selected ? Colors.white : AppColors.onSurface)),
            ],
          ),
        ),
      );
}
