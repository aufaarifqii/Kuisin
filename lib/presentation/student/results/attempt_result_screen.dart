import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../shared/widgets/teks_rumus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/router/app_router.dart';
import '../../../domain/entities/pembahasan.dart';
import '../../../domain/entities/quiz_attempt.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/button_3d.dart';
import '../../shared/widgets/kiko_view.dart';
import '../../shared/widgets/motion.dart';
import '../../shared/widgets/puffy_card.dart';
import '../../shared/widgets/ui_states.dart';
import '../student_quiz_providers.dart';
import '../../../core/theme/warna_kuisin.dart';

/// Batas lulus yang dipakai di seluruh aplikasi siswa.
const _kkm = 75;

class AttemptResultScreen extends ConsumerWidget {
  const AttemptResultScreen({super.key, required this.attemptId});
  final String attemptId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attemptAsync = ref.watch(studentAttemptDetailProvider(attemptId));
    final history = ref.watch(studentAttemptsHistoryProvider).value ?? [];

    return Scaffold(
      backgroundColor: context.warna.latar,
      body: attemptAsync.when(
        data: (attempt) => _buildResult(context, attempt, history),
        loading: () => const FullLoading(
          title: 'Sebentar ya...',
          subtitle: 'Sedang menghitung hasilmu.',
        ),
        error: (err, _) => Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ErrorState.from(
              err,
              title: isNetworkError(err) ? null : 'Gagal memuat hasil',
              onRetry: () async {
                ref.invalidate(studentAttemptDetailProvider(attemptId));
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResult(
      BuildContext context, QuizAttempt attempt, List<QuizAttempt> history) {
    final isGraded = attempt.status == AttemptStatus.graded;
    final isPending = attempt.status == AttemptStatus.pendingGrading;
    final percentage = attempt.scorePercentage;
    final topInset = MediaQuery.viewPaddingOf(context).top;
    const heroHeight = 262.0;
    final heroTotal = heroHeight + topInset - 40;

    final mood = isGraded
        ? KikoMood.kagum
        : isPending
            ? KikoMood.pikir
            : KikoMood.semangat;
    final title = isGraded
        ? 'Kuis Selesai Dinilai!'
        : isPending
            ? 'Menunggu Penilaian Guru'
            : 'Kuis Telah Selesai';
    final subtitle = [
      attempt.quizTitle ?? 'Kuis',
      if (attempt.subjectName != null && attempt.subjectName!.isNotEmpty)
        attempt.subjectName!,
    ].join(' · ');

    // Selisih nilai dengan percobaan sebelumnya pada kuis yang sama.
    QuizAttempt? previous;
    for (final a in history) {
      if (a.quizId == attempt.quizId &&
          a.attemptNumber < attempt.attemptNumber &&
          a.scorePercentage != null) {
        if (previous == null || a.attemptNumber > previous.attemptNumber) {
          previous = a;
        }
      }
    }
    int? delta;
    if (isGraded && percentage != null && previous != null) {
      delta = (percentage - previous.scorePercentage!).round();
    }

    final duration = attempt.submittedAt?.difference(attempt.startedAt);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: heroTotal,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: heroTotal + 40,
                  child: Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFFF8A1F), Color(0xFFFF5500)],
                      ),
                      borderRadius:
                          BorderRadius.vertical(bottom: Radius.circular(40)),
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          left: -70,
                          top: -90,
                          child: _dot(220, const Color(0x1FFFFFFF)),
                        ),
                        Positioned(
                          right: -50,
                          top: 60 + topInset,
                          child: _dot(150, const Color(0x1AFFFFFF)),
                        ),
                        if (isGraded)
                          const Positioned.fill(child: _Confetti()),
                        Positioned(
                          top: topInset + 8,
                          left: 8,
                          child: Tekan3D(
                            depth: 0,
                            onTap: () =>
                                context.go(AppRoutes.studentDashboard),
                            builder: (_, __) => Container(
                              width: 44,
                              height: 44,
                              decoration: const BoxDecoration(
                                color: Color(0x38FFFFFF),
                                shape: BoxShape.circle,
                              ),
                              child: const AppIcon(Icons.close_rounded,
                                  color: Colors.white),
                            ),
                          ),
                        ),
                        Positioned(
                          top: topInset + 14,
                          left: 0,
                          right: 0,
                          child: Column(
                            children: [
                              SizedBox(
                                width: 104,
                                height: 104,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    _dot(96, const Color(0x59FFFFFF)),
                                    PopIn(always: true,
                                      delay:
                                          const Duration(milliseconds: 100),
                                      duration:
                                          const Duration(milliseconds: 700),
                                      child: Bob(
                                        child:
                                            KikoView(mood: mood, size: 104),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Gap(2),
                              FadeUp(always: true,
                                delay: const Duration(milliseconds: 400),
                                child: Text(
                                  title,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 21,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    height: 1.25,
                                  ),
                                ),
                              ),
                              FadeUp(always: true,
                                delay: const Duration(milliseconds: 550),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 24),
                                  child: Text(
                                    subtitle,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isGraded)
                  FadeUp(always: true,
                    delay: const Duration(milliseconds: 500),
                    child: _ScoreCard(percentage: percentage),
                  )
                else
                  FadeUp(always: true,
                    delay: const Duration(milliseconds: 500),
                    child: _PendingCard(isPending: isPending),
                  ),
                const Gap(12),

                // Statistik dari data yang tersedia
                Row(
                  children: [
                    Expanded(
                      child: FadeUp(always: true,
                        delay: const Duration(milliseconds: 900),
                        child: _StatTile(
                          icon: Icons.repeat_rounded,
                          value: '${attempt.attemptNumber}',
                          label: 'Percobaan',
                          bg: context.latarNada(const Color(0xFFD1FAE5)),
                          border: context.tepiNada(const Color(0xFFA7F0CC)),
                          shadow: context.tepiNada(const Color(0xFF86E6B8)),
                          fg: context.teksNada(const Color(0xFF065F46)),
                        ),
                      ),
                    ),
                    const Gap(10),
                    Expanded(
                      child: FadeUp(always: true,
                        delay: const Duration(milliseconds: 1050),
                        child: _StatTile(
                          icon: Icons.timer_outlined,
                          value: duration == null ? '-' : _mmss(duration),
                          label: 'Durasi',
                          bg: context.latarNada(const Color(0xFFFFF3CD)),
                          border: context.tepiNada(const Color(0xFFFFE08A)),
                          shadow: context.tepiNada(const Color(0xFFFFD35A)),
                          fg: context.teksNada(const Color(0xFF4A3200)),
                        ),
                      ),
                    ),
                    const Gap(10),
                    Expanded(
                      child: FadeUp(always: true,
                        delay: const Duration(milliseconds: 1200),
                        child: _StatTile(
                          icon: Icons.star_rounded,
                          value: attempt.score == null
                              ? '-'
                              : '${attempt.score!.round()}/${(attempt.maxScore ?? 100).round()}',
                          label: 'Poin',
                          bg: context.warna.aksenLembut,
                          border: context.warna.tepiAksen,
                          shadow: context.tepiNada(const Color(0xFFFFC79B)),
                          fg: context.teksNada(const Color(0xFF4A1C00)),
                        ),
                      ),
                    ),
                  ],
                ),
                const Gap(12),

                FadeUp(always: true,
                  delay: const Duration(milliseconds: 1350),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _Chip(
                        icon: Icons.info_outline_rounded,
                        label: attempt.status.label,
                        bg: context.warna.permukaan,
                        fg: context.warna.teks,
                        border: context.latarNada(const Color(0xFFF3E8DD)),
                      ),
                      if (delta != null)
                        _Chip(
                          icon: delta >= 0
                              ? Icons.arrow_upward_rounded
                              : Icons.arrow_downward_rounded,
                          label: delta >= 0
                              ? 'Naik $delta poin dari percobaan ${previous!.attemptNumber}'
                              : 'Turun ${-delta} poin dari percobaan ${previous!.attemptNumber}',
                          bg: delta >= 0
                              ? context.latarNada(const Color(0xFFD1FAE5))
                              : context.latarNada(const Color(0xFFFEF3C7)),
                          fg: delta >= 0
                              ? context.teksNada(const Color(0xFF0B8A5F))
                              : context.teksNada(const Color(0xFFD97706)),
                        ),
                      if (attempt.hasViolations)
                        _Chip(
                          icon: Icons.warning_amber_rounded,
                          label: '${attempt.violationCount} pelanggaran',
                          bg: context.latarNada(const Color(0xFFFEE2E2)),
                          fg: context.teksNada(const Color(0xFF991B1B)),
                        ),
                    ],
                  ),
                ),
                const Gap(20),

                if (!attempt.status.isActive) ...[
                  _PembahasanSection(attemptId: attempt.id),
                ],

                FadeUp(always: true,
                  delay: const Duration(milliseconds: 1500),
                  child: Button3D(
                    label: 'Kembali ke Beranda',
                    icon: Icons.home_rounded,
                    onPressed: () => context.go(AppRoutes.studentDashboard),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget _dot(double size, Color color) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      );

  static String _mmss(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return m > 0 ? '$m:${s.toString().padLeft(2, '0')}' : '$s dtk';
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
    this.border,
  });
  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: border == null ? null : Border.all(color: border!, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(icon, size: 14, color: fg),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
    required this.bg,
    required this.border,
    required this.shadow,
    required this.fg,
  });
  final IconData icon;
  final String value;
  final String label;
  final Color bg;
  final Color border;
  final Color shadow;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border, width: 2),
        boxShadow: [BoxShadow(color: shadow, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          AppIcon(icon, size: 18, color: fg),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              height: 1.2,
              color: fg,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu skor dengan cincin yang terisi bertahap, bintang, dan status KKM.
class _ScoreCard extends StatelessWidget {
  const _ScoreCard({required this.percentage});
  final double? percentage;

  @override
  Widget build(BuildContext context) {
    final value = (percentage ?? 0).clamp(0, 100).toDouble();
    final passed = value >= _kkm;
    final Color ringColor = value >= _kkm
        ? const Color(0xFF10B981)
        : value >= 50
            ? AppColors.warning
            : AppColors.error;
    final int stars = value >= 85
        ? 3
        : value >= _kkm
            ? 2
            : value >= 50
                ? 1
                : 0;
    final String message = value >= _kkm
        ? 'Mantap! Kamu makin jago.'
        : value >= 50
            ? 'Lumayan! Sedikit lagi kamu bisa lebih baik.'
            : 'Jangan menyerah, coba pelajari lagi ya.';

    return PuffyCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value),
            duration: const Duration(milliseconds: 1400),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => SizedBox(
              width: 92,
              height: 92,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: const Size(92, 92),
                    painter: _RingPainter(
                  trackColor: context.warna.aksenLembut,
                  progress: v / 100, color: ringColor),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        percentage == null ? '—' : '${v.round()}',
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          height: 1,
                        ),
                      ),
                      Text(
                        'dari 100',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: context.warna.teksKedua,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const Gap(14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    for (var i = 0; i < 3; i++)
                      PopIn(always: true,
                        delay: Duration(milliseconds: 1100 + i * 300),
                        child: AppIcon(
                          Icons.star_rounded,
                          size: 20,
                          color: i < stars
                              ? const Color(0xFFFFB800)
                              : context.tepiNada(const Color(0xFFE5D8CB)),
                        ),
                      ),
                  ],
                ),
                const Gap(8),
                PopIn(always: true,
                  delay: const Duration(milliseconds: 1900),
                  child: _Chip(
                    icon: passed
                        ? Icons.check_rounded
                        : Icons.close_rounded,
                    label: passed ? 'Lulus KKM $_kkm' : 'Belum lulus KKM $_kkm',
                    bg: passed
                        ? context.latarNada(const Color(0xFFD1FAE5))
                        : context.latarNada(const Color(0xFFFEE2E2)),
                    fg: passed
                        ? context.teksNada(const Color(0xFF0B8A5F))
                        : context.teksNada(const Color(0xFF991B1B)),
                  ),
                ),
                const Gap(8),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Daftar pembahasan per soal. Diam (tidak tampil) saat memuat atau galat,
/// karena pembahasan adalah pelengkap, bukan isi utama layar hasil.
class _PembahasanSection extends ConsumerWidget {
  const _PembahasanSection({required this.attemptId});
  final String attemptId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(pembahasanPercobaanProvider(attemptId));
    final data = async.valueOrNull;
    if (data == null) return const SizedBox.shrink();

    if (!data.dibuka) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: PuffyCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              AppIcon(Icons.lock_outline_rounded,
                  color: context.warna.teksKedua),
              const Gap(12),
              Expanded(
                child: Text(
                  'Pembahasan soal akan muncul di sini setelah guru membukanya.',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.4,
                    color: context.warna.teksKedua,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (data.soal.isEmpty) return const SizedBox.shrink();

    // Nomor & huruf opsi sama seperti yang dilihat siswa saat mengerjakan.
    final soal = susunPembahasan(data.soal, attemptId);

    final pg = soal.where((s) => s.isMultipleChoice).toList();
    final benar = pg.where((s) => s.benar).length;

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text(
                'Pembahasan',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              if (pg.isNotEmpty)
                Text(
                  '$benar/${pg.length} PG benar',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: context.warna.aksenTeks,
                  ),
                ),
            ],
          ),
          const Gap(4),
          Text(
            'Soal yang keliru sudah terbuka. Ketuk soal lain untuk melihat pembahasannya.',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: context.warna.teksKedua,
            ),
          ),
          const Gap(12),
          for (var i = 0; i < soal.length; i++) ...[
            _PembahasanCard(nomor: i + 1, soal: soal[i]),
            const Gap(12),
          ],
        ],
      ),
    );
  }
}

