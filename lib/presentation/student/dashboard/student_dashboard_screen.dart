import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/router/app_router.dart';
import '../../../domain/entities/class_room.dart';
import '../../../domain/entities/quiz.dart';
import '../../../domain/entities/quiz_attempt.dart';
import '../../shared/widgets/empty_state_widget.dart';
import '../../shared/widgets/akun_sheet.dart';
import '../../shared/widgets/button_3d.dart';
import '../../shared/widgets/kiko_view.dart';
import '../../shared/widgets/puffy_card.dart';
import '../../shared/widgets/motion.dart';
import '../../shared/widgets/ui_states.dart';
import '../classes/student_class_detail_screen.dart';
import 'code_entry_screen.dart';
import 'quiz_confirm_screen.dart';
import '../student_quiz_providers.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/icon_picker.dart';
import '../../../core/constants/kuisin_icons.dart';
import '../../../core/theme/warna_kuisin.dart';

class StudentDashboardScreen extends ConsumerStatefulWidget {
  const StudentDashboardScreen({super.key});

  @override
  ConsumerState<StudentDashboardScreen> createState() =>
      _StudentDashboardScreenState();
}

class _StudentDashboardScreenState
    extends ConsumerState<StudentDashboardScreen> {
  int _selectedIndex = 0;
  String _studentName = '';

  int _studentXp = 0;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;
      final data = await Supabase.instance.client
          .from('profiles')
          .select('full_name, xp')
          .eq('id', user.id)
          .maybeSingle();
      
      final name = data?['full_name'] as String? ??
          (user.userMetadata?['full_name'] as String?) ??
          'Siswa';
      final xp = (data?['xp'] as num?)?.toInt() ?? 0;

      if (mounted) {
        setState(() {
          _studentName = name;
          _studentXp = xp;
        });
      }
    } catch (_) {}
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar'),
        content: const Text('Apakah Anda yakin ingin keluar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await Supabase.instance.client.auth.signOut();
    if (mounted) context.go(AppRoutes.login);
  }

  Future<void> _openCodeEntry(int tab) async {
    final result = await Navigator.push<CodeEntryResult>(
      context,
      MaterialPageRoute(builder: (_) => CodeEntryScreen(initialTab: tab)),
    );
    if (!mounted || result == null) return;

    if (result.joinedClassName != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Berhasil bergabung ke kelas ${result.joinedClassName}!'),
          backgroundColor: AppColors.success,
        ),
      );
    } else if (result.quiz != null) {
      _showStartQuizConfirmation(result.quiz!, accessCode: result.code);
    }
  }

  void _showJoinClassDialog() => _openCodeEntry(0);

  void _showEnterQuizCodeDialog() => _openCodeEntry(1);

  Future<void> _showStartQuizConfirmation(Quiz quiz,
      {String? accessCode}) async {
    final confirmed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => QuizConfirmScreen(quiz: quiz)),
    );
    if (confirmed != true || !mounted) return;
      try {
        final attempt = await ref
            .read(studentControllerProvider.notifier)
            .startQuiz(quiz.id, accessCode: accessCode);
        if (mounted) {
          context.push('/student/attempts/${attempt.id}');
        }
      } catch (e) {
        if (mounted) {
          String errMsg = 'Terjadi kesalahan sistem.';
          
          final errorString = e.toString();
          if (errorString.contains('Anda telah mencapai batas percobaan')) {
            errMsg = 'Maaf, kamu tidak bisa mengerjakan kuis ini lagi karena sudah mencapai batas maksimal percobaan yang ditetapkan oleh guru.';
          } else if (errorString.contains('Kode kuis tidak valid')) {
            errMsg = 'Kode kuis tidak valid atau tidak ditemukan.';
          } else if (errorString.contains('batas waktu')) {
            errMsg = 'Waktu pengerjaan kuis ini sudah berakhir.';
          } else if (errorString.contains('error:')) {
            // Extract message gracefully if it's a Supabase Function error
            final regex = RegExp(r'error:\s*([^,}]+)');
            final match = regex.firstMatch(errorString);
            if (match != null) {
              errMsg = match.group(1)?.trim() ?? errMsg;
            }
          }

          showDialog(
            context: context,
            builder: (errCtx) => AlertDialog(
              title: Row(
                children: [
                  const AppIcon(Icons.error_outline_rounded, color: AppColors.error),
                  const Gap(8),
                  const Text('Gagal Memulai Kuis'),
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
  }

  DateTime? _lastBackPressTime;

  bool _handleBackPress() {
    if (_selectedIndex != 0) {
      setState(() => _selectedIndex = 0);
      return false;
    }

    final now = DateTime.now();
    if (_lastBackPressTime == null ||
        now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
      _lastBackPressTime = now;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              AppIcon(Icons.info_outline_rounded, color: AppColors.white, size: 18),
              Gap(10),
              Text('Ketuk lagi untuk keluar'),
            ],
          ),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          backgroundColor: context.warna.teks.withAlpha(230),
        ),
      );
      return false;
    }

    return true;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final shouldExit = _handleBackPress();
        if (shouldExit) {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [context.warna.aksenLembut, context.warna.latar],
              stops: [0, 0.3],
            ),
          ),
          child: IndexedStack(
          index: _selectedIndex,
          children: [
            _AvailableQuizzesTab(
              studentName: _studentName,
              studentXp: _studentXp,
              onOpenQuiz: _showStartQuizConfirmation,
              onJoinClass: _showJoinClassDialog,
              onEnterCode: _showEnterQuizCodeDialog,
              onRefreshProfile: _loadProfile,
              onLogout: _logout,
              onGoTab: (i) => setState(() => _selectedIndex = i),
            ),
            _ClassesTab(onJoinClass: _showJoinClassDialog),
            const _AttemptsHistoryTab(),
          ],
        ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (i) => setState(() => _selectedIndex = i),
          destinations: const [
            NavigationDestination(
              icon: AppIcon(Icons.home_outlined),
              selectedIcon: AppIcon(Icons.home_rounded),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: AppIcon(Icons.groups_outlined),
              selectedIcon: AppIcon(Icons.groups_rounded),
              label: 'Kelas',
            ),
            NavigationDestination(
              icon: AppIcon(Icons.assignment_turned_in_outlined),
              selectedIcon: AppIcon(Icons.assignment_turned_in),
              label: 'Riwayat',
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.label,
    required this.icon,
    required this.tileColor,
    required this.iconColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color tileColor;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PuffyCard(
      radius: 22,
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: tileColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: AppIcon(icon, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AvailableQuizzesTab extends ConsumerStatefulWidget {
  const _AvailableQuizzesTab({
    required this.studentName,
    required this.studentXp,
    required this.onOpenQuiz,
    required this.onJoinClass,
    required this.onEnterCode,
    required this.onRefreshProfile,
    required this.onLogout,
    required this.onGoTab,
  });

  final String studentName;
  final int studentXp;
  final void Function(Quiz quiz) onOpenQuiz;
  final VoidCallback onJoinClass;
  final VoidCallback onEnterCode;
  final Future<void> Function() onRefreshProfile;
  final VoidCallback onLogout;
  final void Function(int index) onGoTab;

  @override
  ConsumerState<_AvailableQuizzesTab> createState() =>
      __AvailableQuizzesTabState();
}

class __AvailableQuizzesTabState
    extends ConsumerState<_AvailableQuizzesTab> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final quizzesAsync = ref.watch(studentAvailableQuizzesProvider);
    final classesAsync = ref.watch(studentJoinedClassesProvider);
    final attemptsAsync = ref.watch(studentAttemptsHistoryProvider);

    // Ambil XP siswa langsung dari database (profiles.xp)
    final totalXp = widget.studentXp;

    final int level = totalXp >= 300
        ? 5
        : totalXp >= 200
            ? 4
            : totalXp >= 100
                ? 3
                : totalXp >= 50
                    ? 2
                    : 1;

    return RefreshIndicator(
      onRefresh: () async {
        await widget.onRefreshProfile();
        ref.invalidate(studentAvailableQuizzesProvider);
        ref.invalidate(studentJoinedClassesProvider);
        ref.invalidate(studentAttemptsHistoryProvider);
      },
      child: ListView(
        padding: EdgeInsets.fromLTRB(
            20, MediaQuery.viewPaddingOf(context).top + 12, 20, 20),
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onTap: () => tampilkanAkun(
                context,
                nama: widget.studentName,
                onKeluar: widget.onLogout,
                onNamaBerubah: widget.onRefreshProfile,
              ),
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: context.warna.permukaan,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: context.warna.tepi, width: 2),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIcon(Icons.person_outline_rounded,
                        size: 16, color: context.warna.teksKedua),
                    Gap(6),
                    Text('Akun',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: context.warna.teksKedua)),
                  ],
                ),
              ),
            ),
          ),
          const Gap(10),
          FadeUp(
            child: PuffyCard(
              color: context.warna.aksenLembut,
              borderColor: context.warna.tepiAksen,
              shadowColor: context.tepiNada(const Color(0xFFFFC79B)),
              radius: 28,
              padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: context.warna.permukaan,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: const Color(0xFFFF914D), width: 1.5),
                    ),
                    child: Text(
                      widget.studentName.isNotEmpty
                          ? widget.studentName[0].toUpperCase()
                          : 'S',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: context.teksNada(const Color(0xFF4A1C00)),
                      ),
                    ),
                  ),
                  const Gap(12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Halo, ${widget.studentName.isNotEmpty ? widget.studentName : 'Siswa'}!',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: context.warna.teks,
                          ),
                        ),
                        const Gap(4),
                        Container(
                          padding: const EdgeInsets.fromLTRB(6, 2, 10, 2),
                          decoration: BoxDecoration(
                            color: context.latarNada(const Color(0xFFFFF3CD)),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                                color: context.tepiNada(const Color(0xFFFFE08A)), width: 2),
                            boxShadow: [
                              BoxShadow(
                                  color: context.tepiNada(const Color(0xFFFFD35A)),
                                  offset: Offset(0, 2)),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const AppIcon(Icons.star_rounded,
                                  size: 16, color: Color(0xFFFFB800)),
                              const Gap(4),
                              Text(
                                'Level $level',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: context.teksNada(const Color(0xFF4A3200)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 84,
                    height: 56,
                    child: OverflowBox(
                      maxWidth: 92,
                      maxHeight: 92,
                      child: const Bob(
                        child:
                            KikoView(size: 92, mood: KikoMood.semangat),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Gap(14),

          // Quick Action Buttons
          Row(
            children: [
              Expanded(
                child: _QuickAction(
                  label: 'Gabung Kelas',
                  icon: Icons.groups_rounded,
                  tileColor: context.warna.aksenLembut,
                  iconColor: AppColors.primary,
                  onTap: widget.onJoinClass,
                ),
              ),
              const Gap(12),
              Expanded(
                child: _QuickAction(
                  label: 'Kuis via Kode',
                  icon: Icons.key_rounded,
                  tileColor: context.latarNada(AppColors.secondaryContainer),
                  iconColor: context.teksNada(const Color(0xFFB45309)),
                  onTap: widget.onEnterCode,
                ),
              ),
            ],
          ),
          const Gap(18),

          // Kuis Tersedia
          quizzesAsync.when(
            data: (quizzes) {
              final shown = _showAll ? quizzes : quizzes.take(3).toList();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionHeader(
                    title: 'Kuis Tersedia',
                    action: quizzes.length > 3
                        ? (_showAll ? 'Ringkas' : 'Lihat semua')
                        : null,
                    onAction: () => setState(() => _showAll = !_showAll),
                  ),
                  const Gap(10),
                  if (quizzes.isEmpty)
                    EmptyStateWidget(
                      icon: Icons.assignment_outlined,
                      title: 'Belum ada kuis tersedia',
                      subtitle:
                          'Gabung ke kelas dengan kode dari gurumu atau masukkan kode akses kuis',
                      actionWidget: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          FilledButton.icon(
                            onPressed: widget.onJoinClass,
                            icon: const AppIcon(Icons.school_rounded),
                            label: const Text('Gabung Kelas'),
                          ),
                          OutlinedButton.icon(
                            onPressed: widget.onEnterCode,
                            icon: const AppIcon(Icons.key_rounded),
                            label: const Text('Kode Kuis'),
                          ),
                        ],
                      ),
                    )
                  else
                    for (var i = 0; i < shown.length; i++) ...[
                      FadeUp(
                        delay: Duration(milliseconds: 60 * (i > 5 ? 5 : i)),
                        child: _QuizRow(
                          quiz: shown[i],
                          index: i,
                          onOpen: () => widget.onOpenQuiz(shown[i]),
                        ),
                      ),
                      if (i != shown.length - 1) const Gap(10),
                    ],
                ],
              );
            },
            loading: () => const SkeletonList(label: 'Memuat daftar kuis'),
            error: (err, _) => ErrorState.from(
              err,
              title: isNetworkError(err) ? null : 'Gagal memuat daftar kuis',
              onRetry: () async {
                ref.invalidate(studentAvailableQuizzesProvider);
                try {
                  await ref.read(studentAvailableQuizzesProvider.future);
                } catch (_) {}
              },
            ),
          ),
          const Gap(18),

          // Kelasku
          classesAsync.maybeWhen(
            data: (classes) {
              final quizzes = quizzesAsync.value ?? [];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionHeader(
                    title: 'Kelasku',
                    action: classes.isEmpty ? null : 'Lihat semua',
                    onAction: () => widget.onGoTab(1),
                  ),
                  const Gap(10),
                  if (classes.isEmpty)
                    EmptyStateWidget(
                      icon: Icons.school_outlined,
                      title: 'Belum bergabung ke kelas',
                      subtitle:
                          'Tekan "Gabung Kelas" di atas dan masukkan kode dari gurumu',
                      actionWidget: FilledButton.icon(
                        onPressed: widget.onJoinClass,
                        icon: const AppIcon(Icons.school_rounded),
                        label: const Text('Gabung Kelas Sekarang'),
                      ),
                    )
                  else
                    SizedBox(
                      height: 132,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        clipBehavior: Clip.none,
                        padding: const EdgeInsets.only(bottom: 6),
                        itemCount: classes.length,
                        separatorBuilder: (_, __) => const Gap(10),
                        itemBuilder: (ctx, i) {
                          final c = classes[i];
                          final tone = _ClassesTab.nada(context, i);
                          final n = quizzes
                              .where((q) => q.assignedClassIds.contains(c.id))
                              .length;
                          final fgs = [
                            context.warna.aksenTeks,
                            context.teksNada(const Color(0xFFB45309)),
                            context.teksNada(const Color(0xFF065F46)),
                          ];
                          return SizedBox(
                            width: 150,
                            child: PuffyCard(
                              color: tone[0],
                              borderColor: tone[1],
                              shadowColor: tone[2],
                              radius: 24,
                              padding: const EdgeInsets.all(12),
                              onTap: () => Navigator.push(
                                ctx,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      StudentClassDetailScreen(classId: c.id),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  KuisinIconBox(
                                    iconKey:
                                        KuisinIcons.resolve(c.icon, 'users'),
                                    size: 40,
                                    radius: 14,
                                    bg: context.warna.permukaan,
                                    fg: fgs[i % fgs.length],
                                  ),
                                  const Gap(6),
                                  Text(
                                    c.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      height: 1.3,
                                      color: context.warna.teks,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    n > 0 ? '$n kuis tersedia' : 'Belum ada kuis',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: fgs[i % fgs.length],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),
          const Gap(12),

          // Riwayat Hasil
          Builder(builder: (context) {
            final recent = (attemptsAsync.value ?? [])
                .where((a) => a.status != AttemptStatus.inProgress)
                .take(2)
                .toList();
            if (recent.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SectionHeader(
                  title: 'Riwayat Hasil',
                  action: 'Lihat semua',
                  onAction: () => widget.onGoTab(2),
                ),
                const Gap(10),
                for (final a in recent) ...[
                  _RecentAttemptRow(
                    attempt: a,
                    onTap: () =>
                        context.push('/student/attempts/${a.id}/result'),
                  ),
                  const Gap(10),
                ],
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        if (action != null)
          GestureDetector(
            onTap: onAction,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                action!,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: context.warna.aksenTeks,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _QuizRow extends StatelessWidget {
  const _QuizRow({
    required this.quiz,
    required this.index,
    required this.onOpen,
  });
  final Quiz quiz;
  final int index;
  final VoidCallback onOpen;

  // pindah_warna: lewati
  static const _tiles = [
    [Color(0xFFFFEBDC), Color(0xFFD95200)],
    [Color(0xFFD1FAE5), Color(0xFF065F46)],
    [Color(0xFFFFF3CD), Color(0xFFB45309)],
  ];
  // pindah_warna: selesai

  @override
  Widget build(BuildContext context) {
    final mentah = _tiles[index % _tiles.length];
    final t = [context.latarNada(mentah[0]), context.teksNada(mentah[1])];
    final meta =
        '${quiz.questionCount} soal \u00b7 ${quiz.hasTimeLimit ? '${quiz.timeLimitMinutes} menit' : 'tanpa batas waktu'}';
    return PuffyCard(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      onTap: onOpen,
      child: Row(
        children: [
          KuisinIconBox(
            iconKey: KuisinIcons.resolve(
                quiz.icon, KuisinIcons.guessFromName(quiz.title)),
            bg: t[0],
            fg: t[1],
          ),
          const Gap(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  quiz.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w800),
                ),
                Text(
                  meta,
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
          const Gap(8),
          SizedBox(
            width: 96,
            child: Button3D(
              label: 'Kerjakan',
              height: 40,
              radius: 14,
              fontSize: 13,
              onPressed: onOpen,
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentAttemptRow extends StatelessWidget {
  const _RecentAttemptRow({required this.attempt, required this.onTap});
  final QuizAttempt attempt;
  final VoidCallback onTap;

  static const _bulan = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
  ];

  @override
  Widget build(BuildContext context) {
    final isGraded = attempt.status == AttemptStatus.graded;
    final isPending = attempt.status == AttemptStatus.pendingGrading;
    final bg = isGraded
        ? context.latarNada(const Color(0xFFD1FAE5))
        : isPending
            ? context.latarNada(const Color(0xFFFEF3C7))
            : context.latarNada(AppColors.statusExpiredBg);
    final fg = isGraded
        ? context.teksNada(const Color(0xFF0B8A5F))
        : isPending
            ? context.teksNada(const Color(0xFFD97706))
            : context.teksNada(AppColors.statusExpired);
    final d = attempt.startedAt;
    final pct = attempt.scorePercentage;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: context.warna.permukaan,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: context.latarNada(const Color(0xFFF3E8DD)), width: 1.5),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    attempt.quizTitle ?? 'Kuis',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '${d.day} ${_bulan[d.month - 1]} ${d.year}',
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
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                attempt.status.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ),
            if (isGraded && pct != null) ...[
              const Gap(10),
              SizedBox(
                width: 34,
                child: Text(
                  '${pct.round()}',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.title,
    required this.subtitle,
    this.action,
    this.bottomSpace = 20,
  });

  final String title;
  final String subtitle;
  final Widget? action;

  /// Ruang kosong di bawah isi hero (diperbesar bila ada kartu yang menumpuk).
  final double bottomSpace;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
          20, MediaQuery.viewPaddingOf(context).top + 16, 12, bottomSpace),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFF8A1F), Color(0xFFFF5500)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const Gap(4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    height: 1.3,
                  ),
                ),
                if (action != null) ...[const Gap(14), action!],
              ],
            ),
          ),
          const Gap(8),
          const Bob(child: KikoView(size: 96, mood: KikoMood.senang)),
        ],
      ),
    );
  }
}

class _ClassesTab extends ConsumerWidget {
  const _ClassesTab({required this.onJoinClass});

  final VoidCallback onJoinClass;

  /// Warna kartu kelas ke-[i] untuk mode yang aktif: [latar, tepi, bayangan].
  static List<Color> nada(BuildContext context, int i) {
    final t = _tones[i % _tones.length];
    return [context.latarNada(t[0]), context.tepiNada(t[1]), context.tepiNada(t[2])];
  }

  // pindah_warna: lewati
  static const _tones = [
    [Color(0xFFFFEBDC), Color(0xFFFFD2AE), Color(0xFFFFC79B)],
    [Color(0xFFFFF3CD), Color(0xFFFFE08A), Color(0xFFFFD35A)],
    [Color(0xFFD1FAE5), Color(0xFFA7F0CC), Color(0xFF86E6B8)],
  ];
  // pindah_warna: selesai

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final classesAsync = ref.watch(studentJoinedClassesProvider);
    final quizzes = ref.watch(studentAvailableQuizzesProvider).value ?? [];

    return Column(
      children: [
        _Hero(
          title: 'Kelasku',
          subtitle: classesAsync.maybeWhen(
            data: (c) => '${c.length} kelas yang kamu ikuti',
            orElse: () => 'Kelas yang kamu ikuti',
          ),
          action: SizedBox(
            width: 170,
            child: Button3D(
              label: 'Gabung Kelas',
              icon: Icons.add_rounded,
              height: 44,
              radius: 16,
              fontSize: 14,
              color: context.warna.permukaan,
              shadowColor: context.warna.tepiAksen,
              textColor: context.warna.aksenTeks,
              onPressed: onJoinClass,
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(studentJoinedClassesProvider);
              ref.invalidate(studentAvailableQuizzesProvider);
            },
            child: classesAsync.when(
              data: (classes) {
                if (classes.isEmpty) {
                  return ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      EmptyStateWidget(
                        icon: Icons.school_outlined,
                        title: 'Belum bergabung ke kelas',
                        subtitle:
                            'Tekan "Gabung Kelas" dan masukkan kode dari gurumu',
                      ),
                    ],
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: classes.length,
                  separatorBuilder: (_, __) => const Gap(14),
                  itemBuilder: (ctx, i) {
                    final c = classes[i];
                    final tone = nada(context, i);
                    final n = quizzes
                        .where((q) => q.assignedClassIds.contains(c.id))
                        .length;
                    return FadeUp(
                      delay: Duration(milliseconds: 60 * (i > 6 ? 6 : i)),
                      child: PuffyCard(
                        color: tone[0],
                        borderColor: tone[1],
                        shadowColor: tone[2],
                        radius: 26,
                        padding: const EdgeInsets.all(14),
                        onTap: () => Navigator.push(
                          ctx,
                          MaterialPageRoute(
                            builder: (_) =>
                                StudentClassDetailScreen(classId: c.id),
                          ),
                        ),
                        child: Row(
                          children: [
                            KuisinIconBox(
                              iconKey: KuisinIcons.resolve(c.icon, 'users'),
                              size: 56,
                              radius: 18,
                              bg: context.warna.permukaan,
                            ),
                            const Gap(12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    c.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                      color: context.warna.teks,
                                    ),
                                  ),
                                  const Gap(3),
                                  Text(
                                    'Wali Kelas: ${c.teacherName ?? 'Guru'}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: context.warna.teksKedua,
                                    ),
                                  ),
                                  const Gap(8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: n > 0
                                          ? AppColors.primary
                                          : context.warna.permukaan,
                                      borderRadius:
                                          BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      n > 0
                                          ? '$n kuis tersedia'
                                          : 'Belum ada kuis',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: n > 0
                                            ? Colors.white
                                            : context.warna.teksKedua,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            AppIcon(Icons.chevron_right_rounded,
                                color: context.warna.teksKedua),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const SkeletonList(label: 'Memuat kelas'),
              error: (err, _) => ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  ErrorState.from(
                    err,
                    title: isNetworkError(err) ? null : 'Gagal memuat kelas',
                    onRetry: () async {
                      ref.invalidate(studentJoinedClassesProvider);
                      try {
                        await ref.read(studentJoinedClassesProvider.future);
                      } catch (_) {}
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AttemptsHistoryTab extends ConsumerStatefulWidget {
  const _AttemptsHistoryTab();

  @override
  ConsumerState<_AttemptsHistoryTab> createState() =>
      _AttemptsHistoryTabState();
}

class _AttemptsHistoryTabState extends ConsumerState<_AttemptsHistoryTab> {
  AttemptStatus? _filter;

  Widget _summaryTile(String value, String label, Color bg, Color border,
      Color shadow, Color fg) {
    return Expanded(
      child: PopIn(
        child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: border, width: 2),
          boxShadow: [BoxShadow(color: shadow, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value,
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w900, color: fg)),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w700, color: fg)),
          ],
        ),
      ),
      ),
    );
  }

  Widget _filterChip(String label, AttemptStatus? value) {
    final on = _filter == value;
    return GestureDetector(
      onTap: () => setState(() => _filter = value),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? AppColors.primary : context.warna.permukaan,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
              color: on ? context.warna.aksenTeks : context.warna.tepi,
              width: 2),
          boxShadow: [
            BoxShadow(
                color: on ? const Color(0xFFC24A00) : context.warna.bayanganKartu,
                offset: const Offset(0, 3)),
          ],
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: on ? Colors.white : context.warna.teks)),
      ),
    );
  }

  Widget _header(List<dynamic> all) {
    final graded = all.where((a) => a.status == AttemptStatus.graded);
    final scores = graded
        .map((a) => a.scorePercentage as double?)
        .whereType<double>()
        .toList();
    final avg = scores.isEmpty
        ? '-'
        : '${(scores.reduce((a, b) => a + b) / scores.length).round()}';
    final pending =
        all.where((a) => a.status == AttemptStatus.pendingGrading).length;
    final finished =
        all.where((a) => a.status != AttemptStatus.inProgress).length;

    // Hero dibuat cukup tinggi agar teks + Kiko tidak tertimpa kartu ringkasan.
    final heroH = MediaQuery.viewPaddingOf(context).top + 196;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: heroH + 40,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: heroH,
                child: const _Hero(
                  title: 'Riwayat',
                  subtitle: 'Semua hasil kuis yang pernah kamu kerjakan.',
                  bottomSpace: 56,
                ),
              ),
              Positioned(
                top: heroH - 40,
                left: 20,
                right: 20,
                height: 74,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _summaryTile('$finished', 'Percobaan',
                        context.warna.aksenLembut, context.warna.tepiAksen,
                        context.tepiNada(const Color(0xFFFFC79B)), context.teksNada(const Color(0xFF4A1C00))),
                    const Gap(10),
                    _summaryTile(avg, 'Rata-rata', context.latarNada(const Color(0xFFD1FAE5)),
                        context.tepiNada(const Color(0xFFA7F0CC)), context.tepiNada(const Color(0xFF86E6B8)),
                        context.teksNada(const Color(0xFF065F46))),
                    const Gap(10),
                    _summaryTile('$pending', 'Menunggu nilai',
                        context.latarNada(const Color(0xFFFFF3CD)), context.tepiNada(const Color(0xFFFFE08A)),
                        context.tepiNada(const Color(0xFFFFD35A)), context.teksNada(const Color(0xFF4A3200))),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 0, 22),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              children: [
                _filterChip('Semua', null),
                const Gap(10),
                _filterChip('Selesai Dinilai', AttemptStatus.graded),
                const Gap(10),
                _filterChip('Menunggu Penilaian', AttemptStatus.pendingGrading),
                const Gap(10),
                _filterChip('Kedaluwarsa', AttemptStatus.expired),
                const Gap(20),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final attemptsAsync = ref.watch(studentAttemptsHistoryProvider);
    final classesAsync = ref.watch(studentJoinedClassesProvider);

    return _buildList(attemptsAsync, classesAsync);
  }

  Widget _withHero(Widget body) => Column(
        children: [
          const _Hero(
            title: 'Riwayat',
            subtitle: 'Semua hasil kuis yang pernah kamu kerjakan.',
          ),
          Expanded(child: body),
        ],
      );

  Widget _buildList(AsyncValue<List<QuizAttempt>> attemptsAsync,
      AsyncValue<List<ClassRoom>> classesAsync) {
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(studentAttemptsHistoryProvider);
        ref.invalidate(studentJoinedClassesProvider);
      },
      child: attemptsAsync.when(
        data: (attempts) {
          if (attempts.isEmpty) {
            return _withHero(const EmptyStateWidget(
              icon: Icons.assignment_turned_in_outlined,
              title: 'Belum ada riwayat kuis',
              subtitle: 'Kuis yang sudah kamu selesaikan akan muncul nilainya di sini',
            ));
          }

          final classes = classesAsync.value ?? [];
          final Map<String?, List<dynamic>> grouped = {};
          final shown = _filter == null
              ? attempts
              : attempts.where((a) => a.status == _filter).toList();

          if (shown.isEmpty) {
            return ListView(
              padding: EdgeInsets.zero,
              children: [
                _header(attempts),
                Center(
                  child: Text(
                    'Belum ada kuis dengan status ini.',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: context.warna.teksKedua,
                    ),
                  ),
                ),
              ],
            );
          }

          for (final attempt in shown) {
            if (attempt.assignedClassIds.isEmpty) {
              grouped.putIfAbsent(null, () => []).add(attempt);
            } else {
              for (final cid in attempt.assignedClassIds) {
                grouped.putIfAbsent(cid, () => []).add(attempt);
              }
            }
          }

          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 20),
            itemCount: grouped.keys.length + 1,
            itemBuilder: (ctx, idx) {
              if (idx == 0) return _header(attempts);
              final i = idx - 1;
              final classId = grouped.keys.elementAt(i);
              final classAttempts = grouped[classId]!;
              final classRoom = classes.where((c) => c.id == classId).firstOrNull;

              final title = classRoom?.name ?? 'Umum (Tanpa Kelas)';
              // Menampilkan Guru Kelas dan Guru Mapel dengan rapi
              final Map<String, List<dynamic>> subjectGrouped = {};
              
              for (final att in classAttempts) {
                final sName = (att as dynamic).subjectName ?? 'Materi Umum';
                subjectGrouped.putIfAbsent(sName, () => []).add(att);
              }

              return Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: context.warna.aksenLembut,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.primary.withAlpha(50), width: 2),
                      ),
                      child: Row(
                        children: [
                          AppIcon(classId == null ? Icons.public_rounded : Icons.school_rounded, color: context.warna.aksenTeks),
                          const Gap(8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: context.warna.aksenTeks),
                                ),
                                if (classRoom?.teacherName != null)
                                  Text(
                                    'Wali Kelas: ${classRoom!.teacherName}',
                                    style: TextStyle(fontSize: 12, color: context.warna.aksenTeks),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Gap(12),
                    ...subjectGrouped.keys.map((subjectName) {
                      final subjectAttempts = subjectGrouped[subjectName]!;
                      
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                            child: Row(
                              children: [
                                const AppIcon(Icons.book_rounded, size: 16, color: AppColors.secondary),
                                const Gap(6),
                                Expanded(
                                  child: Text(
                                    subjectName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.secondaryDark),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ...subjectAttempts.map((attempt) {
                            final isGraded = attempt.status == AttemptStatus.graded;
                            final isPending = attempt.status == AttemptStatus.pendingGrading;

                            final double? pct =
                                attempt.scorePercentage as double?;
                            final tileBg = isGraded
                                ? ((pct ?? 0) >= 75
                                    ? context.warna.suksesLembut
                                    : context.latarNada(AppColors.warningContainer))
                                : isPending
                                    ? context.latarNada(AppColors.secondaryContainer)
                                    : context.latarNada(AppColors.statusExpiredBg);
                            final tileFg = isGraded
                                ? ((pct ?? 0) >= 75
                                    ? context.teksNada(const Color(0xFF065F46))
                                    : context.teksNada(const Color(0xFF92400E)))
                                : isPending
                                    ? context.teksNada(const Color(0xFFB45309))
                                    : context.teksNada(AppColors.statusExpired);
                            final dt = attempt.startedAt as DateTime;

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: PuffyCard(
                                radius: 24,
                                padding: const EdgeInsets.all(16),
                                onTap: () => context
                                    .push('/student/attempts/${attempt.id}/result'),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 56,
                                      height: 56,
                                      decoration: BoxDecoration(
                                        color: tileBg,
                                        borderRadius: BorderRadius.circular(18),
                                      ),
                                      alignment: Alignment.center,
                                      child: isGraded
                                          ? Text(
                                              pct == null
                                                  ? '-'
                                                  : '${pct.round()}',
                                              style: TextStyle(
                                                fontSize: 22,
                                                fontWeight: FontWeight.w900,
                                                color: tileFg,
                                              ),
                                            )
                                          : AppIcon(
                                              isPending
                                                  ? Icons.hourglass_top_rounded
                                                  : Icons.timer_off_outlined,
                                              color: tileFg,
                                              size: 26,
                                            ),
                                    ),
                                    const Gap(14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            attempt.quizTitle ?? 'Kuis',
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const Gap(3),
                                          Text(
                                            'Percobaan ke-${attempt.attemptNumber} \u00b7 ${dt.day}/${dt.month}/${dt.year}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: context.warna.teksKedua,
                                            ),
                                          ),
                                          const Gap(8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: tileBg,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              attempt.status.label as String,
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                                color: tileFg,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    AppIcon(
                                      Icons.chevron_right_rounded,
                                      color: context.warna.teksKedua,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      );
                    }),
                  ],
                ),
              );
            },
          );
        },
        loading: () => _withHero(const FullLoading(
          title: 'Sebentar ya...',
          subtitle: 'Sedang mengambil riwayatmu.',
        )),
        error: (err, _) => _withHero(ListView(
          padding: const EdgeInsets.all(20),
          children: [
            ErrorState.from(
              err,
              title: isNetworkError(err) ? null : 'Gagal memuat riwayat',
              onRetry: () async {
                ref.invalidate(studentAttemptsHistoryProvider);
                try {
                  await ref.read(studentAttemptsHistoryProvider.future);
                } catch (_) {}
              },
            ),
          ],
        )),
      ),
    );
  }
}
