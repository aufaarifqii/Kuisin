import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/app_enums.dart';
import '../../presentation/auth/login_screen.dart';
import '../../presentation/auth/register_screen.dart';
import '../../presentation/auth/reset_password_screen.dart';
import '../../presentation/teacher/dashboard/teacher_dashboard_screen.dart';
import '../../presentation/student/dashboard/student_dashboard_screen.dart';
import '../../presentation/shared/widgets/splash_screen.dart';
import '../../presentation/teacher/quiz_management/teacher_quiz_list_screen.dart';
import '../../presentation/teacher/quiz_management/create_quiz_screen.dart';
import '../../presentation/teacher/quiz_management/edit_quiz_screen.dart';
import '../../presentation/teacher/question_management/question_list_screen.dart';
import '../../presentation/teacher/class_management/teacher_class_list_screen.dart';
import '../../presentation/teacher/class_management/create_class_screen.dart';
import '../../presentation/teacher/grading/grading_list_screen.dart';
import '../../presentation/teacher/grading/essay_grading_screen.dart';
import '../../presentation/teacher/analytics/quiz_analytics_screen.dart';
import '../../presentation/teacher/rekap/rekap_screen.dart';
import '../../presentation/student/dashboard/available_quizzes_screen.dart';
import '../../presentation/student/quiz_taking/quiz_taking_screen.dart';
import '../../presentation/student/results/attempt_result_screen.dart';

// ─── Route Paths ──────────────────────────────────────────────
abstract class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String resetPassword = '/reset-password';

  // Teacher
  static const String teacherDashboard = '/teacher';
  static const String teacherQuizzes = '/teacher/quizzes';
  static const String teacherCreateQuiz = '/teacher/quizzes/create';
  static const String teacherEditQuiz = '/teacher/quizzes/:quizId/edit';
  static const String teacherQuizQuestions =
      '/teacher/quizzes/:quizId/questions';
  static const String teacherClasses = '/teacher/classes';
  static const String teacherCreateClass = '/teacher/classes/create';
  static const String teacherGrading = '/teacher/grading';
  static const String teacherRekap = '/teacher/rekap';
  static const String teacherGradeEssay =
      '/teacher/grading/:attemptId/essay/:answerId';
  static const String teacherAnalytics = '/teacher/quizzes/:quizId/analytics';

  // Student
  static const String studentDashboard = '/student';
  static const String studentAvailableQuizzes = '/student/quizzes';
  static const String studentQuizTaking = '/student/attempts/:attemptId';
  static const String studentAttemptResult =
      '/student/attempts/:attemptId/result';
}

// ─── Router Provider ─────────────────────────────────────────
final appRouterProvider = Provider<GoRouter>((ref) {
  return _buildRouter();
});

/// True setelah pengguna membuka link reset kata sandi dari email, sampai
/// sandi baru tersimpan atau ia keluar. Selama itu semua rute diarahkan ke
/// [AppRoutes.resetPassword].
bool passwordRecoveryPending = false;

class _SupabaseAuthListenable extends ChangeNotifier {
  _SupabaseAuthListenable(SupabaseClient supabase) {
    supabase.auth.onAuthStateChange.listen((data) {
      switch (data.event) {
        case AuthChangeEvent.passwordRecovery:
          passwordRecoveryPending = true;
        case AuthChangeEvent.signedOut:
          passwordRecoveryPending = false;
          _clearRoleCache();
        default:
          break;
      }
      notifyListeners();
    });
  }
}

