import '../entities/quiz_analytics.dart';

abstract class AnalyticsRepository {
  Future<QuizAnalytics> getQuizAnalytics(String quizId);
}
