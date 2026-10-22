import '../../../core/constants/app_enums.dart';
import '../../../core/utils/periode.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../data/datasources/class_remote_datasource.dart';
import '../../../data/models/subject_model.dart';
import '../../../data/repositories/class_repository_impl.dart';
import '../../../domain/entities/class_room.dart';
import '../../../domain/entities/class_teacher.dart';
import '../../../domain/entities/subject.dart';
import '../../../domain/entities/user_profile.dart';
import '../../../domain/repositories/class_repository.dart';

final classRemoteDataSourceProvider = Provider<ClassRemoteDataSource>((ref) {
  return ClassRemoteDataSourceImpl(Supabase.instance.client);
});

final classRepositoryProvider = Provider<ClassRepository>((ref) {
  final remote = ref.watch(classRemoteDataSourceProvider);
  return ClassRepositoryImpl(remote);
});

/// List of classes owned by current teacher
final teacherClassesProvider =
    FutureProvider.autoDispose<List<ClassRoom>>((ref) async {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) return [];
  final repo = ref.watch(classRepositoryProvider);
  return await repo.getTeacherClasses(user.id);
});

/// Single Class Detail
final classDetailProvider =
    FutureProvider.autoDispose.family<ClassRoom, String>((ref, classId) async {
  final repo = ref.watch(classRepositoryProvider);
  return await repo.getClassById(classId);
});

/// Students roster for a specific class
final classStudentsProvider =
    FutureProvider.autoDispose.family<List<UserProfile>, String>((ref, classId) async {
  final repo = ref.watch(classRepositoryProvider);
  return await repo.getClassStudents(classId);
});

/// Teachers roster for a specific class
final classTeachersProvider =
    FutureProvider.autoDispose.family<List<ClassTeacher>, String>((ref, classId) async {
  final repo = ref.watch(classRepositoryProvider);
  return await repo.getClassTeachers(classId);
});

/// Subjects in a specific class
final classSubjectsProvider =
    FutureProvider.autoDispose.family<List<Subject>, String>((ref, classId) async {
  final repo = ref.watch(classRepositoryProvider);
  return await repo.getClassSubjects(classId);
});

/// List of all subjects taught by current teacher across all classes
final teacherSubjectsProvider = FutureProvider.autoDispose<List<Subject>>((ref) async {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) return [];
  final response = await Supabase.instance.client
      .from('subjects')
      .select('*, classes(name, tahun_ajaran, semester), profiles(full_name)')
      .eq('teacher_id', user.id)
      .order('created_at', ascending: false);

  return (response as List<dynamic>)
      .map((json) {
        final map = Map<String, dynamic>.from(json as Map);
        if (map['classes'] != null && map['classes'] is Map) {
          final kelas = map['classes'] as Map;
          final className = kelas['name'] as String?;
          if (className != null) {
            final periode = Periode(
              kelas['tahun_ajaran'] as String? ?? '',
              Semester.fromString(kelas['semester'] as String?),
            );
            map['name'] = '$className - ${map['name']} · ${periode.label}';
          }
        }
        return SubjectModel.fromJson(map);
      })
      .toList();
});

/// Controller for Class actions (create, update, delete, remove student)
class ClassController extends StateNotifier<AsyncValue<void>> {
  ClassController(this._repository, this._ref) : super(const AsyncValue.data(null));

  final ClassRepository _repository;
  final Ref _ref;

  Future<ClassRoom?> createClass({
    required String name,
    String? description,
    String? icon,
    required String tahunAjaran,
    required Semester semester,
  }) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) throw Exception('Pengguna belum login.');

    state = const AsyncValue.loading();
    try {
      final newClass = await _repository.createClass(
        name: name,
        description: description,
        teacherId: user.id,
        icon: icon,
        tahunAjaran: tahunAjaran,
        semester: semester,
      );
      state = const AsyncValue.data(null);
      _ref.invalidate(teacherClassesProvider);
      return newClass;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<ClassRoom?> updateClass({
    required String classId,
    required String name,
    String? description,
    String? icon,
    required String tahunAjaran,
    required Semester semester,
  }) async {
    state = const AsyncValue.loading();
    try {
      final updated = await _repository.updateClass(
        classId: classId,
        name: name,
        description: description,
        icon: icon,
        tahunAjaran: tahunAjaran,
        semester: semester,
      );
      state = const AsyncValue.data(null);
      _ref.invalidate(teacherClassesProvider);
      _ref.invalidate(classDetailProvider(classId));
      return updated;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> deleteClass(String classId) async {
    state = const AsyncValue.loading();
    try {
      await _repository.deleteClass(classId);
      state = const AsyncValue.data(null);
      _ref.invalidate(teacherClassesProvider);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> removeStudent({
    required String classId,
    required String studentId,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _repository.removeStudentFromClass(classId, studentId);
      state = const AsyncValue.data(null);
      _ref.invalidate(classStudentsProvider(classId));
      _ref.invalidate(teacherClassesProvider);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<ClassRoom?> joinClassAsTeacher(String joinCode) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) throw Exception('Pengguna belum login.');

    state = const AsyncValue.loading();
    try {
      final joinedClass = await _repository.joinClassAsTeacher(user.id, joinCode);
      state = const AsyncValue.data(null);
      _ref.invalidate(teacherClassesProvider);
      return joinedClass;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<Subject?> createSubject({
    required String classId,
    required String name,
    String? icon,
  }) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) throw Exception('Pengguna belum login.');

    state = const AsyncValue.loading();
    try {
      final subject = await _repository.createSubject(
        classId: classId,
        teacherId: user.id,
        name: name,
        icon: icon,
      );
      state = const AsyncValue.data(null);
      _ref.invalidate(classSubjectsProvider(classId));
      return subject;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  /// Ganti ikon mapel. Hanya guru pengampu mapel yang boleh (dicek juga di DB).
  Future<void> updateSubjectIcon({
    required String classId,
    required String subjectId,
    required String? icon,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _repository.updateSubjectIcon(subjectId, icon);
      state = const AsyncValue.data(null);
      _ref.invalidate(classSubjectsProvider(classId));
      _ref.invalidate(teacherSubjectsProvider);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> updateTeacherPermissions({
    required String classId,
    required String teacherId,
    required bool canManageStudents,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _repository.updateTeacherPermissions(classId, teacherId, canManageStudents);
      state = const AsyncValue.data(null);
      _ref.invalidate(classTeachersProvider(classId));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> removeTeacher({
    required String classId,
    required String teacherId,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _repository.removeTeacherFromClass(classId, teacherId);
      state = const AsyncValue.data(null);
      _ref.invalidate(classTeachersProvider(classId));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> deleteSubject({
    required String classId,
    required String subjectId,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _repository.deleteSubject(subjectId);
      state = const AsyncValue.data(null);
      _ref.invalidate(classSubjectsProvider(classId));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }
}

final classControllerProvider =
    StateNotifierProvider<ClassController, AsyncValue<void>>((ref) {
  final repo = ref.watch(classRepositoryProvider);
  return ClassController(repo, ref);
});
