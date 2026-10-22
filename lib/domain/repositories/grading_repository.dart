class PendingGradingItem {
  final String attemptId;
  final String quizId;
  final String quizTitle;
  final String studentId;
  final String studentName;
  final int attemptNumber;
  final DateTime submittedAt;
  final int pendingEssayCount;

  const PendingGradingItem({
    required this.attemptId,
    required this.quizId,
    required this.quizTitle,
    required this.studentId,
    required this.studentName,
    required this.attemptNumber,
    required this.submittedAt,
    required this.pendingEssayCount,
  });
}

class EssayAnswerDetail {
  final String answerId;
  final String questionId;
  final String questionText;
  final double maxPoints;
  final String? essayText;
  final List<String>? attachmentUrls;
  final double? currentScore;

  const EssayAnswerDetail({
    required this.answerId,
    required this.questionId,
    required this.questionText,
    required this.maxPoints,
    this.essayText,
    this.attachmentUrls,
    this.currentScore,
  });
}

abstract class GradingRepository {
  Future<List<PendingGradingItem>> getPendingGradingAttempts(String teacherId);
  Future<List<EssayAnswerDetail>> getAttemptEssayAnswers(String attemptId);
  Future<Map<String, dynamic>> gradeEssay({
    required String answerId,
    required double score,
  });
}
