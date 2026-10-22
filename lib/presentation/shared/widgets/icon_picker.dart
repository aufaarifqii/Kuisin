import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/kuisin_icons.dart';
import 'app_icon.dart';
import 'button_3d.dart';

const _cream = Color(0xFFF6E3CC);
const _creamShadow = Color(0xFFF3DEC4);

/// Kotak ikon bundar-persegi (dipakai di kartu kuis, kelas, dan mapel).
class KuisinIconBox extends StatelessWidget {
  const KuisinIconBox({
    super.key,
    required this.iconKey,
    this.size = 48,
    this.bg = const Color(0xFFFFEBDC),
    this.fg = const Color(0xFFD95200),
    this.radius = 16,
  });

  final String iconKey;
  final double size;
  final Color bg;
  final Color fg;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Center(
        child: AppIcon.named(iconKey, size: size * 0.5, color: fg),
      ),
    );
  }
}

/// Buka lembar pemilih ikon. Mengembalikan kunci ikon yang dipilih,
/// atau null bila guru menutup lembar tanpa memilih.
Future<String?> showKuisinIconPicker(
  BuildContext context, {
  String? current,
  String title = 'Pilih Ikon',
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _IconPickerSheet(current: current, title: title),
  );
}

class _IconPickerSheet extends StatefulWidget {
  const _IconPickerSheet({required this.current, required this.title});
  final String? current;
  final String title;

  @override
  State<_IconPickerSheet> createState() => _IconPickerSheetState();
}

class _IconPickerSheetState extends State<_IconPickerSheet> {
  late String? _selected = KuisinIcons.isValid(widget.current)
      ? widget.current
      : null;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: _cream,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const Gap(14),
          Text(
            widget.title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
          ),
          const Gap(2),
          const Text(
            'Ikon ini tampil di kartu agar siswa mudah mengenalinya.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const Gap(16),
          Flexible(
            child: GridView.builder(
              shrinkWrap: true,
              itemCount: KuisinIcons.options.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.82,
              ),
              itemBuilder: (_, i) {
                final o = KuisinIcons.options[i];
                final on = _selected == o.key;
                return Semantics(
                  button: true,
                  selected: on,
                  label: 'Ikon ${o.label}',
                  child: GestureDetector(
                    onTap: () => setState(() => _selected = o.key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      decoration: BoxDecoration(
                        color: on ? const Color(0xFFFFEBDC) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: on ? AppColors.primary : _cream,
                          width: on ? 2.5 : 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: on
                                ? const Color(0xFFFFC79B)
                                : _creamShadow,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AppIcon.named(
                            o.key,
                            size: 26,
                            color: on
                                ? const Color(0xFFD95200)
                                : AppColors.onSurface,
                          ),
                          const Gap(6),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              o.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight:
                                    on ? FontWeight.w800 : FontWeight.w600,
                                color: on
                                    ? const Color(0xFF4A1C00)
                                    : AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const Gap(16),
          Button3D(
            label: 'Pakai Ikon Ini',
            icon: Icons.check_rounded,
            onPressed: _selected == null
                ? null
                : () => Navigator.pop(context, _selected),
          ),
        ],
      ),
    );
  }
}

/// Baris form "Ikon": pratinjau ikon + tombol ganti.
class IconPickerField extends StatelessWidget {
  const IconPickerField({
    super.key,
    required this.value,
    required this.fallback,
    required this.onChanged,
    this.title = 'Pilih Ikon',
    this.label = 'Ikon',
  });

  /// Kunci ikon terpilih (boleh null = pakai [fallback]).
  final String? value;
  final String fallback;
  final ValueChanged<String> onChanged;
  final String title;
  final String label;

  @override
  Widget build(BuildContext context) {
    final key = KuisinIcons.resolve(value, fallback);
    return GestureDetector(
      onTap: () async {
        final picked =
            await showKuisinIconPicker(context, current: key, title: title);
        if (picked != null) onChanged(picked);
      },
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _cream, width: 2),
          boxShadow: const [
            BoxShadow(color: _creamShadow, offset: Offset(0, 3)),
          ],
        ),
        child: Row(
          children: [
            KuisinIconBox(iconKey: key, size: 52),
            const Gap(12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .6,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const Gap(2),
                  Text(
                    value == null ? 'Otomatis (ketuk untuk memilih)' : 'Ketuk untuk mengganti',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEBDC),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(Icons.edit_outlined,
                      size: 16, color: Color(0xFFD95200)),
                  Gap(4),
                  Text(
                    'Ganti',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFD95200),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
