import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/entities/question.dart';
import '../../../domain/entities/quiz.dart';
import '../../../domain/entities/quiz_attempt.dart';
import '../../../domain/repositories/student_quiz_repository.dart';
import '../student_quiz_providers.dart';
import '../../shared/widgets/ui_states.dart';

class QuizTakingState {
  final bool isLoading;
  final String? errorMessage;
  final QuizAttempt? attempt;
  final Quiz? quiz;
  final List<Question> questions;
  final int currentIndex;
  final Map<String, String> answers; // questionId -> optionId / essayText
  final Map<String, List<String>> attachments; // questionId -> list of attachmentUrls
  final int? remainingSeconds;
  final bool isAutosaving;
  final bool isSubmitting;
  final bool isSubmitted;
  /// Ada jawaban yang gagal disimpan ke server dan sedang dicoba ulang.
  final bool hasUnsavedAnswers;
  /// Kuis terkirim otomatis karena waktunya habis.
  final bool timeUp;

  const QuizTakingState({
    this.isLoading = true,
    this.errorMessage,
    this.attempt,
    this.quiz,
    this.questions = const [],
    this.currentIndex = 0,
    this.answers = const {},
    this.attachments = const {},
    this.remainingSeconds,
    this.isAutosaving = false,
    this.isSubmitting = false,
    this.isSubmitted = false,
    this.hasUnsavedAnswers = false,
    this.timeUp = false,
  });

  Question? get currentQuestion =>
      questions.isNotEmpty && currentIndex < questions.length
          ? questions[currentIndex]
          : null;

  int get totalQuestions => questions.length;
  int get answeredCount => answers.length;
  bool isQuestionAnswered(String questionId) => (answers.containsKey(questionId) && answers[questionId]!.isNotEmpty) || attachments.containsKey(questionId);

  QuizTakingState copyWith({
    bool? isLoading,
    String? errorMessage,
    QuizAttempt? attempt,
    Quiz? quiz,
    List<Question>? questions,
    int? currentIndex,
    Map<String, String>? answers,
    Map<String, List<String>>? attachments,
    int? remainingSeconds,
    bool? isAutosaving,
    bool? isSubmitting,
    bool? isSubmitted,
    bool? hasUnsavedAnswers,
    bool? timeUp,
  }) {
    return QuizTakingState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      attempt: attempt ?? this.attempt,
      quiz: quiz ?? this.quiz,
      questions: questions ?? this.questions,
      currentIndex: currentIndex ?? this.currentIndex,
      answers: answers ?? this.answers,
      attachments: attachments ?? this.attachments,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      isAutosaving: isAutosaving ?? this.isAutosaving,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isSubmitted: isSubmitted ?? this.isSubmitted,
      hasUnsavedAnswers: hasUnsavedAnswers ?? this.hasUnsavedAnswers,
      timeUp: timeUp ?? this.timeUp,
    );
  }
}

