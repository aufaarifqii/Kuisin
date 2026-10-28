import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/pembahasan.dart';
import '../models/class_room_model.dart';
import '../models/pembahasan_model.dart';
import '../models/question_model.dart';
import '../models/quiz_attempt_model.dart';
import '../models/quiz_model.dart';

abstract class StudentQuizRemoteDataSource {
  Future<List<QuizModel>> getAvailableQuizzes(String studentId);
  Future<List<QuizModel>> getQuizzesBySubject(String subjectId);
  Future<QuizModel> getQuizByAccessCode(String accessCode);
  Future<ClassRoomModel> joinClassByCode(String studentId, String joinCode);
  Future<List<ClassRoomModel>> getJoinedClasses(String studentId);
  Future<QuizAttemptModel> startAttempt(String quizId, {String? accessCode});
  Future<QuizAttemptModel> getAttempt(String attemptId);
  Future<List<QuestionModel>> getAttemptQuestions(String quizId);
  Future<List<AttemptAnswerModel>> getAttemptAnswers(String attemptId);
  Future<PembahasanPercobaan> getPembahasan(String attemptId);
  Future<void> saveAnswer({
    required String attemptId,
    required String questionId,
    String? selectedOptionId,
    String? essayText,
    List<String>? attachmentUrls,
  });
  Future<String> uploadAttachment(String attemptId, String questionId, dynamic fileBytes, String fileName);
  Future<Map<String, dynamic>> submitAttempt(String attemptId);
  Future<List<QuizAttemptModel>> getStudentAttempts(String studentId);
}

class StudentQuizRemoteDataSourceImpl implements StudentQuizRemoteDataSource {
  final SupabaseClient _supabase;

  StudentQuizRemoteDataSourceImpl(this._supabase);

