import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants/app_enums.dart';
import '../models/quiz_model.dart';

abstract class QuizRemoteDataSource {
  Future<List<QuizModel>> getTeacherQuizzes(String teacherId);
  Future<QuizModel> getQuizById(String quizId);
  Future<QuizModel> createQuiz(Map<String, dynamic> quizData, List<String>? targetSubjectIds);
  Future<QuizModel> updateQuiz(String quizId, Map<String, dynamic> quizData, List<String>? targetSubjectIds);
  Future<void> updateQuizStatus(String quizId, QuizStatus status);
  Future<void> setTampilkanPembahasan(String quizId, bool tampil);
  Future<void> deleteQuiz(String quizId);
  Future<List<String>> getQuizAssignedSubjectIds(String quizId);
}

class QuizRemoteDataSourceImpl implements QuizRemoteDataSource {
  final SupabaseClient _supabase;

  QuizRemoteDataSourceImpl(this._supabase);

  @override
  Future<List<QuizModel>> getTeacherQuizzes(String teacherId) async {
    try {
      final response = await _supabase
          .from('quizzes')
          .select('*, questions(id), quiz_attempts(id), quiz_subjects(subject_id)')
          .eq('owner_id', teacherId)
          .order('created_at', ascending: false);

      return (response as List<dynamic>)
          .map((json) => QuizModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (_) {
      final response = await _supabase
          .from('quizzes')
          .select('*, questions(id), quiz_attempts(id)')
          .eq('owner_id', teacherId)
          .order('created_at', ascending: false);

      return (response as List<dynamic>)
          .map((json) => QuizModel.fromJson(json as Map<String, dynamic>))
          .toList();
    }
  }

  @override
  Future<QuizModel> getQuizById(String quizId) async {
    try {
      final response = await _supabase
          .from('quizzes')
          .select('*, questions(id), quiz_attempts(id), quiz_subjects(subject_id)')
          .eq('id', quizId)
          .single();

      return QuizModel.fromJson(response);
    } catch (_) {
      final response = await _supabase
          .from('quizzes')
          .select('*, questions(id), quiz_attempts(id)')
          .eq('id', quizId)
          .single();

      return QuizModel.fromJson(response);
    }
  }

  @override
  Future<QuizModel> createQuiz(Map<String, dynamic> quizData, List<String>? targetSubjectIds) async {
    final response = await _supabase
        .from('quizzes')
        .insert(quizData)
        .select()
        .single();

    final quizId = response['id'] as String;

    if (targetSubjectIds != null && targetSubjectIds.isNotEmpty) {
      final quizSubjects = targetSubjectIds
          .map((subjectId) => {'quiz_id': quizId, 'subject_id': subjectId})
          .toList();
      await _supabase.from('quiz_subjects').insert(quizSubjects);
    }

    return QuizModel.fromJson(response);
  }

  @override
  Future<QuizModel> updateQuiz(
    String quizId,
    Map<String, dynamic> quizData,
    List<String>? targetSubjectIds,
  ) async {
    final response = await _supabase
        .from('quizzes')
        .update(quizData)
        .eq('id', quizId)
        .select()
        .single();

    if (targetSubjectIds != null) {
      // Re-sync quiz subjects
      await _supabase.from('quiz_subjects').delete().eq('quiz_id', quizId);
      if (targetSubjectIds.isNotEmpty) {
        final quizSubjects = targetSubjectIds
            .map((subjectId) => {'quiz_id': quizId, 'subject_id': subjectId})
            .toList();
        await _supabase.from('quiz_subjects').insert(quizSubjects);
      }
    }

    return QuizModel.fromJson(response);
  }

  @override
  Future<void> updateQuizStatus(String quizId, QuizStatus status) async {
    await _supabase
        .from('quizzes')
        .update({'status': status.value})
        .eq('id', quizId);
  }

  @override
  Future<void> setTampilkanPembahasan(String quizId, bool tampil) async {
    await _supabase
        .from('quizzes')
        .update({'tampilkan_pembahasan': tampil})
        .eq('id', quizId);
  }

  @override
  Future<void> deleteQuiz(String quizId) async {
    await _supabase.from('quizzes').delete().eq('id', quizId);
  }

  @override
  Future<List<String>> getQuizAssignedSubjectIds(String quizId) async {
    final response = await _supabase
        .from('quiz_subjects')
        .select('subject_id')
        .eq('quiz_id', quizId);

    return (response as List<dynamic>)
        .map((r) => r['subject_id'] as String)
        .toList();
  }
}
