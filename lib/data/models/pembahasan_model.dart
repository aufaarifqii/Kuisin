import '../../core/constants/app_enums.dart';
import '../../domain/entities/pembahasan.dart';

/// Membaca jsonb dari RPC pembahasan_percobaan (lihat migration 027).
PembahasanPercobaan pembahasanDariJson(Map<String, dynamic> json) {
  final dibuka = json['dibuka'] as bool? ?? false;
  if (!dibuka) return const PembahasanPercobaan(dibuka: false);

  final rawSoal = json['soal'] as List<dynamic>? ?? const [];
  return PembahasanPercobaan(
    dibuka: true,
    soal: rawSoal.map((r) {
      final m = Map<String, dynamic>.from(r as Map);
      final rawOpsi = m['options'] as List<dynamic>? ?? const [];
      return PembahasanSoal(
        questionId: m['question_id'] as String,
        type: QuestionType.fromString(m['type'] as String),
        text: m['text'] as String? ?? '',
        points: (m['points'] as num?)?.toDouble() ?? 0,
        options: rawOpsi.map((o) {
          final om = Map<String, dynamic>.from(o as Map);
          return PilihanPembahasan(
            id: om['id'] as String,
            text: om['text'] as String? ?? '',
          );
        }).toList(),
        correctOptionId: m['correct_option_id'] as String?,
        selectedOptionId: m['selected_option_id'] as String?,
        essayText: m['essay_text'] as String?,
        score: (m['score'] as num?)?.toDouble(),
        explanation: m['explanation'] as String?,
      );
    }).toList(),
  );
}
