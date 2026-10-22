import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_enums.dart';
import '../../shared/widgets/kuisin_text_field.dart';
import '../class_management/class_providers.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/kiko_view.dart';
import '../../shared/widgets/ui_states.dart';

const _cream = Color(0xFFF6E3CC);
const _shadow = Color(0xFFF3DEC4);

/// Latar gradasi lembut untuk layar buat / edit kuis.
const quizFormBackground = BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFEBDC), Color(0xFFFDF8EE)],
    stops: [0, 0.22],
  ),
);

/// Header terang untuk layar buat / edit kuis (sesuai desain T12).
class QuizFormHero extends StatelessWidget {
  const QuizFormHero({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onBack,
  });

  final String title;
  final String subtitle;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, MediaQuery.viewPaddingOf(context).top + 10, 16, 0),
      child: Row(
        children: [
          Tooltip(
            message: 'Kembali',
            child: Material(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: _cream, width: 2),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: onBack,
                child: const SizedBox(
                  width: 44,
                  height: 44,
                  child: Center(
                      child: AppIcon(Icons.arrow_back_rounded, size: 22)),
                ),
              ),
            ),
          ),
          const Gap(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const KikoView(mood: KikoMood.semangat, size: 56),
        ],
      ),
    );
  }
}

/// Indikator tiga langkah: Informasi, Akses, Waktu.
class QuizStepper extends StatelessWidget {
  const QuizStepper({super.key, required this.current});
  final int current; // 0..2

  static const _labels = ['Informasi', 'Akses', 'Waktu'];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(_labels.length * 2 - 1, (i) {
        if (i.isOdd) {
          final done = (i ~/ 2) < current;
          return Expanded(
            child: Container(
              height: 3,
              margin: const EdgeInsets.only(bottom: 22),
              color: done ? AppColors.success : _cream,
            ),
          );
        }
        final idx = i ~/ 2;
        final done = idx < current;
        final on = idx == current;
        return Column(
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done
                    ? AppColors.success
                    : (on ? AppColors.primary : AppColors.surface),
                border: Border.all(
                  color: done
                      ? const Color(0xFF0B8A5F)
                      : (on ? AppColors.primaryDark : _cream),
                  width: 2,
                ),
                boxShadow: on
                    ? const [
                        BoxShadow(
                            color: Color(0xFFC24A00), offset: Offset(0, 3)),
                      ]
                    : null,
              ),
              child: done
                  ? const AppIcon(Icons.check_rounded,
                      size: 20, color: Colors.white)
                  : Text(
                      '${idx + 1}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: on ? Colors.white : AppColors.onSurfaceVariant,
                      ),
                    ),
            ),
            const Gap(6),
            Text(
              _labels[idx],
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color:
                    (on || done) ? AppColors.onSurface : AppColors.onSurfaceVariant,
              ),
            ),
          ],
        );
      }),
    );
  }
}

class QuizSectionLabel extends StatelessWidget {
  const QuizSectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: .6,
          color: AppColors.onSurfaceVariant,
        ),
      );
}

/// Dock aksi di bagian bawah layar.
class QuizFormDock extends StatelessWidget {
  const QuizFormDock({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        14 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: _cream, width: 2)),
      ),
      child: child,
    );
  }
}

String accessMethodHint(QuizAccessMethod m) {
  switch (m) {
    case QuizAccessMethod.code:
      return 'Siswa masuk lewat kode akses.';
    case QuizAccessMethod.classRoom:
      return 'Siswa masuk lewat mata pelajaran yang dipilih.';
    case QuizAccessMethod.both:
      return 'Siswa bisa masuk lewat kode atau lewat kelas.';
  }
}

bool needsCode(QuizAccessMethod m) =>
    m == QuizAccessMethod.code || m == QuizAccessMethod.both;

bool needsSubjects(QuizAccessMethod m) =>
    m == QuizAccessMethod.classRoom || m == QuizAccessMethod.both;

/// Tiga kartu pilihan metode akses.
class AccessMethodPicker extends StatelessWidget {
  const AccessMethodPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final QuizAccessMethod value;
  final ValueChanged<QuizAccessMethod> onChanged;

