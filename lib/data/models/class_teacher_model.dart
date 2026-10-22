import '../../domain/entities/class_teacher.dart';

class ClassTeacherModel extends ClassTeacher {
  const ClassTeacherModel({
    required super.id,
    required super.classId,
    required super.teacherId,
    required super.canManageStudents,
    required super.joinedAt,
    super.teacherName,
  });

  factory ClassTeacherModel.fromJson(Map<String, dynamic> json) {
    String? tName;
    if (json['profiles'] != null) {
      if (json['profiles'] is Map) {
        tName = json['profiles']['full_name'] as String?;
      } else if (json['profiles'] is List && (json['profiles'] as List).isNotEmpty) {
        tName = json['profiles'][0]['full_name'] as String?;
      }
    }
    tName ??= json['teacher_name'] as String? ?? json['full_name'] as String?;

    return ClassTeacherModel(
      id: json['id'] as String,
      classId: json['class_id'] as String,
      teacherId: json['teacher_id'] as String,
      canManageStudents: json['can_manage_students'] as bool? ?? false,
      joinedAt: DateTime.parse(json['joined_at'] as String? ?? DateTime.now().toIso8601String()),
      teacherName: (tName != null && tName.trim().isNotEmpty) ? tName.trim() : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'class_id': classId,
      'teacher_id': teacherId,
      'can_manage_students': canManageStudents,
    };
  }

  ClassTeacher toEntity() => this;
}
