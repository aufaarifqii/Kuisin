import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/entities/quiz.dart';
import '../../../domain/entities/subject.dart';
import '../../shared/widgets/ui_states.dart';
import '../../shared/widgets/button_3d.dart';
import '../../shared/widgets/kiko_view.dart';
import '../../shared/widgets/puffy_card.dart';
import '../../shared/widgets/motion.dart';
import '../dashboard/quiz_confirm_screen.dart';
import '../../teacher/class_management/class_providers.dart';
import '../student_quiz_providers.dart';
import '../../shared/widgets/app_icon.dart';
import '../../../core/constants/kuisin_icons.dart';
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
        fg == context.warna.aksenTeks ? context.warna.aksenTeks : context.teksNada(fg),
      );
}

// pindah_warna: lewati
const _tones = [
  _Tone(Color(0xFFFFF9F2), Color(0xFFFFD2AE), Color(0xFFFFC79B),
      Color(0xFFD95200)),
  _Tone(Color(0xFFF4FFFA), Color(0xFFA7F0CC), Color(0xFF86E6B8),
      Color(0xFF065F46)),
  _Tone(Color(0xFFFFFDF2), Color(0xFFFFE08A), Color(0xFFFFD35A),
      Color(0xFFB45309)),
];
// pindah_warna: selesai

// pindah_warna: lewati
const _tileColors = [
  Color(0xFFFFEBDC),
  Color(0xFFD1FAE5),
  Color(0xFFFFF3CD),
];
// pindah_warna: selesai

class StudentClassDetailScreen extends ConsumerWidget {
  const StudentClassDetailScreen({super.key, required this.classId});
  final String classId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final classAsync = ref.watch(classDetailProvider(classId));
    final subjectsAsync = ref.watch(classSubjectsProvider(classId));
    final classRoom = classAsync.valueOrNull;

