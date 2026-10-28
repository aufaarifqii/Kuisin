import '../../core/constants/app_enums.dart';
import '../../domain/entities/quiz.dart';

class QuizModel extends Quiz {
  const QuizModel({
    required super.id,
    required super.title,
    super.description,
    required super.ownerId,
    required super.status,
    required super.accessMethod,
    super.accessCode,
    super.timeLimitMinutes,
    required super.maxAttempts,
    required super.createdAt,
    super.updatedAt,
    super.questionCount = 0,
    super.attemptCount = 0,
    super.assignedSubjectIds = const [],
    super.assignedClassIds = const [],
    super.icon,
    super.jenis,
    super.bobot,
    super.tampilkanPembahasan = false,
  });

  factory QuizModel.fromJson(Map<String, dynamic> json) {
    final quizSubjects = json['quiz_subjects'] as List<dynamic>? ?? [];
    
    final assignedSubjectIds = quizSubjects
        .map((qs) => (qs is Map ? qs['subject_id'] : null) as String?)
        .whereType<String>()
        .toList();
        
    final assignedClassIds = quizSubjects
        .map((qs) => (qs is Map && qs['subjects'] != null ? qs['subjects']['class_id'] : null) as String?)
        .whereType<String>()
        .toList();

    return QuizModel(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      ownerId: json['owner_id'] as String,
      status: QuizStatus.fromString(json['status'] as String),
      accessMethod: QuizAccessMethod.fromString(json['access_method'] as String),
      accessCode: json['access_code'] as String?,
      timeLimitMinutes: json['time_limit_minutes'] as int?,
      maxAttempts: (json['max_attempts'] as num?)?.toInt() ?? 1,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
      questionCount: (json['questions'] is List
              ? (json['questions'] as List).length
              : json['question_count'] as int?) ??
          0,
      attemptCount: (json['quiz_attempts'] is List
              ? (json['quiz_attempts'] as List).length
              : json['attempt_count'] as int?) ??
          0,
      assignedSubjectIds: assignedSubjectIds,
      assignedClassIds: assignedClassIds,
      icon: json['icon'] as String?,
      jenis: QuizJenis.fromString(json['jenis'] as String?),
      bobot: (json['bobot'] as num?)?.toDouble(),
      tampilkanPembahasan: json['tampilkan_pembahasan'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'owner_id': ownerId,
      'status': status.value,
      'access_method': accessMethod.value,
      'access_code': accessCode,
      'time_limit_minutes': timeLimitMinutes,
      'max_attempts': maxAttempts,
      'jenis': jenis?.value,
      'bobot': bobot,
    };
  }

  Quiz toEntity() => this;
}
