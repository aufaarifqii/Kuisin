import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../shared/widgets/teks_rumus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';

import '../../../core/constants/app_colors.dart';
import '../../../domain/entities/ml.dart';
import '../../../domain/entities/quiz_analytics.dart';
import '../../shared/widgets/kesulitan_chip.dart';
import '../rekap/prediksi_providers.dart';
import '../../shared/widgets/ui_states.dart';
import '../../shared/widgets/kiko_view.dart';
import '../../shared/widgets/puffy_card.dart';
import 'analytics_providers.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/motion.dart';
import '../../../core/theme/warna_kuisin.dart';


class QuizAnalyticsScreen extends ConsumerWidget {
  const QuizAnalyticsScreen({super.key, required this.quizId});
  final String quizId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analyticsAsync = ref.watch(quizAnalyticsProvider(quizId));
    final analytics = analyticsAsync.valueOrNull;
    // Tebakan naive bayes per soal; diam saja bila model belum ada.
    final kesulitan = ref.watch(prediksiSoalProvider(quizId)).valueOrNull ??
        const <String, PrediksiSoal>{};

    return Scaffold(
      backgroundColor: context.warna.latar,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [context.warna.latar, context.warna.latar],
            stops: [0, 0.25],
          ),
        ),
        child: Column(
        children: [
          _AnalyticsHero(
            title: analytics?.quizTitle ?? 'Analitik Pembelajaran',
            subtitle: analytics == null
                ? 'Memuat data...'
                : '${analytics.totalParticipants} siswa mengerjakan',
            onBack: () => Navigator.maybePop(context),
            onRefresh: () => ref.invalidate(quizAnalyticsProvider(quizId)),
          ),
          Expanded(
            child: analyticsAsync.when(
              data: (analytics) {
                if (analytics.totalGradedAttempts == 0) {
                  return Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          KikoView(mood: KikoMood.pikir, size: 104),
                          Gap(14),
                          Text(
                            'Belum ada data analitik',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Gap(6),
                          Text(
                            'Analitik akan muncul setelah ada siswa yang menyelesaikan kuis ini.',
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

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
                  children: [
                    Text(
                      'Berdasarkan ${analytics.totalGradedAttempts} pengerjaan dari ${analytics.totalParticipants} siswa',
                      style: TextStyle(
                        fontSize: 12,
                        color: context.warna.teksKedua,
                      ),
                    ),
                    const Gap(14),

                    // Ringkasan: cincin rata-rata + angka kunci
                    FadeUp(child: _SummaryCard(analytics: analytics)),
                    const Gap(24),

                    // Sebaran nilai
                    PuffyCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _SectionTitle(
                            icon: Icons.bar_chart_rounded,
                            color: AppColors.primary,
                            title: 'Sebaran Nilai',
                            subtitle:
                                'Jumlah siswa per kelompok nilai (skala 0-100)',
                          ),
                          const Gap(20),
                          SizedBox(
                            height: 200,
                            child: _ScoreDistributionChart(
                              distribution: analytics.scoreDistribution,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Gap(20),

                    // Penguasaan per topik & level kognitif
                    _PenguasaanTopik(soal: analytics.questionStats),
                    const Gap(20),

                    // Analisis butir soal
                    PuffyCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _SectionTitle(
                            icon: Icons.psychology_outlined,
                            color: AppColors.secondaryDark,
                            title: 'Analisis Butir Soal',
                            subtitle:
                                'Tingkat akurasi jawaban pada setiap nomor soal',
                          ),
                          const Gap(16),
                          ...analytics.questionStats.asMap().entries.map((e) {
                            final i = e.key;
                            final item = e.value;
                            final hard = item.isDifficult;
                            final accent =
                                hard ? AppColors.error : AppColors.success;

                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: hard
                                    ? context.warna.galatLembut.withAlpha(90)
                                    : context.warna.permukaanLembut,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: hard
                                      ? context.tepiNada(const Color(0xFFFBC2C2))
                                      : context.warna.tepi,
                                  width: 2,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 28,
                                        height: 28,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: hard
                                              ? AppColors.error
                                              : AppColors.primary,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          '${i + 1}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                      const Gap(10),
                                      Expanded(
                                        child: TeksRumus(
                                          item.text,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const Gap(8),
                                      if (hard) ...[
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: context.latarNada(const Color(0xFFFEE2E2)),
                                            borderRadius:
                                                BorderRadius.circular(20),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              AppIcon(
                                                  Icons.warning_amber_rounded,
                                                  size: 12,
                                                  color: context.teksNada(const Color(0xFF991B1B))),
                                              Gap(4),
                                              Text('Sulit',
                                                  style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color:
                                                          context.teksNada(const Color(0xFF991B1B)))),
                                            ],
                                          ),
                                        ),
                                        const Gap(8),
                                      ],
                                      Text(
                                        '${item.accuracyPercentage.round()}%',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: accent,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (item.topik != null ||
                                      item.level != null) ...[
                                    const Gap(6),
                                    Padding(
                                      padding: const EdgeInsets.only(left: 38),
                                      child: Text(
                                        [
                                          if (item.topik != null) item.topik!,
                                          if (item.level != null)
                                            '${item.level!.kode} ${item.level!.label}',
                                        ].join('  ·  '),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: context.warna.teksKedua,
                                        ),
                                      ),
                                    ),
                                  ],
                                  const Gap(10),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      minHeight: 8,
                                      value: item.accuracyPercentage / 100,
                                      backgroundColor: context.warna.permukaan,
                                      valueColor:
                                          AlwaysStoppedAnimation(accent),
                                    ),
                                  ),
                                  if (kesulitan[item.questionId] != null) ...[
                                    const Gap(8),
                                    _TebakanKesulitan(
                                        p: kesulitan[item.questionId]!),
                                  ],
                                  if (hard) ...[
                                    const Gap(8),
                                    const Row(
                                      children: [
                                        AppIcon(Icons.warning_amber_rounded,
                                            size: 14, color: AppColors.error),
                                        Gap(6),
                                        Expanded(
                                          child: Text(
                                            'Butir soal sulit: kurang dari 50% siswa menjawab benar',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: AppColors.error,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    const Gap(20),

                    // SVM: percobaan mencurigakan + tanda dari guru
                    _BagianCurang(
                      quizId: quizId,
                      siswa: analytics.studentRankings,
                    ),
                    const Gap(20),

                    // Podium juara
                    if (analytics.studentRankings.isNotEmpty) ...[
                      FadeUp(
                        child: _Podium(
                          students:
                              analytics.studentRankings.take(3).toList(),
                        ),
                      ),
                      const Gap(20),
                    ],

                    // Peringkat
                    PuffyCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _SectionTitle(
                            icon: Icons.leaderboard_outlined,
                            color: AppColors.info,
                            title: 'Peringkat & Hasil Siswa',
                            subtitle: 'Urut dari nilai tertinggi',
                          ),
                          const Gap(10),
                          for (var rankIdx = 0;
                              rankIdx < analytics.studentRankings.length;
                              rankIdx++)
                            _RankRow(
                              rank: rankIdx,
                              student: analytics.studentRankings[rankIdx],
                              showDivider: rankIdx > 0,
                              onViolations: () => _showViolationLogDialog(
                                  context, analytics.studentRankings[rankIdx]),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
              loading: () => const FullLoading(title: 'Sebentar ya...', subtitle: 'Sedang menghitung analitik kuis.'),
              error: (err, _) => Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: ErrorState.from(
                    err,
                    title: isNetworkError(err) ? null : 'Gagal memuat analitik',
                    onRetry: () async {
                      ref.invalidate(quizAnalyticsProvider(quizId));
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _AnalyticsHero extends StatelessWidget {
  const _AnalyticsHero({
    required this.title,
    required this.subtitle,
    required this.onBack,
    required this.onRefresh,
  });

  final String title;
  final String subtitle;
  final VoidCallback onBack;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    Widget box(Widget child, VoidCallback? onTap, String tip,
            {double? width}) =>
        Tooltip(
          message: tip,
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
                width: width,
                height: 44,
                child: Center(child: child),
              ),
            ),
          ),
        );
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, MediaQuery.viewPaddingOf(context).top + 10, 16, 0),
      child: Row(
        children: [
          box(const AppIcon(Icons.arrow_back_rounded, size: 22), onBack,
              'Kembali',
              width: 44),
          const Gap(10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: context.warna.teksKedua,
                  ),
                ),
              ],
            ),
          ),
          box(const AppIcon(Icons.refresh_rounded, size: 20), onRefresh,
              'Segarkan',
              width: 44),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.analytics});
  final QuizAnalytics analytics;

  Widget _mini(BuildContext context, String label, String value, Color bg,
          Color border, Color fg) =>
      // Aturan visual v3.1: tanpa kotak warna, warna cukup di angka.
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: context.warna.teksKedua)),
            Text(value,
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                    color: fg)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final double avg = analytics.averageScore.toDouble();
    final pct = (avg / 100).clamp(0.0, 1.0);
    final avgText = avg.toStringAsFixed(1).replaceAll('.', ',');
    return PuffyCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          SizedBox(
            width: 104,
            height: 104,
            child: Stack(
              alignment: Alignment.center,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: pct),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, __) => SizedBox(
                    width: 104,
                    height: 104,
                    child: CircularProgressIndicator(
                      value: v,
                      strokeWidth: 12,
                      strokeCap: StrokeCap.round,
                      backgroundColor: context.warna.aksenLembut,
                      color: const Color(0xFFFF6B00),
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(avgText,
                        style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            height: 1)),
                    Text('rata-rata',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: context.warna.teksKedua)),
                  ],
                ),
              ],
            ),
          ),
          const Gap(14),
          Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _mini(context,
                          'Lulus',
                          '${analytics.passingRate.round()}%',
                          context.latarNada(const Color(0xFFD1FAE5)),
                          context.tepiNada(const Color(0xFFA7F0CC)),
                          context.teksNada(const Color(0xFF065F46))),
                    ),
                    const Gap(8),
                    Expanded(
                      child: _mini(context,
                          'Tertinggi',
                          '${analytics.highestScore.round()}',
                          context.latarNada(const Color(0xFFFFF3CD)),
                          context.tepiNada(const Color(0xFFFFE08A)),
                          context.teksNada(const Color(0xFF4A3200))),
                    ),
                  ],
                ),
                const Gap(8),
                SizedBox(
                  width: double.infinity,
                  child: _mini(context,
                      'Terendah',
                      '${analytics.lowestScore.round()}',
                      context.latarNada(const Color(0xFFFEE2E2)),
                      context.tepiNada(const Color(0xFFFBC2C2)),
                      context.teksNada(const Color(0xFF991B1B))),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Podium extends StatelessWidget {
  const _Podium({required this.students});
  final List<StudentAttemptSummary> students;

  Widget _place(BuildContext context, StudentAttemptSummary? st, int rank) {
    if (st == null) return const Expanded(child: SizedBox());
    final first = rank == 1;
    final height = first ? 80.0 : (rank == 2 ? 56.0 : 40.0);
    final blockColor = first
        ? const Color(0xFFFFB800)
        : (rank == 2 ? context.latarNada(const Color(0xFFE5E7EB)) : context.tepiNada(const Color(0xFFF2C9A0)));
    final textColor = first
        ? const Color(0xFF1A1200)
        : (rank == 2 ? context.teksNada(const Color(0xFF111827)) : context.teksNada(const Color(0xFF3B2410)));
    final name = st.studentName.trim().isEmpty ? 'Siswa' : st.studentName.trim();
    final size = first ? 50.0 : 42.0;
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: first ? const Color(0xFFFFB800) : context.warna.permukaan,
              shape: BoxShape.circle,
              border: Border.all(
                  color: first
                      ? const Color(0xFFE5A100)
                      : context.warna.tepi,
                  width: 2),
            ),
            child: Text(
              name[0].toUpperCase(),
              style: TextStyle(
                fontSize: first ? 18 : 15,
                fontWeight: FontWeight.w800,
                color: first ? const Color(0xFF1A1200) : context.warna.aksenTeks,
              ),
            ),
          ),
          const Gap(4),
          Text(
            name.split(' ').first,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
          ),
          const Gap(4),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: height),
            duration: Duration(milliseconds: 500 + rank * 120),
            curve: Curves.easeOutBack,
            builder: (_, h, __) => Container(
              width: double.infinity,
              height: h < 0 ? 0 : h,
              alignment: Alignment.topCenter,
              padding: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                color: blockColor,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(14)),
              ),
              child: h > 24
                  ? Text(
                      '${st.percentage.round()}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: textColor,
                      ),
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    StudentAttemptSummary? at(int i) => i < students.length ? students[i] : null;
    return PuffyCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Peringkat teratas',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: context.teksNada(const Color(0xFF4A1C00)),
            ),
          ),
          const Gap(8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _place(context, at(1), 2),
              const Gap(8),
              _place(context, at(0), 1),
              const Gap(8),
              _place(context, at(2), 3),
            ],
          ),
        ],
      ),
    );
  }
}

