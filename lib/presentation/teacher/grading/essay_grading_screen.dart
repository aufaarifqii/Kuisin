import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../domain/repositories/grading_repository.dart';
import '../../shared/widgets/ui_states.dart';
import '../../shared/widgets/button_3d.dart';
import '../../shared/widgets/kiko_view.dart';
import '../../shared/widgets/puffy_card.dart';
import '../../shared/widgets/motion.dart';
import 'grading_providers.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/image_preview.dart';

class EssayGradingScreen extends ConsumerStatefulWidget {
  const EssayGradingScreen({
    super.key,
    required this.attemptId,
    this.answerId,
    this.quizTitle,
    this.studentName,
    this.attemptNumber,
  });

  final String attemptId;
  final String? answerId;
  final String? quizTitle;
  final String? studentName;
  final int? attemptNumber;

  @override
  ConsumerState<EssayGradingScreen> createState() => _EssayGradingScreenState();
}

class _EssayGradingScreenState extends ConsumerState<EssayGradingScreen> {
  final Map<String, double> _scores = {};
  final Set<String> _saved = {};
  int _index = 0;
  bool _jumped = false;
  bool _isLoading = false;

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  Future<void> _submitSingleGrade(EssayAnswerDetail essay, int total) async {
    final score = _scores[essay.answerId];
    if (score == null || score < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masukkan nilai yang valid (angka ≥ 0)'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (score > essay.maxPoints) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Nilai tidak boleh melebihi maksimal ${essay.maxPoints} poin'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final result = await ref.read(gradingControllerProvider.notifier).submitGrade(
            attemptId: widget.attemptId,
            answerId: essay.answerId,
            score: score,
          );

      if (mounted) {
        final allGraded = result['all_essays_graded'] == true;
        setState(() {
          _saved.add(essay.answerId);
          if (!allGraded && _index < total - 1) _index++;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              allGraded
                  ? 'Semua esai telah dinilai! Status kuis berubah menjadi Selesai.'
                  : 'Nilai berhasil disimpan.',
            ),
            backgroundColor: AppColors.success,
          ),
        );
        if (allGraded) {
          Navigator.pop(context);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(pesanGalat(e, 'Gagal menyimpan nilai.')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _quickChip(EssayAnswerDetail essay, double value, String label) {
    final current = _scores[essay.answerId] ?? 0;
    final on = (current - value).abs() < 0.001;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _scores[essay.answerId] = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? const Color(0xFFFF6B00) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: on ? const Color(0xFFD95200) : const Color(0xFFF6E3CC),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: on ? const Color(0xFFC24A00) : const Color(0xFFF3DEC4),
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: on ? Colors.white : AppColors.onSurface,
            ),
          ),
        ),
      ),
    );
  }

  static const _label = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w800,
    letterSpacing: .6,
    color: AppColors.onSurfaceVariant,
  );

  bool _isImage(String url) {
    final l = url.toLowerCase();
    return l.contains('.png') ||
        l.contains('.jpg') ||
        l.contains('.jpeg') ||
        l.contains('.webp') ||
        l.contains('.gif');
  }

  void _openImage(String url) => showImagePreview(context, url);

  Future<void> _openFile(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(pesanGalat(e, 'Tidak dapat membuka lampiran.'))),
        );
      }
    }
  }

  Widget _thumb(String url) {
    final img = _isImage(url);
    return GestureDetector(
      onTap: () => img ? _openImage(url) : _openFile(url),
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: const Color(0xFFFFEBDC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFF6E3CC), width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: img
            ? Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Center(
                  child: AppIcon(Icons.image_outlined,
                      size: 22, color: Color(0xFFD95200)),
                ),
              )
            : const Center(
                child: AppIcon(Icons.description_outlined,
                    size: 22, color: Color(0xFFD95200)),
              ),
      ),
    );
  }

  Widget _essayBody(EssayAnswerDetail essay, String studentName) {
    final maxP = essay.maxPoints.toDouble();
    final hasText = essay.essayText != null && essay.essayText!.isNotEmpty;
    final atts = essay.attachmentUrls ?? const <String>[];
    return ListView(
      key: ValueKey(essay.answerId),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      children: [
        FadeUp(
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFF6E3CC), width: 2),
                ),
                child: Text(
                  studentName.isNotEmpty ? studentName[0].toUpperCase() : 'S',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
              const Gap(10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(studentName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w800)),
                    Text(
                      essay.currentScore != null || _saved.contains(essay.answerId)
                          ? 'Sudah dinilai · bisa diperbarui'
                          : (widget.attemptNumber != null
                              ? 'Percobaan ${widget.attemptNumber}'
                              : 'Belum dinilai'),
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Gap(12),
        FadeUp(
          delay: const Duration(milliseconds: 60),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFEBDC),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFFFD2AE), width: 2),
              boxShadow: const [
                BoxShadow(color: Color(0xFFFFC79B), offset: Offset(0, 4)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('SOAL ESAI · MAKS. ${_fmt(maxP)} POIN', style: _label),
                const Gap(6),
                Text(
                  essay.questionText,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Gap(12),
        FadeUp(
          delay: const Duration(milliseconds: 120),
          child: PuffyCard(
            radius: 22,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('JAWABAN SISWA', style: _label),
                const Gap(8),
                Text(
                  hasText
                      ? essay.essayText!
                      : '(Siswa tidak mengisi jawaban esai ini)',
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.8,
                    fontWeight: FontWeight.w600,
                    fontStyle: hasText ? FontStyle.normal : FontStyle.italic,
                    color: hasText
                        ? AppColors.onSurface
                        : AppColors.onSurfaceVariant,
                  ),
                ),
                if (atts.isNotEmpty) ...[
                  const Gap(12),
                  Row(
                    children: [
                      Flexible(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final u in atts) ...[
                                _thumb(u),
                                const Gap(10),
                              ],
                            ],
                          ),
                        ),
                      ),
                      Text(
                        '${atts.length} lampiran.\nKetuk untuk memperbesar.',
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _scorePanel(EssayAnswerDetail essay, int total) {
    final maxP = essay.maxPoints.toDouble();
    final score = (_scores[essay.answerId] ?? 0).clamp(0.0, maxP).toDouble();
    final half = (maxP / 2 * 2).round() / 2;
    final isLast = _index >= total - 1;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, 20 + MediaQuery.viewPaddingOf(context).bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: Color(0xFFF6E3CC), width: 2)),
        boxShadow: [
          BoxShadow(
              color: Color(0x14FF6B00), blurRadius: 20, offset: Offset(0, -6)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Expanded(
                  child: Text('NILAI UNTUK JAWABAN INI', style: _label)),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: _fmt(score),
                      style: const TextStyle(
                        fontSize: 44,
                        height: 1,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFD95200),
                      ),
                    ),
                    TextSpan(
                      text: ' / ${_fmt(maxP)}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Gap(6),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 12,
              activeTrackColor: AppColors.primary,
              inactiveTrackColor: const Color(0xFFF3E3D0),
              thumbColor: Colors.white,
              overlayColor: AppColors.primary.withAlpha(40),
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: 14,
                elevation: 3,
              ),
              trackShape: const RoundedRectSliderTrackShape(),
            ),
            child: Slider(
              value: score,
              min: 0,
              max: maxP <= 0 ? 1 : maxP,
              divisions: (maxP * 2).round().clamp(1, 200),
              onChanged: (v) =>
                  setState(() => _scores[essay.answerId] = (v * 2).round() / 2),
            ),
          ),
          Row(
            children: [
              _quickChip(essay, 0, '0'),
              const Gap(10),
              _quickChip(essay, half, _fmt(half)),
              const Gap(10),
              _quickChip(essay, maxP, _fmt(maxP)),
            ],
          ),
          const Gap(14),
          Button3D(
            label: _isLoading
                ? 'Menyimpan...'
                : (isLast ? 'Simpan Nilai' : 'Simpan Nilai & Lanjut'),
            icon: Icons.save_rounded,
            onPressed:
                _isLoading ? null : () => _submitSingleGrade(essay, total),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final essaysAsync =
        ref.watch(attemptEssayAnswersProvider(widget.attemptId));
    final essays = essaysAsync.valueOrNull;
    final total = essays?.length ?? 0;
    final studentName = widget.studentName ?? 'Siswa';
    if (!_jumped && essays != null) {
      _jumped = true;
      final at = widget.answerId == null
          ? essays.indexWhere((e) => e.currentScore == null)
          : essays.indexWhere((e) => e.answerId == widget.answerId);
      if (at > 0) _index = at;
    }
    if (_index >= total && total > 0) _index = total - 1;

    bool graded(EssayAnswerDetail e) =>
        e.currentScore != null || _saved.contains(e.answerId);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFEBDC), Color(0xFFFDF8EE)],
            stops: [0, 0.2],
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                  16, MediaQuery.viewPaddingOf(context).top + 10, 16, 0),
              child: Row(
                children: [
                  Material(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(
                          color: Color(0xFFF6E3CC), width: 2),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => Navigator.maybePop(context),
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Center(
                            child: AppIcon(Icons.close_rounded, size: 22)),
                      ),
                    ),
                  ),
                  const Gap(12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Penilaian Esai',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                height: 1.3)),
                        Text(
                          [
                            if (widget.quizTitle != null) widget.quizTitle!,
                            if (widget.attemptNumber != null)
                              'Percobaan ${widget.attemptNumber}',
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  if (total > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEBDC),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${_index + 1} / $total',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF4A1C00),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (essays != null && total > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Row(
                  children: [
                    for (var i = 0; i < total; i++)
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _index = i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            height: 8,
                            margin: EdgeInsets.only(
                                right: i == total - 1 ? 0 : 4),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: i == _index
                                  ? const Color(0xFFFFB27A)
                                  : graded(essays[i])
                                      ? const Color(0xFFFF6B00)
                                      : const Color(0xFFF3E3D0),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            Expanded(
              child: essaysAsync.when(
                data: (list) {
                  if (list.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            KikoView(mood: KikoMood.senang, size: 104),
                            Gap(12),
                            Text(
                              'Tidak ada soal esai untuk dinilai pada percobaan ini.',
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  for (final e in list) {
                    _scores.putIfAbsent(
                      e.answerId,
                      () => e.currentScore != null
                          ? e.currentScore!.toDouble()
                          : 0.0,
                    );
                  }
                  return _essayBody(list[_index], studentName);
                },
                loading: () => const FullLoading(
                    title: 'Sebentar ya...',
                    subtitle: 'Sedang membuka jawaban siswa.'),
                error: (err, _) => Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: ErrorState.from(
                      err,
                      title: isNetworkError(err)
                          ? null
                          : 'Gagal memuat jawaban esai',
                      onRetry: () async {
                        ref.invalidate(
                            attemptEssayAnswersProvider(widget.attemptId));
                      },
                    ),
                  ),
                ),
              ),
            ),
            if (essays != null && total > 0) _scorePanel(essays[_index], total),
          ],
        ),
      ),
    );
  }
}
