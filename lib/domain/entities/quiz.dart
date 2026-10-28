import 'package:equatable/equatable.dart';
import '../../../core/constants/app_enums.dart';

class Quiz extends Equatable {
  const Quiz({
    required this.id,
    required this.title,
    this.description,
    required this.ownerId,
    required this.status,
    required this.accessMethod,
    this.accessCode,
    this.timeLimitMinutes,
    required this.maxAttempts,
    required this.createdAt,
    this.updatedAt,
    this.questionCount = 0,
    this.attemptCount = 0,
    this.assignedSubjectIds = const [],
    this.assignedClassIds = const [],
    this.icon,
    this.jenis,
    this.bobot,
    this.tampilkanPembahasan = false,
  });

  final String id;
  final String title;
  final String? description;
  final String ownerId;
  final QuizStatus status;
  final QuizAccessMethod accessMethod;
  final String? accessCode;

  /// Null berarti tanpa batas waktu
  final int? timeLimitMinutes;

  final int maxAttempts;
  final DateTime createdAt;
  final DateTime? updatedAt;

  // Denormalized counts (dari join / aggregate)
  final int questionCount;
  final int attemptCount;

  /// Daftar ID Mata Pelajaran yang ditugaskan untuk kuis ini
  final List<String> assignedSubjectIds;

  /// Daftar ID Kelas (berasal dari Mata Pelajaran yang ditugaskan)
  final List<String> assignedClassIds;

  /// Kunci ikon pilihan guru (lihat KuisinIcons). Null = ikon bawaan.
  final String? icon;

  /// Jenis kuis untuk rekap nilai (ulangan harian / latihan / UTS / UAS).
  /// Null berarti kuis belum ikut perhitungan rekap semester.
  final QuizJenis? jenis;

  /// Bobot kuis ini dalam rekap nilai, ditentukan guru pembuatnya.
  /// Null berarti memakai bobot bawaan dari jenisnya.
  final double? bobot;

  /// Saklar guru: siswa yang sudah selesai boleh melihat kunci & pembahasan.
  /// Setelah menyala, kuis tidak bisa dikerjakan ulang (dijaga start-attempt).
  final bool tampilkanPembahasan;

  /// Bobot yang benar-benar dipakai menghitung rekap.
  double? get bobotEfektif => bobot ?? jenis?.bobot.toDouble();

  bool get hasTimeLimit => timeLimitMinutes != null;
  bool get isPublished => status == QuizStatus.published;
  bool get isDraft => status == QuizStatus.draft;
  bool get isClosed => status == QuizStatus.closed;

  @override
  List<Object?> get props => [
        id,
        title,
        description,
        ownerId,
        status,
        accessMethod,
        accessCode,
        timeLimitMinutes,
        maxAttempts,
        createdAt,
        updatedAt,
        assignedSubjectIds,
        assignedClassIds,
        icon,
        jenis,
        bobot,
        tampilkanPembahasan,
      ];
}