/// Rata-rata kelas per topik (terlemah di atas) dan per level kognitif.
/// Bila belum ada soal berlabel, tampil ajakan singkat untuk melabeli soal.
class _PenguasaanTopik extends StatelessWidget {
  const _PenguasaanTopik({required this.soal});

  final List<QuestionAccuracyItem> soal;

  static Color _warna(double persen) => persen < 50
      ? AppColors.error
      : persen < 75
          ? AppColors.warning
          : AppColors.success;

  @override
  Widget build(BuildContext context) {
    final topik = penguasaanPerTopik(soal);
    final level = penguasaanPerLevel(soal);
    final terlemah = topik.isNotEmpty && topik.first.lemah ? topik.first : null;

    return PuffyCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            icon: Icons.track_changes_rounded,
            color: AppColors.primary,
            title: 'Penguasaan per Topik',
            subtitle: 'Rata-rata skor kelas, dari topik yang paling lemah',
          ),
          const Gap(14),
          if (topik.isEmpty && level.isEmpty)
            Text(
              'Isi topik dan level di setiap soal (Kelola Soal → edit soal) '
              'untuk melihat topik mana yang belum dikuasai kelas.',
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: context.warna.teksKedua,
              ),
            ),
          if (terlemah != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.warna.galatLembut.withAlpha(90),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: 'Kelas paling lemah di '),
                    TextSpan(
                      text: terlemah.label,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    TextSpan(
                        text: ' (rata-rata ${terlemah.persen.round()}%). '
                            'Topik ini layak dibahas ulang.'),
                  ],
                ),
                style: const TextStyle(fontSize: 12.5, height: 1.4),
              ),
            ),
            const Gap(12),
          ],
          for (final k in topik) _BarisPenguasaan(k, warna: _warna(k.persen)),
          if (level.isNotEmpty) ...[
            if (topik.isNotEmpty) const Gap(8),
            Text(
              'Per level kognitif',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: context.warna.teksKedua,
              ),
            ),
            const Gap(8),
            Row(
              children: [
                for (var i = 0; i < level.length; i++) ...[
                  if (i > 0) const Gap(8),
                  Expanded(
                    child: _KotakLevel(level[i], warna: _warna(level[i].persen)),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _BarisPenguasaan extends StatelessWidget {
  const _BarisPenguasaan(this.k, {required this.warna});

  final PenguasaanKelompok k;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  k.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${k.jumlahSoal} soal',
                style: TextStyle(fontSize: 11, color: context.warna.teksKedua),
              ),
              const Gap(10),
              Text(
                '${k.persen.round()}%',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: warna,
                ),
              ),
            ],
          ),
          const Gap(6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              minHeight: 8,
              value: k.persen / 100,
              backgroundColor: context.warna.permukaanLembut,
              valueColor: AlwaysStoppedAnimation(warna),
            ),
          ),
        ],
      ),
    );
  }
}

