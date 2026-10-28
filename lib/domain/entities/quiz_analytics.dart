import 'package:equatable/equatable.dart';
import '../../core/constants/app_enums.dart';

class QuestionAccuracyItem extends Equatable {
  final String questionId;
  final int orderIndex;
  final String text;
  final String type;
  final double points;
  final int totalAnswers;
  final int correctAnswers;
  final double averageScore;
  final String? topik;
  final LevelKognitif? level;

  const QuestionAccuracyItem({
    required this.questionId,
    required this.orderIndex,
    required this.text,
    required this.type,
    required this.points,
    required this.totalAnswers,
    required this.correctAnswers,
    required this.averageScore,
    this.topik,
    this.level,
  });

  /// Persentase akurasi (0 - 100)
  double get accuracyPercentage =>
      totalAnswers > 0 ? (averageScore / points) * 100 : 0.0;

  bool get isDifficult => totalAnswers > 0 && accuracyPercentage < 50.0;

  @override
  List<Object?> get props => [
        questionId,
        orderIndex,
        text,
        type,
        points,
        totalAnswers,
        correctAnswers,
        averageScore,
        topik,
        level,
      ];
}

class StudentAttemptSummary extends Equatable {
  final String attemptId;
  final String studentId;
  final String studentName;
  final int attemptNumber;
  final double score;
  final double maxScore;
  final DateTime submittedAt;
  final int violationCount;
  final List<dynamic> violationLogs;

  const StudentAttemptSummary({
    required this.attemptId,
    required this.studentId,
    required this.studentName,
    required this.attemptNumber,
    required this.score,
    required this.maxScore,
    required this.submittedAt,
    this.violationCount = 0,
    this.violationLogs = const [],
  });

  double get percentage => maxScore > 0 ? (score / maxScore) * 100 : 0.0;

  @override
  List<Object?> get props => [
        attemptId,
        studentId,
        studentName,
        attemptNumber,
        score,
        maxScore,
        submittedAt,
        violationCount,
        violationLogs,
      ];
}

class QuizAnalytics extends Equatable {
  final String quizId;
  final String quizTitle;
  final int totalParticipants;
  final int totalGradedAttempts;
  final double averageScore;
  final double highestScore;
  final double lowestScore;
  final double passingRate; // % siswa dengan nilai >= 65
  final List<int> scoreDistribution; // 5 bins: 0-20, 21-40, 41-60, 61-80, 81-100
  final List<QuestionAccuracyItem> questionStats;
  final List<StudentAttemptSummary> studentRankings;

  const QuizAnalytics({
    required this.quizId,
    required this.quizTitle,
    required this.totalParticipants,
    required this.totalGradedAttempts,
    required this.averageScore,
    required this.highestScore,
    required this.lowestScore,
    required this.passingRate,
    required this.scoreDistribution,
    required this.questionStats,
    required this.studentRankings,
  });

  @override
  List<Object?> get props => [
        quizId,
        quizTitle,
        totalParticipants,
        totalGradedAttempts,
        averageScore,
        highestScore,
        lowestScore,
        passingRate,
        scoreDistribution,
        questionStats,
        studentRankings,
      ];
}

/// Penguasaan kelas pada satu kelompok soal (satu topik atau satu level).
class PenguasaanKelompok extends Equatable {
  const PenguasaanKelompok({
    required this.label,
    required this.jumlahSoal,
    required this.persen,
    this.level,
  });

  final String label;
  final int jumlahSoal;

  /// Rata-rata skor kelas di kelompok ini, 0–100, ditimbang bobot poin
  /// (soal 20 poin lebih berpengaruh daripada soal 5 poin).
  final double persen;

  /// Terisi bila kelompoknya adalah level kognitif.
  final LevelKognitif? level;

  bool get lemah => persen < 50;

  @override
  List<Object?> get props => [label, jumlahSoal, persen, level];
}

/// Kelompokkan butir soal per topik, urut dari yang paling lemah.
/// Topik dibandingkan tanpa membedakan huruf besar/kecil; label memakai
/// tulisan pertama yang ditemukan. Soal tanpa topik atau belum dijawab
/// siapa pun tidak dihitung.
List<PenguasaanKelompok> penguasaanPerTopik(List<QuestionAccuracyItem> soal) {
  final kelompok = <String, List<QuestionAccuracyItem>>{};
  final label = <String, String>{};
  for (final q in soal) {
    final t = q.topik?.trim();
    if (t == null || t.isEmpty || q.totalAnswers == 0) continue;
    final kunci = t.toLowerCase();
    label.putIfAbsent(kunci, () => t);
    kelompok.putIfAbsent(kunci, () => []).add(q);
  }
  final hasil = [
    for (final e in kelompok.entries)
      PenguasaanKelompok(
        label: label[e.key]!,
        jumlahSoal: e.value.length,
        persen: _persen(e.value),
      ),
  ]..sort((a, b) => a.persen.compareTo(b.persen));
  return hasil;
}

/// Kelompokkan butir soal per level kognitif, urut L1 → L3.
List<PenguasaanKelompok> penguasaanPerLevel(List<QuestionAccuracyItem> soal) {
  final hasil = <PenguasaanKelompok>[];
  for (final l in LevelKognitif.values) {
    final isi =
        soal.where((q) => q.level == l && q.totalAnswers > 0).toList();
    if (isi.isEmpty) continue;
    hasil.add(PenguasaanKelompok(
      label: l.label,
      jumlahSoal: isi.length,
      persen: _persen(isi),
      level: l,
    ));
  }
  return hasil;
}

double _persen(List<QuestionAccuracyItem> soal) {
  final poin = soal.fold<double>(0, (a, q) => a + q.points);
  if (poin <= 0) return 0;
  final skor = soal.fold<double>(0, (a, q) => a + q.averageScore);
  return (skor / poin * 100).clamp(0, 100).toDouble();
}
