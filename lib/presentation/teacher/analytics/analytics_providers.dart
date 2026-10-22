import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/datasources/analytics_remote_datasource.dart';
import '../../../data/repositories/analytics_repository_impl.dart';
import '../../../domain/entities/quiz_analytics.dart';
import '../../../domain/repositories/analytics_repository.dart';

final analyticsRemoteDataSourceProvider =
    Provider<AnalyticsRemoteDataSource>((ref) {
  return AnalyticsRemoteDataSourceImpl(Supabase.instance.client);
});

final analyticsRepositoryProvider = Provider<AnalyticsRepository>((ref) {
  final remote = ref.watch(analyticsRemoteDataSourceProvider);
  return AnalyticsRepositoryImpl(remote);
});

final quizAnalyticsProvider =
    FutureProvider.autoDispose.family<QuizAnalytics, String>((ref, quizId) async {
  final repo = ref.watch(analyticsRepositoryProvider);
  return await repo.getQuizAnalytics(quizId);
});
