import '../../core/constants/app_enums.dart';
import '../../domain/entities/question.dart';
import '../../domain/repositories/question_repository.dart';
import '../datasources/question_remote_datasource.dart';

class QuestionRepositoryImpl implements QuestionRepository {
  final QuestionRemoteDataSource _remoteDataSource;

  QuestionRepositoryImpl(this._remoteDataSource);

  @override
  Future<List<Question>> getQuestionsByQuizId(String quizId) async {
    return await _remoteDataSource.getQuestionsByQuizId(quizId);
  }

  @override
  Future<Question> addQuestion({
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
    return await _remoteDataSource.addQuestion(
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
  }

  @override
  Future<Question> updateQuestion({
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
    return await _remoteDataSource.updateQuestion(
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
  }

  @override
  Future<void> deleteQuestion(String questionId) async {
    await _remoteDataSource.deleteQuestion(questionId);
  }

  @override
  Future<void> reorderQuestions(String quizId, List<String> questionIds) async {
    await _remoteDataSource.reorderQuestions(quizId, questionIds);
  }
}