class _PembahasanCard extends StatefulWidget {
  const _PembahasanCard({required this.nomor, required this.soal});
  final int nomor;
  final PembahasanSoal soal;

  @override
  State<_PembahasanCard> createState() => _PembahasanCardState();
}

class _PembahasanCardState extends State<_PembahasanCard> {
  // Soal yang salah/kosong dibuka otomatis: di situlah pembahasan paling berguna.
  late bool _buka = widget.soal.isMultipleChoice && !widget.soal.benar;

  @override
  Widget build(BuildContext context) {
    final s = widget.soal;

    final (String label, Color fg, Color bg) = !s.dijawab
        ? ('Tidak dijawab', context.warna.teksKedua, context.warna.permukaanLembut)
        : !s.isMultipleChoice
            ? (
                s.score == null
                    ? 'Esai · belum dinilai'
                    : 'Esai · ${_angka(s.score!)}/${_angka(s.points)}',
                AppColors.info,
                context.warna.infoLembut,
              )
            : s.benar
                ? ('Benar', AppColors.success, context.warna.suksesLembut)
                : ('Salah', AppColors.error, context.warna.galatLembut);

    return PuffyCard(
      radius: 22,
      padding: const EdgeInsets.all(16),
      onTap: () => setState(() => _buka = !_buka),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Soal ${widget.nomor}',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
              ),
              const Gap(8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w800, color: fg),
                ),
              ),
              const Spacer(),
              AppIcon(
                _buka
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                color: context.warna.teksKedua,
              ),
            ],
          ),
          const Gap(10),
          TeksRumus(
            s.text,
            maxLines: _buka ? null : 2,
            overflow: _buka ? TextOverflow.visible : TextOverflow.ellipsis,
            style: const TextStyle(
                fontSize: 14, fontWeight: FontWeight.w700, height: 1.5),
          ),
          if (_buka) ...[
            if (s.isMultipleChoice && s.options.isNotEmpty) ...[
              const Gap(12),
              for (final o in s.options)
                _OpsiPembahasan(
                  teks: o.text,
                  kunci: o.id == s.correctOptionId,
                  dipilih: o.id == s.selectedOptionId,
                ),
            ],
            if (!s.isMultipleChoice) ...[
              const Gap(12),
              Text(
                'Jawabanmu',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: context.warna.teksKedua,
                ),
              ),
              const Gap(4),
              Text(
                s.dijawab ? s.essayText!.trim() : '(kosong)',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1.45,
                  color: context.warna.teks,
                ),
              ),
            ],
            const Gap(12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.warna.infoLembut,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppIcon(Icons.lightbulb_outline_rounded,
                      size: 18, color: AppColors.info),
                  const Gap(8),
                  Expanded(
                    child: TeksRumus(
                      (s.explanation ?? '').trim().isEmpty
                          ? 'Guru belum menulis pembahasan untuk soal ini.'
                          : s.explanation!.trim(),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        height: 1.45,
                        fontStyle: (s.explanation ?? '').trim().isEmpty
                            ? FontStyle.italic
                            : FontStyle.normal,
                        color: context.warna.teks,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String _angka(double v) =>
      v == v.truncateToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
}

class _OpsiPembahasan extends StatelessWidget {
  const _OpsiPembahasan({
    required this.teks,
    required this.kunci,
    required this.dipilih,
  });

  final String teks;
  final bool kunci;
  final bool dipilih;

  @override
  Widget build(BuildContext context) {
    final salahPilih = dipilih && !kunci;
    final Color warnaTepi = kunci
        ? AppColors.success
        : salahPilih
            ? AppColors.error
            : context.warna.tepi;
    final Color warnaLatar = kunci
        ? context.warna.suksesLembut
        : salahPilih
            ? context.warna.galatLembut
            : context.warna.latar;
    final IconData ikon = kunci
        ? Icons.check_circle_rounded
        : salahPilih
            ? Icons.cancel_rounded
            : Icons.radio_button_unchecked_rounded;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: warnaLatar,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: warnaTepi, width: 2),
        ),
        child: Row(
          children: [
            AppIcon(ikon,
                size: 18,
                color: kunci || salahPilih
                    ? warnaTepi
                    : context.tepiNada(AppColors.outline)),
            const Gap(8),
            Expanded(
              child: TeksRumus(
                teks,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight:
                      kunci || dipilih ? FontWeight.w800 : FontWeight.w600,
                  color: context.warna.teks,
                ),
              ),
            ),
            if (dipilih)
              Text(
                'Pilihanmu',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: kunci ? AppColors.success : AppColors.error,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PendingCard extends StatelessWidget {
  const _PendingCard({required this.isPending});
  final bool isPending;

  @override
  Widget build(BuildContext context) {
    return PuffyCard(
      color: context.latarNada(AppColors.secondaryContainer),
      borderColor: context.tepiNada(const Color(0xFFFFE08A)),
      shadowColor: context.tepiNada(const Color(0xFFFFD35A)),
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.secondary,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const AppIcon(Icons.hourglass_top_rounded,
                color: AppColors.onSecondary, size: 28),
          ),
          const Gap(14),
          Expanded(
            child: Text(
              isPending
                  ? 'Jawaban pilihan ganda telah disimpan. Nilai akhir akan muncul setelah guru memeriksa jawaban esaimu.'
                  : 'Jawabanmu sudah tersimpan dengan aman.',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                height: 1.45,
                color: context.teksNada(AppColors.onSecondaryContainer),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Konfeti jatuh di hero (mengikuti desain S14-Hasil).
class _Confetti extends StatefulWidget {
  const _Confetti();

  @override
  State<_Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<_Confetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduced) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) =>
            CustomPaint(painter: _ConfettiPainter(_c.value)),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t);
  final double t;

  // left, w, h, warna, bulat?, fase
  // pindah_warna: lewati
  static const _pieces = <List<Object>>[
    [34.0, 12.0, 6.0, Color(0xFFFFE082), false, 0.06],
    [78.0, 9.0, 9.0, Colors.white, true, 0.30],
    [120.0, 14.0, 6.0, Color(0xFFFFB800), false, 0.18],
    [158.0, 8.0, 12.0, Colors.white, false, 0.47],
    [204.0, 12.0, 6.0, Color(0xFFFFE082), false, 0.0],
    [246.0, 9.0, 9.0, Color(0xFFFFB800), true, 0.35],
    [286.0, 14.0, 6.0, Colors.white, false, 0.24],
    [326.0, 8.0, 12.0, Color(0xFFFFE082), false, 0.56],
    [358.0, 12.0, 6.0, Color(0xFFFFB800), false, 0.12],
    [56.0, 8.0, 12.0, Color(0xFFFFB800), false, 0.65],
    [182.0, 10.0, 10.0, Colors.white, true, 0.76],
    [304.0, 12.0, 6.0, Colors.white, false, 0.41],
  ];
  // pindah_warna: selesai

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < _pieces.length; i++) {
      final p = _pieces[i];
      final x = (p[0] as double) / 390 * size.width;
      final w = p[1] as double;
      final h = p[2] as double;
      final color = p[3] as Color;
      final round = p[4] as bool;
      final phase = p[5] as double;
      final f = (t + phase) % 1.0;
      final y = -20 + f * (size.height + 20);
      final paint = Paint()..color = color;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(f * math.pi * 4 * (i.isEven ? 1 : -1));
      if (round) {
        canvas.drawCircle(Offset.zero, w / 2, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: w, height: h),
            const Radius.circular(2),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => old.t != t;
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.color, required this.trackColor});
  final double progress;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 10.0;
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = (size.width - stroke) / 2;

    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawCircle(center, radius, track);

    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress || old.trackColor != trackColor || old.color != color;
}
