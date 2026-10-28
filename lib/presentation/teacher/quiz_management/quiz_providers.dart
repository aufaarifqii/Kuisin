import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/app_enums.dart';
import '../../../data/datasources/quiz_remote_datasource.dart';
import '../../../data/repositories/quiz_repository_impl.dart';
import '../../../domain/entities/quiz.dart';
import '../../../domain/repositories/quiz_repository.dart';

final quizRemoteDataSourceProvider = Provider<QuizRemoteDataSource>((ref) {
  return QuizRemoteDataSourceImpl(Supabase.instance.client);
});

final quizRepositoryProvider = Provider<QuizRepository>((ref) {
  final remote = ref.watch(quizRemoteDataSourceProvider);
  return QuizRepositoryImpl(remote);
});

/// List of quizzes owned by current teacher
final teacherQuizzesProvider = FutureProvider.autoDispose<List<Quiz>>((ref) async {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) return [];
  final repo = ref.watch(quizRepositoryProvider);
  return await repo.getTeacherQuizzes(user.id);
});

/// Single Quiz Details Provider
final quizDetailProvider = FutureProvider.autoDispose.family<Quiz, String>((ref, quizId) async {
  final repo = ref.watch(quizRepositoryProvider);
  return await repo.getQuizById(quizId);
});

/// Assigned subjects for a quiz
final quizAssignedSubjectsProvider =
    FutureProvider.autoDispose.family<List<String>, String>((ref, quizId) async {
  final repo = ref.watch(quizRepositoryProvider);
  return await repo.getQuizAssignedSubjectIds(quizId);
});

/// Controller for Quiz actions (create, update, delete, change status)
class QuizController extends StateNotifier<AsyncValue<void>> {
  QuizController(this._repository, this._ref) : super(const AsyncValue.data(null));

  final QuizRepository _repository;
  final Ref _ref;

  Future<Quiz?> createQuiz({
    required String title,
    String? description,
    required QuizAccessMethod accessMethod,
    String? accessCode,
    int? timeLimitMinutes,
    int maxAttempts = 1,
    List<String>? targetSubjectIds,
    String? icon,
    QuizJenis? jenis,
    double? bobot,
  }) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) throw Exception('Pengguna belum login.');

    state = const AsyncValue.loading();
    try {
      final newQuiz = await _repository.createQuiz(
        title: title,
        description: description,
        ownerId: user.id,
        accessMethod: accessMethod,
        accessCode: accessCode,
        timeLimitMinutes: timeLimitMinutes,
        maxAttempts: maxAttempts,
        targetSubjectIds: targetSubjectIds,
        icon: icon,
        jenis: jenis,
        bobot: bobot,
      );
      state = const AsyncValue.data(null);
      _ref.invalidate(teacherQuizzesProvider);
      return newQuiz;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<Quiz?> updateQuiz({
    required String quizId,
    required String title,
    String? description,
    required QuizAccessMethod accessMethod,
    String? accessCode,
    int? timeLimitMinutes,
    required int maxAttempts,
    List<String>? targetSubjectIds,
    String? icon,
    QuizJenis? jenis,
    double? bobot,
  }) async {
    state = const AsyncValue.loading();
    try {
      final updated = await _repository.updateQuiz(
        quizId: quizId,
        title: title,
        description: description,
        accessMethod: accessMethod,
        accessCode: accessCode,
        timeLimitMinutes: timeLimitMinutes,
        maxAttempts: maxAttempts,
        targetSubjectIds: targetSubjectIds,
        icon: icon,
        jenis: jenis,
        bobot: bobot,
      );
      state = const AsyncValue.data(null);
      _ref.invalidate(teacherQuizzesProvider);
      _ref.invalidate(quizDetailProvider(quizId));
      _ref.invalidate(quizAssignedSubjectsProvider(quizId));
      return updated;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> updateStatus(String quizId, QuizStatus status) async {
    state = const AsyncValue.loading();
    try {
      await _repository.updateQuizStatus(quizId, status);
      state = const AsyncValue.data(null);
      _ref.invalidate(teacherQuizzesProvider);
      _ref.invalidate(quizDetailProvider(quizId));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> setTampilkanPembahasan(String quizId, bool tampil) async {
    state = const AsyncValue.loading();
    try {
      await _repository.setTampilkanPembahasan(quizId, tampil);
      state = const AsyncValue.data(null);
      _ref.invalidate(quizDetailProvider(quizId));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> deleteQuiz(String quizId) async {
    state = const AsyncValue.loading();
    try {
      await _repository.deleteQuiz(quizId);
      state = const AsyncValue.data(null);
      _ref.invalidate(teacherQuizzesProvider);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }
}

final quizControllerProvider =
    StateNotifierProvider<QuizController, AsyncValue<void>>((ref) {
  final repo = ref.watch(quizRepositoryProvider);
  return QuizController(repo, ref);
});
