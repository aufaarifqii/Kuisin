import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants/app_enums.dart';
import '../../domain/entities/user_profile.dart';
import '../models/class_room_model.dart';
import '../models/class_teacher_model.dart';
import '../models/subject_model.dart';

abstract class ClassRemoteDataSource {
  Future<List<ClassRoomModel>> getTeacherClasses(String teacherId);
  Future<ClassRoomModel> getClassById(String classId);
  Future<ClassRoomModel> joinClassAsTeacher(String teacherId, String joinCode);
  Future<ClassRoomModel> createClass({
    required String name,
    String? description,
    required String teacherId,
    String? icon,
    required String tahunAjaran,
    required Semester semester,
  });
  Future<ClassRoomModel> updateClass({
    required String classId,
    required String name,
    String? description,
    String? icon,
    required String tahunAjaran,
    required Semester semester,
  });
  Future<void> deleteClass(String classId);
  
  Future<List<UserProfile>> getClassStudents(String classId);
  Future<void> removeStudentFromClass(String classId, String studentId);

  Future<List<ClassTeacherModel>> getClassTeachers(String classId);
  Future<void> updateTeacherPermissions(String classId, String teacherId, bool canManageStudents);
  Future<void> removeTeacherFromClass(String classId, String teacherId);

  Future<List<SubjectModel>> getClassSubjects(String classId);
  Future<SubjectModel> createSubject({
    required String classId,
    required String teacherId,
    required String name,
    String? icon,
  });
  Future<void> updateSubject(String subjectId, String name);
  Future<void> updateSubjectIcon(String subjectId, String? icon);
  Future<void> deleteSubject(String subjectId);
}

class ClassRemoteDataSourceImpl implements ClassRemoteDataSource {
  final SupabaseClient _supabase;

  ClassRemoteDataSourceImpl(this._supabase);

  @override
  Future<List<ClassRoomModel>> getTeacherClasses(String teacherId) async {
    final List<ClassRoomModel> results = [];
    final Set<String> addedClassIds = {};

    // 1. Cari kelas di mana guru adalah wali kelas
    try {
      final ownerClasses = await _supabase
          .from('classes')
          .select('*, class_members(id), profiles(full_name)')
          .eq('teacher_id', teacherId);

      for (final row in ownerClasses as List<dynamic>) {
        if (row == null || row is! Map) continue;
        final cMap = Map<String, dynamic>.from(row);
        var model = ClassRoomModel.fromJson(cMap);
        if (addedClassIds.contains(model.id)) continue;

        if (model.teacherName == null || model.teacherName!.isEmpty) {
          try {
            final profile = await _supabase
                .from('profiles')
                .select('full_name')
                .eq('id', model.teacherId)
                .maybeSingle();
            if (profile != null && profile['full_name'] != null) {
              cMap['teacher_name'] = profile['full_name'];
              model = ClassRoomModel.fromJson(cMap);
            }
          } catch (_) {}
        }
        results.add(model);
        addedClassIds.add(model.id);
      }
    } catch (_) {}

    // 2. Cari kelas di mana guru hanya gabung sebagai guru mapel
    try {
      final joinedClasses = await _supabase
          .from('class_teachers')
          .select('classes(*, class_members(id), profiles(full_name))')
          .eq('teacher_id', teacherId);

      for (final row in joinedClasses as List<dynamic>) {
        if (row == null || row is! Map) continue;
        final rawClass = row['classes'];
        if (rawClass == null || rawClass is! Map) continue;

        final cMap = Map<String, dynamic>.from(rawClass);
        var model = ClassRoomModel.fromJson(cMap);
        if (addedClassIds.contains(model.id)) continue;

        if (model.teacherName == null || model.teacherName!.isEmpty) {
          try {
            final profile = await _supabase
                .from('profiles')
                .select('full_name')
                .eq('id', model.teacherId)
                .maybeSingle();
            if (profile != null && profile['full_name'] != null) {
              cMap['teacher_name'] = profile['full_name'];
              model = ClassRoomModel.fromJson(cMap);
            }
          } catch (_) {}
        }
        results.add(model);
        addedClassIds.add(model.id);
      }
    } catch (_) {}

    // Sort by created_at desc
    results.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return results;
  }

  @override
  Future<ClassRoomModel> getClassById(String classId) async {
    final response = await _supabase
        .from('classes')
        .select('*, class_members(id), profiles(full_name)')
        .eq('id', classId)
        .single();

    final cMap = Map<String, dynamic>.from(response as Map);
    var model = ClassRoomModel.fromJson(cMap);
    if (model.teacherName == null || model.teacherName!.isEmpty) {
      try {
        final profile = await _supabase
            .from('profiles')
            .select('full_name')
            .eq('id', model.teacherId)
            .maybeSingle();
        if (profile != null && profile['full_name'] != null) {
          cMap['teacher_name'] = profile['full_name'];
          model = ClassRoomModel.fromJson(cMap);
        }
      } catch (_) {}
    }

    return model;
  }

  @override
  Future<ClassRoomModel> joinClassAsTeacher(String teacherId, String joinCode) async {
    final cleanCode = joinCode.toUpperCase().trim();
    final response = await _supabase.rpc(
      'join_class_by_code',
      params: {'p_join_code': cleanCode},
    );

    if (response == null) {
      throw Exception('Kode kelas tidak valid atau kelas tidak ditemukan.');
    }

    return ClassRoomModel.fromJson(response as Map<String, dynamic>);
  }

