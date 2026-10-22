import '../../core/constants/app_enums.dart';
import '../../domain/entities/class_room.dart';
import '../../domain/entities/class_teacher.dart';
import '../../domain/entities/subject.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/class_repository.dart';
import '../datasources/class_remote_datasource.dart';

class ClassRepositoryImpl implements ClassRepository {
  final ClassRemoteDataSource _remoteDataSource;

  ClassRepositoryImpl(this._remoteDataSource);

  @override
  Future<List<ClassRoom>> getTeacherClasses(String teacherId) async {
    return await _remoteDataSource.getTeacherClasses(teacherId);
  }

  @override
  Future<ClassRoom> getClassById(String classId) async {
    return await _remoteDataSource.getClassById(classId);
  }

  @override
  Future<ClassRoom> joinClassAsTeacher(String teacherId, String joinCode) async {
    return await _remoteDataSource.joinClassAsTeacher(teacherId, joinCode);
  }

  @override
  Future<ClassRoom> createClass({
    required String name,
    String? description,
    required String teacherId,
    String? icon,
    required String tahunAjaran,
    required Semester semester,
  }) async {
    return await _remoteDataSource.createClass(
      name: name,
      description: description,
      teacherId: teacherId,
      icon: icon,
      tahunAjaran: tahunAjaran,
      semester: semester,
    );
  }

  @override
  Future<ClassRoom> updateClass({
    required String classId,
    required String name,
    String? description,
    String? icon,
    required String tahunAjaran,
    required Semester semester,
  }) async {
    return await _remoteDataSource.updateClass(
      classId: classId,
      name: name,
      description: description,
      icon: icon,
      tahunAjaran: tahunAjaran,
      semester: semester,
    );
  }

  @override
  Future<void> deleteClass(String classId) async {
    await _remoteDataSource.deleteClass(classId);
  }

  @override
  Future<List<UserProfile>> getClassStudents(String classId) async {
    return await _remoteDataSource.getClassStudents(classId);
  }

  @override
  Future<void> removeStudentFromClass(String classId, String studentId) async {
    await _remoteDataSource.removeStudentFromClass(classId, studentId);
  }

  @override
  Future<List<ClassTeacher>> getClassTeachers(String classId) async {
    return await _remoteDataSource.getClassTeachers(classId);
  }

  @override
  Future<void> updateTeacherPermissions(String classId, String teacherId, bool canManageStudents) async {
    await _remoteDataSource.updateTeacherPermissions(classId, teacherId, canManageStudents);
  }

  @override
  Future<void> removeTeacherFromClass(String classId, String teacherId) async {
    await _remoteDataSource.removeTeacherFromClass(classId, teacherId);
  }

  @override
  Future<List<Subject>> getClassSubjects(String classId) async {
    return await _remoteDataSource.getClassSubjects(classId);
  }

  @override
  Future<Subject> createSubject({
    required String classId,
    required String teacherId,
    required String name,
    String? icon,
  }) async {
    return await _remoteDataSource.createSubject(
      classId: classId,
      teacherId: teacherId,
      name: name,
      icon: icon,
    );
  }

  @override
  Future<void> updateSubject(String subjectId, String name) async {
    await _remoteDataSource.updateSubject(subjectId, name);
  }

  @override
  Future<void> updateSubjectIcon(String subjectId, String? icon) async {
    await _remoteDataSource.updateSubjectIcon(subjectId, icon);
  }

  @override
  Future<void> deleteSubject(String subjectId) async {
    await _remoteDataSource.deleteSubject(subjectId);
  }
}
