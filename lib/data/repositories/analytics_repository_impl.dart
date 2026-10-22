import '../../domain/entities/quiz_analytics.dart';
import '../../domain/repositories/analytics_repository.dart';
import '../datasources/analytics_remote_datasource.dart';

class AnalyticsRepositoryImpl implements AnalyticsRepository {
  final AnalyticsRemoteDataSource _remoteDataSource;

  AnalyticsRepositoryImpl(this._remoteDataSource);

  @override
  Future<QuizAnalytics> getQuizAnalytics(String quizId) async {
    return await _remoteDataSource.getQuizAnalytics(quizId);
  }
}
