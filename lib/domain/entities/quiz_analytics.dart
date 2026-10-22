import 'package:equatable/equatable.dart';

class QuestionAccuracyItem extends Equatable {
  final String questionId;
  final int orderIndex;
  final String text;
  final String type;
  final double points;
  final int totalAnswers;
  final int correctAnswers;
  final double averageScore;

  const QuestionAccuracyItem({
    required this.questionId,
    required this.orderIndex,
    required this.text,
    required this.type,
    required this.points,
    required this.totalAnswers,
    required this.correctAnswers,
    required this.averageScore,
  });

  /// Persentase akurasi (0 - 100)
  double get accuracyPercentage =>
      totalAnswers > 0 ? (averageScore / points) * 100 : 0.0;

  bool get isDifficult => totalAnswers > 0 && accuracyPercentage < 50.0;

  @override
  List<Object?> get props => [
        questionId,
        orderIndex,
        text,
        type,
        points,
        totalAnswers,
        correctAnswers,
        averageScore,
      ];
}

class StudentAttemptSummary extends Equatable {
  final String attemptId;
  final String studentId;
  final String studentName;
  final int attemptNumber;
  final double score;
  final double maxScore;
  final DateTime submittedAt;
  final int violationCount;
  final List<dynamic> violationLogs;

  const StudentAttemptSummary({
    required this.attemptId,
    required this.studentId,
    required this.studentName,
    required this.attemptNumber,
    required this.score,
    required this.maxScore,
    required this.submittedAt,
    this.violationCount = 0,
    this.violationLogs = const [],
  });

  double get percentage => maxScore > 0 ? (score / maxScore) * 100 : 0.0;

  @override
  List<Object?> get props => [
        attemptId,
        studentId,
        studentName,
        attemptNumber,
        score,
        maxScore,
        submittedAt,
        violationCount,
        violationLogs,
      ];
}

class QuizAnalytics extends Equatable {
  final String quizId;
  final String quizTitle;
  final int totalParticipants;
  final int totalGradedAttempts;
  final double averageScore;
  final double highestScore;
  final double lowestScore;
  final double passingRate; // % siswa dengan nilai >= 65
  final List<int> scoreDistribution; // 5 bins: 0-20, 21-40, 41-60, 61-80, 81-100
  final List<QuestionAccuracyItem> questionStats;
  final List<StudentAttemptSummary> studentRankings;

  const QuizAnalytics({
    required this.quizId,
    required this.quizTitle,
    required this.totalParticipants,
    required this.totalGradedAttempts,
    required this.averageScore,
    required this.highestScore,
    required this.lowestScore,
    required this.passingRate,
    required this.scoreDistribution,
    required this.questionStats,
    required this.studentRankings,
  });

  @override
  List<Object?> get props => [
        quizId,
        quizTitle,
        totalParticipants,
        totalGradedAttempts,
        averageScore,
        highestScore,
        lowestScore,
        passingRate,
        scoreDistribution,
        questionStats,
        studentRankings,
      ];
}