GoRouter _buildRouter() {
  final supabase = Supabase.instance.client;

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: _SupabaseAuthListenable(supabase),
    debugLogDiagnostics: false,
    redirect: (context, state) async {
      final session = supabase.auth.currentSession;
      final isLoggedIn = session != null;
      final location = state.matchedLocation;
      final isOnAuth =
          location == AppRoutes.login || location == AppRoutes.register;
      final isOnReset = location == AppRoutes.resetPassword;

      // Sesi dari link reset kata sandi: wajib buat sandi baru dulu.
      if (isLoggedIn && passwordRecoveryPending) {
        return isOnReset ? null : AppRoutes.resetPassword;
      }

      // Biarkan splash menangani redirect awal
      if (location == AppRoutes.splash) return null;

      if (!isLoggedIn) {
        return isOnAuth ? null : AppRoutes.login;
      }

      // Sudah login tapi masih di halaman auth / reset
      if (isOnAuth || isOnReset) {
        return await getRoleBasedRoute(supabase);
      }

      // Siswa tidak boleh membuka halaman guru, begitu juga sebaliknya.
      final isTeacherArea = location.startsWith(AppRoutes.teacherDashboard);
      final isStudentArea = location.startsWith(AppRoutes.studentDashboard);
      if (isTeacherArea || isStudentArea) {
        final home = await getRoleBasedRoute(supabase);
        // Peran gagal dibaca (mis. sinyal buruk): jangan usir pengguna ke
        // halaman yang salah hanya karena tebakan bawaan "siswa".
        if (_cachedRoleUserId != session.user.id) return null;
        if (isTeacherArea && home != AppRoutes.teacherDashboard) return home;
        if (isStudentArea && home != AppRoutes.studentDashboard) return home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (_, __) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        builder: (_, __) => const ResetPasswordScreen(),
      ),

      // ── Teacher Routes ──────────────────────────────────────
      GoRoute(
        path: AppRoutes.teacherDashboard,
        builder: (_, __) => const TeacherDashboardScreen(),
        routes: [
          GoRoute(
            path: 'quizzes',
            builder: (_, __) => const TeacherQuizListScreen(),
            routes: [
              GoRoute(
                path: 'create',
                builder: (_, __) => const CreateQuizScreen(),
              ),
              GoRoute(
                path: ':quizId/edit',
                builder: (_, state) => EditQuizScreen(
                  quizId: state.pathParameters['quizId']!,
                ),
              ),
              GoRoute(
                path: ':quizId/questions',
                builder: (_, state) => QuestionListScreen(
                  quizId: state.pathParameters['quizId']!,
                ),
              ),
              GoRoute(
                path: ':quizId/analytics',
                builder: (_, state) => QuizAnalyticsScreen(
                  quizId: state.pathParameters['quizId']!,
                ),
              ),
            ],
          ),
          GoRoute(
            path: 'classes',
            builder: (_, __) => const TeacherClassListScreen(),
            routes: [
              GoRoute(
                path: 'create',
                builder: (_, __) => const CreateClassScreen(),
              ),
            ],
          ),
          GoRoute(
            path: 'rekap',
            builder: (_, __) => const RekapScreen(),
          ),
          GoRoute(
            path: 'grading',
            builder: (_, __) => const GradingListScreen(),
            routes: [
              GoRoute(
                path: ':attemptId/essay/:answerId',
                builder: (_, state) => EssayGradingScreen(
                  attemptId: state.pathParameters['attemptId']!,
                  answerId: state.pathParameters['answerId']!,
                ),
              ),
            ],
          ),
        ],
      ),

      // ── Student Routes ──────────────────────────────────────
      GoRoute(
        path: AppRoutes.studentDashboard,
        builder: (_, __) => const StudentDashboardScreen(),
        routes: [
          GoRoute(
            path: 'quizzes',
            builder: (_, __) => const AvailableQuizzesScreen(),
          ),
          GoRoute(
            path: 'attempts/:attemptId',
            builder: (_, state) => QuizTakingScreen(
              attemptId: state.pathParameters['attemptId']!,
            ),
          ),
          GoRoute(
            path: 'attempts/:attemptId/result',
            builder: (_, state) => AttemptResultScreen(
              attemptId: state.pathParameters['attemptId']!,
            ),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => _ErrorScreen(error: state.error),
  );
}

// Peran dibaca sekali per pengguna, karena redirect memanggil
// getRoleBasedRoute di setiap navigasi. Hanya hasil yang benar-benar terbaca
// dari tabel profiles yang disimpan, bukan tebakan saat jaringan gagal.
String? _cachedRoleUserId;
String? _cachedRoleRoute;

void _clearRoleCache() {
  _cachedRoleUserId = null;
  _cachedRoleRoute = null;
}

Future<String> getRoleBasedRoute(SupabaseClient supabase) async {
  try {
    final user = supabase.auth.currentUser;
    if (user == null) return AppRoutes.login;
    if (_cachedRoleUserId == user.id && _cachedRoleRoute != null) {
      return _cachedRoleRoute!;
    }

    final profileResp = await supabase
        .from('profiles')
        .select('role')
        .eq('id', user.id)
        .maybeSingle();

    if (profileResp != null) {
      final roleStr = profileResp['role'] as String?;
      if (roleStr != null) {
        final role = UserRole.fromString(roleStr);
        _cachedRoleUserId = user.id;
        _cachedRoleRoute = role.isTeacher
            ? AppRoutes.teacherDashboard
            : AppRoutes.studentDashboard;
        return _cachedRoleRoute!;
      }
    }

    // Jika profil belum ada di tabel profiles, buat profil default (student)
    final fullName = (user.userMetadata?['full_name'] as String?) ??
        user.email?.split('@').first ??
        'Pengguna Baru';

    await supabase.from('profiles').upsert({
      'id': user.id,
      'full_name': fullName,
      'role': UserRole.student.value,
    });

    return AppRoutes.studentDashboard;
  } catch (e) {
    debugPrint('Error determining role-based route: $e');
    // Jika user punya sesi aktif, default ke studentDashboard (bukan kembali ke login)
    if (supabase.auth.currentSession != null) {
      return AppRoutes.studentDashboard;
    }
    return AppRoutes.login;
  }
}

class _ErrorScreen extends StatelessWidget {
  const _ErrorScreen({required this.error});
  final Exception? error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              'Halaman tidak ditemukan',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => context.go(AppRoutes.splash),
              child: const Text('Kembali ke awal'),
            ),
          ],
        ),
      ),
    );
  }
}
