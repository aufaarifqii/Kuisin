import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/datasources/student_quiz_remote_datasource.dart';
import '../../data/repositories/student_quiz_repository_impl.dart';
import '../../domain/entities/class_room.dart';
import '../../domain/entities/pembahasan.dart';
import '../../domain/entities/quiz.dart';
import '../../domain/entities/quiz_attempt.dart';
import '../../domain/repositories/student_quiz_repository.dart';

final studentQuizRemoteDataSourceProvider =
    Provider<StudentQuizRemoteDataSource>((ref) {
  return StudentQuizRemoteDataSourceImpl(Supabase.instance.client);
});

final studentQuizRepositoryProvider = Provider<StudentQuizRepository>((ref) {
  final remote = ref.watch(studentQuizRemoteDataSourceProvider);
  return StudentQuizRepositoryImpl(remote);
});

/// Available quizzes from classes the student is enrolled in
final studentAvailableQuizzesProvider =
    FutureProvider.autoDispose<List<Quiz>>((ref) async {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) return [];
  final repo = ref.watch(studentQuizRepositoryProvider);
  return await repo.getAvailableQuizzes(user.id);
});

/// Quizzes for a specific subject
final studentSubjectQuizzesProvider =
    FutureProvider.autoDispose.family<List<Quiz>, String>((ref, subjectId) async {
  final repo = ref.watch(studentQuizRepositoryProvider);
  return await repo.getQuizzesBySubject(subjectId);
});

/// Classes the student is enrolled in
final studentJoinedClassesProvider =
    FutureProvider.autoDispose<List<ClassRoom>>((ref) async {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) return [];
  final repo = ref.watch(studentQuizRepositoryProvider);
  return await repo.getJoinedClasses(user.id);
});

/// History of attempts by this student
final studentAttemptsHistoryProvider =
    FutureProvider.autoDispose<List<QuizAttempt>>((ref) async {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) return [];
  final repo = ref.watch(studentQuizRepositoryProvider);
  return await repo.getStudentAttempts(user.id);
});

/// Single Attempt details
final studentAttemptDetailProvider =
    FutureProvider.autoDispose.family<QuizAttempt, String>((ref, attemptId) async {
  final repo = ref.watch(studentQuizRepositoryProvider);
  return await repo.getAttempt(attemptId);
});

/// Pembahasan per soal untuk satu percobaan (kosong bila guru belum membuka).
final pembahasanPercobaanProvider = FutureProvider.autoDispose
    .family<PembahasanPercobaan, String>((ref, attemptId) async {
  final repo = ref.watch(studentQuizRepositoryProvider);
  return await repo.getPembahasan(attemptId);
});

/// Controller for student actions: Join Class, Start Attempt
class StudentController extends StateNotifier<AsyncValue<void>> {
  StudentController(this._repository, this._ref)
      : super(const AsyncValue.data(null));

  final StudentQuizRepository _repository;
  final Ref _ref;

  Future<ClassRoom?> joinClass(String joinCode) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) throw Exception('Pengguna belum login.');

    state = const AsyncValue.loading();
    try {
      final classRoom = await _repository.joinClassByCode(user.id, joinCode);
      state = const AsyncValue.data(null);
      _ref.invalidate(studentJoinedClassesProvider);
      _ref.invalidate(studentAvailableQuizzesProvider);
      return classRoom;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<QuizAttempt> startQuiz(String quizId, {String? accessCode}) async {
    state = const AsyncValue.loading();
    try {
      final attempt = await _repository.startAttempt(quizId, accessCode: accessCode);
      state = const AsyncValue.data(null);
      _ref.invalidate(studentAttemptsHistoryProvider);
      return attempt;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<Quiz> lookupQuizByCode(String accessCode) async {
    return await _repository.getQuizByAccessCode(accessCode);
  }
}

final studentControllerProvider =
    StateNotifierProvider<StudentController, AsyncValue<void>>((ref) {
  final repo = ref.watch(studentQuizRepositoryProvider);
  return StudentController(repo, ref);
});
