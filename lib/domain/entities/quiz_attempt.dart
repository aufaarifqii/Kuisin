import 'package:equatable/equatable.dart';
import '../../../core/constants/app_enums.dart';

class QuizAttempt extends Equatable {
  const QuizAttempt({
    required this.id,
    required this.quizId,
    this.quizTitle,
    this.subjectName,
    this.assignedClassIds = const [],
    required this.studentId,
    required this.attemptNumber,
    required this.status,
    required this.startedAt,
    this.submittedAt,
    this.expiresAt,
    this.score,
    this.maxScore,
    this.violationCount = 0,
    this.violationLogs = const [],
  });

  final String id;
  final String quizId;
  final String? quizTitle;
  final String? subjectName;
  final List<String> assignedClassIds;
  final String studentId;
  final int attemptNumber;
  final AttemptStatus status;
  final DateTime startedAt;
  final DateTime? submittedAt;

  /// Null = tanpa batas waktu
  final DateTime? expiresAt;

  /// Null = belum final
  final double? score;
  final double? maxScore;

  final int violationCount;
  final List<dynamic> violationLogs;

  bool get hasViolations => violationCount > 0;
  bool get isActive => status.isActive;
  bool get isFinal => status.isFinal;
  bool get hasTimeLimit => expiresAt != null;

  /// Sisa waktu dalam detik; null jika tanpa batas waktu atau sudah selesai
  int? get remainingSeconds {
    if (expiresAt == null || !isActive) return null;
    final remaining = expiresAt!.difference(DateTime.now()).inSeconds;
    return remaining > 0 ? remaining : 0;
  }

  /// Persentase nilai (0–100); null jika belum final
  double? get scorePercentage {
    if (score == null || maxScore == null || maxScore == 0) return null;
    return (score! / maxScore!) * 100;
  }

  @override
  List<Object?> get props => [
        id,
        quizId,
        quizTitle,
        subjectName,
        assignedClassIds,
        studentId,
        attemptNumber,
        status,
        startedAt,
        submittedAt,
        expiresAt,
        score,
        maxScore,
        violationCount,
        violationLogs,
      ];
}

class AttemptAnswer extends Equatable {
  const AttemptAnswer({
    required this.id,
    required this.attemptId,
    required this.questionId,
    this.selectedOptionId,
    this.essayText,
    this.attachmentUrls,
    this.score,
    this.gradedBy,
    this.gradedAt,
  });

  final String id;
  final String attemptId;
  final String questionId;

  /// Untuk pilihan ganda
  final String? selectedOptionId;

  /// Untuk esai
  final String? essayText;
  final List<String>? attachmentUrls;

  /// Nilai manual (esai)
  final double? score;
  final String? gradedBy;
  final DateTime? gradedAt;

  bool get isGraded => score != null;
  bool get isPendingGrading => score == null && (essayText != null || (attachmentUrls != null && attachmentUrls!.isNotEmpty));

  @override
  List<Object?> get props => [
        id,
        attemptId,
        questionId,
        selectedOptionId,
        essayText,
        attachmentUrls,
        score,
      ];
}
