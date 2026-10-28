import '../../core/constants/app_enums.dart';
import '../entities/quiz.dart';

abstract class QuizRepository {
  Future<List<Quiz>> getTeacherQuizzes(String teacherId);
  Future<Quiz> getQuizById(String quizId);
  Future<Quiz> createQuiz({
    required String title,
    String? description,
    required String ownerId,
    required QuizAccessMethod accessMethod,
    String? accessCode,
    int? timeLimitMinutes,
    int maxAttempts = 1,
    List<String>? targetSubjectIds,
    String? icon,
    QuizJenis? jenis,
    double? bobot,
  });
  Future<Quiz> updateQuiz({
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
  });
  Future<void> updateQuizStatus(String quizId, QuizStatus status);
  Future<void> setTampilkanPembahasan(String quizId, bool tampil);
  Future<void> deleteQuiz(String quizId);
  Future<List<String>> getQuizAssignedSubjectIds(String quizId);
}
