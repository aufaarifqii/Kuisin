import '../../core/constants/app_enums.dart';
import '../entities/class_room.dart';
import '../entities/class_teacher.dart';
import '../entities/subject.dart';
import '../entities/user_profile.dart';

abstract class ClassRepository {
  Future<List<ClassRoom>> getTeacherClasses(String teacherId);
  Future<ClassRoom> getClassById(String classId);
  Future<ClassRoom> joinClassAsTeacher(String teacherId, String joinCode);
  Future<ClassRoom> createClass({
    required String name,
    String? description,
    required String teacherId,
    String? icon,
    required String tahunAjaran,
    required Semester semester,
  });
  Future<ClassRoom> updateClass({
    required String classId,
    required String name,
    String? description,
    String? icon,
    required String tahunAjaran,
    required Semester semester,
  });
  Future<void> deleteClass(String classId);
  
  // Student Roster
  Future<List<UserProfile>> getClassStudents(String classId);
  Future<void> removeStudentFromClass(String classId, String studentId);
  
  // Teacher Roster
  Future<List<ClassTeacher>> getClassTeachers(String classId);
  Future<void> updateTeacherPermissions(String classId, String teacherId, bool canManageStudents);
  Future<void> removeTeacherFromClass(String classId, String teacherId);

  // Subjects Management
  Future<List<Subject>> getClassSubjects(String classId);
  Future<Subject> createSubject({
    required String classId,
    required String teacherId,
    required String name,
    String? icon,
  });
  Future<void> updateSubject(String subjectId, String name);
  Future<void> updateSubjectIcon(String subjectId, String? icon);
  Future<void> deleteSubject(String subjectId);
}
