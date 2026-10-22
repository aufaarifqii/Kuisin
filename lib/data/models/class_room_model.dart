import '../../core/constants/app_enums.dart';
import '../../domain/entities/class_room.dart';

class ClassRoomModel extends ClassRoom {
  const ClassRoomModel({
    required super.id,
    required super.name,
    super.description,
    required super.teacherId,
    super.teacherName,
    required super.joinCode,
    required super.createdAt,
    required super.tahunAjaran,
    required super.semester,
    super.studentCount = 0,
    super.icon,
  });

  factory ClassRoomModel.fromJson(Map<String, dynamic> json) {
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

    return ClassRoomModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      teacherId: json['teacher_id'] as String? ?? '',
      teacherName: (tName != null && tName.trim().isNotEmpty) ? tName.trim() : null,
      joinCode: json['join_code'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      // Default sama dengan default kolom di migration 016.
      tahunAjaran: json['tahun_ajaran'] as String? ?? '2026/2027',
      semester: Semester.fromString(json['semester'] as String?),
      studentCount: (json['class_members'] is List
              ? (json['class_members'] as List).length
              : json['student_count'] as int?) ??
          0,
      icon: json['icon'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'description': description,
      'teacher_id': teacherId,
      'join_code': joinCode,
      'tahun_ajaran': tahunAjaran,
      'semester': semester.value,
    };
  }

  ClassRoom toEntity() => this;
}
