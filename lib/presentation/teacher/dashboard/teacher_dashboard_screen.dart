import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/router/app_router.dart';
import '../../shared/widgets/kiko_view.dart';
import '../../shared/widgets/akun_sheet.dart';
import '../../shared/widgets/motion.dart';
import '../../shared/widgets/puffy_card.dart';
import '../class_management/class_providers.dart';
import '../class_management/teacher_class_list_screen.dart';
import '../grading/grading_list_screen.dart';
import '../grading/grading_providers.dart';
import '../quiz_management/quiz_providers.dart';
import '../quiz_management/teacher_quiz_list_screen.dart';
import '../rekap/rekap_screen.dart';
import '../../shared/widgets/app_icon.dart';
import '../../../core/theme/warna_kuisin.dart';

class TeacherDashboardScreen extends ConsumerStatefulWidget {
  const TeacherDashboardScreen({super.key});

  @override
  ConsumerState<TeacherDashboardScreen> createState() =>
      _TeacherDashboardScreenState();
}

class _TeacherDashboardScreenState
    extends ConsumerState<TeacherDashboardScreen> {
  int _selectedIndex = 0;
  String _teacherName = '';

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
          .select('full_name')
          .eq('id', user.id)
          .maybeSingle();

      final name = data?['full_name'] as String? ??
          (user.userMetadata?['full_name'] as String?) ??
          'Guru';

      if (mounted) setState(() => _teacherName = name);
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
    final pendingCount = ref.watch(pendingGradingAttemptsProvider).maybeWhen(
          data: (list) => list.length,
          orElse: () => 0,
        );
    final tabs = [
      _DashboardTab(
        teacherName: _teacherName,
        onLogout: _logout,
        onRefreshProfile: _loadProfile,
        onSwitchTab: (idx) => setState(() => _selectedIndex = idx),
      ),
      const TeacherQuizListScreen(),
      const TeacherClassListScreen(),
      const GradingListScreen(),
      const RekapScreen(),
    ];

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
        body: IndexedStack(
          index: _selectedIndex,
          children: tabs,
        ),
        bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
        destinations: [
          const NavigationDestination(
            icon: AppIcon(Icons.dashboard_outlined),
            selectedIcon: AppIcon(Icons.dashboard),
            label: 'Dashboard',
          ),
          const NavigationDestination(
            icon: AppIcon(Icons.quiz_outlined),
            selectedIcon: AppIcon(Icons.quiz),
            label: 'Kuis',
          ),
          const NavigationDestination(
            icon: AppIcon(Icons.class_outlined),
            selectedIcon: AppIcon(Icons.class_),
            label: 'Kelas',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: pendingCount > 0,
              label: Text('$pendingCount'),
              child: const AppIcon(Icons.grading_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: pendingCount > 0,
              label: Text('$pendingCount'),
              child: const AppIcon(Icons.grading),
            ),
            label: 'Penilaian',
          ),
          const NavigationDestination(
            icon: AppIcon(Icons.table_chart_outlined),
            selectedIcon: AppIcon(Icons.table_chart),
            label: 'Rekap',
          ),
        ],
      ),
    ),
  );
  }
}

// ── Tab: Dashboard Overview ───────────────────────────────────
class _DashboardTab extends ConsumerWidget {
  const _DashboardTab({
    required this.teacherName,
    required this.onLogout,
    required this.onRefreshProfile,
    required this.onSwitchTab,
  });

  final String teacherName;
  final VoidCallback onLogout;
  final Future<void> Function() onRefreshProfile;
  final ValueChanged<int> onSwitchTab;

