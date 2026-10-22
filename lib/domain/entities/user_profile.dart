import 'package:equatable/equatable.dart';
import '../../../core/constants/app_enums.dart';

class UserProfile extends Equatable {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.role,
    required this.createdAt,
    this.xp = 0,
  });

  final String id;
  final String fullName;
  final UserRole role;
  final DateTime createdAt;
  final int xp;

  bool get isTeacher => role.isTeacher;
  bool get isStudent => role.isStudent;

  @override
  List<Object?> get props => [id, fullName, role, createdAt, xp];
}
