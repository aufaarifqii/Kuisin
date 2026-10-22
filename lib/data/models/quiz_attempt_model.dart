import 'dart:convert';
import '../../core/constants/app_enums.dart';
import '../../domain/entities/quiz_attempt.dart';

class QuizAttemptModel extends QuizAttempt {
  const QuizAttemptModel({
    required super.id,
    required super.quizId,
    super.quizTitle,
    super.subjectName,
    super.assignedClassIds = const [],
    required super.studentId,
    required super.attemptNumber,
    required super.status,
    required super.startedAt,
    super.submittedAt,
    super.expiresAt,
    super.score,
    super.maxScore,
    super.violationCount = 0,
    super.violationLogs = const [],
  });

  factory QuizAttemptModel.fromJson(Map<String, dynamic> json) {
    final quiz = json['quizzes'] as Map<String, dynamic>?;
    final quizTitle = quiz?['title'] as String? ?? json['quiz_title'] as String?;
    
    final quizSubjects = quiz?['quiz_subjects'] as List<dynamic>? ?? [];
    
    final assignedClassIds = quizSubjects
        .map((qs) => (qs is Map && qs['subjects'] != null ? qs['subjects']['class_id'] : null) as String?)
        .whereType<String>()
        .toList();
        
    final subjectName = quizSubjects.isNotEmpty && quizSubjects.first is Map && quizSubjects.first['subjects'] != null 
        ? quizSubjects.first['subjects']['name'] as String?
        : null;

    return QuizAttemptModel(
      id: json['id'] as String,
      quizId: json['quiz_id'] as String,
      quizTitle: quizTitle,
      subjectName: subjectName,
      assignedClassIds: assignedClassIds,
      studentId: json['student_id'] as String,
      attemptNumber: (json['attempt_number'] as num?)?.toInt() ?? 1,
      status: AttemptStatus.fromString(json['status'] as String),
      startedAt: DateTime.parse(json['started_at'] as String),
      submittedAt: json['submitted_at'] != null
          ? DateTime.parse(json['submitted_at'] as String)
          : null,
      expiresAt: json['expires_at'] != null
          ? DateTime.parse(json['expires_at'] as String)
          : null,
      score: (json['score'] as num?)?.toDouble(),
      maxScore: (json['max_score'] as num?)?.toDouble(),
      violationCount: (json['violation_count'] as num?)?.toInt() ?? 0,
      violationLogs: json['violation_logs'] as List<dynamic>? ?? [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'quiz_id': quizId,
      'student_id': studentId,
      'attempt_number': attemptNumber,
      'status': status.value,
      'started_at': startedAt.toIso8601String(),
      'submitted_at': submittedAt?.toIso8601String(),
      'expires_at': expiresAt?.toIso8601String(),
      'score': score,
      'max_score': maxScore,
    };
  }

  QuizAttempt toEntity() => this;
}

class AttemptAnswerModel extends AttemptAnswer {
  const AttemptAnswerModel({
    required super.id,
    required super.attemptId,
    required super.questionId,
    super.selectedOptionId,
    super.essayText,
    super.attachmentUrls,
    super.score,
    super.gradedBy,
    super.gradedAt,
  });

  static List<String>? _parseUrls(dynamic data) {
    if (data == null) return null;
    if (data is String) {
      if (data.startsWith('[')) {
        try { 
          final decoded = jsonDecode(data);
          if (decoded is List) return decoded.map((e) => e.toString()).toList();
        } catch (_) {}
      }
      return [data];
    }
    if (data is List) return data.map((e) => e.toString()).toList();
    return null;
  }

  factory AttemptAnswerModel.fromJson(Map<String, dynamic> json) {
    return AttemptAnswerModel(
      id: json['id'] as String,
      attemptId: json['attempt_id'] as String,
      questionId: json['question_id'] as String,
      selectedOptionId: json['selected_option_id'] as String?,
      essayText: json['essay_text'] as String?,
      attachmentUrls: _parseUrls(json['attachment_url']),
      score: (json['score'] as num?)?.toDouble(),
      gradedBy: json['graded_by'] as String?,
      gradedAt: json['graded_at'] != null
          ? DateTime.parse(json['graded_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'attempt_id': attemptId,
      'question_id': questionId,
      'selected_option_id': selectedOptionId,
      'essay_text': essayText,
      'attachment_url': attachmentUrls != null ? jsonEncode(attachmentUrls) : null,
    };
  }

  AttemptAnswer toEntity() => this;
}
