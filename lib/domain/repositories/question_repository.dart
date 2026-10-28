import '../../core/constants/app_enums.dart';
import '../entities/question.dart';

abstract class QuestionRepository {
  Future<List<Question>> getQuestionsByQuizId(String quizId);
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
  });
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
  });
  Future<void> deleteQuestion(String questionId);
  Future<void> reorderQuestions(String quizId, List<String> questionIds);
}