  @override
  Widget build(BuildContext context) {
    const items = [
      (QuizAccessMethod.code, 'Kode', Icons.key_rounded),
      (QuizAccessMethod.classRoom, 'Kelas', Icons.class_outlined),
      (QuizAccessMethod.both, 'Keduanya', Icons.hub_outlined),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const Gap(12),
              Expanded(
                child: _tile(items[i].$1, items[i].$2, items[i].$3),
              ),
            ],
          ],
        ),
        const Gap(10),
        Row(
          children: [
            const AppIcon(Icons.info_outline_rounded,
                size: 16, color: AppColors.onSurfaceVariant),
            const Gap(8),
            Expanded(
              child: Text(
                accessMethodHint(value),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _tile(QuizAccessMethod m, String label, IconData icon) {
    final on = value == m;
    return GestureDetector(
      onTap: () => onChanged(m),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
            decoration: BoxDecoration(
              color: on ? AppColors.primaryContainer : AppColors.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: on ? AppColors.primary : _cream,
                width: on ? 3 : 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: on ? const Color(0xFFC24A00) : _shadow,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: on ? AppColors.primary : AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: AppIcon(
                      icon,
                      size: 22,
                      color: on ? Colors.white : AppColors.primaryDark,
                    ),
                  ),
                ),
                const Gap(8),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          if (on)
            Positioned(
              top: -8,
              right: -8,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Center(
                  child: AppIcon(Icons.check_rounded,
                      size: 14, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Pemilih jenis kuis beserta bobotnya untuk rekap nilai semester.
///
/// Jenis boleh dikosongkan — kuis tanpa jenis tidak ikut perhitungan rekap.
/// Bobot boleh dikosongkan juga; kuis itu lalu memakai bobot bawaan jenisnya,
/// sehingga kuis lama tetap terhitung sama seperti sebelum bobot bisa diatur.
class JenisQuizPicker extends StatefulWidget {
  const JenisQuizPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.bobot,
    this.onBobotChanged,
  });

  final QuizJenis? value;
  final ValueChanged<QuizJenis?> onChanged;

  /// Bobot pilihan guru. Null = pakai bawaan dari jenisnya.
  final double? bobot;
  final ValueChanged<double?>? onBobotChanged;

  @override
  State<JenisQuizPicker> createState() => _JenisQuizPickerState();
}

class _JenisQuizPickerState extends State<JenisQuizPicker> {
  late final TextEditingController _bobotCtrl =
      TextEditingController(text: _teks(widget.bobot));

  static const _icons = {
    QuizJenis.ulanganHarian: Icons.edit_note_rounded,
    QuizJenis.latihan: Icons.fitness_center_rounded,
    QuizJenis.uts: Icons.event_note_rounded,
    QuizJenis.uas: Icons.workspace_premium_rounded,
  };

  static String _teks(double? b) {
    if (b == null) return '';
    return b == b.roundToDouble() ? b.toStringAsFixed(0) : '$b';
  }

  @override
  void didUpdateWidget(JenisQuizPicker old) {
    super.didUpdateWidget(old);
    // Layar Edit Kuis mengisi bobot setelah data kuisnya selesai dimuat.
    if (widget.bobot != old.bobot && _terbaca(_bobotCtrl.text) != widget.bobot) {
      _bobotCtrl.text = _teks(widget.bobot);
    }
  }

  @override
  void dispose() {
    _bobotCtrl.dispose();
    super.dispose();
  }

  double? _terbaca(String raw) {
    final bersih = raw.trim().replaceAll(',', '.');
    if (bersih.isEmpty) return null;
    final n = double.tryParse(bersih);
    if (n == null || n < 0 || n > 100) return null;
    return n;
  }

  void _ubahBobot(String raw) {
    widget.onBobotChanged?.call(_terbaca(raw));
    setState(() {}); // menyegarkan keterangan dan angka pada kartu jenis
  }

  @override
  Widget build(BuildContext context) {
    final jenis = widget.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(builder: (context, c) {
          final w = (c.maxWidth - 10) / 2;
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final j in QuizJenis.values)
                SizedBox(width: w, child: _tile(j)),
            ],
          );
        }),
        if (jenis == null) ...[
          const Gap(10),
          const Row(
            children: [
              AppIcon(Icons.info_outline_rounded,
                  size: 16, color: AppColors.onSurfaceVariant),
              Gap(8),
              Expanded(
                child: Text(
                  'Belum dipilih. Kuis ini tidak akan masuk rekap nilai semester.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ] else ...[
          const Gap(14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 92,
                child: TextField(
                  controller: _bobotCtrl,
                  onChanged: _ubahBobot,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Bobot',
                    hintText: '${jenis.bobot}',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 14,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
              const Gap(12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    _keterangan(jenis),
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const Gap(4),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () {
                _bobotCtrl.clear();
                widget.onChanged(null);
                widget.onBobotChanged?.call(null);
              },
              child: const Text(
                'Hapus jenis',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ],
    );
  }

  String _keterangan(QuizJenis jenis) {
    final mentah = _bobotCtrl.text.trim();
    final diisi = _terbaca(_bobotCtrl.text);

    if (mentah.isNotEmpty && diisi == null) {
      return 'Bobot harus angka 0–100. Selama belum benar, '
          'dipakai bawaan ${jenis.bobot}.';
    }
    if (diisi == null) {
      return 'Kosong = pakai bobot bawaan ${jenis.label} (${jenis.bobot}). '
          'Isi untuk menimpanya.';
    }
    return 'Kuis ini berbobot $mentah dibanding kuis lain saat rata-rata '
        'rekap dihitung.';
  }

  Widget _tile(QuizJenis jenis) {
    final on = widget.value == jenis;
    // Angka pada kartu mengikuti bobot yang sedang diketik guru.
    final tampil = on ? (_terbaca(_bobotCtrl.text) ?? jenis.bobot) : jenis.bobot;

    return GestureDetector(
      onTap: () => widget.onChanged(jenis),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: on ? AppColors.primaryContainer : AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: on ? AppColors.primary : _cream,
            width: on ? 3 : 2,
          ),
          boxShadow: [
            BoxShadow(
              color: on ? const Color(0xFFFFC79B) : _shadow,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            AppIcon(
              _icons[jenis] ?? Icons.assignment_outlined,
              size: 20,
              color: on ? AppColors.primaryDark : AppColors.onSurfaceVariant,
            ),
            const Gap(10),
            Expanded(
              child: Text(
                jenis.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                  color:
                      on ? AppColors.onPrimaryContainer : AppColors.onSurface,
                ),
              ),
            ),
            Text(
              '$tampil',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: on ? AppColors.primary : AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pemilih mata pelajaran yang berhak mengakses kuis.
class SubjectPicker extends ConsumerWidget {
  const SubjectPicker({
    super.key,
    required this.selectedIds,
    required this.onToggle,
  });

  final List<String> selectedIds;
  final void Function(String id, bool selected) onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subjectsAsync = ref.watch(teacherSubjectsProvider);

    return subjectsAsync.when(
      data: (subjects) {
        if (subjects.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.warningContainer,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Text(
              'Anda belum memiliki Mata Pelajaran. Buka menu Kelas, buat Mata Pelajaran terlebih dahulu.',
              style: TextStyle(fontSize: 13),
            ),
          );
        }
        return LayoutBuilder(builder: (context, c) {
          final w = (c.maxWidth - 10) / 2;
          return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: subjects.map((s) {
            final on = selectedIds.contains(s.id);
            return SizedBox(
              width: w,
              child: GestureDetector(
                onTap: () => onToggle(s.id, !on),
                child: Container(
                  height: 54,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: on ? AppColors.primaryContainer : AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: on ? AppColors.primary : _cream,
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: on ? const Color(0xFFFFC79B) : _shadow,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: on ? AppColors.primary : Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: on
                                ? AppColors.primaryDark
                                : AppColors.outline,
                            width: 2,
                          ),
                        ),
                        child: on
                            ? const Center(
                                child: AppIcon(Icons.check_rounded,
                                    size: 14, color: Colors.white))
                            : null,
                      ),
                      const Gap(10),
                      Expanded(
                        child: Text(
                          s.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: on
                                ? AppColors.onPrimaryContainer
                                : AppColors.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        );
        });
      },
      loading: () => const LinearProgressIndicator(),
      error: (e, _) => Text(pesanGalat(e, 'Gagal memuat mata pelajaran.')),
    );
  }
}

/// Bagian batas waktu dan maksimal percobaan.
class QuizTimeSettings extends StatelessWidget {
  const QuizTimeSettings({
    super.key,
    required this.hasTimeLimit,
    required this.onTimeLimitChanged,
    required this.timeLimitController,
    required this.maxAttemptsController,
  });

  final bool hasTimeLimit;
  final ValueChanged<bool> onTimeLimitChanged;
  final TextEditingController timeLimitController;
  final TextEditingController maxAttemptsController;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _cream, width: 2),
            boxShadow: const [BoxShadow(color: _shadow, offset: Offset(0, 4))],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const AppIcon(Icons.timer_outlined,
                    color: AppColors.primaryDark),
              ),
              const Gap(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Batas waktu pengerjaan',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      hasTimeLimit
                          ? 'Hitung mundur otomatis'
                          : 'Tanpa batas waktu (bebas)',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(value: hasTimeLimit, onChanged: onTimeLimitChanged),
            ],
          ),
        ),
        if (hasTimeLimit) ...[
          const Gap(16),
          KuisinTextField(
            controller: timeLimitController,
            label: 'Durasi Pengerjaan (Menit)',
            hint: 'Contoh: 30',
            prefixIcon: Icons.timer_outlined,
            keyboardType: TextInputType.number,
            validator: (val) {
              if (hasTimeLimit) {
                final num = int.tryParse(val ?? '');
                if (num == null || num <= 0) {
                  return 'Durasi menit harus berupa angka positif';
                }
              }
              return null;
            },
          ),
        ],
        const Gap(16),
        KuisinTextField(
          controller: maxAttemptsController,
          label: 'Maksimal Percobaan Siswa',
          hint: '1',
          prefixIcon: Icons.repeat_rounded,
          keyboardType: TextInputType.number,
          validator: (val) {
            final num = int.tryParse(val ?? '');
            if (num == null || num < 1) {
              return 'Minimal 1 percobaan';
            }
            return null;
          },
        ),
      ],
    );
  }
}
