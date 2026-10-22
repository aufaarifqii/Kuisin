import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';

import '../../../core/constants/app_colors.dart';
import '../../../domain/repositories/grading_repository.dart';
import '../../shared/widgets/ui_states.dart';
import '../../shared/widgets/kiko_view.dart';
import '../../shared/widgets/puffy_card.dart';
import 'essay_grading_screen.dart';
import 'grading_providers.dart';
import '../../shared/widgets/motion.dart';
import '../../shared/widgets/app_icon.dart';
import '../../../core/theme/warna_kuisin.dart';

class _Tone {
  const _Tone(this.card, this.border, this.shadow, this.fg);
  final Color card;
  final Color border;
  final Color shadow;
  final Color fg;

  /// Versi untuk mode yang aktif (sama persis di mode terang).
  _Tone sesuai(BuildContext context) => _Tone(
        context.latarNada(card),
        context.tepiNada(border),
        context.tepiNada(shadow),
        fg == const Color(0xFFD95200)
            ? context.warna.aksenTeks
            : context.teksNada(fg),
      );
}

// pindah_warna: lewati
const _tones = [
  _Tone(Color(0xFFFFEBDC), Color(0xFFFFD2AE), Color(0xFFFFC79B),
      Color(0xFFD95200)),
  _Tone(Color(0xFFFFF3CD), Color(0xFFFFE08A), Color(0xFFFFD35A),
      Color(0xFFB45309)),
  _Tone(Color(0xFFD1FAE5), Color(0xFFA7F0CC), Color(0xFF86E6B8),
      Color(0xFF065F46)),
];
// pindah_warna: selesai

String _sentLabel(DateTime t) {
  final now = DateTime.now();
  final days = DateTime(now.year, now.month, now.day)
      .difference(DateTime(t.year, t.month, t.day))
      .inDays;
  if (days <= 0) return 'dikirim hari ini';
  if (days == 1) return 'dikirim kemarin';
  return 'dikirim $days hari lalu';
}

class GradingListScreen extends ConsumerStatefulWidget {
  const GradingListScreen({super.key});

  @override
  ConsumerState<GradingListScreen> createState() => _GradingListScreenState();
}

class _GradingListScreenState extends ConsumerState<GradingListScreen> {
  final Set<String> _collapsed = {};

