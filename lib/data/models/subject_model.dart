import '../../domain/entities/subject.dart';

class SubjectModel extends Subject {
  const SubjectModel({
    required super.id,
    required super.classId,
    required super.teacherId,
    required super.name,
    super.teacherName,
    required super.createdAt,
    super.quizCount = 0,
    super.icon,
  });

  factory SubjectModel.fromJson(Map<String, dynamic> json) {
    String? tName;
    if (json['profiles'] != null) {
      if (json['profiles'] is Map) {
        tName = json['profiles']['full_name'] as String?;
      } else if (json['profiles'] is List && (json['profiles'] as List).isNotEmpty) {
        tName = json['profiles'][0]['full_name'] as String?;
      }
    }
    if (tName == null && json['teacher'] != null) {
      if (json['teacher'] is Map) {
        tName = json['teacher']['full_name'] as String?;
      } else if (json['teacher'] is List && (json['teacher'] as List).isNotEmpty) {
        tName = json['teacher'][0]['full_name'] as String?;
      }
    }
    tName ??= json['teacher_name'] as String? ?? json['full_name'] as String?;

    return SubjectModel(
      id: json['id'] as String,
      classId: json['class_id'] as String,
      teacherId: json['teacher_id'] as String,
      name: json['name'] as String,
      teacherName: (tName != null && tName.trim().isNotEmpty) ? tName.trim() : null,
      createdAt: DateTime.parse(json['created_at'] as String),
      quizCount: (json['quiz_subjects'] is List
              ? (json['quiz_subjects'] as List).length
              : json['quiz_count'] as int?) ??
          0,
      icon: json['icon'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'class_id': classId,
      'teacher_id': teacherId,
      'name': name,
    };
  }

  Subject toEntity() => this;
}
