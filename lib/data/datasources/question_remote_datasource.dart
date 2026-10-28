import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants/app_enums.dart';
import '../models/question_model.dart';

abstract class QuestionRemoteDataSource {
  Future<List<QuestionModel>> getQuestionsByQuizId(String quizId);
  Future<QuestionModel> addQuestion({
    required String quizId,
    required QuestionType type,
    required String text,
    required double points,
    required int orderIndex,
    List<String>? optionTexts,
    int? correctOptionIndex,
    String? explanation,
    String? topik,
    LevelKognitif? level,
  });
  Future<QuestionModel> updateQuestion({
    required String questionId,
    required String quizId,
    required QuestionType type,
    required String text,
    required double points,
    required int orderIndex,
    List<Map<String, dynamic>>? options,
    String? correctOptionId,
    String? explanation,
    String? topik,
    LevelKognitif? level,
  });
  Future<void> deleteQuestion(String questionId);
  Future<void> reorderQuestions(String quizId, List<String> questionIds);
}

/// Kolom soal untuk guru: opsi, kunci, dan pembahasan (dua terakhir privat, RLS).
const _kolomGuru =
    '*, answer_options(*), question_answer_keys(*), question_explanations(explanation)';

class QuestionRemoteDataSourceImpl implements QuestionRemoteDataSource {
  final SupabaseClient _supabase;

  QuestionRemoteDataSourceImpl(this._supabase);

  /// Simpan pembahasan; teks kosong berarti pembahasan dihapus.
  Future<void> _simpanPembahasan(String questionId, String? explanation) async {
    final teks = explanation?.trim() ?? '';
    if (teks.isEmpty) {
      await _supabase
          .from('question_explanations')
          .delete()
          .eq('question_id', questionId);
    } else {
      await _supabase.from('question_explanations').upsert(
        {'question_id': questionId, 'explanation': teks},
        onConflict: 'question_id',
      );
    }
  }

  @override
  Future<List<QuestionModel>> getQuestionsByQuizId(String quizId) async {
    final response = await _supabase
        .from('questions')
        .select(_kolomGuru)
        .eq('quiz_id', quizId)
        .order('order_index', ascending: true);

    return (response as List<dynamic>)
        .map((json) => QuestionModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<QuestionModel> addQuestion({
    required String quizId,
    required QuestionType type,
    required String text,
    required double points,
    required int orderIndex,
    List<String>? optionTexts,
    int? correctOptionIndex,
    String? explanation,
    String? topik,
    LevelKognitif? level,
  }) async {
    // 1. Insert question
    final questionResp = await _supabase
        .from('questions')
        .insert({
          'quiz_id': quizId,
          'type': type.value,
          'text': text,
          'points': points,
          'order_index': orderIndex,
          'topik': rapikanTopik(topik),
          'level_kognitif': level?.nilai,
        })
        .select()
        .single();

    final questionId = questionResp['id'] as String;

    // 2. Insert answer options if multiple choice
    if (type == QuestionType.multipleChoice &&
        optionTexts != null &&
        optionTexts.isNotEmpty) {
      final optionsToInsert = optionTexts.asMap().entries.map((e) {
        return {
          'question_id': questionId,
          'text': e.value,
          'order_index': e.key,
        };
      }).toList();

      final optionsResp = await _supabase
          .from('answer_options')
          .insert(optionsToInsert)
          .select();

      // 3. Set correct answer key if provided
      if (correctOptionIndex != null &&
          correctOptionIndex >= 0 &&
          correctOptionIndex < (optionsResp as List).length) {
        final correctOptionId = optionsResp[correctOptionIndex]['id'] as String;
        await _supabase.from('question_answer_keys').insert({
          'question_id': questionId,
          'correct_option_id': correctOptionId,
        });
      }
    }

    // 4. Pembahasan (opsional)
    if ((explanation ?? '').trim().isNotEmpty) {
      await _simpanPembahasan(questionId, explanation);
    }

    // Return the full question object
    final fullResp = await _supabase
        .from('questions')
        .select(_kolomGuru)
        .eq('id', questionId)
        .single();

    return QuestionModel.fromJson(fullResp);
  }

  @override
  Future<QuestionModel> updateQuestion({
    required String questionId,
    required String quizId,
    required QuestionType type,
    required String text,
    required double points,
    required int orderIndex,
    List<Map<String, dynamic>>? options,
    String? correctOptionId,
    String? explanation,
    String? topik,
    LevelKognitif? level,
  }) async {
    // 1. Update question row
    await _supabase.from('questions').update({
      'type': type.value,
      'text': text,
      'points': points,
      'order_index': orderIndex,
      'topik': rapikanTopik(topik),
      'level_kognitif': level?.nilai,
    }).eq('id', questionId);

    // 2. For multiple choice, update options
    if (type == QuestionType.multipleChoice && options != null) {
      // Clear and re-insert options or update
      await _supabase.from('answer_options').delete().eq('question_id', questionId);
      final optionsToInsert = options.asMap().entries.map((e) {
        return {
          'question_id': questionId,
          'text': e.value['text'],
          'order_index': e.key,
        };
      }).toList();

      final optionsResp = await _supabase
          .from('answer_options')
          .insert(optionsToInsert)
          .select();

      // Update answer key
      await _supabase
          .from('question_answer_keys')
          .delete()
          .eq('question_id', questionId);

      // Determine correct option ID
      String? actualCorrectId = correctOptionId;
      if (options.any((o) => o['is_correct'] == true)) {
        final correctIdx = options.indexWhere((o) => o['is_correct'] == true);
        if (correctIdx != -1 && correctIdx < (optionsResp as List).length) {
          actualCorrectId = optionsResp[correctIdx]['id'] as String;
        }
      }

      if (actualCorrectId != null) {
        await _supabase.from('question_answer_keys').insert({
          'question_id': questionId,
          'correct_option_id': actualCorrectId,
        });
      }
    }

    // 3. Pembahasan: selalu disinkronkan agar bisa dikosongkan juga
    await _simpanPembahasan(questionId, explanation);

    final fullResp = await _supabase
        .from('questions')
        .select(_kolomGuru)
        .eq('id', questionId)
        .single();

    return QuestionModel.fromJson(fullResp);
  }

  @override
  Future<void> deleteQuestion(String questionId) async {
    await _supabase.from('questions').delete().eq('id', questionId);
  }

  @override
  Future<void> reorderQuestions(String quizId, List<String> questionIds) async {
    for (int i = 0; i < questionIds.length; i++) {
      await _supabase
          .from('questions')
          .update({'order_index': i})
          .eq('id', questionIds[i]);
    }
  }
}
