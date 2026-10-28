import 'package:flutter/material.dart';
import '../../shared/widgets/button_3d.dart';
import 'package:gap/gap.dart';

import '../../../core/constants/app_colors.dart';
import '../../shared/widgets/app_icon.dart';
import '../../../core/theme/warna_kuisin.dart';

/// Potongan UI bersama untuk halaman soal guru (sesuai desain T14).

class DesignPage extends StatelessWidget {
  const DesignPage({
    super.key,
    required this.title,
    required this.subtitle,
    this.trailing,
    required this.body,
    this.bottom,
    this.gradientTop,
    this.onBack,
  });

  final String title;
  final String subtitle;
  final Widget? trailing;
  final Widget body;
  final Widget? bottom;
  /// Null = aksen lembut tema.
  final Color? gradientTop;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.warna.latar,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [context.warna.latar, context.warna.latar],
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
                                fontWeight: FontWeight.w800,
                                height: 1.2)),
                        Text(subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: context.warna.teksKedua)),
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
        color: context.warna.permukaan,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: context.warna.tepi, width: 2),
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
      this.bg,
      this.fg});
  final String text;
  /// Null = warna tema (aksen lembut / teks aksen).
  final Color? bg;
  final Color? fg;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration:
            BoxDecoration(color: bg ?? context.warna.aksenLembut, borderRadius: BorderRadius.circular(20)),
        child: Text(text,
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w800, color: fg ?? context.teksNada(const Color(0xFF4A1C00)))),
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
          color: context.warna.permukaan,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: context.warna.tepi, width: 2),
          boxShadow: [
            BoxShadow(color: context.warna.bayanganKartu, offset: Offset(0, 4)),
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
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: context.warna.teksKedua,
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
          fillColor: context.latarNada(const Color(0xFFFFFCF7)),
          hintStyle: TextStyle(
              fontWeight: FontWeight.w500, color: context.tepiNada(const Color(0xFFB8A89C))),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          enabledBorder: _b(context.warna.tepi),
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
        child: Tekan3D(
          depth: 3,
          onTap: onTap,
          builder: (_, down) => Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: context.warna.permukaan,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.warna.tepi, width: 2),
              boxShadow: [
                BoxShadow(color: context.warna.bayanganKartu, offset: Offset(0, down ? 0 : 3)),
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
          color: context.warna.permukaan,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: context.warna.tepi, width: 2),
          boxShadow: [
            BoxShadow(color: context.warna.bayanganKartu, offset: Offset(0, 4)),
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
                          fontWeight: FontWeight.w800,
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
            color: selected ? const Color(0xFFFF6B00) : context.warna.permukaan,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color:
                    selected ? context.warna.aksenTeks : context.warna.tepi,
                width: 2),
            boxShadow: [
              BoxShadow(
                  color: selected
                      ? const Color(0xFFC24A00)
                      : context.warna.bayanganKartu,
                  offset: const Offset(0, 3)),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                AppIcon(icon!,
                    size: 18,
                    color: selected ? Colors.white : context.warna.teks),
                const Gap(6),
              ],
              Text(label,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: selected ? Colors.white : context.warna.teks)),
            ],
          ),
        ),
      );
}
