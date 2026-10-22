import 'package:equatable/equatable.dart';

import '../../core/constants/app_enums.dart';
import '../../core/utils/periode.dart';

class ClassRoom extends Equatable {
  const ClassRoom({
    required this.id,
    required this.name,
    this.description,
    required this.teacherId,
    this.teacherName,
    required this.joinCode,
    required this.createdAt,
    required this.tahunAjaran,
    required this.semester,
    this.studentCount = 0,
    this.icon,
  });

  final String id;
  final String name;
  final String? description;
  final String teacherId;
  final String? teacherName;
  final String joinCode;
  final DateTime createdAt;
  final int studentCount;

  /// Kunci ikon pilihan wali kelas (lihat KuisinIcons). Null = ikon bawaan.
  final String? icon;

  /// Satu kelas = satu semester; rekap nilai mengikuti periode ini.
  final String tahunAjaran;
  final Semester semester;

  Periode get periode => Periode(tahunAjaran, semester);

  // Alias untuk kompatibilitas
  int get memberCount => studentCount;

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        teacherId,
        teacherName,
        joinCode,
        studentCount,
        icon,
        tahunAjaran,
        semester,
      ];
}

class ClassMember extends Equatable {
  const ClassMember({
    required this.id,
    required this.classId,
    required this.studentId,
    required this.joinedAt,
    this.studentName,
  });

  final String id;
  final String classId;
  final String studentId;
  final DateTime joinedAt;
  final String? studentName;

  @override
  List<Object?> get props => [id, classId, studentId, joinedAt, studentName];
}
