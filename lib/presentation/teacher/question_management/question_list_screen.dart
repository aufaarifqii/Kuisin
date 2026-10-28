import 'package:flutter/material.dart';
import '../../shared/widgets/teks_rumus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_enums.dart';
import '../../../domain/entities/ml.dart';
import '../../../domain/entities/question.dart';
import '../../shared/widgets/ui_states.dart';
import '../../shared/widgets/button_3d.dart';
import '../../shared/widgets/kiko_view.dart';
import '../../shared/widgets/puffy_card.dart';
import '../../shared/widgets/kesulitan_chip.dart';
import '../quiz_management/quiz_providers.dart';
import '../rekap/prediksi_providers.dart';
import 'ai_question_generator_sheet.dart';
import 'question_form_sheet.dart';
import 'question_providers.dart';
import '../../shared/widgets/app_icon.dart';
import '../../../core/theme/warna_kuisin.dart';

class QuestionListScreen extends ConsumerStatefulWidget {
  const QuestionListScreen({super.key, required this.quizId});
  final String quizId;

  @override
  ConsumerState<QuestionListScreen> createState() => _QuestionListScreenState();
}

class _QuestionListScreenState extends ConsumerState<QuestionListScreen> {
  /// Indeks soal yang sedang dibuka (diperluas), null jika semua tertutup.
  int? _open;
  final Map<String, GlobalKey> _keys = {};

  GlobalKey _keyFor(String id) => _keys.putIfAbsent(id, () => GlobalKey());

