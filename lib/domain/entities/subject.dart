import 'package:equatable/equatable.dart';

class Subject extends Equatable {
  const Subject({
    required this.id,
    required this.classId,
    required this.teacherId,
    required this.name,
    this.teacherName,
    required this.createdAt,
    this.quizCount = 0,
    this.icon,
  });

  final String id;
  final String classId;
  final String teacherId;
  final String name;
  final String? teacherName;
  final DateTime createdAt;
  final int quizCount;

  /// Kunci ikon pilihan guru mapel (lihat KuisinIcons). Null = ikon bawaan.
  final String? icon;

  @override
  List<Object?> get props => [id, classId, teacherId, name, teacherName, createdAt, quizCount, icon];
}
