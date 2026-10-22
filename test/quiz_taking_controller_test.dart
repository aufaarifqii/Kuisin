import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kuisin/core/constants/app_enums.dart';
import 'package:kuisin/domain/entities/class_room.dart';
import 'package:kuisin/domain/entities/question.dart';
import 'package:kuisin/domain/entities/quiz.dart';
import 'package:kuisin/domain/entities/quiz_attempt.dart';
import 'package:kuisin/domain/repositories/student_quiz_repository.dart';
import 'package:kuisin/presentation/student/quiz_taking/quiz_taking_controller.dart';

/// Repository palsu: mencatat urutan simpan/kirim dan bisa dibuat gagal
/// atau lambat untuk meniru jaringan yang buruk.
class _RepoPalsu implements StudentQuizRepository {
  _RepoPalsu({this.expiresAt});

  final DateTime? expiresAt;

  /// Catatan berurutan, mis. "simpan q1=abc" atau "kirim".
  final log = <String>[];

  /// Simpan berikutnya yang gagal (dikurangi tiap kegagalan); -1 = selalu gagal.
  int gagalSimpan = 0;
  int gagalKirim = 0;
  Duration jedaSimpan = Duration.zero;

  int _simpanBerjalan = 0;
  int simpanBersamaanTerbanyak = 0;

  @override
  Future<QuizAttempt> getAttempt(String attemptId) async => QuizAttempt(
        id: attemptId,
        quizId: 'kuis',
        studentId: 'siswa',
        attemptNumber: 1,
        status: AttemptStatus.inProgress,
        startedAt: DateTime(2026),
        expiresAt: expiresAt,
      );

  @override
  Future<List<Question>> getAttemptQuestions(String quizId) async => const [
        Question(id: 'q1', quizId: 'kuis', orderIndex: 0, type: QuestionType.essay, text: 'Esai 1', points: 10),
        Question(id: 'q2', quizId: 'kuis', orderIndex: 1, type: QuestionType.essay, text: 'Esai 2', points: 10),
        Question(id: 'q3', quizId: 'kuis', orderIndex: 2, type: QuestionType.multipleChoice, text: 'PG', points: 5),
      ];

  @override
  Future<List<AttemptAnswer>> getAttemptAnswers(String attemptId) async => const [];

  @override
  Future<void> saveAnswer({
    required String attemptId,
    required String questionId,
    String? selectedOptionId,
    String? essayText,
    List<String>? attachmentUrls,
  }) async {
    _simpanBerjalan++;
    if (_simpanBerjalan > simpanBersamaanTerbanyak) {
      simpanBersamaanTerbanyak = _simpanBerjalan;
    }
    try {
      if (jedaSimpan > Duration.zero) await Future.delayed(jedaSimpan);
      if (gagalSimpan != 0) {
        if (gagalSimpan > 0) gagalSimpan--;
        log.add('gagal $questionId');
        throw Exception('jaringan putus');
      }
      log.add('simpan $questionId=${selectedOptionId ?? essayText}');
    } finally {
      _simpanBerjalan--;
    }
  }