  void _openQuestionSheet({Question? question, required int nextIndex}) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => QuestionFormSheet(
        quizId: widget.quizId,
        question: question,
        nextOrderIndex: nextIndex,
      ),
    ));
  }

  void _openAiGeneratorSheet() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => AiQuestionGeneratorSheet(quizId: widget.quizId),
    ));
  }

  void _jumpTo(int index, List<Question> questions) {
    setState(() => _open = index);
    final ctx = _keyFor(questions[index].id).currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        alignment: 0.1,
      );
    }
  }

  Future<void> _confirmDelete(Question q, int number) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('Hapus Soal?'),
        content: Text('Soal nomor $number akan dihapus secara permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dCtx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      setState(() => _open = null);
      await ref
          .read(questionControllerProvider.notifier)
          .deleteQuestion(q.id, widget.quizId);
    }
  }

  Future<void> _ubahPembahasan(bool buka) async {
    if (buka) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (dCtx) => AlertDialog(
          title: const Text('Buka pembahasan?'),
          content: const Text(
            'Siswa yang sudah selesai bisa melihat kunci jawaban dan '
            'pembahasan tiap soal. Selama terbuka, kuis ini tidak bisa '
            'dikerjakan lagi. Sebaiknya buka setelah semua siswa selesai.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dCtx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dCtx, true),
              child: const Text('Buka'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    try {
      await ref
          .read(quizControllerProvider.notifier)
          .setTampilkanPembahasan(widget.quizId, buka);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(buka
              ? 'Pembahasan dibuka untuk siswa.'
              : 'Pembahasan ditutup kembali.'),
        ));
      }
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(pesanGalat(err, 'Gagal mengubah pembahasan.')),
          backgroundColor: AppColors.error,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final quizAsync = ref.watch(quizDetailProvider(widget.quizId));
    final questionsAsync = ref.watch(quizQuestionsProvider(widget.quizId));
    final topInset = MediaQuery.viewPaddingOf(context).top;
    final questions = questionsAsync.value ?? const <Question>[];
    // Tebakan naive bayes; diam saja bila model belum ada atau gagal.
    final kesulitan =
        ref.watch(prediksiSoalProvider(widget.quizId)).valueOrNull ??
            const <String, PrediksiSoal>{};
    final admin = ref.watch(isAdminProvider).valueOrNull ?? false;

    final totalPoints = questions.fold<double>(0, (sum, q) => sum + q.points);
    final mcCount = questions.where((q) => q.isMultipleChoice).length;
    final essayCount = questions.length - mcCount;

    return Scaffold(
      backgroundColor: context.warna.latar,
      body: Column(
        children: [
          // Header terang: Kelola Soal adalah layar turunan (aturan visual v3.1)
          Padding(
            padding: EdgeInsets.fromLTRB(8, topInset + 6, 20, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Kembali',
                      onPressed: () => Navigator.maybePop(context),
                      icon: AppIcon(Icons.arrow_back_rounded,
                          color: context.warna.teks),
                    ),
                    const Gap(4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Kelola Soal',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              height: 1.3,
                            ),
                          ),
                          Text(
                            quizAsync.maybeWhen(
                              data: (quiz) => quiz.title,
                              orElse: () => '',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: context.warna.teksKedua,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Gap(8),
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _heroPill('${questions.length} soal'),
                      _heroPill('${totalPoints.toStringAsFixed(totalPoints.truncateToDouble() == totalPoints ? 0 : 1)} poin'),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Isi
          Expanded(
            child: questionsAsync.when(
              data: (list) {
                if (list.isEmpty) {
                  return _EmptyQuestions(
                    onAi: _openAiGeneratorSheet,
                    onManual: () => _openQuestionSheet(nextIndex: 0),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(quizDetailProvider(widget.quizId));
                    ref.invalidate(quizQuestionsProvider(widget.quizId));
                    await ref.read(quizQuestionsProvider(widget.quizId).future);
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Strip nomor soal: pilih bebas nomor yang mau dibuka
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          clipBehavior: Clip.none,
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              for (var i = 0; i < list.length; i++) ...[
                                _NumberChip(
                                  number: i + 1,
                                  selected: _open == i,
                                  onTap: () => _jumpTo(i, list),
                                ),
                                const Gap(8),
                              ],
                            ],
                          ),
                        ),
                        const Gap(8),
                        Text(
                          'PG $mcCount · Esai $essayCount',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: context.warna.teksKedua,
                          ),
                        ),
                        if (kesulitan.isNotEmpty) ...[
                          const Gap(4),
                          Text(
                            'Label Mudah/Sedang/Sulit = tebakan AI'
                            '${admin ? ' (Naive Bayes)' : ''} '
                            'dari teks soal, sebelum dijawab siswa.',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: context.warna.teksKedua,
                            ),
                          ),
                        ],
                        const Gap(14),
                        quizAsync.maybeWhen(
                          data: (quiz) => _PembahasanSwitch(
                            terbuka: quiz.tampilkanPembahasan,
                            jumlahPembahasan: list
                                .where((q) =>
                                    (q.explanation ?? '').isNotEmpty)
                                .length,
                            jumlahSoal: list.length,
                            onChanged: _ubahPembahasan,
                          ),
                          orElse: () => const SizedBox.shrink(),
                        ),
                        const Gap(22),

                        // Garis waktu soal
                        for (var i = 0; i < list.length; i++)
                          _TimelineRow(
                            key: _keyFor(list[i].id),
                            number: i + 1,
                            isLast: i == list.length - 1,
                            active: _open == i,
                            question: list[i],
                            kesulitan: kesulitan[list[i].id],
                            expanded: _open == i,
                            onToggle: () =>
                                setState(() => _open = _open == i ? null : i),
                            onEdit: () => _openQuestionSheet(
                              question: list[i],
                              nextIndex: list.length,
                            ),
                            onDelete: () => _confirmDelete(list[i], i + 1),
                          ),
                      ],
                    ),
                  ),
                );
              },
              loading: () => const FullLoading(title: 'Sebentar ya...', subtitle: 'Sedang mengambil soal-soalmu.'),
              error: (err, _) => Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: ErrorState.from(
                    err,
                    title: isNetworkError(err) ? null : 'Gagal memuat soal',
                    onRetry: () async {
                      ref.invalidate(quizQuestionsProvider(widget.quizId));
                    },
                  ),
                ),
              ),
            ),
          ),

          // Dock aksi
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            decoration: BoxDecoration(
              color: context.warna.latar,
              border: Border(
                top: BorderSide(color: context.warna.tepi, width: 2),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: Button3D(
                      label: 'Buat AI',
                      icon: Icons.auto_awesome_rounded,
                      color: context.warna.permukaan,
                      shadowColor: context.warna.bayanganKartu,
                      textColor: context.warna.teks,
                      onPressed: _openAiGeneratorSheet,
                    ),
                  ),
                  const Gap(12),
                  Expanded(
                    flex: 2,
                    child: Button3D(
                      label: 'Tambah Soal',
                      icon: Icons.add_rounded,
                      onPressed: () => _openQuestionSheet(
                        nextIndex: questions.length,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroPill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: context.warna.permukaan,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: context.warna.tepi, width: 1.5),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: context.warna.teks,
        ),
      ),
    );
  }
}

