/// Status percobaan kuis — kanonis untuk seluruh lapisan aplikasi.
/// Harus konsisten antara: SQL enum, Edge Functions, dan Flutter.
enum AttemptStatus {
  inProgress('in_progress'),
  submitted('submitted'),
  pendingGrading('pending_grading'),
  graded('graded'),
  expired('expired');

  const AttemptStatus(this.value);
  final String value;

  static AttemptStatus fromString(String value) {
    return AttemptStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => throw ArgumentError('Unknown AttemptStatus: $value'),
    );
  }

  bool get isActive => this == AttemptStatus.inProgress;
  bool get isFinished =>
      this == AttemptStatus.graded || this == AttemptStatus.expired;
  bool get isFinal => this == AttemptStatus.graded;
  bool get needsGrading => this == AttemptStatus.pendingGrading;

  String get label {
    switch (this) {
      case AttemptStatus.inProgress:
        return 'Sedang Dikerjakan';
      case AttemptStatus.submitted:
        return 'Dikirim';
      case AttemptStatus.pendingGrading:
        return 'Menunggu Penilaian';
      case AttemptStatus.graded:
        return 'Selesai Dinilai';
      case AttemptStatus.expired:
        return 'Kedaluwarsa';
    }
  }
}

/// Tipe soal
enum QuestionType {
  multipleChoice('multiple_choice'),
  essay('essay');

  const QuestionType(this.value);
  final String value;

  static QuestionType fromString(String value) {
    return QuestionType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => throw ArgumentError('Unknown QuestionType: $value'),
    );
  }

  String get label =>
      this == QuestionType.multipleChoice ? 'Pilihan Ganda' : 'Esai';
}

/// Level kognitif soal, mengikuti level AKM. Disimpan sebagai angka 1–3
/// di kolom questions.level_kognitif.
enum LevelKognitif {
  pemahaman(1, 'Pemahaman', 'Mengingat & memahami konsep (C1–C2)'),
  penerapan(2, 'Penerapan', 'Memakai konsep pada soal rutin (C3)'),
  penalaran(3, 'Penalaran', 'Menganalisis, menilai, mencipta (C4–C6)');

  const LevelKognitif(this.nilai, this.label, this.keterangan);
  final int nilai;
  final String label;
  final String keterangan;

  String get kode => 'L$nilai';

  static LevelKognitif? dariNilai(Object? v) {
    final n = v is num ? v.toInt() : int.tryParse('${v ?? ''}');
    for (final l in LevelKognitif.values) {
      if (l.nilai == n) return l;
    }
    return null;
  }
}

/// Status kuis
enum QuizStatus {
  draft('draft'),
  published('published'),
  closed('closed');

  const QuizStatus(this.value);
  final String value;

  static QuizStatus fromString(String value) {
    return QuizStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => throw ArgumentError('Unknown QuizStatus: $value'),
    );
  }

  String get label {
    switch (this) {
      case QuizStatus.draft:
        return 'Draft';
      case QuizStatus.published:
        return 'Dipublikasikan';
      case QuizStatus.closed:
        return 'Ditutup';
    }
  }
}

/// Metode akses kuis
enum QuizAccessMethod {
  code('code'),
  classRoom('class'),
  both('both');

  const QuizAccessMethod(this.value);
  final String value;

  static QuizAccessMethod fromString(String value) {
    return QuizAccessMethod.values.firstWhere(
      (e) => e.value == value,
      orElse: () => throw ArgumentError('Unknown QuizAccessMethod: $value'),
    );
  }

  String get label {
    switch (this) {
      case QuizAccessMethod.code:
        return 'Kode Akses';
      case QuizAccessMethod.classRoom:
        return 'Kelas';
      case QuizAccessMethod.both:
        return 'Kode & Kelas';
    }
  }
}

/// Jenis kuis untuk rekap nilai semester.
/// Nilai `value` dan `bobot` WAJIB sama dengan isi tabel `bobot_jenis` di database.
enum QuizJenis {
  ulanganHarian('ulangan_harian', 'Ulangan Harian', 30),
  latihan('latihan', 'Latihan / Tugas', 20),
  uts('uts', 'UTS', 25),
  uas('uas', 'UAS', 25);

  const QuizJenis(this.value, this.label, this.bobot);
  final String value;
  final String label;
  final int bobot;

  /// Null bukan error: kuis lama belum punya jenis dan memang
  /// tidak ikut rekap sampai gurunya mengisi.
  static QuizJenis? fromString(String? value) {
    if (value == null) return null;
    for (final jenis in QuizJenis.values) {
      if (jenis.value == value) return jenis;
    }
    return null;
  }
}

/// Semester sebuah kelas (satu kelas = satu semester).
/// Nilai `value` WAJIB sama dengan constraint `classes_semester_valid`.
enum Semester {
  ganjil('ganjil', 'Ganjil'),
  genap('genap', 'Genap');

  const Semester(this.value, this.label);
  final String value;
  final String label;

  /// Kelas lama tanpa semester mengikuti default database: ganjil.
  static Semester fromString(String? value) => Semester.values.firstWhere(
        (s) => s.value == value,
        orElse: () => Semester.ganjil,
      );
}

/// Peran pengguna
enum UserRole {
  teacher('teacher'),
  student('student');

  const UserRole(this.value);
  final String value;

  static UserRole fromString(String value) {
    return UserRole.values.firstWhere(
      (e) => e.value == value,
      orElse: () => throw ArgumentError('Unknown UserRole: $value'),
    );
  }

  bool get isTeacher => this == UserRole.teacher;
  bool get isStudent => this == UserRole.student;
}
