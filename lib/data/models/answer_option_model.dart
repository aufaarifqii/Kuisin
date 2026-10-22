import '../../domain/entities/question.dart';

class AnswerOptionModel extends AnswerOption {
  const AnswerOptionModel({
    required super.id,
    required super.questionId,
    required super.text,
    required super.orderIndex,
  });

  factory AnswerOptionModel.fromJson(Map<String, dynamic> json) {
    return AnswerOptionModel(
      id: json['id'] as String,
      questionId: json['question_id'] as String,
      text: json['text'] as String,
      orderIndex: (json['order_index'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'question_id': questionId,
      'text': text,
      'order_index': orderIndex,
    };
  }

  AnswerOption toEntity() => this;
}