  void _openGrading(PendingGradingItem item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EssayGradingScreen(
          attemptId: item.attemptId,
          quizTitle: item.quizTitle,
          studentName: item.studentName,
          attemptNumber: item.attemptNumber,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingAsync = ref.watch(pendingGradingAttemptsProvider);
    final items = pendingAsync.valueOrNull;
    final totalEssays =
        items?.fold<int>(0, (sum, i) => sum + i.pendingEssayCount) ?? 0;

    final subtitle = items == null
        ? 'Memuat antrean...'
        : (items.isEmpty
            ? 'Antrean kosong. Kerja bagus!'
            : '$totalEssays esai menunggu penilaianmu.');

    return Scaffold(
      backgroundColor: context.warna.latar,
      body: Column(
        children: [
          SizedBox(
            height: MediaQuery.viewPaddingOf(context).top + 150,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFFF8A1F), Color(0xFFFF5500)],
                      ),
                      borderRadius:
                          BorderRadius.vertical(bottom: Radius.circular(36)),
                    ),
                  ),
                ),
                Positioned(
                  right: -60,
                  top: -70,
                  child: Container(
                    width: 190,
                    height: 190,
                    decoration: const BoxDecoration(
                      color: Color(0x1FFFFFFF),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Positioned(
                  left: 20,
                  right: 130,
                  top: MediaQuery.viewPaddingOf(context).top + 28,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Penilaian',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          height: 1.2,
                        ),
                      ),
                      const Gap(4),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: Bob(
                    child: KikoView(
                      mood: (items != null && items.isEmpty)
                          ? KikoMood.senang
                          : KikoMood.semangat,
                      size: 96,
                    ),
                  ),
                ),
                Positioned(
                  right: 6,
                  top: MediaQuery.viewPaddingOf(context).top + 4,
                  child: IconButton(
                    icon: const AppIcon(Icons.refresh_rounded,
                        color: Colors.white),
                    tooltip: 'Segarkan',
                    onPressed: () =>
                        ref.invalidate(pendingGradingAttemptsProvider),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: pendingAsync.when(
              data: (list) {
                if (list.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          KikoView(mood: KikoMood.senang, size: 104),
                          Gap(14),
                          Text(
                            'Semua esai sudah dinilai',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Gap(6),
                          Text(
                            'Tidak ada jawaban esai siswa yang menunggu penilaian saat ini.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: context.warna.teksKedua,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                // Kelompokkan per kuis, terlama dulu.
                final sorted = [...list]
                  ..sort((a, b) => a.submittedAt.compareTo(b.submittedAt));
                final groups = <String, List<PendingGradingItem>>{};
                for (final it in sorted) {
                  groups.putIfAbsent(it.quizTitle, () => []).add(it);
                }
                final titles = groups.keys.toList();

                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(pendingGradingAttemptsProvider);
                    await ref.read(pendingGradingAttemptsProvider.future);
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                    itemCount: titles.length + 1,
                    separatorBuilder: (_, i) => Gap(i == 0 ? 0 : 12),
                    itemBuilder: (ctx, gi0) {
                      if (gi0 == 0) {
                        return Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              AppIcon(Icons.sort_rounded,
                                  size: 16, color: context.warna.teksKedua),
                              Gap(8),
                              Text(
                                'Urut: terlama dulu',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: context.warna.teksKedua,
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                      final gi = gi0 - 1;
                      final title = titles[gi];
                      final rows = groups[title]!;
                      final tone = _tones[gi % _tones.length].sesuai(context);
                      final open = !_collapsed.contains(title);
                      final count = rows.fold<int>(
                          0, (sum, r) => sum + r.pendingEssayCount);

                      return PuffyCard(
                        color: tone.card,
                        borderColor: tone.border,
                        shadowColor: tone.shadow,
                        radius: 26,
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(24),
                              onTap: () => setState(() {
                                if (open) {
                                  _collapsed.add(title);
                                } else {
                                  _collapsed.remove(title);
                                }
                              }),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: context.warna.permukaan,
                                        borderRadius:
                                            BorderRadius.circular(14),
                                      ),
                                      child: Center(
                                        child: AppIcon(
                                            Icons.assignment_outlined,
                                            color: tone.fg,
                                            size: 22),
                                      ),
                                    ),
                                    const Gap(12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          Text(
                                            '${rows.length} siswa menunggu',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color:
                                                  context.warna.teksKedua,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFF6B00),
                                        borderRadius:
                                            BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        '$count esai',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                    const Gap(6),
                                    AnimatedRotation(
                                      turns: open ? 0.25 : 0,
                                      duration:
                                          const Duration(milliseconds: 200),
                                      child: AppIcon(
                                        Icons.chevron_right_rounded,
                                        color: tone.fg,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (open)
                              Container(
                                margin:
                                    const EdgeInsets.fromLTRB(8, 0, 8, 8),
                                decoration: BoxDecoration(
                                  color: context.warna.permukaan,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Column(
                                  children: [
                                    for (var r = 0; r < rows.length; r++)
                                      _GradingRow(
                                        item: rows[r],
                                        tone: _tones[(r + gi) % _tones.length].sesuai(context),
                                        showDivider: r > 0,
                                        onTap: () => _openGrading(rows[r]),
                                      ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
              loading: () => const FullLoading(title: 'Sebentar ya...', subtitle: 'Sedang mencari jawaban yang perlu dinilai.'),
              error: (err, _) => Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: ErrorState.from(
                    err,
                    title: isNetworkError(err) ? null : 'Gagal memuat daftar penilaian',
                    onRetry: () async {
                      ref.invalidate(pendingGradingAttemptsProvider);
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GradingRow extends StatelessWidget {
  const _GradingRow({
    required this.item,
    required this.tone,
    required this.showDivider,
    required this.onTap,
  });

  final PendingGradingItem item;
  final _Tone tone;
  final bool showDivider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (showDivider)
          Divider(height: 1, thickness: 1, color: context.warna.tepi),
        InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration:
                      BoxDecoration(color: tone.card, shape: BoxShape.circle),
                  child: Text(
                    item.studentName.isNotEmpty
                        ? item.studentName[0].toUpperCase()
                        : 'S',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: tone.fg,
                    ),
                  ),
                ),
                const Gap(12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.studentName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${item.pendingEssayCount} esai · percobaan ${item.attemptNumber} · ${_sentLabel(item.submittedAt)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: context.warna.teksKedua,
                        ),
                      ),
                    ],
                  ),
                ),
                const Gap(8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0xFFC24A00), offset: Offset(0, 3)),
                    ],
                  ),
                  child: const Text(
                    'Beri Nilai',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
