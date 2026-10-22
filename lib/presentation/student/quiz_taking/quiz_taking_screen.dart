import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/services/anti_cheat_service.dart';
import '../../../domain/entities/question.dart';
import '../../shared/widgets/button_3d.dart';
import '../../shared/widgets/kiko_view.dart';
import '../../shared/widgets/puffy_card.dart';
import '../../shared/widgets/motion.dart';
import 'quiz_taking_controller.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/image_preview.dart';
import '../../../core/theme/warna_kuisin.dart';

class QuizTakingScreen extends ConsumerStatefulWidget {
  const QuizTakingScreen({super.key, required this.attemptId});
  final String attemptId;

  @override
  ConsumerState<QuizTakingScreen> createState() => _QuizTakingScreenState();
}

class _QuizTakingScreenState extends ConsumerState<QuizTakingScreen>
    with WidgetsBindingObserver {
  final _essayController = TextEditingController();
  String? _lastEssayQuestionId;
  bool _isPickingAttachment = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AntiCheatService.enableSecureScreen();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AntiCheatService.disableSecureScreen();
    _essayController.dispose();
    super.dispose();
  }

  void _showViolationDialog({
    required String title,
    required String content,
    required String btnText,
    bool isFinal = false,
    int count = 1,
  }) {
    // Makin banyak pelanggaran, makin "panas" warna dialog dan makin kesal Kiko.
    final level = isFinal ? 2 : (count - 1).clamp(0, 2);
    const accents = [Color(0xFFF59E0B), Color(0xFFF97316), Color(0xFFEF4444)];
    final darks = [context.teksNada(const Color(0xFFB45309)), context.teksNada(const Color(0xFFC2410C)), context.teksNada(const Color(0xFFB91C1C))];
    final softs = [context.latarNada(const Color(0xFFFEF3C7)), context.latarNada(const Color(0xFFFFEDD5)), context.latarNada(const Color(0xFFFEE2E2))];
    const edges = [Color(0xFFFBBF24), Color(0xFFFB923C), Color(0xFFF87171)];
    const shadows = [Color(0xFFF5B400), Color(0xFFEA580C), Color(0xFFDC2626)];
    final shown = count.clamp(1, 4);

    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: const Color(0xB32E1E17),
      builder: (ctx) => PopScope(
        canPop: false,
        child: Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            decoration: BoxDecoration(
              color: softs[level],
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: edges[level], width: 3),
              boxShadow: [BoxShadow(color: edges[level], offset: const Offset(0, 7))],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                KikoView(
                  mood: isFinal ? KikoMood.sedih : KikoMood.marah,
                  size: 112,
                ),
                const Gap(6),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: darks[level],
                  ),
                ),
                const Gap(8),
                Text(
                  content,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    fontWeight: FontWeight.w600,
                    color: context.warna.teks,
                  ),
                ),
                const Gap(16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (i) {
                    final on = i < shown;
                    return Container(
                      width: 34,
                      height: 10,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: on ? accents[level] : context.warna.permukaan,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    );
                  }),
                ),
                const Gap(8),
                Text(
                  isFinal
                      ? 'Batas pelanggaran terlewati'
                      : 'Pelanggaran $shown dari 4',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: darks[level],
                  ),
                ),
                const Gap(2),
                Text(
                  'Setiap pelanggaran dicatat dan dapat dilihat gurumu.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: context.warna.teksKedua,
                  ),
                ),
                const Gap(18),
                Button3D(
                  label: btnText,
                  color: accents[level],
                  shadowColor: shadows[level],
                  onPressed: () {
                    Navigator.pop(ctx);
                    if (isFinal) {
                      context.pushReplacement(
                          '/student/attempts/${widget.attemptId}/result');
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_isPickingAttachment) {
      // Abaikan semua perubahan siklus (resumed, paused, dll) selama proses pemilihan lampiran berlangsung.
      // Reset _isPickingAttachment dan AntiCheatService.resumeLockTask akan diurus secara eksklusif 
      // oleh blok 'finally' pada fungsi _handlePickImage atau _handlePickPdf.
      return;
    }

    if (state == AppLifecycleState.paused) {
      final quizState = ref.read(quizTakingProvider(widget.attemptId));
      final notifier = ref.read(quizTakingProvider(widget.attemptId).notifier);
      
      if (!quizState.isSubmitted && !quizState.isLoading) {
        AntiCheatService.logViolation(
          attemptId: widget.attemptId,
          reason: 'Keluar aplikasi (Home/Recent Apps)',
        ).then((vCount) {
          if (vCount != null && mounted) {
            if (vCount == 1) {
              _showViolationDialog(
                count: 1,
                title: 'Peringatan!',
                content: 'Anda terdeteksi keluar dari aplikasi ujian. Tindakan ini telah dicatat. Harap tetap berada di aplikasi selama ujian berlangsung.',
                btnText: 'Kembali ke Ujian',
              );
            } else if (vCount == 2) {
              _showViolationDialog(
                count: 2,
                title: 'Peringatan Kedua!',
                content: 'Ini adalah pelanggaran kedua Anda. Setiap pelanggaran akan dilaporkan kepada pengawas ujian. Jika terus berulang, ujian Anda dapat dibatalkan.',
                btnText: 'Saya Mengerti, Kembali ke Ujian',
              );
            } else if (vCount == 3) {
              _showViolationDialog(
                count: 3,
                title: 'Pelanggaran Terdeteksi!',
                content: 'Anda telah keluar dari aplikasi sebanyak 3 kali. Laporan pelanggaran telah dikirim ke pengawas ujian. Pengawas berhak membatalkan hasil ujian Anda.',
                btnText: 'Kembali ke Ujian',
              );
            } else if (vCount >= 4) {
              notifier.submitQuiz(isAutoSubmit: true).then((_) {
                if (mounted) {
                  _showViolationDialog(
                    count: 4,
                    title: 'Ujian Dibatalkan',
                    content: 'Ujian Anda telah dibatalkan karena terlalu sering keluar dari aplikasi. Silakan hubungi pengawas ujian untuk informasi lebih lanjut.',
                    btnText: 'Tutup',
                    isFinal: true,
                  );
                }
              });
            }
          }
        });
      }
    }
  }

  void _syncEssayController(Question? currentQuestion, String? savedText) {
    if (currentQuestion == null) return;
    if (currentQuestion.type == QuestionType.essay) {
      if (_lastEssayQuestionId != currentQuestion.id) {
        _lastEssayQuestionId = currentQuestion.id;
        _essayController.text = savedText ?? '';
      }
    }
  }

  String _formatTimer(int? totalSeconds) {
    if (totalSeconds == null) return 'Tanpa Batas';
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  void _showQuestionPalette(BuildContext context, QuizTakingState state, QuizTakingNotifier notifier) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Daftar Nomor Soal',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Terjawab: ${state.answeredCount}/${state.totalQuestions}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: context.warna.aksenTeks,
                    ),
                  ),
                ],
              ),
              const Gap(16),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 5,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.1,
                ),
                itemCount: state.totalQuestions,
                itemBuilder: (gCtx, idx) {
                  final q = state.questions[idx];
                  final isAnswered = state.isQuestionAnswered(q.id);
                  final isCurrent = state.currentIndex == idx;

                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      notifier.jumpToQuestion(idx);
                      Navigator.pop(ctx);
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: isCurrent
                            ? AppColors.primary
                            : isAnswered
                                ? context.warna.suksesLembut
                                : context.warna.permukaanLembut,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isCurrent
                              ? context.warna.aksenTeks
                              : isAnswered
                                  ? AppColors.success
                                  : context.tepiNada(AppColors.outline),
                          width: isCurrent ? 2 : 1,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          '${idx + 1}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: isCurrent
                                ? AppColors.white
                                : isAnswered
                                    ? AppColors.success
                                    : context.warna.teks,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const Gap(16),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmSubmit(QuizTakingState state, QuizTakingNotifier notifier) async {
    final total = state.totalQuestions;
    final unanswered = <int>[
      for (var i = 0; i < total; i++)
        if (!state.isQuestionAnswered(state.questions[i].id)) i
    ];
    final answered = total - unanswered.length;
    const shown = 8;

    final result = await showDialog<Object>(
      context: context,
      barrierColor: const Color(0xB32E1E17),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: PopIn(
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 52),
                padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
                decoration: BoxDecoration(
                  color: context.warna.permukaan,
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(color: context.warna.tepi, width: 2),
                  boxShadow: [
                    BoxShadow(color: context.warna.bayanganKartu, offset: Offset(0, 7)),
                  ],
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Kirim Jawaban Kuis?',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            height: 1.3),
                      ),
                      const Gap(2),
                      Text(
                        'Setelah dikirim, jawabanmu tidak bisa diubah lagi.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: context.warna.teksKedua,
                        ),
                      ),
                      const Gap(14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                        decoration: BoxDecoration(
                          color: context.warna.permukaanLembut,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  '$answered',
                                  style: TextStyle(
                                    fontSize: 44,
                                    height: 1,
                                    fontWeight: FontWeight.w900,
                                    color: context.warna.aksenTeks,
                                  ),
                                ),
                                const Gap(6),
                                Text(
                                  '/ $total',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: context.warna.teksKedua,
                                  ),
                                ),
                                const Gap(8),
                                Text(
                                  'soal terjawab',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: context.warna.teksKedua,
                                  ),
                                ),
                              ],
                            ),
                            const Gap(10),
                            Row(
                              children: [
                                for (var i = 0; i < total; i++)
                                  Expanded(
                                    child: Container(
                                      height: 10,
                                      margin: EdgeInsets.only(
                                          right: i == total - 1 ? 0 : 3),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(5),
                                        color: unanswered.contains(i)
                                            ? context.latarNada(const Color(0xFFF3E3D0))
                                            : const Color(0xFFFF6B00),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (unanswered.isNotEmpty) ...[
                        const Gap(14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AppIcon(Icons.warning_amber_rounded,
                                size: 18, color: context.teksNada(const Color(0xFF92400E))),
                            const Gap(6),
                            Text(
                              '${unanswered.length} soal belum kamu jawab',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: context.teksNada(const Color(0xFF92400E)),
                              ),
                            ),
                          ],
                        ),
                        const Gap(10),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (var k = 0;
                                k < unanswered.length && k < shown;
                                k++)
                              PopIn(
                                delay: Duration(milliseconds: 200 + 80 * k),
                                child: GestureDetector(
                                  onTap: () => Navigator.pop(ctx, unanswered[k]),
                                  child: Container(
                                    constraints:
                                        const BoxConstraints(minWidth: 56),
                                    height: 48,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: context.latarNada(const Color(0xFFFEF3C7)),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                          color: const Color(0xFFFBBF24),
                                          width: 2),
                                      boxShadow: const [
                                        BoxShadow(
                                            color: Color(0xFFF5B400),
                                            offset: Offset(0, 3)),
                                      ],
                                    ),
                                    child: Text(
                                      '${unanswered[k] + 1}',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: context.teksNada(const Color(0xFF7C2D12)),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            if (unanswered.length > shown)
                              Container(
                                height: 48,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                alignment: Alignment.center,
                                child: Text(
                                  '+${unanswered.length - shown} lagi',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: context.teksNada(const Color(0xFF92400E)),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const Gap(8),
                        Text(
                          'Ketuk nomor untuk loncat ke soalnya.',
                          style: TextStyle(
                            fontSize: 12,
                            color: context.warna.teksKedua,
                          ),
                        ),
                      ],
                      const Gap(16),
                      Button3D(
                        label: 'Periksa Kembali',
                        color: context.warna.permukaan,
                        shadowColor: context.warna.bayanganKartu,
                        textColor: context.warna.teks,
                        onPressed: () => Navigator.pop(ctx, false),
                      ),
                      const Gap(10),
                      Button3D(
                        label: 'Kirim Sekarang',
                        icon: Icons.send_rounded,
                        onPressed: () => Navigator.pop(ctx, true),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 0,
                child: Bob(
                  child: KikoView(
                    mood: unanswered.isNotEmpty
                        ? KikoMood.pikir
                        : KikoMood.senang,
                    size: 104,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (result is int && mounted) {
      notifier.jumpToQuestion(result);
      return;
    }
    final confirm = result == true;

    if (confirm == true && mounted) {
      try {
        await notifier.submitQuiz();
        if (mounted) {
          context.pushReplacement(
            '/student/attempts/${widget.attemptId}/result',
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$e'.replaceFirst('Exception: ', '')),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }
  }

  Widget _qChip(String t, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Text(t,
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w800, color: fg)),
      );

  Widget _dockBtn(IconData icon, String tip, VoidCallback? onTap,
      {required Color bg, required Color fg}) {
    return Opacity(
      opacity: onTap == null ? 0.4 : 1,
      child: Tooltip(
        message: tip,
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: onTap,
            child: SizedBox(
              width: 52,
              height: 52,
              child: Center(child: AppIcon(icon, size: 24, color: fg)),
            ),
          ),
        ),
      ),
    );
  }

  void _showExitBlocked(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            KikoView(mood: KikoMood.terkejut, size: 56),
            Gap(8),
            Expanded(
              child: Text(
                'Mode Anti-Kecurangan',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
        content: const Text(
          'Kamu tidak boleh keluar dari halaman kuis ini sebelum menyelesaikan dan menekan tombol "Kirim Jawaban".',
          style: TextStyle(fontSize: 14, height: 1.4),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Mengerti, Kembali ke Kuis'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(quizTakingProvider(widget.attemptId));
    final notifier = ref.read(quizTakingProvider(widget.attemptId).notifier);

    ref.listen(quizTakingProvider(widget.attemptId), (prev, next) {
      if (next.timeUp && !(prev?.timeUp ?? false)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Waktu habis. Jawabanmu yang tersimpan sudah dikirim otomatis.'),
          ),
        );
        context.pushReplacement('/student/attempts/${widget.attemptId}/result');
      }
    });

    if (state.isLoading) {
      return Scaffold(
        backgroundColor: context.warna.latar,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              KikoView(mood: KikoMood.pikir, size: 104),
              Gap(12),
              Text(
                'Menyiapkan soal...',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
              ),
            ],
          ),
        ),
      );
    }

    if (state.errorMessage != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pengerjaan Kuis')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const KikoView(mood: KikoMood.sedih, size: 104),
                const Gap(12),
                Text(state.errorMessage!, textAlign: TextAlign.center),
                const Gap(20),
                SizedBox(
                  width: 240,
                  child: Button3D(
                    label: 'Kembali ke Beranda',
                    onPressed: () => context.pop(),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final currentQ = state.currentQuestion;
    if (currentQ != null) {
      final savedAnswer = state.answers[currentQ.id];
      _syncEssayController(currentQ, savedAnswer);
    }

    final remainingSec = state.remainingSeconds;
    final isUrgentTime = remainingSec != null && remainingSec <= 300;
    final isLastSeconds = remainingSec != null && remainingSec <= 60;
    final hasAnswer = currentQ != null && state.isQuestionAnswered(currentQ.id);
    final KikoMood coachMood = isUrgentTime
        ? KikoMood.lelah
        : (hasAnswer ? KikoMood.senang : KikoMood.semangat);
    final coachText = isLastSeconds
        ? 'Waktu hampir habis! Cek lagi lalu kirim jawabanmu.'
        : isUrgentTime
            ? 'Waktunya tinggal sedikit. Selesaikan yang paling kamu yakini dulu.'
            : hasAnswer
                ? 'Mantap, jawabanmu sudah tersimpan!'
                : 'Tenang, baca pelan-pelan. Kamu pasti bisa!';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Row(
              children: [
                KikoView(mood: KikoMood.terkejut, size: 56),
                Gap(8),
                Expanded(
                  child: Text(
                    'Mode Anti-Kecurangan',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
            content: const Text(
              'Kamu tidak boleh keluar dari halaman kuis ini sebelum menyelesaikan dan menekan tombol "Kirim Jawaban".',
              style: TextStyle(fontSize: 14, height: 1.4),
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Mengerti, Kembali ke Kuis'),
              ),
            ],
          ),
        );
      },
      child: Stack(
        children: [
          Scaffold(
        backgroundColor: context.warna.latar,
        body: currentQ == null
            ? const Center(child: Text('Tidak ada butir soal.'))
            : Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [context.warna.aksenLembut, context.warna.latar],
                  stops: [0, 0.3],
                ),
              ),
              child: Column(
                children: [
                  // Bar atas: tutup, judul, mode aman, timer
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                        16, MediaQuery.viewPaddingOf(context).top + 10, 16, 0),
                    child: Row(
                      children: [
                        Material(
                          color: context.warna.permukaan,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                                color: context.warna.tepi, width: 2),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => _showExitBlocked(context),
                            child: const SizedBox(
                              width: 44,
                              height: 44,
                              child: Center(
                                child: AppIcon(Icons.close_rounded, size: 22),
                              ),
                            ),
                          ),
                        ),
                        const Gap(10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                state.quiz?.title ?? 'Pengerjaan Kuis',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.w800),
                              ),
                              Row(
                                children: [
                                  AppIcon(Icons.shield_outlined,
                                      size: 14,
                                      color: context.warna.teksKedua),
                                  const Gap(4),
                                  Flexible(
                                    child: Text(
                                      state.hasUnsavedAnswers
                                          ? 'Belum tersimpan · mencoba lagi...'
                                          : state.isAutosaving
                                              ? 'Mode Aman aktif · menyimpan...'
                                              : 'Mode Aman aktif',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: context.warna.teksKedua,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const Gap(8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: isUrgentTime
                                ? context.warna.galatLembut
                                : context.warna.aksenLembut,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isUrgentTime
                                  ? AppColors.error
                                  : context.warna.tepiAksen,
                              width: 2,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppIcon(
                                Icons.timer_outlined,
                                size: 16,
                                color: isUrgentTime
                                    ? AppColors.error
                                    : context.warna.aksenTeks,
                              ),
                              const Gap(6),
                              Text(
                                _formatTimer(remainingSec),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: isUrgentTime
                                      ? AppColors.error
                                      : context.teksNada(const Color(0xFF4A1C00)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Progres bersegmen
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Soal ${state.currentIndex + 1} dari ${state.totalQuestions}',
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w800),
                            ),
                            Text(
                              '${state.answeredCount} terjawab',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: context.warna.aksenTeks,
                              ),
                            ),
                          ],
                        ),
                        const Gap(6),
                        Row(
                          children: [
                            for (var i = 0; i < state.questions.length; i++)
                              Expanded(
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  margin: EdgeInsets.only(
                                      right: i == state.questions.length - 1
                                          ? 0
                                          : 3),
                                  height: 10,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(5),
                                    color: state.isQuestionAnswered(
                                            state.questions[i].id)
                                        ? const Color(0xFFFF6B00)
                                        : (i == state.currentIndex
                                            ? context.tepiNada(const Color(0xFFFFB27A))
                                            : context.latarNada(const Color(0xFFF3E3D0))),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Question Content
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        // Coach: Kiko + gelembung ucapan
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            KikoView(mood: coachMood, size: 72),
                            const Gap(10),
                            Expanded(
                              child: PuffyCard(
                                radius: 20,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 12),
                                child: Text(
                                  coachText,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Gap(20),

                        // Question Header (Number & Type)
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _qChip('Soal ${state.currentIndex + 1}',
                                const Color(0xFFFF6B00), Colors.white),
                            _qChip(
                                currentQ.isMultipleChoice
                                    ? 'Pilihan Ganda'
                                    : 'Esai',
                                context.warna.aksenLembut,
                                context.teksNada(const Color(0xFF4A1C00))),
                            _qChip('${currentQ.points} poin',
                                context.latarNada(const Color(0xFFFFF3CD)),
                                context.teksNada(const Color(0xFF4A3200))),
                          ],
                        ),
                        const Gap(12),

                        // Question Text
                        PuffyCard(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            currentQ.text,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              height: 1.5,
                            ),
                          ),
                        ),
                        const Gap(20),

                        // ── Answers Area ──
                        if (currentQ.isMultipleChoice) ...[
                          const Text(
                            'Pilih Jawaban:',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Gap(10),
                          ...currentQ.options.map((opt) {
                            final isSelected =
                                state.answers[currentQ.id] == opt.id;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: GestureDetector(
                                onTap: () =>
                                    notifier.selectOption(currentQ.id, opt.id),
                                child: Container(
                                  constraints:
                                      const BoxConstraints(minHeight: 56),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 14),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? context.warna.aksenLembut
                                        : context.warna.permukaan,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: isSelected
                                          ? AppColors.primary
                                          : context.warna.tepi,
                                      width: 2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: isSelected
                                            ? context.tepiNada(const Color(0xFFFFB98A))
                                            : context.warna.bayanganKartu,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      AppIcon(
                                        isSelected
                                            ? Icons.radio_button_checked_rounded
                                            : Icons.radio_button_unchecked_rounded,
                                        color: isSelected
                                            ? AppColors.primary
                                            : context.tepiNada(AppColors.outline),
                                      ),
                                      const Gap(12),
                                      Expanded(
                                        child: Text(
                                          opt.text,
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: isSelected
                                                ? FontWeight.w800
                                                : FontWeight.w600,
                                            color: isSelected
                                                ? context.teksNada(AppColors.onPrimaryContainer)
                                                : context.warna.teks,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ] else ...[
                          PuffyCard(
                            radius: 24,
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'JAWABANMU',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.7,
                                    color: context.warna.teksKedua,
                                  ),
                                ),
                                const Gap(8),
                                SizedBox(
                                  height: 28.0 * 6,
                                  child: CustomPaint(
                                    painter: _LinedPaperPainter(context.tepiNada(const Color(0xFFF3E3D0))),
                                    child: TextField(
                                      controller: _essayController,
                                      maxLines: null,
                                      expands: true,
                                      textAlignVertical: TextAlignVertical.top,
                                      style: TextStyle(
                                        fontSize: 15,
                                        height: 28 / 15,
                                        fontWeight: FontWeight.w600,
                                        color: context.warna.teks,
                                      ),
                                      decoration: InputDecoration(
                                        hintText:
                                            'Ketik jawaban lengkapmu di sini...',
                                        hintStyle: TextStyle(
                                          color: context.tepiNada(const Color(0xFFB8A79A)),
                                          fontWeight: FontWeight.w600,
                                        ),
                                        isCollapsed: true,
                                        filled: false,
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                      onChanged: (val) => notifier
                                          .updateEssayText(currentQ.id, val),
                                    ),
                                  ),
                                ),
                                const Gap(8),
                                Container(
                                  padding: const EdgeInsets.only(top: 8),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      top: BorderSide(
                                          color: context.latarNada(const Color(0xFFF3E3D0)), width: 2),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      if (state.hasUnsavedAnswers)
                                        const AppIcon(Icons.cloud_off_rounded,
                                            size: 14, color: AppColors.error)
                                      else if (state.isAutosaving)
                                        const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2),
                                        )
                                      else
                                        const AppIcon(Icons.check_rounded,
                                            size: 14, color: AppColors.success),
                                      const Gap(6),
                                      Text(
                                        state.hasUnsavedAnswers
                                            ? 'Belum tersimpan · mencoba lagi'
                                            : state.isAutosaving
                                                ? 'Menyimpan...'
                                                : 'Tersimpan',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: state.hasUnsavedAnswers
                                              ? AppColors.error
                                              : state.isAutosaving
                                                  ? AppColors.warning
                                                  : AppColors.success,
                                        ),
                                      ),
                                      const Spacer(),
                                      ValueListenableBuilder<TextEditingValue>(
                                        valueListenable: _essayController,
                                        builder: (_, v, __) => Text(
                                          '${v.text.length} karakter',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: context.warna.teksKedua,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const Gap(16),

                        if (currentQ.type == QuestionType.essay) ...[
                          _buildAttachmentSection(context, state, notifier, currentQ.id),
                        ],
                        const Gap(24),
                      ],
                    ),
                  ),

                  // Dok navigasi
                  Container(
                    margin: EdgeInsets.fromLTRB(
                        16, 0, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: context.warna.permukaan,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                          color: context.warna.tepi, width: 2),
                      boxShadow: [
                        BoxShadow(
                            color: context.warna.bayanganKartu, offset: Offset(0, 4)),
                      ],
                    ),
                    child: Row(
                      children: [
                        _dockBtn(
                          Icons.chevron_left_rounded,
                          'Soal sebelumnya',
                          state.currentIndex > 0
                              ? notifier.previousQuestion
                              : null,
                          bg: context.warna.latar,
                          fg: context.warna.teks,
                        ),
                        const Gap(8),
                        _dockBtn(
                          Icons.grid_view_rounded,
                          'Daftar nomor soal',
                          () => _showQuestionPalette(context, state, notifier),
                          bg: context.warna.aksenLembut,
                          fg: context.warna.aksenTeks,
                        ),
                        const Gap(8),
                        Expanded(
                          child: state.currentIndex < state.totalQuestions - 1
                              ? Button3D(
                                  label: 'Berikutnya',
                                  fontSize: 15,
                                  icon: Icons.chevron_right_rounded,
                                  onPressed: notifier.nextQuestion,
                                )
                              : Button3D(
                                  label: 'Kirim Jawaban',
                                  fontSize: 15,
                                  icon: Icons.send_rounded,
                                  color: AppColors.success,
                                  shadowColor: context.teksNada(const Color(0xFF0B8A60)),
                                  onPressed: () =>
                                      _confirmSubmit(state, notifier),
                                ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      ),
          if (state.isSubmitting)
            Positioned.fill(
              child: Material(
                color: const Color(0xF2FDF8EE),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Bob(
                        child: KikoView(mood: KikoMood.semangat, size: 104),
                      ),
                      const Gap(16),
                      const SizedBox(
                        width: 34,
                        height: 34,
                        child: CircularProgressIndicator(strokeWidth: 4),
                      ),
                      const Gap(16),
                      Text(
                        'Mengirim jawabanmu...',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: context.warna.teks,
                        ),
                      ),
                      const Gap(4),
                      Text(
                        'Jangan tutup aplikasinya ya.',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: context.warna.teksKedua,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAttachmentSection(
    BuildContext context,
    QuizTakingState state,
    QuizTakingNotifier notifier,
    String questionId,
  ) {
    final currentAttachments = state.attachments[questionId] ?? [];
    final isUploading = state.isAutosaving;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (currentAttachments.isNotEmpty) ...[
          Text(
            'FILE TERLAMPIR',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: context.warna.teksKedua,
            ),
          ),
          const Gap(8),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: currentAttachments.length,
            separatorBuilder: (_, __) => const Gap(8),
            itemBuilder: (ctx, i) {
              final url = currentAttachments[i];
              // Ekstrak nama asli (hilangkan attemptId, questionId, dan timestamp)
              final rawName = url.split('/').last;
              final nameParts = rawName.split('-');
              final displayName = nameParts.length > 2 ? nameParts.sublist(2).join('-') : rawName;

              return InkWell(
                onTap: () {
                  final lowerUrl = url.toLowerCase();
                  final isImage = lowerUrl.contains('.png') ||
                      lowerUrl.contains('.jpg') ||
                      lowerUrl.contains('.jpeg') ||
                      lowerUrl.contains('.webp') ||
                      lowerUrl.contains('.gif');

                  if (isImage) {
                    // Tampilkan gambar di dalam aplikasi (tanpa memicu background)
                    showImagePreview(context, url);
                  } else {
                    // Blokir pembukaan PDF eksternal karena dapat memicu anti-cheat
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Demi keamanan ujian, pratinjau dokumen PDF/Teks tidak didukung. Dokumen Anda sudah tersimpan dengan aman.',
                        ),
                      ),
                    );
                  }
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: context.warna.permukaanLembut,
                    borderRadius: BorderRadius.circular(18),
                    border:
                        Border.all(color: context.latarNada(const Color(0xFFFFE0C2)), width: 2),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: context.warna.aksenLembut,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: AppIcon(
                          url.toLowerCase().contains('.pdf')
                              ? Icons.picture_as_pdf_rounded
                              : Icons.image_rounded,
                          color: context.warna.aksenTeks,
                          size: 22,
                        ),
                      ),
                      const Gap(10),
                      Expanded(
                        child: Text(
                          displayName,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: context.warna.teks,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        icon: const AppIcon(Icons.delete_outline_rounded, size: 18),
                        color: AppColors.error,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        tooltip: 'Hapus Lampiran',
                        onPressed: () async {
                          try {
                            await notifier.removeAttachment(questionId, url);
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(e.toString().replaceFirst('Exception: ', '')),
                                  backgroundColor: AppColors.error,
                                ),
                              );
                            }
                          }
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const Gap(16),
        ],

        if (currentAttachments.length < 10) ...[
          Text(
            'LAMPIRAN (OPSIONAL)',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: context.warna.teksKedua,
            ),
          ),
          const Gap(8),
          Row(
            children: [
              Expanded(
                child: _AttachBtn(
                  icon: Icons.camera_alt_rounded,
                  label: 'Kamera',
                  onTap: isUploading
                      ? null
                      : () => _handlePickImage(notifier, questionId,
                          currentAttachments.length, ImageSource.camera),
                ),
              ),
              const Gap(8),
              Expanded(
                child: _AttachBtn(
                  icon: Icons.image_rounded,
                  label: 'Galeri',
                  onTap: isUploading
                      ? null
                      : () => _handlePickImage(notifier, questionId,
                          currentAttachments.length, ImageSource.gallery),
                ),
              ),
              const Gap(8),
              Expanded(
                child: _AttachBtn(
                  icon: Icons.picture_as_pdf_rounded,
                  label: 'File',
                  onTap: isUploading
                      ? null
                      : () => _handlePickPdf(
                          notifier, questionId, currentAttachments.length),
                ),
              ),
            ],
          ),
          const Gap(6),
          Text(
            'Sisa ${10 - currentAttachments.length} file \u00b7 maks. 10 MB per file',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: context.warna.teksKedua,
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _handlePickImage(QuizTakingNotifier notifier, String questionId, int currentCount, ImageSource source) async {
    setState(() => _isPickingAttachment = true);
    await AntiCheatService.pauseLockTask();
    try {
      final picker = ImagePicker();
      final pickedFiles = <XFile>[];
      
      if (source == ImageSource.gallery) {
        final multi = await picker.pickMultiImage(imageQuality: 70);
        pickedFiles.addAll(multi);
      } else {
        final single = await picker.pickImage(source: source, imageQuality: 70);
        if (single != null) pickedFiles.add(single);
      }

      await _processPickedFiles(notifier, questionId, currentCount, pickedFiles);
    } finally {
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted && _isPickingAttachment) {
          setState(() => _isPickingAttachment = false);
          AntiCheatService.resumeLockTask();
        }
      });
    }
  }

  Future<void> _handlePickPdf(QuizTakingNotifier notifier, String questionId, int currentCount) async {
    setState(() => _isPickingAttachment = true);
    await AntiCheatService.pauseLockTask();
    try {
      const XTypeGroup pdfGroup = XTypeGroup(
        label: 'PDFs and Text',
        extensions: <String>['pdf', 'txt'],
      );
      final files = await openFiles(acceptedTypeGroups: <XTypeGroup>[pdfGroup]);
      await _processPickedFiles(notifier, questionId, currentCount, files);
    } finally {
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted && _isPickingAttachment) {
          setState(() => _isPickingAttachment = false);
          AntiCheatService.resumeLockTask();
        }
      });
    }
  }

  Future<void> _processPickedFiles(QuizTakingNotifier notifier, String questionId, int currentCount, List<XFile> pickedFiles) async {
    if (pickedFiles.isEmpty) return;

    if (currentCount + pickedFiles.length > 10) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Maksimal 10 file per soal. Anda hanya bisa menambah ${10 - currentCount} file lagi.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
      return;
    }

    final validFiles = <Map<String, dynamic>>[];
    for (final f in pickedFiles) {
      final len = await f.length();
      if (len > 10 * 1024 * 1024) { // 10MB
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('File ${f.name} ditolak. Ukuran file maksimal 10MB.'),
              backgroundColor: AppColors.error,
            ),
          );
        }
        return;
      }
      validFiles.add({'bytes': await f.readAsBytes(), 'name': f.name});
    }

    if (validFiles.isNotEmpty) {
      try {
        await notifier.uploadAttachments(questionId, validFiles);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(e.toString().replaceFirst('Exception: ', '')),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }
  }
}

class _LinedPaperPainter extends CustomPainter {
  _LinedPaperPainter(this.garis);
  final Color garis;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = garis
      ..strokeWidth = 1;
    for (double y = 27; y < size.height; y += 28) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _LinedPaperPainter oldDelegate) =>
      oldDelegate.garis != garis;
}

class _AttachBtn extends StatelessWidget {
  const _AttachBtn({required this.icon, required this.label, this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            color: context.warna.permukaan,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.warna.tepi, width: 2),
            boxShadow: [
              BoxShadow(color: context.warna.bayanganKartu, offset: Offset(0, 3)),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppIcon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: context.warna.teks,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
