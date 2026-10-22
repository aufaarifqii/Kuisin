import '../../domain/repositories/grading_repository.dart';
import '../datasources/grading_remote_datasource.dart';

class GradingRepositoryImpl implements GradingRepository {
  final GradingRemoteDataSource _remoteDataSource;

  GradingRepositoryImpl(this._remoteDataSource);

  @override
  Future<List<PendingGradingItem>> getPendingGradingAttempts(String teacherId) async {
    return await _remoteDataSource.getPendingGradingAttempts(teacherId);
  }

  @override
  Future<List<EssayAnswerDetail>> getAttemptEssayAnswers(String attemptId) async {
    return await _remoteDataSource.getAttemptEssayAnswers(attemptId);
  }

  @override
  Future<Map<String, dynamic>> gradeEssay({
    required String answerId,
    required double score,
  }) async {
    return await _remoteDataSource.gradeEssay(
      answerId: answerId,
      score: score,
    );
  }
}