  @override
  Future<ClassRoomModel> createClass({
    required String name,
    String? description,
    required String teacherId,
    String? icon,
    required String tahunAjaran,
    required Semester semester,
  }) async {
    final response = await _supabase
        .from('classes')
        .insert({
          'name': name,
          'description': description,
          'teacher_id': teacherId,
          if (icon != null) 'icon': icon,
          'tahun_ajaran': tahunAjaran,
          'semester': semester.value,
        })
        .select()
        .single();

    return ClassRoomModel.fromJson(response);
  }

  @override
  Future<ClassRoomModel> updateClass({
    required String classId,
    required String name,
    String? description,
    String? icon,
    required String tahunAjaran,
    required Semester semester,
  }) async {
    final response = await _supabase
        .from('classes')
        .update({
          'name': name,
          'description': description,
          if (icon != null) 'icon': icon,
          'tahun_ajaran': tahunAjaran,
          'semester': semester.value,
        })
        .eq('id', classId)
        .select()
        .single();

    return ClassRoomModel.fromJson(response);
  }

  @override
  Future<void> deleteClass(String classId) async {
    await _supabase.from('classes').delete().eq('id', classId);
  }

  @override
  Future<List<UserProfile>> getClassStudents(String classId) async {
    final response = await _supabase
        .from('class_members')
        .select('profiles(id, full_name, role, created_at, xp)')
        .eq('class_id', classId);

    return (response as List<dynamic>).map((row) {
      final p = row['profiles'] as Map<String, dynamic>;
      return UserProfile(
        id: p['id'] as String,
        fullName: p['full_name'] as String,
        role: UserRole.fromString(p['role'] as String),
        createdAt: DateTime.parse(p['created_at'] as String),
        xp: (p['xp'] as num?)?.toInt() ?? 0,
      );
    }).toList();
  }

  @override
  Future<void> removeStudentFromClass(String classId, String studentId) async {
    await _supabase
        .from('class_members')
        .delete()
        .eq('class_id', classId)
        .eq('student_id', studentId);
  }

  @override
  Future<List<ClassTeacherModel>> getClassTeachers(String classId) async {
    final response = await _supabase
        .from('class_teachers')
        .select('*, profiles(full_name)')
        .eq('class_id', classId);

    final List<ClassTeacherModel> list = [];
    for (final row in response as List<dynamic>) {
      final tMap = Map<String, dynamic>.from(row as Map);
      var model = ClassTeacherModel.fromJson(tMap);
      if (model.teacherName == null || model.teacherName!.isEmpty) {
        try {
          final profile = await _supabase
              .from('profiles')
              .select('full_name')
              .eq('id', model.teacherId)
              .maybeSingle();
          if (profile != null && profile['full_name'] != null) {
            tMap['teacher_name'] = profile['full_name'];
            model = ClassTeacherModel.fromJson(tMap);
          }
        } catch (_) {}
      }
      list.add(model);
    }

    return list;
  }

  @override
  Future<void> updateTeacherPermissions(String classId, String teacherId, bool canManageStudents) async {
    await _supabase
        .from('class_teachers')
        .update({'can_manage_students': canManageStudents})
        .eq('class_id', classId)
        .eq('teacher_id', teacherId);
  }

  @override
  Future<void> removeTeacherFromClass(String classId, String teacherId) async {
    await _supabase
        .from('class_teachers')
        .delete()
        .eq('class_id', classId)
        .eq('teacher_id', teacherId);
  }

  @override
  Future<List<SubjectModel>> getClassSubjects(String classId) async {
    final response = await _supabase
        .from('subjects')
        .select('*, quiz_subjects(quiz_id), profiles(full_name)')
        .eq('class_id', classId)
        .order('created_at', ascending: true);

    final List<SubjectModel> list = [];
    for (final row in response as List<dynamic>) {
      final sMap = Map<String, dynamic>.from(row as Map);
      var model = SubjectModel.fromJson(sMap);
      if (model.teacherName == null || model.teacherName!.isEmpty) {
        try {
          final profile = await _supabase
              .from('profiles')
              .select('full_name')
              .eq('id', model.teacherId)
              .maybeSingle();
          if (profile != null && profile['full_name'] != null) {
            sMap['teacher_name'] = profile['full_name'];
            model = SubjectModel.fromJson(sMap);
          }
        } catch (_) {}
      }
      list.add(model);
    }

    return list;
  }

  @override
  Future<SubjectModel> createSubject({
    required String classId,
    required String teacherId,
    required String name,
    String? icon,
  }) async {
    final response = await _supabase
        .from('subjects')
        .insert({
          'class_id': classId,
          'teacher_id': teacherId,
          'name': name,
          if (icon != null) 'icon': icon,
        })
        .select()
        .single();
        
    return SubjectModel.fromJson(response);
  }

  @override
  Future<void> updateSubject(String subjectId, String name) async {
    await _supabase
        .from('subjects')
        .update({'name': name})
        .eq('id', subjectId);
  }

  @override
  Future<void> updateSubjectIcon(String subjectId, String? icon) async {
    await _supabase
        .from('subjects')
        .update({'icon': icon})
        .eq('id', subjectId);
  }

  @override
  Future<void> deleteSubject(String subjectId) async {
    await _supabase.from('subjects').delete().eq('id', subjectId);
  }
}
