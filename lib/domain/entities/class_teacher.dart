import 'package:equatable/equatable.dart';

class ClassTeacher extends Equatable {
  const ClassTeacher({
    required this.id,
    required this.classId,
    required this.teacherId,
    required this.canManageStudents,
    required this.joinedAt,
    this.teacherName,
  });

  final String id;
  final String classId;
  final String teacherId;
  final bool canManageStudents;
  final DateTime joinedAt;
  final String? teacherName;

  @override
  List<Object?> get props => [id, classId, teacherId, canManageStudents, joinedAt, teacherName];
}
