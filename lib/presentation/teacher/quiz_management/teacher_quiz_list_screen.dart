import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/router/app_router.dart';
import '../../../domain/entities/quiz.dart';
import '../../shared/widgets/ui_states.dart';
import '../../shared/widgets/empty_state_widget.dart';
import '../../shared/widgets/button_3d.dart';
import '../../shared/widgets/kiko_view.dart';
import '../../shared/widgets/puffy_card.dart';
import 'quiz_providers.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/icon_picker.dart';
import '../../../core/constants/kuisin_icons.dart';
import '../../../core/theme/warna_kuisin.dart';

class TeacherQuizListScreen extends ConsumerStatefulWidget {
  const TeacherQuizListScreen({super.key});

  @override
  ConsumerState<TeacherQuizListScreen> createState() =>
      _TeacherQuizListScreenState();
}

class _TeacherQuizListScreenState extends ConsumerState<TeacherQuizListScreen> {
  QuizStatus? _filterStatus;
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final quizzesAsync = ref.watch(teacherQuizzesProvider);
    final topInset = MediaQuery.viewPaddingOf(context).top;
    final total = quizzesAsync.maybeWhen(data: (l) => l.length, orElse: () => 0);
    const heroHeight = 188.0;

    return Scaffold(
      backgroundColor: context.warna.latar,
      body: Column(
        children: [
          // Hero
          Align(
            alignment: Alignment.topCenter,
            heightFactor:
                (heroHeight + topInset - 38) / (heroHeight + topInset),
            child: Container(
              height: heroHeight + topInset,
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFF8A1F), Color(0xFFFF5500)],
                ),
                borderRadius:
                    BorderRadius.vertical(bottom: Radius.circular(36)),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    right: -60,
                    top: -70,
                    child: Container(
                      width: 190,
                      height: 190,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0x1FFFFFFF),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 24,
                    top: topInset + 36,
                    width: 230,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Kuis Saya',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            height: 1.2,
                          ),
                        ),
                        const Gap(2),
                        Text(
                          '$total kuis',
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
                    right: 14,
                    top: topInset + 14,
                    child: const KikoView(mood: KikoMood.semangat, size: 100),
                  ),
                ],
              ),
            ),
          ),

          // Cari + filter
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: context.warna.bayanganKartu,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Cari judul kuis...',
                      prefixIcon: const AppIcon(Icons.search_rounded,
                          color: AppColors.primary),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const AppIcon(Icons.clear_rounded),
                              onPressed: () =>
                                  setState(() => _searchQuery = ''),
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 18,
                      ),
                    ),
                    onChanged: (val) =>
                        setState(() => _searchQuery = val.trim()),
                  ),
                ),
                const Gap(18),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      _FilterPill(
                        label: 'Semua',
                        selected: _filterStatus == null,
                        onTap: () => setState(() => _filterStatus = null),
                      ),
                      const Gap(10),
                      _FilterPill(
                        label: 'Draft',
                        selected: _filterStatus == QuizStatus.draft,
                        onTap: () =>
                            setState(() => _filterStatus = QuizStatus.draft),
                      ),
                      const Gap(10),
                      _FilterPill(
                        label: 'Dipublikasikan',
                        selected: _filterStatus == QuizStatus.published,
                        onTap: () => setState(
                            () => _filterStatus = QuizStatus.published),
                      ),
                      const Gap(10),
                      _FilterPill(
                        label: 'Ditutup',
                        selected: _filterStatus == QuizStatus.closed,
                        onTap: () =>
                            setState(() => _filterStatus = QuizStatus.closed),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // List content
          Expanded(
            child: quizzesAsync.when(
              data: (quizzes) {
                var filtered = quizzes;
                if (_filterStatus != null) {
                  filtered = filtered
                      .where((q) => q.status == _filterStatus)
                      .toList();
                }
                if (_searchQuery.isNotEmpty) {
                  filtered = filtered
                      .where(
                        (q) => q.title.toLowerCase().contains(
                              _searchQuery.toLowerCase(),
                            ),
                      )
                      .toList();
                }

                if (filtered.isEmpty) {
                  return EmptyStateWidget(
                    icon: Icons.quiz_outlined,
                    title: quizzes.isEmpty
                        ? 'Belum ada kuis'
                        : 'Tidak ada kuis yang cocok',
                    subtitle: quizzes.isEmpty
                        ? 'Buat kuis pertama Anda sekarang'
                        : 'Coba ubah kata kunci atau filter status',
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(teacherQuizzesProvider);
                    await ref.read(teacherQuizzesProvider.future);
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const Gap(24),
                    itemBuilder: (ctx, i) => _QuizCard(quiz: filtered[i]),
                  ),
                );
              },
              loading: () => const FullLoading(title: 'Sebentar ya...', subtitle: 'Sedang mengambil daftar kuismu.'),
              error: (err, _) => Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: ErrorState.from(
                    err,
                    title: isNetworkError(err) ? null : 'Gagal memuat kuis',
                    onRetry: () async {
                      ref.invalidate(teacherQuizzesProvider);
                    },
                  ),
                ),
              ),
            ),
          ),

          // Dock tombol
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            decoration: BoxDecoration(
              color: context.warna.latar,
              border: Border(
                top: BorderSide(color: context.warna.tepi, width: 2),
              ),
            ),
            child: Button3D(
              label: 'Buat Kuis',
              icon: Icons.add_rounded,
              onPressed: () => context.push(AppRoutes.teacherCreateQuiz),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : context.warna.permukaan,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? context.warna.aksenTeks : context.warna.tepi,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: selected
                  ? const Color(0xFFC24A00)
                  : context.warna.bayanganKartu,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : context.warna.teks,
          ),
        ),
      ),
    );
  }
}