  @override
  Future<List<QuizModel>> getAvailableQuizzes(String studentId) async {
    // 1. Dapatkan daftar kelas yang diikuti siswa
    final memberResp = await _supabase
        .from('class_members')
        .select('class_id')
        .eq('student_id', studentId);

    final classIds =
        (memberResp as List<dynamic>).map((m) => m['class_id'] as String).toList();

    if (classIds.isEmpty) return [];

    // 2. Dapatkan kuis dari mapel yang ada di kelas-kelas tersebut
    final quizSubResp = await _supabase
        .from('quiz_subjects')
        .select('quiz_id, subjects!inner(class_id)')
        .inFilter('subjects.class_id', classIds);

    final quizIds = (quizSubResp as List<dynamic>)
        .map((qs) => qs['quiz_id'] as String)
        .toSet()
        .toList();

    if (quizIds.isEmpty) return [];

    final quizzesResp = await _supabase
        .from('quizzes')
        .select('*, questions(id), quiz_subjects(subject_id, subjects(class_id))')
        .inFilter('id', quizIds)
        .eq('status', 'published')
        .order('created_at', ascending: false);

    return (quizzesResp as List<dynamic>)
        .map((json) => QuizModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<QuizModel>> getQuizzesBySubject(String subjectId) async {
    final response = await _supabase
        .from('quiz_subjects')
        .select('quizzes(*, questions(id))')
        .eq('subject_id', subjectId);

    return (response as List<dynamic>)
        .map((row) {
          final q = row['quizzes'] as Map<String, dynamic>;
          return QuizModel.fromJson(q);
        })
        .where((q) => q.isPublished)
        .toList();
  }

  @override
  Future<QuizModel> getQuizByAccessCode(String accessCode) async {
    final cleanCode = accessCode.toUpperCase().trim();
    try {
      final response = await _supabase.rpc(
        'get_quiz_by_access_code',
        params: {'p_access_code': cleanCode},
      );

      if (response == null) {
        throw Exception('Kode kuis tidak ditemukan atau kuis belum dipublikasikan.');
      }

      return QuizModel.fromJson(response as Map<String, dynamic>);
    } on PostgrestException catch (e) {
      if (e.message.contains('Could not find the function') || e.code == 'PGRST202' || e.code == '42883') {
        try {
          final directResp = await _supabase
              .from('quizzes')
              .select('*, questions(id)')
              .eq('access_code', cleanCode)
              .eq('status', 'published')
              .maybeSingle();

          if (directResp != null) {
            return QuizModel.fromJson(directResp);
          }
        } catch (_) {}

        throw Exception(
          'Fungsi database belum diaktifkan di Supabase. Silakan jalankan file SQL 003_fix_class_quiz_code_access.sql di Supabase SQL Editor.',
        );
      }
      throw Exception(e.message);
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Kode kuis tidak ditemukan atau kuis belum dipublikasikan.');
    }
  }

  @override
  Future<ClassRoomModel> joinClassByCode(String studentId, String joinCode) async {
    final cleanCode = joinCode.toUpperCase().trim();
    try {
      final response = await _supabase.rpc(
        'join_class_by_code',
        params: {'p_join_code': cleanCode},
      );

      if (response == null) {
        throw Exception('Kode kelas tidak valid atau kelas tidak ditemukan.');
      }

      return ClassRoomModel.fromJson(response as Map<String, dynamic>);
    } on PostgrestException catch (e) {
      if (e.message.contains('Could not find the function') || e.code == 'PGRST202' || e.code == '42883') {
        try {
          final classResp = await _supabase
              .from('classes')
              .select()
              .eq('join_code', cleanCode)
              .maybeSingle();

          if (classResp != null) {
            final classId = classResp['id'] as String;
            await _supabase.from('class_members').upsert({
              'class_id': classId,
              'student_id': studentId,
            }, onConflict: 'class_id,student_id');

            return ClassRoomModel.fromJson(classResp);
          }
        } catch (_) {}

        throw Exception(
          'Fungsi database belum diaktifkan di Supabase. Silakan jalankan file SQL 003_fix_class_quiz_code_access.sql di Supabase SQL Editor.',
        );
      }
      throw Exception(e.message);
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Kode kelas tidak valid atau kelas tidak ditemukan.');
    }
  }

  @override
  Future<List<ClassRoomModel>> getJoinedClasses(String studentId) async {
    final response = await _supabase
        .from('class_members')
        .select('classes(*, profiles!classes_teacher_id_fkey(full_name))')
        .eq('student_id', studentId);

    final List<ClassRoomModel> list = [];
    for (final row in response as List<dynamic>) {
      final cMap = Map<String, dynamic>.from(row['classes'] as Map);
      var model = ClassRoomModel.fromJson(cMap);

      if (model.teacherName == null || model.teacherName!.isEmpty) {
        try {
          final teacherProfile = await _supabase
              .from('profiles')
              .select('full_name')
              .eq('id', model.teacherId)
              .maybeSingle();
          if (teacherProfile != null && teacherProfile['full_name'] != null) {
            cMap['teacher_name'] = teacherProfile['full_name'];
            model = ClassRoomModel.fromJson(cMap);
          }
        } catch (_) {}
      }

      list.add(model);
    }

    return list;
  }

  @override
  Future<QuizAttemptModel> startAttempt(String quizId, {String? accessCode}) async {
    final response = await _supabase.functions.invoke(
      'start-attempt',
      body: {
        'quiz_id': quizId,
        if (accessCode != null) 'access_code': accessCode.toUpperCase().trim(),
      },
    );

    if (response.status != 200) {
      final errorMsg =
          response.data?['error'] ?? 'Gagal memulai pengerjaan kuis.';
      throw Exception(errorMsg);
    }

    final data = response.data as Map<String, dynamic>;
    final attemptId = data['id'] ?? data['attempt_id'] as String;

    return await getAttempt(attemptId);
  }

  @override
  Future<QuizAttemptModel> getAttempt(String attemptId) async {
    final response = await _supabase
        .from('quiz_attempts')
        .select('*, quizzes(id, title)')
        .eq('id', attemptId)
        .single();

    return QuizAttemptModel.fromJson(response);
  }

  @override
  Future<List<QuestionModel>> getAttemptQuestions(String quizId) async {
    // KEAMANAN: Jangan sertakan question_answer_keys untuk siswa!
    final response = await _supabase
        .from('questions')
        .select('*, answer_options(*)')
        .eq('quiz_id', quizId)
        .order('order_index', ascending: true);

    return (response as List<dynamic>)
        .map((json) => QuestionModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<AttemptAnswerModel>> getAttemptAnswers(String attemptId) async {
    final response = await _supabase
        .from('attempt_answers')
        .select()
        .eq('attempt_id', attemptId);

    return (response as List<dynamic>)
        .map((json) => AttemptAnswerModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<PembahasanPercobaan> getPembahasan(String attemptId) async {
    // RPC memeriksa sendiri: milik siswa ini, sudah selesai, dan dibuka guru.
    final response = await _supabase.rpc(
      'pembahasan_percobaan',
      params: {'p_attempt_id': attemptId},
    );
    if (response is! Map) return const PembahasanPercobaan(dibuka: false);
    return pembahasanDariJson(Map<String, dynamic>.from(response));
  }

  @override
  Future<void> saveAnswer({
    required String attemptId,
    required String questionId,
    String? selectedOptionId,
    String? essayText,
    List<String>? attachmentUrls,
  }) async {
    final response = await _supabase.functions.invoke(
      'save-answer',
      body: {
        'attempt_id': attemptId,
        'question_id': questionId,
        'selected_option_id': selectedOptionId,
        'essay_text': essayText,
        'attachment_url': attachmentUrls != null ? jsonEncode(attachmentUrls) : null,
      },
    );

    if (response.status != 200) {
      final errorMsg = response.data?['error'] ?? 'Gagal menyimpan jawaban.';
      throw Exception(errorMsg);
    }
  }

  @override
  Future<String> uploadAttachment(String attemptId, String questionId, dynamic fileBytes, String fileName) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final path = '$attemptId/$questionId-$timestamp-$fileName';
    await _supabase.storage.from('essay_attachments').uploadBinary(
          path,
          fileBytes,
          fileOptions: const FileOptions(upsert: true),
        );
    return _supabase.storage.from('essay_attachments').getPublicUrl(path);
  }

  @override
  Future<Map<String, dynamic>> submitAttempt(String attemptId) async {
    final response = await _supabase.functions.invoke(
      'submit-attempt',
      body: {'attempt_id': attemptId},
    );

    if (response.status != 200) {
      final errorMsg = response.data?['error'] ?? 'Gagal mengirim jawaban.';
      throw Exception(errorMsg);
    }

    return response.data as Map<String, dynamic>;
  }

  @override
  Future<List<QuizAttemptModel>> getStudentAttempts(String studentId) async {
    final response = await _supabase
        .from('quiz_attempts')
        .select('*, quizzes(id, title, quiz_subjects(subjects(name, class_id)))')
        .eq('student_id', studentId)
        .order('created_at', ascending: false);

    return (response as List<dynamic>)
        .map((json) => QuizAttemptModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }
}
