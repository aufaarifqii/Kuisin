import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/kuisin_icons.dart';
import 'app_icon.dart';
import 'button_3d.dart';
import '../../../core/theme/warna_kuisin.dart';


/// Kotak ikon bundar-persegi (dipakai di kartu kuis, kelas, dan mapel).
class KuisinIconBox extends StatelessWidget {
  const KuisinIconBox({
    super.key,
    required this.iconKey,
    this.size = 48,
    this.bg,
    this.fg,
    this.radius = 16,
  });

  final String iconKey;
  final double size;
  /// Null = warna aksen lembut tema.
  final Color? bg;
  /// Null = warna teks aksen tema.
  final Color? fg;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg ?? context.warna.aksenLembut,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Center(
        child: AppIcon.named(iconKey, size: size * 0.5, color: fg ?? context.warna.aksenTeks),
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
      decoration: BoxDecoration(
        color: context.warna.latar,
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
                color: context.warna.tepi,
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
          Text(
            'Ikon ini tampil di kartu agar siswa mudah mengenalinya.',
            style: TextStyle(
              fontSize: 12,
              color: context.warna.teksKedua,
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
                        color: on ? context.warna.aksenLembut : context.warna.permukaan,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: on ? AppColors.primary : context.warna.tepi,
                          width: on ? 2.5 : 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: on
                                ? context.tepiNada(const Color(0xFFFFC79B))
                                : context.warna.bayanganKartu,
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
                                ? context.warna.aksenTeks
                                : context.warna.teks,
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
                                    ? context.teksNada(const Color(0xFF4A1C00))
                                    : context.warna.teksKedua,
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
          color: context.warna.permukaan,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: context.warna.tepi, width: 2),
          boxShadow: [
            BoxShadow(color: context.warna.bayanganKartu, offset: Offset(0, 3)),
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
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .6,
                      color: context.warna.teksKedua,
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
                color: context.warna.aksenLembut,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(Icons.edit_outlined,
                      size: 16, color: context.warna.aksenTeks),
                  Gap(4),
                  Text(
                    'Ganti',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: context.warna.aksenTeks,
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
