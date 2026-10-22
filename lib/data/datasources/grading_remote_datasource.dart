import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/repositories/grading_repository.dart';

abstract class GradingRemoteDataSource {
  Future<List<PendingGradingItem>> getPendingGradingAttempts(String teacherId);
  Future<List<EssayAnswerDetail>> getAttemptEssayAnswers(String attemptId);
  Future<Map<String, dynamic>> gradeEssay({
    required String answerId,
    required double score,
  });
}

class GradingRemoteDataSourceImpl implements GradingRemoteDataSource {
  final SupabaseClient _supabase;

  GradingRemoteDataSourceImpl(this._supabase);

  @override
  Future<List<PendingGradingItem>> getPendingGradingAttempts(String teacherId) async {
    final response = await _supabase
        .from('quiz_attempts')
        .select('''
          id, attempt_number, submitted_at, student_id, quiz_id,
          quizzes!inner(id, title, owner_id),
          profiles:student_id(id, full_name),
          attempt_answers(id, score, questions!inner(type))
        ''')
        .eq('quizzes.owner_id', teacherId)
        .eq('status', 'pending_grading')
        .order('submitted_at', ascending: true);

    return (response as List<dynamic>).map((row) {
      final quiz = row['quizzes'] as Map<String, dynamic>;
      final profile = row['profiles'] as Map<String, dynamic>?;
      final answers = row['attempt_answers'] as List<dynamic>? ?? [];

      final pendingEssays = answers.where((a) {
        final q = a['questions'] as Map<String, dynamic>;
        return q['type'] == 'essay' && a['score'] == null;
      }).length;

      return PendingGradingItem(
        attemptId: row['id'] as String,
        quizId: quiz['id'] as String,
        quizTitle: quiz['title'] as String,
        studentId: row['student_id'] as String,
        studentName: profile?['full_name'] as String? ?? 'Siswa',
        attemptNumber: (row['attempt_number'] as num?)?.toInt() ?? 1,
        submittedAt: DateTime.parse(
          row['submitted_at'] as String? ?? DateTime.now().toIso8601String(),
        ),
        pendingEssayCount: pendingEssays,
      );
    }).toList();
  }

  @override
  Future<List<EssayAnswerDetail>> getAttemptEssayAnswers(String attemptId) async {
    final response = await _supabase
        .from('attempt_answers')
        .select('''
          id, question_id, essay_text, attachment_url, score,
          questions!inner(id, text, points, type)
        ''')
        .eq('attempt_id', attemptId)
        .eq('questions.type', 'essay');

    List<String>? parseUrls(dynamic data) {
      if (data == null) return null;
      if (data is String) {
        if (data.startsWith('[')) {
          try { 
            final decoded = jsonDecode(data);
            if (decoded is List) return decoded.map((e) => e.toString()).toList();
          } catch (_) {}
        }
        return [data];
      }
      if (data is List) return data.map((e) => e.toString()).toList();
      return null;
    }

    return (response as List<dynamic>).map((row) {
      final q = row['questions'] as Map<String, dynamic>;
      return EssayAnswerDetail(
        answerId: row['id'] as String,
        questionId: q['id'] as String,
        questionText: q['text'] as String,
        maxPoints: (q['points'] as num?)?.toDouble() ?? 1.0,
        essayText: row['essay_text'] as String?,
        attachmentUrls: parseUrls(row['attachment_url']),
        currentScore: (row['score'] as num?)?.toDouble(),
      );
    }).toList();
  }

  @override
  Future<Map<String, dynamic>> gradeEssay({
    required String answerId,
    required double score,
  }) async {
    // 1. Coba panggil RPC grade_essay_by_teacher
    try {
      final rpcResp = await _supabase.rpc(
        'grade_essay_by_teacher',
        params: {
          'p_answer_id': answerId,
          'p_score': score,
        },
      );
      if (rpcResp != null) {
        return Map<String, dynamic>.from(rpcResp as Map);
      }
    } catch (_) {
      // Jika RPC belum dipasang, lanjut ke Edge Function
    }

    // 2. Edge Function grade-essay
    final response = await _supabase.functions.invoke(
      'grade-essay',
      body: {
        'answer_id': answerId,
        'score': score,
      },
    );

    if (response.status != 200) {
      final errorMsg = response.data?['error'] ?? 'Gagal menyimpan nilai esai.';
      throw Exception(errorMsg);
    }

    return response.data as Map<String, dynamic>;
  }
}
