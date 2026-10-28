import '../entities/class_room.dart';
import '../entities/pembahasan.dart';
import '../entities/question.dart';
import '../entities/quiz.dart';
import '../entities/quiz_attempt.dart';

abstract class StudentQuizRepository {
  Future<List<Quiz>> getAvailableQuizzes(String studentId);
  Future<List<Quiz>> getQuizzesBySubject(String subjectId);
  Future<Quiz> getQuizByAccessCode(String accessCode);
  Future<ClassRoom> joinClassByCode(String studentId, String joinCode);
  Future<List<ClassRoom>> getJoinedClasses(String studentId);
  Future<QuizAttempt> startAttempt(String quizId, {String? accessCode});
  Future<QuizAttempt> getAttempt(String attemptId);
  Future<List<Question>> getAttemptQuestions(String quizId);
  Future<List<AttemptAnswer>> getAttemptAnswers(String attemptId);
  Future<PembahasanPercobaan> getPembahasan(String attemptId);
  Future<void> saveAnswer({
    required String attemptId,
    required String questionId,
    String? selectedOptionId,
    String? essayText,
    List<String>? attachmentUrls,
  });
  Future<String> uploadAttachment(String attemptId, String questionId, dynamic fileBytes, String fileName);
  Future<Map<String, dynamic>> submitAttempt(String attemptId);
  Future<List<QuizAttempt>> getStudentAttempts(String studentId);
}