  static const _days = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];
  static const _months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  Widget _buildHero(
    BuildContext context, {
    required double topInset,
    required String dateText,
    required String displayName,
    required int pending,
  }) {
    const heroHeight = 208.0;
    return Container(
                  height: heroHeight + topInset,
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
                          width: 200,
                          height: 200,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0x1FFFFFFF),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 20,
                        top: topInset + 18,
                        width: 230,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              dateText,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                            const Gap(2),
                            Text(
                              'Halo,\n$displayName!',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                height: 1.2,
                              ),
                            ),
                            const Gap(4),
                            Text(
                              pending > 0
                                  ? '$pending esai menunggu penilaianmu.'
                                  : 'Semua esai sudah dinilai.',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Positioned(
                        right: 6,
                        bottom: 6,
                        child: KikoView(mood: KikoMood.semangat, size: 112),
                      ),
                      Positioned(
                        right: 16,
                        top: topInset + 14,
                        child: Semantics(
                          button: true,
                          label: 'Akun saya',
                          child: GestureDetector(
                            onTap: () => tampilkanAkun(
                              context,
                              nama: teacherName,
                              onKeluar: onLogout,
                              onNamaBerubah: onRefreshProfile,
                            ),
                            child: Container(
                              height: 36,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                color: const Color(0x38FFFFFF),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                    color: const Color(0x66FFFFFF), width: 1.5),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AppIcon(Icons.person_outline_rounded,
                                      size: 16, color: Colors.white),
                                  Gap(6),
                                  Text(
                                    'Akun',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quizzesAsync = ref.watch(teacherQuizzesProvider);
    final classesAsync = ref.watch(teacherClassesProvider);
    final pendingAsync = ref.watch(pendingGradingAttemptsProvider);
    final topInset = MediaQuery.viewPaddingOf(context).top;
    final now = DateTime.now();
    final dateText =
        '${_days[now.weekday - 1]}, ${now.day} ${_months[now.month - 1]} ${now.year}';
    final pending = pendingAsync.maybeWhen(data: (l) => l.length, orElse: () => 0);
    final displayName = teacherName.isNotEmpty ? teacherName : 'Bapak/Ibu Guru';
    const heroHeight = 208.0;

    return Scaffold(
      backgroundColor: context.warna.latar,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(teacherQuizzesProvider);
          ref.invalidate(teacherClassesProvider);
          ref.invalidate(pendingGradingAttemptsProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Hero
              SizedBox(
                height: heroHeight + topInset - 26,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      height: heroHeight + topInset,
                      child: _buildHero(
                        context,
                        topInset: topInset,
                        dateText: dateText,
                        displayName: displayName,
                        pending: pending,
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
                    // Prioritas: perlu nilai
                    FadeUp(
                      child: PuffyCard(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      onTap: () => onSwitchTab(3),
                      child: Row(
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: context.warna.aksenLembut,
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: AppColors.primary, width: 5),
                            ),
                            child: Text(
                              '$pending',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const Gap(14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Perlu Nilai',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  'Ketuk untuk menilai jawaban esai siswa.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: context.warna.teksKedua,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0xFFC24A00),
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const AppIcon(Icons.chevron_right_rounded,
                                color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    ),
                    const Gap(18),

                    // Statistik
                    Row(
                      children: [
                        Expanded(
                          child: PopIn(
 delay: const Duration(milliseconds: 120),
 child: _StatCard(
                            icon: Icons.menu_book_rounded,
                            label: 'Total Kuis',
                            value: quizzesAsync.maybeWhen(
                              data: (l) => '${l.length}',
                              orElse: () => '—',
                            ),
                            bg: context.warna.aksenLembut,
                            fg: context.teksNada(AppColors.onPrimaryContainer),
                            iconColor: context.warna.aksenTeks,
                            onTap: () => onSwitchTab(1),
                          )
 ),
                        ),
                        const Gap(10),
                        Expanded(
                          child: PopIn(
 delay: const Duration(milliseconds: 210),
 child: _StatCard(
                            icon: Icons.groups_rounded,
                            label: 'Total Kelas',
                            value: classesAsync.maybeWhen(
                              data: (l) => '${l.length}',
                              orElse: () => '—',
                            ),
                            bg: context.latarNada(AppColors.secondaryContainer),
                            fg: context.teksNada(AppColors.onSecondaryContainer),
                            iconColor: context.teksNada(const Color(0xFF92400E)),
                            onTap: () => onSwitchTab(2),
                          )
 ),
                        ),
                        const Gap(10),
                        Expanded(
                          child: PopIn(
 delay: const Duration(milliseconds: 300),
 child: _StatCard(
                            icon: Icons.groups_outlined,
                            label: 'Siswa',
                            value: classesAsync.maybeWhen(
                              data: (l) =>
                                  '${l.fold<int>(0, (sum, c) => sum + c.studentCount)}',
                              orElse: () => '—',
                            ),
                            bg: context.warna.suksesLembut,
                            fg: context.teksNada(const Color(0xFF065F46)),
                            iconColor: context.teksNada(const Color(0xFF065F46)),
                            onTap: () => onSwitchTab(2),
                          )
 ),
                        ),
                      ],
                    ),
                    const Gap(18),

                    // Aksi cepat
                    IntrinsicHeight(
                      child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _ActionCard(
                            icon: Icons.add_rounded,
                            label: 'Buat Kuis Baru',
                            primary: true,
                            onTap: () =>
                                context.push(AppRoutes.teacherCreateQuiz),
                          ),
                        ),
                        const Gap(10),
                        Expanded(
                          child: _ActionCard(
                            icon: Icons.group_add_rounded,
                            label: 'Buat Kelas Baru',
                            onTap: () =>
                                context.push(AppRoutes.teacherCreateClass),
                          ),
                        ),
                        const Gap(10),
                        Expanded(
                          child: _ActionCard(
                            icon: Icons.key_rounded,
                            label: 'Gabung Kelas Mapel',
                            onTap: () =>
                                showTeacherJoinClassDialog(context, ref),
                          ),
                        ),
                      ],
                    ),
                    ),
                    const Gap(22),

                    // Kuis terbaru
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Kuis Terbaru',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => onSwitchTab(1),
                          child: Text(
                            'Semua Kuis',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: context.warna.aksenTeks,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Gap(12),
                    quizzesAsync.maybeWhen(
                      data: (list) {
                        if (list.isEmpty) {
                          return PuffyCard(
                            padding: EdgeInsets.all(18),
                            child: Text(
                              'Belum ada kuis. Buat kuis pertamamu!',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: context.warna.teksKedua,
                              ),
                            ),
                          );
                        }
                        final recent = list.take(3).toList();
                        return Column(
                          children: [
                            for (final q in recent) ...[
                              PuffyCard(
                                radius: 22,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 14),
                                onTap: () => onSwitchTab(1),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            q.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          const Gap(2),
                                          Text(
                                            '${q.questionCount} soal',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: context.warna.teksKedua,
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
                              const Gap(12),
                            ],
                          ],
                        );
                      },
                      orElse: () => const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.bg,
    required this.fg,
    required this.iconColor,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color bg;
  final Color fg;
  final Color iconColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return PuffyCard(
      color: bg,
      borderColor: context.warna.permukaan,
      shadowColor: Colors.black.withAlpha(18),
      radius: 22,
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIcon(icon, color: iconColor, size: 22),
          const Gap(4),
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: fg,
              height: 1.2,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(24);
    final fg = primary ? Colors.white : context.warna.teks;
    return Container(
      decoration: BoxDecoration(
        color: primary ? AppColors.primary : context.warna.permukaan,
        borderRadius: radius,
        border: primary
            ? null
            : Border.all(color: context.warna.tepi, width: 2),
        boxShadow: [
          BoxShadow(
            color: primary
                ? const Color(0xFFC24A00)
                : context.warna.bayanganKartu,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AppIcon(icon,
                    color: primary ? Colors.white : AppColors.primary,
                    size: 26),
                const Gap(6),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                    color: fg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
