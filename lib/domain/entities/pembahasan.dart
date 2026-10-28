import 'package:equatable/equatable.dart';
import '../../core/constants/app_enums.dart';
import '../../core/utils/acak.dart';

/// Hasil RPC pembahasan_percobaan untuk satu percobaan siswa.
class PembahasanPercobaan extends Equatable {
  const PembahasanPercobaan({required this.dibuka, this.soal = const []});

  /// False = guru belum membuka pembahasan (atau siswa masih punya
  /// percobaan aktif di kuis ini).
  final bool dibuka;
  final List<PembahasanSoal> soal;

  @override
  List<Object?> get props => [dibuka, soal];
}

class PembahasanSoal extends Equatable {
  const PembahasanSoal({
    required this.questionId,
    required this.type,
    required this.text,
    required this.points,
    this.options = const [],
    this.correctOptionId,
    this.selectedOptionId,
    this.essayText,
    this.score,
    this.explanation,
  });

  final String questionId;
  final QuestionType type;
  final String text;
  final double points;
  final List<PilihanPembahasan> options;
  final String? correctOptionId;
  final String? selectedOptionId;
  final String? essayText;

  /// Nilai jawaban ini (null = esai belum dinilai / tidak dijawab).
  final double? score;
  final String? explanation;

  /// Salinan dengan urutan opsi lain (disamakan dengan saat mengerjakan).
  PembahasanSoal denganOpsi(List<PilihanPembahasan> opsi) => PembahasanSoal(
        questionId: questionId,
        type: type,
        text: text,
        points: points,
        options: opsi,
        correctOptionId: correctOptionId,
        selectedOptionId: selectedOptionId,
        essayText: essayText,
        score: score,
        explanation: explanation,
      );

  bool get isMultipleChoice => type == QuestionType.multipleChoice;
  bool get dijawab =>
      isMultipleChoice ? selectedOptionId != null : (essayText ?? '').trim().isNotEmpty;
  bool get benar =>
      isMultipleChoice && selectedOptionId != null && selectedOptionId == correctOptionId;

  @override
  List<Object?> get props => [
        questionId,
        type,
        text,
        points,
        options,
        correctOptionId,
        selectedOptionId,
        essayText,
        score,
        explanation,
      ];
}

class PilihanPembahasan extends Equatable {
  const PilihanPembahasan({required this.id, required this.text});
  final String id;
  final String text;

  @override
  List<Object?> get props => [id, text];
}

/// Susun pembahasan dengan urutan soal & opsi yang sama seperti saat siswa
/// mengerjakan (lihat susunUntukPercobaan di question.dart).
List<PembahasanSoal> susunPembahasan(
    List<PembahasanSoal> soal, String attemptId) {
  return [
    for (final s in acakStabil(soal, attemptId, id: (s) => s.questionId))
      s.denganOpsi(acakStabil(s.options, attemptId,
          id: (o) => o.id, teks: (o) => o.text)),
  ];
}