  @override
  Future<Map<String, dynamic>> submitAttempt(String attemptId) async {
    if (gagalKirim > 0) {
      gagalKirim--;
      log.add('gagal kirim');
      throw Exception('jaringan putus');
    }
    log.add('kirim');
    return {'status': 'graded'};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();

  // Tidak dipakai controller, tetapi wajib ada di interface.
  @override
  Future<List<Quiz>> getAvailableQuizzes(String studentId) => throw UnimplementedError();
  @override
  Future<List<ClassRoom>> getJoinedClasses(String studentId) => throw UnimplementedError();
}

void main() {
  /// Buat controller lalu tunggu _init selesai.
  QuizTakingNotifier mulai(FakeAsync async, _RepoPalsu repo) {
    final n = QuizTakingNotifier(repo, 'percobaan');
    async.flushMicrotasks();
    expect(n.state.isLoading, isFalse);
    return n;
  }

  test('mengetik di dua esai berturut-turut: keduanya tersimpan', () {
    fakeAsync((async) {
      final repo = _RepoPalsu();
      final n = mulai(async, repo);

      n.updateEssayText('q1', 'jawaban satu');
      n.updateEssayText('q2', 'jawaban dua'); // sebelum debounce q1 selesai
      async.elapse(const Duration(seconds: 1));

      expect(repo.log, containsAll(['simpan q1=jawaban satu', 'simpan q2=jawaban dua']));
      expect(n.state.isAutosaving, isFalse);
      n.dispose();
    });
  });

  test('kirim langsung setelah mengetik: esai terakhir disimpan dulu', () {
    fakeAsync((async) {
      final repo = _RepoPalsu();
      final n = mulai(async, repo);

      n.updateEssayText('q1', 'kalimat terakhir');
      n.submitQuiz();
      async.flushMicrotasks();

      expect(repo.log, ['simpan q1=kalimat terakhir', 'kirim']);
      expect(n.state.isSubmitted, isTrue);
      n.dispose();
    });
  });

  test('ganti pilihan cepat: simpanan berurutan dan jawaban terakhir menang', () {
    fakeAsync((async) {
      final repo = _RepoPalsu()..jedaSimpan = const Duration(milliseconds: 300);
      final n = mulai(async, repo);

      n.selectOption('q3', 'A');
      n.selectOption('q3', 'B');
      async.elapse(const Duration(seconds: 2));

      expect(repo.simpanBersamaanTerbanyak, 1);
      expect(repo.log.last, 'simpan q3=B');
      n.dispose();
    });
  });

  test('gagal simpan ditandai, lalu dicoba ulang otomatis', () {
    fakeAsync((async) {
      final repo = _RepoPalsu()..gagalSimpan = 1;
      final n = mulai(async, repo);

      n.selectOption('q3', 'C');
      async.flushMicrotasks();
      expect(n.state.hasUnsavedAnswers, isTrue);

      async.elapse(const Duration(seconds: 6));
      expect(repo.log, ['gagal q3', 'simpan q3=C']);
      expect(n.state.hasUnsavedAnswers, isFalse);
      n.dispose();
    });
  });

  test('kirim manual dibatalkan bila masih ada jawaban yang belum tersimpan', () {
    fakeAsync((async) {
      final repo = _RepoPalsu()..gagalSimpan = -1;
      final n = mulai(async, repo);

      n.selectOption('q3', 'D');
      async.flushMicrotasks();

      Object? galat;
      n.submitQuiz().catchError((Object e) {
        galat = e;
        return null;
      });
      async.flushMicrotasks();

      expect(galat, isNotNull);
      expect('$galat', contains('belum tersimpan'));
      expect(repo.log, isNot(contains('kirim')));
      expect(n.state.isSubmitted, isFalse);
      expect(n.state.isSubmitting, isFalse);
      n.dispose();
    });
  });

  test('waktu habis: dikirim otomatis dan dicoba ulang sampai berhasil', () {
    fakeAsync((async) {
      final repo = _RepoPalsu(expiresAt: DateTime.now().add(const Duration(seconds: 3)))
        ..gagalKirim = 1;
      final n = mulai(async, repo);
      expect(n.state.remainingSeconds, greaterThan(0));

      async.elapse(const Duration(seconds: 4));
      expect(repo.log, contains('gagal kirim'));
      expect(n.state.isSubmitted, isFalse);

      async.elapse(const Duration(seconds: 6));
      expect(repo.log.where((l) => l == 'kirim'), hasLength(1));
      expect(n.state.isSubmitted, isTrue);
      expect(n.state.timeUp, isTrue);
      n.dispose();
    });
  });

  test('waktu habis tetap mengirim walau ada jawaban yang gagal tersimpan', () {
    fakeAsync((async) {
      final repo = _RepoPalsu(expiresAt: DateTime.now().add(const Duration(seconds: 2)))
        ..gagalSimpan = -1;
      final n = mulai(async, repo);

      n.selectOption('q3', 'A');
      async.elapse(const Duration(seconds: 3));

      expect(repo.log, contains('kirim'));
      expect(n.state.timeUp, isTrue);
      n.dispose();
    });
  });

  test('membuka percobaan yang waktunya sudah habis langsung mengirim', () {
    fakeAsync((async) {
      final repo = _RepoPalsu(expiresAt: DateTime.now().subtract(const Duration(minutes: 1)));
      final n = mulai(async, repo);
      async.flushMicrotasks();

      expect(n.state.remainingSeconds, 0);
      expect(repo.log, ['kirim']);
      expect(n.state.timeUp, isTrue);
      n.dispose();
    });
  });
}
