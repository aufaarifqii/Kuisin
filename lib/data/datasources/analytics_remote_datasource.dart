import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants/app_enums.dart';
import '../../domain/entities/quiz_analytics.dart';

abstract class AnalyticsRemoteDataSource {
  Future<QuizAnalytics> getQuizAnalytics(String quizId);
}

class AnalyticsRemoteDataSourceImpl implements AnalyticsRemoteDataSource {
  final SupabaseClient _supabase;

  AnalyticsRemoteDataSourceImpl(this._supabase);

  @override
  Future<QuizAnalytics> getQuizAnalytics(String quizId) async {
    // 1. Ambil info kuis
    final quizResp = await _supabase
        .from('quizzes')
        .select('id, title')
        .eq('id', quizId)
        .single();

    final quizTitle = quizResp['title'] as String;

    // 2. Ambil seluruh pertanyaan
    final questionsResp = await _supabase
        .from('questions')
        .select('id, text, type, points, order_index, topik, level_kognitif')
        .eq('quiz_id', quizId)
        .order('order_index', ascending: true);

    final questions = questionsResp as List<dynamic>;

    // 3. Ambil seluruh percobaan yang sudah berstatus 'graded'
    final attemptsResp = await _supabase
        .from('quiz_attempts')
        .select('''
          id, student_id, attempt_number, score, max_score, submitted_at,
          violation_count, violation_logs,
          profiles:student_id(id, full_name)
        ''')
        .eq('quiz_id', quizId)
        .eq('status', 'graded')
        .order('score', ascending: false);

    final attempts = attemptsResp as List<dynamic>;

    if (attempts.isEmpty) {
      // Return empty analytics jika belum ada percobaan graded
      return QuizAnalytics(
        quizId: quizId,
        quizTitle: quizTitle,
        totalParticipants: 0,
        totalGradedAttempts: 0,
        averageScore: 0.0,
        highestScore: 0.0,
        lowestScore: 0.0,
        passingRate: 0.0,
        scoreDistribution: const [0, 0, 0, 0, 0],
        questionStats: questions.map((q) {
          return QuestionAccuracyItem(
            questionId: q['id'] as String,
            orderIndex: (q['order_index'] as num?)?.toInt() ?? 0,
            text: q['text'] as String,
            type: q['type'] as String,
            points: (q['points'] as num?)?.toDouble() ?? 1.0,
            totalAnswers: 0,
            correctAnswers: 0,
            averageScore: 0.0,
            topik: q['topik'] as String?,
            level: LevelKognitif.dariNilai(q['level_kognitif']),
          );
        }).toList(),
        studentRankings: const [],
      );
    }

    // 4. Hitung metrik skor & distribusi
    final uniqueStudents = <String>{};
    final scores = <double>[];
    final distribution = [0, 0, 0, 0, 0]; // 0-20, 21-40, 41-60, 61-80, 81-100
    int passingCount = 0;

    final studentRankings = <StudentAttemptSummary>[];

    for (final att in attempts) {
      uniqueStudents.add(att['student_id'] as String);
      final profile = att['profiles'] as Map<String, dynamic>?;
      final studentName = profile?['full_name'] as String? ?? 'Siswa';

      final score = (att['score'] as num?)?.toDouble() ?? 0.0;
      final maxScore = (att['max_score'] as num?)?.toDouble() ?? 100.0;
      scores.add(score);

      final percentage = maxScore > 0 ? (score / maxScore) * 100 : 0.0;
      if (percentage >= 65.0) passingCount++;

      // Bin distribution
      if (percentage <= 20) {
        distribution[0]++;
      } else if (percentage <= 40) {
        distribution[1]++;
      } else if (percentage <= 60) {
        distribution[2]++;
      } else if (percentage <= 80) {
        distribution[3]++;
      } else {
        distribution[4]++;
      }

      studentRankings.add(
        StudentAttemptSummary(
          attemptId: att['id'] as String,
          studentId: att['student_id'] as String,
          studentName: studentName,
          attemptNumber: (att['attempt_number'] as num?)?.toInt() ?? 1,
          score: score,
          maxScore: maxScore,
          submittedAt: DateTime.parse(
            att['submitted_at'] as String? ?? DateTime.now().toIso8601String(),
          ),
          violationCount: (att['violation_count'] as num?)?.toInt() ?? 0,
          violationLogs: att['violation_logs'] as List<dynamic>? ?? [],
        ),
      );
    }

    scores.sort();
    final avgScore = scores.reduce((a, b) => a + b) / scores.length;
    final highest = scores.last;
    final lowest = scores.first;
    final passingRate = (passingCount / attempts.length) * 100;

    // 5. Analisis butir soal (Item analysis)
    final attemptIds = attempts.map((a) => a['id'] as String).toList();
    final answersResp = await _supabase
        .from('attempt_answers')
        .select('question_id, score')
        .inFilter('attempt_id', attemptIds);

    final answers = answersResp as List<dynamic>;

    final questionStats = questions.map((q) {
      final qId = q['id'] as String;
      final qPoints = (q['points'] as num?)?.toDouble() ?? 1.0;
      final qAnswers = answers.where((a) => a['question_id'] == qId).toList();

      final totalAns = qAnswers.length;
      int correctAns = 0;
      double totalScore = 0.0;

      for (final ans in qAnswers) {
        final s = (ans['score'] as num?)?.toDouble() ?? 0.0;
        totalScore += s;
        if (s >= qPoints) correctAns++;
      }

      final avgQScore = totalAns > 0 ? totalScore / totalAns : 0.0;

      return QuestionAccuracyItem(
        questionId: qId,
        orderIndex: (q['order_index'] as num?)?.toInt() ?? 0,
        text: q['text'] as String,
        type: q['type'] as String,
        points: qPoints,
        totalAnswers: totalAns,
        correctAnswers: correctAns,
        averageScore: avgQScore,
        topik: q['topik'] as String?,
        level: LevelKognitif.dariNilai(q['level_kognitif']),
      );
    }).toList();

    return QuizAnalytics(
      quizId: quizId,
      quizTitle: quizTitle,
      totalParticipants: uniqueStudents.length,
      totalGradedAttempts: attempts.length,
      averageScore: avgScore,
      highestScore: highest,
      lowestScore: lowest,
      passingRate: passingRate,
      scoreDistribution: distribution,
      questionStats: questionStats,
      studentRankings: studentRankings,
    );
  }
}
