import 'package:equatable/equatable.dart';
import '../../../core/constants/app_enums.dart';

class Question extends Equatable {
  const Question({
    required this.id,
    required this.quizId,
    required this.orderIndex,
    required this.type,
    required this.text,
    required this.points,
    this.options = const [],
    this.correctOptionId,
    this.explanation,
    this.topik,
    this.level,
  });

  final String id;
  final String quizId;
  final int orderIndex;
  final QuestionType type;
  final String text;
  final double points;

  /// Daftar opsi pilihan ganda
  final List<AnswerOption> options;

  /// ID opsi benar (hanya ada untuk guru)
  final String? correctOptionId;

  /// Pembahasan soal (hanya ada untuk guru; siswa membacanya lewat RPC
  /// pembahasan_percobaan setelah guru membukanya).
  final String? explanation;

  /// Label opsional untuk analitik per topik/level.
  final String? topik;
  final LevelKognitif? level;

  // Alias untuk kompatibilitas
  List<AnswerOption> get answerOptions => options;

  bool get isMultipleChoice => type == QuestionType.multipleChoice;
  bool get isEssay => type == QuestionType.essay;

  @override
  List<Object?> get props =>
      [id, quizId, orderIndex, type, text, points, options, correctOptionId, explanation, topik, level];
}

class AnswerOption extends Equatable {
  const AnswerOption({
    required this.id,
    required this.questionId,
    required this.text,
    required this.orderIndex,
  });

  final String id;
  final String questionId;
  final String text;
  final int orderIndex;

  @override
  List<Object?> get props => [id, questionId, text, orderIndex];
}
