import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/datasources/grading_remote_datasource.dart';
import '../../../data/repositories/grading_repository_impl.dart';
import '../../../domain/repositories/grading_repository.dart';

final gradingRemoteDataSourceProvider = Provider<GradingRemoteDataSource>((ref) {
  return GradingRemoteDataSourceImpl(Supabase.instance.client);
});

final gradingRepositoryProvider = Provider<GradingRepository>((ref) {
  final remote = ref.watch(gradingRemoteDataSourceProvider);
  return GradingRepositoryImpl(remote);
});

/// List of pending grading attempts for the current teacher
final pendingGradingAttemptsProvider =
    FutureProvider.autoDispose<List<PendingGradingItem>>((ref) async {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) return [];
  final repo = ref.watch(gradingRepositoryProvider);
  return await repo.getPendingGradingAttempts(user.id);
});

/// List of essay answers for a specific attempt
final attemptEssayAnswersProvider = FutureProvider.autoDispose
    .family<List<EssayAnswerDetail>, String>((ref, attemptId) async {
  final repo = ref.watch(gradingRepositoryProvider);
  return await repo.getAttemptEssayAnswers(attemptId);
});

/// Controller for grading actions
class GradingController extends StateNotifier<AsyncValue<void>> {
  GradingController(this._repository, this._ref)
      : super(const AsyncValue.data(null));

  final GradingRepository _repository;
  final Ref _ref;

  Future<Map<String, dynamic>> submitGrade({
    required String attemptId,
    required String answerId,
    required double score,
  }) async {
    state = const AsyncValue.loading();
    try {
      final result = await _repository.gradeEssay(
        answerId: answerId,
        score: score,
      );
      state = const AsyncValue.data(null);
      _ref.invalidate(pendingGradingAttemptsProvider);
      _ref.invalidate(attemptEssayAnswersProvider(attemptId));
      return result;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }
}

final gradingControllerProvider =
    StateNotifierProvider<GradingController, AsyncValue<void>>((ref) {
  final repo = ref.watch(gradingRepositoryProvider);
  return GradingController(repo, ref);
});
