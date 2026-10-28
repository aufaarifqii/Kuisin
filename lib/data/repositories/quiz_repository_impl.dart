import '../../core/constants/app_enums.dart';
import '../../domain/entities/quiz.dart';
import '../../domain/repositories/quiz_repository.dart';
import '../datasources/quiz_remote_datasource.dart';

class QuizRepositoryImpl implements QuizRepository {
  final QuizRemoteDataSource _remoteDataSource;

  QuizRepositoryImpl(this._remoteDataSource);

  @override
  Future<List<Quiz>> getTeacherQuizzes(String teacherId) async {
    return await _remoteDataSource.getTeacherQuizzes(teacherId);
  }

  @override
  Future<Quiz> getQuizById(String quizId) async {
    return await _remoteDataSource.getQuizById(quizId);
  }

  @override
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
  }) async {
    final quizData = {
      'title': title,
      'description': description,
      'owner_id': ownerId,
      'status': QuizStatus.draft.value,
      'access_method': accessMethod.value,
      'access_code': (accessMethod == QuizAccessMethod.code ||
              accessMethod == QuizAccessMethod.both)
          ? (accessCode ?? _generateRandomCode())
          : null,
      'time_limit_minutes': timeLimitMinutes,
      'max_attempts': maxAttempts,
      if (icon != null) 'icon': icon,
      // Dikirim apa adanya: null berarti kuis belum ikut rekap semester.
      'jenis': jenis?.value,
      // Null = pakai bobot bawaan jenisnya saat rekap dihitung.
      'bobot': bobot,
    };

    return await _remoteDataSource.createQuiz(quizData, targetSubjectIds);
  }

  @override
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
  }) async {
    final quizData = {
      'title': title,
      'description': description,
      'access_method': accessMethod.value,
      'access_code': (accessMethod == QuizAccessMethod.code ||
              accessMethod == QuizAccessMethod.both)
          ? accessCode
          : null,
      'time_limit_minutes': timeLimitMinutes,
      'max_attempts': maxAttempts,
      if (icon != null) 'icon': icon,
      'jenis': jenis?.value,
      'bobot': bobot,
    };

    return await _remoteDataSource.updateQuiz(quizId, quizData, targetSubjectIds);
  }

  @override
  Future<void> updateQuizStatus(String quizId, QuizStatus status) async {
    await _remoteDataSource.updateQuizStatus(quizId, status);
  }

  @override
  Future<void> setTampilkanPembahasan(String quizId, bool tampil) async {
    await _remoteDataSource.setTampilkanPembahasan(quizId, tampil);
  }

  @override
  Future<void> deleteQuiz(String quizId) async {
    await _remoteDataSource.deleteQuiz(quizId);
  }

  @override
  Future<List<String>> getQuizAssignedSubjectIds(String quizId) async {
    return await _remoteDataSource.getQuizAssignedSubjectIds(quizId);
  }

  String _generateRandomCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    return List.generate(6, (index) => chars[(DateTime.now().microsecondsSinceEpoch + index) % chars.length]).join();
  }
}
