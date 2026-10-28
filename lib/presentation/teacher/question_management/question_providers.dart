import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/app_enums.dart';
import '../../../data/datasources/question_remote_datasource.dart';
import '../../../data/repositories/question_repository_impl.dart';
import '../../../domain/entities/question.dart';
import '../../../domain/repositories/question_repository.dart';
import '../quiz_management/quiz_providers.dart';

final questionRemoteDataSourceProvider = Provider<QuestionRemoteDataSource>((ref) {
  return QuestionRemoteDataSourceImpl(Supabase.instance.client);
});

final questionRepositoryProvider = Provider<QuestionRepository>((ref) {
  final remote = ref.watch(questionRemoteDataSourceProvider);
  return QuestionRepositoryImpl(remote);
});

/// List of questions for a specific quiz
final quizQuestionsProvider =
    FutureProvider.autoDispose.family<List<Question>, String>((ref, quizId) async {
  final repo = ref.watch(questionRepositoryProvider);
  return await repo.getQuestionsByQuizId(quizId);
});

/// Controller for Question operations (add, edit, delete, reorder)
class QuestionController extends StateNotifier<AsyncValue<void>> {
  QuestionController(this._repository, this._ref) : super(const AsyncValue.data(null));

  final QuestionRepository _repository;
  final Ref _ref;

  Future<Question?> addQuestion({
    required String quizId,
    required QuestionType type,
    required String text,
    required double points,
    required int orderIndex,
    List<String>? optionTexts,
    int? correctOptionIndex,
    String? explanation,
    String? topik,
    LevelKognitif? level,
  }) async {
    state = const AsyncValue.loading();
    try {
      final question = await _repository.addQuestion(
        quizId: quizId,
        type: type,
        text: text,
        points: points,
        orderIndex: orderIndex,
        optionTexts: optionTexts,
        correctOptionIndex: correctOptionIndex,
        explanation: explanation,
        topik: topik,
        level: level,
      );
      state = const AsyncValue.data(null);
      _ref.invalidate(quizQuestionsProvider(quizId));
      _ref.invalidate(teacherQuizzesProvider);
      return question;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<Question?> updateQuestion({
    required String questionId,
    required String quizId,
    required QuestionType type,
    required String text,
    required double points,
    required int orderIndex,
    List<Map<String, dynamic>>? options,
    String? correctOptionId,
    String? explanation,
    String? topik,
    LevelKognitif? level,
  }) async {
    state = const AsyncValue.loading();
    try {
      final question = await _repository.updateQuestion(
        questionId: questionId,
        quizId: quizId,
        type: type,
        text: text,
        points: points,
        orderIndex: orderIndex,
        options: options,
        correctOptionId: correctOptionId,
        explanation: explanation,
        topik: topik,
        level: level,
      );
      state = const AsyncValue.data(null);
      _ref.invalidate(quizQuestionsProvider(quizId));
      return question;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> deleteQuestion(String questionId, String quizId) async {
    state = const AsyncValue.loading();
    try {
      await _repository.deleteQuestion(questionId);
      state = const AsyncValue.data(null);
      _ref.invalidate(quizQuestionsProvider(quizId));
      _ref.invalidate(teacherQuizzesProvider);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> reorderQuestions(String quizId, List<String> questionIds) async {
    state = const AsyncValue.loading();
    try {
      await _repository.reorderQuestions(quizId, questionIds);
      state = const AsyncValue.data(null);
      _ref.invalidate(quizQuestionsProvider(quizId));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }
}

final questionControllerProvider =
    StateNotifierProvider<QuestionController, AsyncValue<void>>((ref) {
  final repo = ref.watch(questionRepositoryProvider);
  return QuestionController(repo, ref);
});
