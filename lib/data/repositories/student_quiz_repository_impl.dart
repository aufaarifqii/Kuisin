import '../../domain/entities/class_room.dart';
import '../../domain/entities/pembahasan.dart';
import '../../domain/entities/question.dart';
import '../../domain/entities/quiz.dart';
import '../../domain/entities/quiz_attempt.dart';
import '../../domain/repositories/student_quiz_repository.dart';
import '../datasources/student_quiz_remote_datasource.dart';

class StudentQuizRepositoryImpl implements StudentQuizRepository {
  final StudentQuizRemoteDataSource _remoteDataSource;

  StudentQuizRepositoryImpl(this._remoteDataSource);

  @override
  Future<List<Quiz>> getAvailableQuizzes(String studentId) async {
    return await _remoteDataSource.getAvailableQuizzes(studentId);
  }

  @override
  Future<List<Quiz>> getQuizzesBySubject(String subjectId) async {
    return await _remoteDataSource.getQuizzesBySubject(subjectId);
  }

  @override
  Future<Quiz> getQuizByAccessCode(String accessCode) async {
    return await _remoteDataSource.getQuizByAccessCode(accessCode);
  }

  @override
  Future<ClassRoom> joinClassByCode(String studentId, String joinCode) async {
    return await _remoteDataSource.joinClassByCode(studentId, joinCode);
  }

  @override
  Future<List<ClassRoom>> getJoinedClasses(String studentId) async {
    return await _remoteDataSource.getJoinedClasses(studentId);
  }

  @override
  Future<QuizAttempt> startAttempt(String quizId, {String? accessCode}) async {
    return await _remoteDataSource.startAttempt(quizId, accessCode: accessCode);
  }

  @override
  Future<QuizAttempt> getAttempt(String attemptId) async {
    return await _remoteDataSource.getAttempt(attemptId);
  }

  @override
  Future<List<Question>> getAttemptQuestions(String quizId) async {
    return await _remoteDataSource.getAttemptQuestions(quizId);
  }

  @override
  Future<List<AttemptAnswer>> getAttemptAnswers(String attemptId) async {
    return await _remoteDataSource.getAttemptAnswers(attemptId);
  }

  @override
  Future<PembahasanPercobaan> getPembahasan(String attemptId) async {
    return await _remoteDataSource.getPembahasan(attemptId);
  }

  @override
  Future<void> saveAnswer({
    required String attemptId,
    required String questionId,
    String? selectedOptionId,
    String? essayText,
    List<String>? attachmentUrls,
  }) async {
    await _remoteDataSource.saveAnswer(
      attemptId: attemptId,
      questionId: questionId,
      selectedOptionId: selectedOptionId,
      essayText: essayText,
      attachmentUrls: attachmentUrls,
    );
  }

  @override
  Future<String> uploadAttachment(String attemptId, String questionId, dynamic fileBytes, String fileName) async {
    return await _remoteDataSource.uploadAttachment(attemptId, questionId, fileBytes, fileName);
  }

  @override
  Future<Map<String, dynamic>> submitAttempt(String attemptId) async {
    return await _remoteDataSource.submitAttempt(attemptId);
  }

  @override
  Future<List<QuizAttempt>> getStudentAttempts(String studentId) async {
    return await _remoteDataSource.getStudentAttempts(studentId);
  }
}