class QuizTakingNotifier
    extends StateNotifier<QuizTakingState> {
  final StudentQuizRepository _repository;
  final String _attemptId;
  Timer? _countdownTimer;

  // Simpanan jawaban per soal. Tiap soal punya timer debounce esai dan
  // antrean simpan sendiri, supaya pindah soal tidak membatalkan simpanan
  // soal sebelumnya dan simpanan lama tidak menimpa jawaban yang lebih baru.
  final Map<String, Timer> _essayTimers = {};
  final Map<String, Future<bool>> _saveQueue = {};
  final Set<String> _unsaved = {};
  int _savesInFlight = 0;
  Timer? _retryTimer;

  QuizTakingNotifier(this._repository, this._attemptId)
      : super(const QuizTakingState()) {
    _init();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _retryTimer?.cancel();
    for (final t in _essayTimers.values) {
      t.cancel();
    }
    super.dispose();
  }

  Future<void> _init() async {
    try {
      state = state.copyWith(isLoading: true, errorMessage: null);

      // 1. Fetch Attempt
      final attempt = await _repository.getAttempt(_attemptId);
      // Urutan soal & opsi diacak per siswa (tetap sama bila dibuka ulang),
      // supaya "nomor 1 apa?" atau "jawabannya B" tidak berguna bagi teman.
      final questions = susunUntukPercobaan(
          await _repository.getAttemptQuestions(attempt.quizId), attempt.id);
      final existingAnswers =
          await _repository.getAttemptAnswers(_attemptId);

      final Map<String, String> answersMap = {};
      final Map<String, List<String>> attachmentsMap = {};
      for (final ans in existingAnswers) {
        if (ans.selectedOptionId != null) {
          answersMap[ans.questionId] = ans.selectedOptionId!;
        } else if (ans.essayText != null) {
          answersMap[ans.questionId] = ans.essayText!;
        }
        if (ans.attachmentUrls != null && ans.attachmentUrls!.isNotEmpty) {
          attachmentsMap[ans.questionId] = ans.attachmentUrls!;
        }
      }

      int? remaining;
      if (attempt.expiresAt != null) {
        final diff = attempt.expiresAt!.difference(DateTime.now()).inSeconds;
        remaining = diff > 0 ? diff : 0;
      }

      state = state.copyWith(
        isLoading: false,
        attempt: attempt,
        questions: questions,
        answers: answersMap,
        attachments: attachmentsMap,
        remainingSeconds: remaining,
        currentIndex: 0,
      );

      // Start countdown timer if remaining time exists
      if (remaining != null && remaining > 0) {
        _startTimer();
      } else if (remaining == 0) {
        // Time already up
        _onTimeUp();
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: pesanGalat(e, 'Gagal memuat kuis. Coba buka lagi.'),
      );
    }
  }

  void _startTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state.remainingSeconds == null) return;

      final next = state.remainingSeconds! - 1;
      if (next <= 0) {
        timer.cancel();
        state = state.copyWith(remainingSeconds: 0);
        _onTimeUp();
      } else {
        state = state.copyWith(remainingSeconds: next);
      }
    });
  }

  void jumpToQuestion(int index) {
    if (index >= 0 && index < state.questions.length) {
      state = state.copyWith(currentIndex: index);
    }
  }

  void nextQuestion() {
    if (state.currentIndex < state.questions.length - 1) {
      state = state.copyWith(currentIndex: state.currentIndex + 1);
    }
  }

  void previousQuestion() {
    if (state.currentIndex > 0) {
      state = state.copyWith(currentIndex: state.currentIndex - 1);
    }
  }

  Future<void> selectOption(String questionId, String optionId) async {
    final updated = Map<String, String>.from(state.answers);
    updated[questionId] = optionId;
    state = state.copyWith(answers: updated);
    await _queueSave(questionId);
  }

  void updateEssayText(String questionId, String text) {
    final updated = Map<String, String>.from(state.answers);
    updated[questionId] = text;
    state = state.copyWith(answers: updated, isAutosaving: true);

    _essayTimers[questionId]?.cancel();
    _essayTimers[questionId] = Timer(const Duration(milliseconds: 600), () {
      _essayTimers.remove(questionId);
      _queueSave(questionId);
    });
  }

  /// Simpan jawaban terbaru satu soal, menunggu simpanan sebelumnya untuk
  /// soal yang sama selesai dulu. Mengembalikan false bila gagal; soal itu
  /// lalu dicoba ulang otomatis.
  Future<bool> _queueSave(String questionId) {
    final previous = _saveQueue[questionId] ?? Future.value(true);
    final next = previous.then((_) => _save(questionId));
    _saveQueue[questionId] = next;
    next.whenComplete(() {
      if (identical(_saveQueue[questionId], next)) {
        _saveQueue.remove(questionId);
      }
    });
    return next;
  }

  Future<bool> _save(String questionId) async {
    if (!mounted || state.isSubmitted) return true;

    _savesInFlight++;
    _refreshSaveStatus();
    try {
      final isEssay = state.questions
          .any((q) => q.id == questionId && q.isEssay);
      final value = state.answers[questionId];
      await _repository.saveAnswer(
        attemptId: _attemptId,
        questionId: questionId,
        selectedOptionId: isEssay ? null : value,
        essayText: isEssay ? value : null,
        attachmentUrls: isEssay ? state.attachments[questionId] : null,
      );
      _unsaved.remove(questionId);
      return true;
    } catch (_) {
      _unsaved.add(questionId);
      _scheduleRetry();
      return false;
    } finally {
      _savesInFlight--;
      _refreshSaveStatus();
    }
  }

  void _refreshSaveStatus() {
    if (!mounted) return;
    state = state.copyWith(
      isAutosaving: _savesInFlight > 0 || _essayTimers.isNotEmpty,
      hasUnsavedAnswers: _unsaved.isNotEmpty,
    );
  }

  void _scheduleRetry() {
    if (!mounted || (_retryTimer?.isActive ?? false)) return;
    _retryTimer = Timer(const Duration(seconds: 5), () {
      for (final id in _unsaved.toList()) {
        _queueSave(id);
      }
    });
  }

  /// Simpan semua esai yang masih menunggu debounce dan jawaban yang tadi
  /// gagal, lalu tunggu semua simpanan selesai. True bila semuanya tersimpan.
  Future<bool> _flushSaves() async {
    final pending = {..._essayTimers.keys, ..._unsaved};
    for (final t in _essayTimers.values) {
      t.cancel();
    }
    _essayTimers.clear();
    for (final id in pending) {
      _queueSave(id);
    }
    await Future.wait(_saveQueue.values.toList());
    return _unsaved.isEmpty;
  }

  Future<void> uploadAttachments(String questionId, List<Map<String, dynamic>> filesData) async {
    state = state.copyWith(isAutosaving: true);
    try {
      final currentUrls = List<String>.from(state.attachments[questionId] ?? []);
      
      for (final file in filesData) {
        final bytes = file['bytes'];
        final name = file['name'];
        final url = await _repository.uploadAttachment(_attemptId, questionId, bytes, name);
        currentUrls.add(url);
      }

      final updatedAttachments = Map<String, List<String>>.from(state.attachments);
      updatedAttachments[questionId] = currentUrls;
      state = state.copyWith(attachments: updatedAttachments);

      if (!await _queueSave(questionId)) {
        throw Exception('jawaban belum tersimpan');
      }
    } catch (e) {
      // Re-throw so the UI can catch it and show a Snackbar without destroying the quiz state
      throw Exception(pesanGalat(e, 'Gagal mengunggah file. Coba lagi.'));
    } finally {
      state = state.copyWith(isAutosaving: false);
    }
  }

  Future<void> removeAttachment(String questionId, String urlToRemove) async {
    state = state.copyWith(isAutosaving: true);
    try {
      final currentUrls = List<String>.from(state.attachments[questionId] ?? []);
      currentUrls.remove(urlToRemove);

      final updatedAttachments = Map<String, List<String>>.from(state.attachments);
      if (currentUrls.isEmpty) {
        updatedAttachments.remove(questionId);
      } else {
        updatedAttachments[questionId] = currentUrls;
      }
      state = state.copyWith(attachments: updatedAttachments);

      if (!await _queueSave(questionId)) {
        throw Exception('jawaban belum tersimpan');
      }
    } catch (e) {
      throw Exception(pesanGalat(e, 'Gagal menghapus file. Coba lagi.'));
    } finally {
      state = state.copyWith(isAutosaving: false);
    }
  }

  /// Kirim percobaan. Jawaban yang belum tersimpan disimpan dulu; kiriman
  /// manual dibatalkan bila masih ada yang gagal tersimpan, supaya tidak ada
  /// jawaban yang hilang. Kiriman otomatis (waktu habis / pelanggaran) tetap
  /// jalan dengan jawaban yang sudah ada di server.
  Future<Map<String, dynamic>?> submitQuiz({bool isAutoSubmit = false}) async {
    if (state.isSubmitting || state.isSubmitted) return null;

    state = state.copyWith(isSubmitting: true);

    final allSaved = await _flushSaves();
    if (!allSaved && !isAutoSubmit) {
      state = state.copyWith(isSubmitting: false);
      throw Exception(
        'Ada jawaban yang belum tersimpan. Periksa koneksi internetmu lalu coba kirim lagi.',
      );
    }

    try {
      final result = await _repository.submitAttempt(_attemptId);
      _countdownTimer?.cancel();
      _retryTimer?.cancel();
      state = state.copyWith(
        isSubmitting: false,
        isSubmitted: true,
      );
      return result;
    } catch (e) {
      state = state.copyWith(isSubmitting: false);
      throw Exception(
        'Gagal mengirim kuis. Periksa koneksi internetmu lalu coba lagi.',
      );
    }
  }

  /// Waktu habis: kirim otomatis, dan terus coba lagi bila jaringan gagal
  /// atau kiriman lain sedang berjalan.
  Future<void> _onTimeUp() async {
    while (mounted && !state.isSubmitted) {
      try {
        final result = await submitQuiz(isAutoSubmit: true);
        if (result != null) {
          if (mounted) state = state.copyWith(timeUp: true);
          return;
        }
        await Future.delayed(const Duration(seconds: 2));
      } catch (_) {
        await Future.delayed(const Duration(seconds: 5));
      }
    }
  }
}

final quizTakingProvider = StateNotifierProvider.autoDispose
    .family<QuizTakingNotifier, QuizTakingState, String>((ref, attemptId) {
  final repo = ref.watch(studentQuizRepositoryProvider);
  return QuizTakingNotifier(repo, attemptId);
});