class _QuizCard extends ConsumerWidget {
  const _QuizCard({required this.quiz});
  final Quiz quiz;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusColor = _getStatusColor(quiz.status);

    return PuffyCard(
      radius: 28,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      onTap: () => _showQuizActionMenu(context, ref),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              KuisinIconBox(
                iconKey: KuisinIcons.resolve(
                    quiz.icon, KuisinIcons.guessFromName(quiz.title)),
                bg: statusColor.withAlpha(30),
                fg: statusColor,
              ),
              const Gap(14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      quiz.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        height: 1.35,
                      ),
                    ),
                    const Gap(3),
                    Text(
                      '${quiz.attemptCount} pengerjaan',
                      style: TextStyle(
                        fontSize: 12,
                        color: context.warna.teksKedua,
                      ),
                    ),
                  ],
                ),
              ),
              AppIcon(Icons.more_horiz_rounded,
                  color: context.warna.teksKedua),
            ],
          ),
          const Gap(18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _chip(
                quiz.status.label,
                bg: statusColor.withAlpha(30),
                fg: statusColor,
              ),
              _chip(
                '${quiz.questionCount} soal',
                bg: context.warna.aksenLembut,
                fg: context.teksNada(AppColors.onPrimaryContainer),
              ),
              _chip(
                quiz.hasTimeLimit
                    ? '${quiz.timeLimitMinutes} menit'
                    : 'Tanpa batas',
                bg: context.latarNada(AppColors.statusExpiredBg),
                fg: context.teksNada(AppColors.statusExpired),
              ),
              _chip(
                'Maks. ${quiz.maxAttempts}x',
                bg: context.latarNada(AppColors.statusExpiredBg),
                fg: context.teksNada(AppColors.statusExpired),
              ),
            ],
          ),
          if (quiz.accessCode != null) ...[
            const Gap(18),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
              decoration: BoxDecoration(
                color: context.warna.latar,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: context.warna.tepi, width: 2),
              ),
              child: Row(
                children: [
                  Text(
                    'Kode',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.warna.teksKedua,
                    ),
                  ),
                  const Gap(10),
                  Expanded(
                    child: Text(
                      quiz.accessCode!,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2.5,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: quiz.accessCode!));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              'Kode akses ${quiz.accessCode} berhasil disalin!'),
                        ),
                      );
                    },
                    icon: const AppIcon(Icons.copy_rounded, size: 16),
                    label: const Text('Salin'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chip(String text, {required Color bg, required Color fg}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }

  Color _getStatusColor(QuizStatus status) {
    switch (status) {
      case QuizStatus.draft:
        return Colors.blueGrey;
      case QuizStatus.published:
        return AppColors.success;
      case QuizStatus.closed:
        return AppColors.error;
    }
  }

  void _showQuizActionMenu(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                quiz.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const Gap(16),
              ListTile(
                leading: const AppIcon(Icons.format_list_bulleted_rounded,
                    color: AppColors.primary),
                title: const Text('Kelola Soal'),
                subtitle: Text('${quiz.questionCount} soal tersedia'),
                trailing: const AppIcon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/teacher/quizzes/${quiz.id}/questions');
                },
              ),
              ListTile(
                leading:
                    const AppIcon(Icons.edit_outlined, color: AppColors.info),
                title: const Text('Edit Pengaturan Kuis'),
                subtitle: const Text('Judul, akses, waktu, & percobaan'),
                trailing: const AppIcon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/teacher/quizzes/${quiz.id}/edit');
                },
              ),
              if (quiz.accessCode != null)
                ListTile(
                  leading: const AppIcon(Icons.copy_rounded,
                      color: AppColors.secondaryDark),
                  title: const Text('Salin Kode Akses'),
                  subtitle: Text('Kode: ${quiz.accessCode}'),
                  onTap: () {
                    Navigator.pop(ctx);
                    Clipboard.setData(ClipboardData(text: quiz.accessCode!));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                            'Kode akses ${quiz.accessCode} berhasil disalin!'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
              ListTile(
                leading: AppIcon(
                  quiz.isPublished
                      ? Icons.lock_outline_rounded
                      : Icons.publish_rounded,
                  color: quiz.isPublished
                      ? AppColors.warning
                      : AppColors.success,
                ),
                title: Text(quiz.isPublished
                    ? 'Tutup Kuis'
                    : 'Publikasikan Kuis'),
                subtitle: Text(
                  quiz.isPublished
                      ? 'Siswa tidak bisa lagi memulai pengerjaan baru'
                      : 'Kuis akan dapat dikerjakan oleh siswa',
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final nextStatus = quiz.isPublished
                      ? QuizStatus.closed
                      : QuizStatus.published;
                  await ref
                      .read(quizControllerProvider.notifier)
                      .updateStatus(quiz.id, nextStatus);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          nextStatus == QuizStatus.published
                              ? 'Kuis berhasil dipublikasikan!'
                              : 'Kuis berhasil ditutup.',
                        ),
                      ),
                    );
                  }
                },
              ),
              ListTile(
                leading: const AppIcon(Icons.bar_chart_rounded,
                    color: AppColors.tertiary),
                title: const Text('Lihat Analitik Kuis'),
                trailing: const AppIcon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/teacher/quizzes/${quiz.id}/analytics');
                },
              ),
              ListTile(
                leading:
                    const AppIcon(Icons.delete_outline_rounded, color: AppColors.error),
                title: const Text('Hapus Kuis',
                    style: TextStyle(color: AppColors.error)),
                onTap: () async {
                  Navigator.pop(ctx);
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (dCtx) => AlertDialog(
                      title: const Text('Hapus Kuis?'),
                      content: Text(
                          'Kuis "${quiz.title}" beserta seluruh soal dan riwayatnya akan dihapus permanen.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dCtx, false),
                          child: const Text('Batal'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(dCtx, true),
                          style: FilledButton.styleFrom(
                              backgroundColor: AppColors.error),
                          child: const Text('Hapus'),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    await ref
                        .read(quizControllerProvider.notifier)
                        .deleteQuiz(quiz.id);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Kuis berhasil dihapus.')),
                      );
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