class _KotakLevel extends StatelessWidget {
  const _KotakLevel(this.k, {required this.warna});

  final PenguasaanKelompok k;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: k.level?.keterangan ?? k.label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: context.warna.permukaanLembut,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.warna.tepi, width: 2),
        ),
        child: Column(
          children: [
            Text(
              '${k.persen.round()}%',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: warna,
              ),
            ),
            const Gap(2),
            Text(
              '${k.level?.kode ?? ''} ${k.label}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
            ),
            Text(
              '${k.jumlahSoal} soal',
              style: TextStyle(fontSize: 10, color: context.warna.teksKedua),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withAlpha(30),
            borderRadius: BorderRadius.circular(14),
          ),
          child: AppIcon(icon, color: color),
        ),
        const Gap(12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11,
                  color: context.warna.teksKedua,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({
    required this.rank,
    required this.student,
    required this.showDivider,
    required this.onViolations,
  });

  final int rank;
  final StudentAttemptSummary student;
  final bool showDivider;
  final VoidCallback onViolations;

  static const _medals = [
    Color(0xFFFFC107),
    Color(0xFFB0BEC5),
    Color(0xFFD7894B),
  ];

  @override
  Widget build(BuildContext context) {
    final isTop3 = rank < 3;
    final pass = student.percentage >= 65;
    final cheated = student.violationCount > 0;

    return Column(
      children: [
        if (showDivider) Divider(height: 1, color: context.warna.tepi),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isTop3 ? _medals[rank] : context.warna.permukaanLembut,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${rank + 1}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: isTop3 ? Colors.white : context.warna.teksKedua,
                  ),
                ),
              ),
              const Gap(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.studentName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      'Percobaan ${student.attemptNumber} • ${student.submittedAt.day}/${student.submittedAt.month}/${student.submittedAt.year}',
                      style: TextStyle(
                        fontSize: 11,
                        color: context.warna.teksKedua,
                      ),
                    ),
                    const Gap(3),
                    InkWell(
                      onTap: cheated ? onViolations : null,
                      child: Row(
                        children: [
                          AppIcon(
                            cheated
                                ? Icons.warning_amber_rounded
                                : Icons.check_circle_outline_rounded,
                            size: 13,
                            color:
                                cheated ? AppColors.error : AppColors.success,
                          ),
                          const Gap(4),
                          Flexible(
                            child: Text(
                              cheated
                                  ? 'Keluar layar ${student.violationCount}x'
                                  : 'Integritas: jujur (0x keluar)',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: cheated
                                    ? AppColors.error
                                    : AppColors.success,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: pass
                      ? context.warna.suksesLembut
                      : context.warna.galatLembut,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${student.score.round()} (${student.percentage.round()}%)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: pass ? AppColors.success : AppColors.error,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ScoreDistributionChart extends StatelessWidget {
  const _ScoreDistributionChart({required this.distribution});
  final List<int> distribution;

  @override
  Widget build(BuildContext context) {
    final labels = ['0-20', '21-40', '41-60', '61-80', '81-100'];
    final maxCount = distribution.reduce((a, b) => a > b ? a : b);
    final maxY = (maxCount > 5 ? maxCount + 2 : 5).toDouble();

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxY,
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              return BarTooltipItem(
                '${labels[group.x]}: ${rod.toY.round()} siswa',
                const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx >= 0 && idx < labels.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      labels[idx],
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: context.warna.teksKedua,
                      ),
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
              reservedSize: 28,
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              getTitlesWidget: (value, meta) {
                if (value == value.roundToDouble() && value % 2 == 0) {
                  return Text(
                    '${value.toInt()}',
                    style: TextStyle(
                      fontSize: 10,
                      color: context.warna.teksKedua,
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 1,
          getDrawingHorizontalLine: (value) => FlLine(
            color: context.warna.tepi,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        barGroups: List.generate(5, (i) {
          final count = distribution[i].toDouble();
          final isPeak = distribution[i] == maxCount && maxCount > 0;
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: count,
                color: isPeak ? AppColors.primary : context.tepiNada(const Color(0xFFFFC79B)),
                width: 30,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(10),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

void _showViolationLogDialog(BuildContext context, StudentAttemptSummary student) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          const AppIcon(Icons.warning_amber_rounded, color: AppColors.error),
          const Gap(8),
          Expanded(
            child: Text(
              'Laporan Kecurangan: ${student.studentName}',
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Siswa terdeteksi keluar dari layar kuis sebanyak ${student.violationCount} kali.',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          const Gap(12),
          Text(
            'Rincian Log Waktu Pindah Aplikasi:',
            style: TextStyle(fontSize: 12, color: context.warna.teksKedua),
          ),
          const Gap(8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 200),
            child: SizedBox(
              width: double.maxFinite,
              child: student.violationLogs.isEmpty
                ? const Text('Tidak ada rincian waktu.', style: TextStyle(fontSize: 12))
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: student.violationLogs.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (c, i) {
                      final log = student.violationLogs[i] as Map<String, dynamic>;
                      final time = log['timestamp'] != null
                          ? DateTime.parse(log['timestamp'] as String).toLocal()
                          : DateTime.now();
                      final reason = log['reason'] ?? 'Keluar Layar Kuis';

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Text(
                          '#${i + 1} • Pukul ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}:${time.second.toString().padLeft(2, '0')} ($reason)',
                          style: const TextStyle(fontSize: 12),
                        ),
                      );
                    },
                  ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Tutup'),
        ),
      ],
    ),
  );
}

/// Baris kecil di bawah butir soal: tebakan naive bayes vs hasil siswa.
class _TebakanKesulitan extends ConsumerWidget {
  const _TebakanKesulitan({required this.p});
  final PrediksiSoal p;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kecil = TextStyle(fontSize: 11, color: context.warna.teksKedua);
    final asli = p.kesulitanAsli;
    final admin = ref.watch(isAdminProvider).valueOrNull ?? false;
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(admin ? 'Tebakan AI (Naive Bayes):' : 'Tebakan AI:', style: kecil),
        KesulitanChip(tingkat: p.tebakan),
        Text(
          asli == null
              ? '· belum cukup jawaban untuk dicocokkan'
              : asli == p.tebakan
                  ? '· sesuai hasil siswa'
                  : '· hasil siswa: ${asli.label}',
          style: kecil,
        ),
      ],
    );
  }
}

/// SVM: percobaan yang mencurigakan, dan tempat guru memberi tanda
/// "curang"/"wajar" yang nanti menjadi data latih SVM.
class _BagianCurang extends ConsumerStatefulWidget {
  const _BagianCurang({required this.quizId, required this.siswa});
  final String quizId;
  final List<StudentAttemptSummary> siswa;

  @override
  ConsumerState<_BagianCurang> createState() => _BagianCurangState();
}

class _BagianCurangState extends ConsumerState<_BagianCurang> {
  /// Tanda yang baru diubah di layar ini, sebelum data dimuat ulang.
  final _tanda = <String, bool?>{};
  final _menyimpan = <String>{};
  bool _semua = false;

  Future<void> _tandai(PrediksiPercobaan p, bool curang) async {
    final sekarang = _tanda.containsKey(p.attemptId) ? _tanda[p.attemptId] : p.ditandaiCurang;
    // Mengetuk tanda yang sama lagi = membatalkan tanda.
    final baru = sekarang == curang ? null : curang;
    setState(() => _menyimpan.add(p.attemptId));
    try {
      await ref.read(mlRemoteDataSourceProvider).tandaiPercobaan(p.attemptId, baru);
      if (mounted) setState(() => _tanda[p.attemptId] = baru);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('$e'.replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _menyimpan.remove(p.attemptId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(prediksiPercobaanProvider(widget.quizId));
    final nama = {for (final s in widget.siswa) s.attemptId: s.studentName};
    final admin = ref.watch(isAdminProvider).valueOrNull ?? false;

    return PuffyCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionTitle(
            icon: Icons.policy_outlined,
            color: AppColors.error,
            title: 'Percobaan Mencurigakan',
            subtitle: 'Ditandai AI${admin ? ' (SVM)' : ''} dari kecepatan, '
                'keluar aplikasi, dan lonjakan nilai',
          ),
          const Gap(14),
          async.when(
            loading: () => const SkeletonList(count: 1, label: 'Memeriksa percobaan...'),
            error: (err, _) => Text(
              '$err'.replaceFirst('Exception: ', ''),
              style: TextStyle(fontSize: 12, color: context.warna.teksKedua),
            ),
            data: (semua) {
              // AI belum terlatih: tampilkan semua supaya guru bisa memberi
              // tanda — tanda itulah yang nanti dipelajari AI.
              final belumDinilai = semua.isNotEmpty && !semua.first.dinilai;
              final dicek = semua.where((p) => p.perluDicek).toList();
              final tampil = _semua || belumDinilai ? semua : dicek;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (belumDinilai)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: Text(
                        'AI belum bisa menilai karena belum cukup contoh dari '
                        'Anda. Tandai percobaan di bawah sebagai "Curang" atau '
                        '"Wajar" (minimal 15, sedikitnya 2 curang dan 2 wajar).',
                        style: TextStyle(fontSize: 13, height: 1.4, fontWeight: FontWeight.w700),
                      ),
                    )
                  else if (dicek.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: Text(
                        'Tidak ada percobaan yang mencurigakan di kuis ini.',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                    ),
                  for (final p in tampil)
                    _BarisPercobaan(
                      p: p,
                      nama: nama[p.attemptId] ?? 'Siswa',
                      tanda: _tanda.containsKey(p.attemptId)
                          ? _tanda[p.attemptId]
                          : p.ditandaiCurang,
                      sibuk: _menyimpan.contains(p.attemptId),
                      onTandai: (curang) => _tandai(p, curang),
                    ),
                  if (!belumDinilai && semua.length > dicek.length)
                    TextButton(
                      onPressed: () => setState(() => _semua = !_semua),
                      child: Text(_semua
                          ? 'Tampilkan yang mencurigakan saja'
                          : 'Tampilkan semua ${semua.length} percobaan'),
                    ),
                  Text(
                    'Ini hanya petunjuk, bukan bukti. Tanda "Curang"/"Wajar" '
                    'dari Anda dipakai untuk melatih ${admin ? 'SVM' : 'AI'} '
                    'dengan kasus nyata saat Anda menekan "Perbarui tebakan" '
                    'di Rekap → Prediksi.',
                    style: TextStyle(fontSize: 11, height: 1.4, color: context.warna.teksKedua),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _BarisPercobaan extends StatelessWidget {
  const _BarisPercobaan({
    required this.p,
    required this.nama,
    required this.tanda,
    required this.sibuk,
    required this.onTandai,
  });

  final PrediksiPercobaan p;
  final String nama;
  final bool? tanda;
  final bool sibuk;
  final ValueChanged<bool> onTandai;

  @override
  Widget build(BuildContext context) {
    Widget tombol(String label, bool nilai, Color warna) {
      final aktif = tanda == nilai;
      return Expanded(
        child: OutlinedButton(
          onPressed: sibuk ? null : () => onTandai(nilai),
          style: OutlinedButton.styleFrom(
            backgroundColor: aktif ? warna : null,
            foregroundColor: aktif ? Colors.white : warna,
            side: BorderSide(color: warna, width: 1.5),
            padding: const EdgeInsets.symmetric(vertical: 6),
            minimumSize: const Size(0, 34),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
          ),
        ),
      );
    }

    final alasan = p.alasan;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.perluDicek ? context.latarNada(const Color(0xFFFFF5F5)) : context.warna.permukaanLembut,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: p.perluDicek ? context.tepiNada(const Color(0xFFFBC2C2)) : context.warna.tepi,
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                ),
              ),
              if (p.perluDicek)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: context.latarNada(const Color(0xFFFEE2E2)),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Perlu dicek',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: context.teksNada(const Color(0xFF991B1B)),
                    ),
                  ),
                ),
            ],
          ),
          const Gap(6),
          if (alasan.isEmpty)
            Text(
              'Tidak ada pola yang mencolok.',
              style: TextStyle(fontSize: 12, color: context.warna.teksKedua),
            )
          else
            for (final a in alasan)
              Text('•  $a', style: const TextStyle(fontSize: 12, height: 1.4)),
          const Gap(8),
          Row(
            children: [
              tombol('Curang', true, AppColors.error),
              const Gap(8),
              tombol('Wajar', false, AppColors.success),
            ],
          ),
        ],
      ),
    );
  }
}
