import '../../core/constants/app_enums.dart';
import '../../domain/entities/question.dart';
import 'answer_option_model.dart';

class QuestionModel extends Question {
  const QuestionModel({
    required super.id,
    required super.quizId,
    required super.orderIndex,
    required super.type,
    required super.text,
    required super.points,
    super.options = const [],
    super.correctOptionId,
    super.explanation,
    super.topik,
    super.level,
  });

  factory QuestionModel.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['answer_options'] as List<dynamic>?;
    final options = rawOptions != null
        ? rawOptions
            .map((o) => AnswerOptionModel.fromJson(o as Map<String, dynamic>))
            .toList()
        : <AnswerOption>[];

    // correct_option_id dari join question_answer_keys (hanya tersedia bagi guru)
    String? correctOptionId;
    if (json['question_answer_keys'] != null) {
      if (json['question_answer_keys'] is List &&
          (json['question_answer_keys'] as List).isNotEmpty) {
        correctOptionId =
            json['question_answer_keys'][0]['correct_option_id'] as String?;
      } else if (json['question_answer_keys'] is Map) {
        correctOptionId =
            json['question_answer_keys']['correct_option_id'] as String?;
      }
    }

    // explanation dari join question_explanations (hanya tersedia bagi guru).
    // Relasi satu-ke-satu, jadi PostgREST bisa mengembalikan Map atau List.
    String? explanation;
    final rawExpl = json['question_explanations'];
    if (rawExpl is Map) {
      explanation = rawExpl['explanation'] as String?;
    } else if (rawExpl is List && rawExpl.isNotEmpty) {
      explanation = (rawExpl.first as Map)['explanation'] as String?;
    }

    return QuestionModel(
      id: json['id'] as String,
      quizId: json['quiz_id'] as String,
      orderIndex: (json['order_index'] as num?)?.toInt() ?? 0,
      type: QuestionType.fromString(json['type'] as String),
      text: json['text'] as String,
      points: (json['points'] as num?)?.toDouble() ?? 1.0,
      options: options,
      correctOptionId: correctOptionId,
      explanation: explanation,
      topik: rapikanTopik(json['topik'] as String?),
      level: LevelKognitif.dariNilai(json['level_kognitif']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'quiz_id': quizId,
      'order_index': orderIndex,
      'type': type.value,
      'text': text,
      'points': points,
      'topik': topik,
      'level_kognitif': level?.nilai,
    };
  }

  Question toEntity() => this;
}

/// Topik kosong menjadi null; spasi berlebih dirapikan dan panjang dibatasi
/// 60 karakter (sesuai CHECK di migration 028). Huruf besar/kecil
/// dibiarkan ("pH larutan"); analitik mengelompokkan tanpa membedakannya.
String? rapikanTopik(String? topik) {
  final t = (topik ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
  if (t.isEmpty) return null;
  return t.length > 60 ? t.substring(0, 60).trim() : t;
}