class _NumberChip extends StatelessWidget {
  const _NumberChip({
    required this.number,
    required this.selected,
    required this.onTap,
  });

  final int number;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : context.warna.permukaan,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? context.warna.aksenTeks : context.warna.tepi,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: selected
                  ? const Color(0xFFC24A00)
                  : context.warna.bayanganKartu,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Text(
          '$number',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : context.warna.teks,
          ),
        ),
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    super.key,
    required this.number,
    required this.isLast,
    required this.active,
    required this.question,
    this.kesulitan,
    required this.expanded,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final int number;
  final bool isLast;
  final bool active;
  final Question question;
  final PrediksiSoal? kesulitan;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isMC = question.type == QuestionType.multipleChoice;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Rel garis waktu
          SizedBox(
            width: 40,
            child: Column(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active ? AppColors.primary : context.warna.permukaan,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: active
                          ? context.warna.aksenTeks
                          : context.warna.tepi,
                      width: 2,
                    ),
                  ),
                  child: Text(
                    '$number',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: active ? Colors.white : context.warna.teks,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 3,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: context.warna.tepi,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const Gap(12),

          // Kartu soal
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 30),
              child: PuffyCard(
                radius: 24,
                padding: const EdgeInsets.all(18),
                borderColor:
                    active ? AppColors.primary : context.warna.tepi,
                onTap: onToggle,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: isMC
                                ? context.warna.infoLembut
                                : context.latarNada(AppColors.secondaryContainer),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            isMC ? 'Pilihan Ganda' : 'Esai',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: isMC
                                  ? AppColors.info
                                  : AppColors.secondaryDark,
                            ),
                          ),
                        ),
                        const Gap(8),
                        Text(
                          '${question.points} poin',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: context.warna.aksenTeks,
                          ),
                        ),
                        if (kesulitan != null) ...[
                          const Gap(8),
                          Flexible(
                            child: KesulitanChip(tingkat: kesulitan!.tebakan),
                          ),
                        ],
                        const Spacer(),
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: onEdit,
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: context.warna.aksenLembut,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: AppIcon(Icons.edit_rounded,
                                size: 18, color: context.warna.aksenTeks),
                          ),
                        ),
                      ],
                    ),
                    const Gap(12),
                    TeksRumus(
                      question.text,
                      maxLines: expanded ? null : 2,
                      overflow:
                          expanded ? TextOverflow.visible : TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        height: 1.5,
                      ),
                    ),
                    if (question.topik != null || question.level != null) ...[
                      const Gap(6),
                      Text(
                        [
                          if (question.topik != null) question.topik!,
                          if (question.level != null)
                            '${question.level!.kode} ${question.level!.label}',
                        ].join('  ·  '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: context.warna.teksKedua,
                        ),
                      ),
                    ],
                    if (expanded) ...[
                      if (isMC && question.options.isNotEmpty) ...[
                        const Gap(14),
                        for (final opt in question.options)
                          _OptionRow(
                            text: opt.text,
                            correct: opt.id == question.correctOptionId,
                          ),
                      ],
                      if ((question.explanation ?? '').isNotEmpty) ...[
                        const Gap(10),
                        _PembahasanBox(teks: question.explanation!),
                      ],
                      const Gap(16),
                      Row(
                        children: [
                          Expanded(
                            child: Button3D(
                              label: 'Edit Soal $number',
                              icon: Icons.edit_rounded,
                              height: 44,
                              radius: 16,
                              onPressed: onEdit,
                            ),
                          ),
                          const Gap(10),
                          InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: onDelete,
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: context.warna.galatLembut,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const AppIcon(
                                Icons.delete_outline_rounded,
                                color: AppColors.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PembahasanSwitch extends StatelessWidget {
  const _PembahasanSwitch({
    required this.terbuka,
    required this.jumlahPembahasan,
    required this.jumlahSoal,
    required this.onChanged,
  });

  final bool terbuka;
  final int jumlahPembahasan;
  final int jumlahSoal;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return PuffyCard(
      radius: 20,
      padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
      borderColor: terbuka ? AppColors.success : context.warna.tepi,
      child: Row(
        children: [
          AppIcon(
            terbuka ? Icons.lock_open_rounded : Icons.lock_outline_rounded,
            color: terbuka ? AppColors.success : context.warna.teksKedua,
          ),
          const Gap(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  terbuka
                      ? 'Pembahasan terbuka untuk siswa'
                      : 'Pembahasan masih tertutup',
                  style: const TextStyle(
                      fontSize: 13.5, fontWeight: FontWeight.w800),
                ),
                const Gap(2),
                Text(
                  '$jumlahPembahasan dari $jumlahSoal soal punya pembahasan',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: context.warna.teksKedua,
                  ),
                ),
              ],
            ),
          ),
          Switch(value: terbuka, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _PembahasanBox extends StatelessWidget {
  const _PembahasanBox({required this.teks});
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.warna.infoLembut,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppIcon(Icons.lightbulb_outline_rounded,
              size: 18, color: AppColors.info),
          const Gap(8),
          Expanded(
            child: TeksRumus(
              teks,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                height: 1.45,
                color: context.warna.teks,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({required this.text, required this.correct});
  final String text;
  final bool correct;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: correct ? context.warna.suksesLembut : context.warna.latar,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: correct ? AppColors.success : context.warna.tepi,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            AppIcon(
              correct
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 18,
              color: correct ? AppColors.success : context.tepiNada(AppColors.outline),
            ),
            const Gap(8),
            Expanded(
              child: TeksRumus(
                text,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: correct ? FontWeight.w800 : FontWeight.w600,
                  color: correct
                      ? context.teksNada(const Color(0xFF065F46))
                      : context.warna.teks,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyQuestions extends StatelessWidget {
  const _EmptyQuestions({required this.onAi, required this.onManual});
  final VoidCallback onAi;
  final VoidCallback onManual;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const KikoView(mood: KikoMood.pikir, size: 104),
            const Gap(8),
            const Text(
              'Belum ada butir soal',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const Gap(6),
            Text(
              'Rancang soal otomatis dengan AI atau tambahkan soal secara manual.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: context.warna.teksKedua,
                height: 1.5,
              ),
            ),
            const Gap(20),
            SizedBox(
              width: 220,
              child: Button3D(
                label: 'Buat Soal AI',
                icon: Icons.auto_awesome_rounded,
                onPressed: onAi,
              ),
            ),
            const Gap(14),
            TextButton.icon(
              onPressed: onManual,
              icon: const AppIcon(Icons.add_rounded),
              label: const Text('Tambah Manual'),
            ),
          ],
        ),
      ),
    );
  }
}
