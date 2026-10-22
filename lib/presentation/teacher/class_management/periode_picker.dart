import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/utils/periode.dart';
import '../question_management/question_ui.dart';

/// Pilihan tahun ajaran & semester kelas. Rekap nilai mengikuti periode
/// ini, jadi kelas semester genap sebaiknya dibuat sebagai kelas baru.
class PeriodePicker extends StatelessWidget {
  const PeriodePicker({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final Periode value;
  final ValueChanged<Periode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FormLabel('Tahun ajaran'),
        const Gap(8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in Periode.pilihanTahunAjaran(tetap: value.tahunAjaran))
              PickChip(
                label: t,
                selected: t == value.tahunAjaran,
                onTap: () => onChanged(Periode(t, value.semester)),
              ),
          ],
        ),
        const Gap(14),
        const FormLabel('Semester'),
        const Gap(8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in Semester.values)
              PickChip(
                label: s.label,
                selected: s == value.semester,
                onTap: () => onChanged(Periode(value.tahunAjaran, s)),
              ),
          ],
        ),
        const Gap(8),
        const Text(
          'Rekap nilai kelas ini dihitung untuk periode di atas. '
          'Untuk semester berikutnya, buat kelas baru.',
          style: TextStyle(
            fontSize: 12,
            height: 1.4,
            color: AppColors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