    return Scaffold(
      backgroundColor: context.warna.latar,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [context.warna.latar, context.warna.latar],
            stops: [0, 0.32],
          ),
        ),
        child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              8,
              MediaQuery.viewPaddingOf(context).top + 8,
              8,
              22,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFF8A1F), Color(0xFFFF5500)],
              ),
              borderRadius:
                  BorderRadius.vertical(bottom: Radius.circular(36)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _HeroBtn(
                      tooltip: 'Kembali',
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.maybePop(context),
                    ),
                    const Spacer(),
                    _HeroBtn(
                      tooltip: 'Segarkan',
                      icon: Icons.refresh_rounded,
                      onTap: () {
                        ref.invalidate(classDetailProvider(classId));
                        ref.invalidate(classSubjectsProvider(classId));
                      },
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              classRoom?.name ?? 'Detail Kelas',
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            if (classRoom != null) ...[
                              if (classRoom.description != null &&
                                  classRoom.description!.isNotEmpty) ...[
                                const Gap(2),
                                Text(
                                  classRoom.description!,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                              const Gap(10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  _HeroChip(
                                      label: '${classRoom.studentCount} siswa'),
                                  _HeroChip(
                                    icon: Icons.person_outline,
                                    label:
                                        'Wali Kelas: ${classRoom.teacherName ?? 'Guru'}',
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Mata Pelajaran & Kuis',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
            ),
          ),
          Expanded(
            child: classAsync.when(
              data: (_) => subjectsAsync.when(
                data: (subjects) {
                  if (subjects.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            KikoView(mood: KikoMood.pikir, size: 104),
                            Gap(14),
                            Text(
                              'Belum ada Mata Pelajaran',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Gap(6),
                            Text(
                              'Guru di kelas ini belum menambahkan mata pelajaran.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: context.warna.teksKedua,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    itemCount: subjects.length,
                    separatorBuilder: (_, __) => const Gap(14),
                    itemBuilder: (ctx, i) => FadeUp(
                      delay: Duration(milliseconds: 80 * (i > 6 ? 6 : i)),
                      child: _SubjectCard(
                        subject: subjects[i],
                        classId: classId,
                        toneIndex: i,
                      ),
                    ),
                  );
                },
                loading: () => const SkeletonList(label: 'Memuat mata pelajaran'),
                error: (err, _) => SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: ErrorState.from(
                    err,
                    title: isNetworkError(err)
                        ? null
                        : 'Gagal memuat mata pelajaran',
                    onRetry: () async {
                      ref.invalidate(classSubjectsProvider(classId));
                    },
                  ),
                ),
              ),
              loading: () => const SkeletonList(label: 'Memuat kelas'),
              error: (err, _) => Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: ErrorState.from(
                    err,
                    title: isNetworkError(err) ? null : 'Gagal memuat detail kelas',
                    onRetry: () async {
                      ref.invalidate(classDetailProvider(classId));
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

class _SubjectCard extends ConsumerStatefulWidget {
  const _SubjectCard({
    required this.subject,
    required this.classId,
    required this.toneIndex,
  });
  final Subject subject;
  final String classId;
  final int toneIndex;

  @override
  ConsumerState<_SubjectCard> createState() => _SubjectCardState();
}

class _SubjectCardState extends ConsumerState<_SubjectCard> {
  bool _open = true;

  Future<void> _showStartQuizConfirmation(Quiz quiz) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => QuizConfirmScreen(quiz: quiz)),
    );
    if (ok != true || !mounted) return;
    try {
      final attempt = await ref
          .read(studentControllerProvider.notifier)
          .startQuiz(quiz.id);
      if (mounted) context.push('/student/attempts/${attempt.id}');
    } catch (e) {
      if (!mounted) return;
      final errMsg = e.toString().replaceFirst('Exception: ', '');
      showDialog(
        context: context,
        builder: (errCtx) => AlertDialog(
          title: const Row(
            children: [
              KikoView(mood: KikoMood.sedih, size: 52),
              Gap(8),
              Expanded(child: Text('Gagal Memulai Kuis')),
            ],
          ),
          content: Text(errMsg),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(errCtx),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
    }
  }

  /// Ikon pilihan guru mapel; bila belum dipilih, ditebak dari nama mapel.
  String get _subjectIconKey => KuisinIcons.resolve(
      widget.subject.icon, KuisinIcons.guessFromName(widget.subject.name));

  @override
  Widget build(BuildContext context) {
    final quizzesAsync =
        ref.watch(studentSubjectQuizzesProvider(widget.subject.id));
    final tone = _tones[widget.toneIndex % _tones.length].sesuai(context);
    final tile = context.latarNada(_tileColors[widget.toneIndex % _tileColors.length]);
    final count = quizzesAsync.valueOrNull?.length;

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
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: tile,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: AppIcon.named(_subjectIconKey, size: 24, color: tone.fg),
                  ),
                  const Gap(12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.subject.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Pengampu: ${widget.subject.teacherName ?? 'Guru Mapel'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: context.warna.teksKedua,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (count != null) ...[
                    const Gap(8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: tile,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$count kuis',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: tone.fg,
                        ),
                      ),
                    ),
                  ],
                  const Gap(4),
                  AnimatedRotation(
                    turns: _open ? 0.25 : 0,
                    duration: const Duration(milliseconds: 250),
                    child: AppIcon(Icons.chevron_right_rounded,
                        color: tone.fg),
                  ),
                ],
              ),
            ),
          ),
          if (_open)
            quizzesAsync.when(
              data: (quizzes) {
                if (quizzes.isEmpty) {
                  return Padding(
                    padding: EdgeInsets.fromLTRB(16, 0, 16, 18),
                    child: Text(
                      'Belum ada kuis yang tersedia untuk mata pelajaran ini.',
                      style: TextStyle(
                        fontSize: 12,
                        color: context.warna.teksKedua,
                      ),
                    ),
                  );
                }

                return Padding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                  child: Column(
                    children: [
                      for (final quiz in quizzes)
                        Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: context.warna.permukaan,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                                color: context.warna.tepi, width: 2),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      quiz.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const Gap(2),
                                    Text(
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      '${quiz.questionCount} soal · ${quiz.hasTimeLimit ? '${quiz.timeLimitMinutes} menit' : 'tanpa batas waktu'}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: context.warna.teksKedua,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Gap(8),
                              SizedBox(
                                width: 104,
                                child: Button3D(
                                  label: 'Kerjakan',
                                  height: 38,
                                  radius: 13,
                                  fontSize: 13,
                                  onPressed: () =>
                                      _showStartQuizConfirmation(quiz),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                );
              },
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: Center(
                  child: KikoView(mood: KikoMood.pikir, size: 60),
                ),
              ),
              error: (err, _) => Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  isNetworkError(err)
                      ? 'Koneksi bermasalah. Tarik ke bawah untuk mencoba lagi.'
                      : 'Kuis belum bisa dimuat.',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.warna.teksKedua,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HeroBtn extends StatelessWidget {
  const _HeroBtn(
      {required this.tooltip, required this.icon, required this.onTap});
  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Tooltip(
        message: tooltip,
        child: Tekan3D(
          depth: 0,
          onTap: onTap,
          builder: (_, __) => Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: Color(0x38FFFFFF),
              shape: BoxShape.circle,
            ),
            child: AppIcon(icon, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.label, this.icon});
  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0x38FFFFFF),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            AppIcon(icon, size: 14, color: Colors.white),
            const Gap(4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
