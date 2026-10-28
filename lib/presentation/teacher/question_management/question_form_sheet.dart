import 'package:flutter/material.dart';
import '../../shared/widgets/teks_rumus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_enums.dart';
import '../../../domain/entities/question.dart';
import '../../shared/widgets/button_3d.dart';
import 'question_ui.dart';
import 'question_providers.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/ui_states.dart';
import '../../../core/theme/warna_kuisin.dart';

class QuestionFormSheet extends ConsumerStatefulWidget {
  const QuestionFormSheet({
    super.key,
    required this.quizId,
    this.question,
    required this.nextOrderIndex,
  });

  final String quizId;
  final Question? question;
  final int nextOrderIndex;

  @override
  ConsumerState<QuestionFormSheet> createState() => _QuestionFormSheetState();
}

class _QuestionFormSheetState extends ConsumerState<QuestionFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _textController;
  late TextEditingController _explanationController;
  double _points = 1.0;

  late QuestionType _questionType;
  final List<TextEditingController> _optionControllers = [];
  int _selectedCorrectIndex = 0;
  bool _isLoading = false;

  bool get _isEditing => widget.question != null;

  @override
  void initState() {
    super.initState();
    _questionType = widget.question?.type ?? QuestionType.multipleChoice;
    _textController = TextEditingController(text: widget.question?.text ?? '');
    _explanationController =
        TextEditingController(text: widget.question?.explanation ?? '');
    _points = widget.question?.points ?? 1.0;

    if (_isEditing && widget.question!.options.isNotEmpty) {
      for (int i = 0; i < widget.question!.options.length; i++) {
        final opt = widget.question!.options[i];
        _optionControllers.add(TextEditingController(text: opt.text));
        if (opt.id == widget.question!.correctOptionId) {
          _selectedCorrectIndex = i;
        }
      }
    } else {
      // Default 4 pilihan ganda (A, B, C, D)
      _optionControllers.addAll([
        TextEditingController(),
        TextEditingController(),
        TextEditingController(),
        TextEditingController(),
      ]);
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _explanationController.dispose();
    for (final c in _optionControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _addOption() {
    if (_optionControllers.length < 6) {
      setState(() => _optionControllers.add(TextEditingController()));
    }
  }

  void _removeOption(int index) {
    if (_optionControllers.length > 2) {
      setState(() {
        _optionControllers[index].dispose();
        _optionControllers.removeAt(index);
        if (_selectedCorrectIndex >= _optionControllers.length) {
          _selectedCorrectIndex = _optionControllers.length - 1;
        }
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final points = _points;

    if (_questionType == QuestionType.multipleChoice) {
      for (int i = 0; i < _optionControllers.length; i++) {
        if (_optionControllers[i].text.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Pilihan ${_getOptionLabel(i)} tidak boleh kosong'),
              backgroundColor: AppColors.error,
            ),
          );
          return;
        }
      }
    }

    setState(() => _isLoading = true);

    try {
      if (_isEditing) {
        // Update existing question
        List<Map<String, dynamic>>? optionsList;
        if (_questionType == QuestionType.multipleChoice) {
          optionsList = _optionControllers.asMap().entries.map((e) {
            return {
              'text': e.value.text.trim(),
              'is_correct': e.key == _selectedCorrectIndex,
            };
          }).toList();
        }

        await ref.read(questionControllerProvider.notifier).updateQuestion(
              questionId: widget.question!.id,
              quizId: widget.quizId,
              type: _questionType,
              text: _textController.text.trim(),
              points: points,
              orderIndex: widget.question!.orderIndex,
              options: optionsList,
              explanation: _explanationController.text,
            );
      } else {
        // Add new question
        final optionTexts = _questionType == QuestionType.multipleChoice
            ? _optionControllers.map((c) => c.text.trim()).toList()
            : null;

        await ref.read(questionControllerProvider.notifier).addQuestion(
              quizId: widget.quizId,
              type: _questionType,
              text: _textController.text.trim(),
              points: points,
              orderIndex: widget.nextOrderIndex,
              optionTexts: optionTexts,
              correctOptionIndex: _questionType == QuestionType.multipleChoice
                  ? _selectedCorrectIndex
                  : null,
              explanation: _explanationController.text,
            );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditing
                  ? 'Soal berhasil diperbarui!'
                  : 'Soal baru berhasil ditambahkan!',
            ),
          ),
        );
        Navigator.pop(context);
      }
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(pesanGalat(err, 'Gagal menyimpan soal.')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _getOptionLabel(int index) {
    const labels = ['A', 'B', 'C', 'D', 'E', 'F'];
    return index < labels.length ? labels[index] : '${index + 1}';
  }

  Widget _typeButton(QuestionType type, String label, IconData icon) {
    final selected = _questionType == type;
    return GestureDetector(
      onTap: () => setState(() => _questionType = type),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : context.warna.permukaan,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? context.warna.aksenTeks : context.warna.tepi,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: selected ? const Color(0xFFC24A00) : context.warna.bayanganKartu,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(icon,
                size: 18, color: selected ? Colors.white : context.warna.teks),
            const Gap(6),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : context.warna.teks,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _bumpPoints(double delta) {
    setState(() => _points = (_points + delta).clamp(0.5, 100.0));
  }

  String get _pointsText => _points == _points.truncateToDouble()
      ? _points.toStringAsFixed(0)
      : _points.toString();

  @override
  Widget build(BuildContext context) {
    final isMc = _questionType == QuestionType.multipleChoice;
    return DesignPage(
      title: _isEditing ? 'Edit Soal' : 'Tambah Soal',
      subtitle: _isEditing
          ? 'Ubah butir soal'
          : 'Soal ke-${widget.nextOrderIndex + 1}',
      trailing: const TagChip('Manual'),
      bottom: Padding(
        padding: EdgeInsets.fromLTRB(
            16, 10, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
        child: Button3D(
          label: _isLoading
              ? 'Menyimpan...'
              : (_isEditing ? 'Perbarui Soal' : 'Simpan Soal'),
          icon: Icons.check_rounded,
          onPressed: _isLoading ? null : _submit,
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 18, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
          children: [
            FormCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FormLabel('Jenis soal'),
                  const Gap(8),
                  Row(
                    children: [
                      Expanded(
                        child: _typeButton(QuestionType.multipleChoice,
                            'Pilihan Ganda', Icons.check_circle_outline_rounded),
                      ),
                      const Gap(10),
                      Expanded(
                        child: _typeButton(
                            QuestionType.essay, 'Esai', Icons.edit_note_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Gap(14),
            FormCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FormLabel('Pertanyaan'),
                  const Gap(8),
                  DesignField(
                    controller: _textController,
                    hint: 'Tulis pertanyaannya di sini...',
                    maxLines: 4,
                    validator: (val) => (val == null || val.trim().isEmpty)
                        ? 'Teks soal wajib diisi'
                        : null,
                  ),
                  PratinjauRumus(_textController),
                ],
              ),
            ),
            const Gap(14),
            if (isMc) ...[
              FormCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const FormLabel('Pilihan jawaban'),
                        Tekan3D(
                          depth: 0,
                          onTap:
                              _optionControllers.length < 6 ? _addOption : null,
                          builder: (_, __) => Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppIcon(Icons.add_rounded,
                                  size: 16, color: context.warna.aksenTeks),
                              Gap(2),
                              Text('Opsi',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: context.warna.aksenTeks)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Gap(4),
                    Text('Ketuk huruf = kunci jawaban',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: context.warna.teksKedua)),
                    const Gap(10),
                    ...List.generate(_optionControllers.length, (index) {
                      final label = _getOptionLabel(index);
                      final isCorrect = _selectedCorrectIndex == index;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Column(
                          children: [
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () => setState(
                                  () => _selectedCorrectIndex = index),
                              child: Semantics(
                                button: true,
                                label: isCorrect
                                    ? 'Opsi $label adalah kunci jawaban'
                                    : 'Jadikan opsi $label kunci jawaban',
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 150),
                                  width: 44,
                                  height: 44,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: isCorrect
                                        ? AppColors.success
                                        : context.warna.permukaanLembut,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: isCorrect
                                          ? context.teksNada(const Color(0xFF0B8A60))
                                          : context.warna.tepi,
                                      width: 2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: isCorrect
                                            ? context.teksNada(const Color(0xFF0B8A60))
                                            : context.warna.bayanganKartu,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: isCorrect
                                      ? const AppIcon(Icons.check_rounded,
                                          size: 20, color: Colors.white)
                                      : Text(label,
                                          style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w800,
                                              color: context.warna.aksenTeks)),
                                ),
                              ),
                            ),
                            const Gap(10),
                            Expanded(
                              child: DesignField(
                                controller: _optionControllers[index],
                                hint: 'Opsi $label...',
                              ),
                            ),
                            if (_optionControllers.length > 2) ...[
                              const Gap(4),
                              Tekan3D(
                                depth: 0,
                                onTap: () => _removeOption(index),
                                builder: (_, __) => Tooltip(
                                  message: 'Hapus opsi $label',
                                  child: const Padding(
                                    padding: EdgeInsets.all(6),
                                    child: AppIcon(
                                        Icons.remove_circle_outline_rounded,
                                        size: 20,
                                        color: AppColors.error),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(left: 54),
                          child: PratinjauRumus(_optionControllers[index],
                              fontSize: 13),
                        ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ] else
              FormCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FormLabel('Jawaban esai'),
                    const Gap(8),
                    Text(
                      'Esai dinilai manual olehmu setelah siswa mengumpulkan.',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: context.warna.teksKedua),
                    ),
                  ],
                ),
              ),
            const Gap(14),
            FormCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FormLabel('Pembahasan (opsional)'),
                  const Gap(4),
                  Text(
                    isMc
                        ? 'Jelaskan kenapa kuncinya benar dan di mana siswa biasanya keliru.'
                        : 'Tulis poin jawaban yang diharapkan sebagai acuan siswa.',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: context.warna.teksKedua),
                  ),
                  const Gap(8),
                  DesignField(
                    controller: _explanationController,
                    hint: 'Contoh: Luas persegi panjang = panjang × lebar, '
                        'jadi 8 × 5 = 40 cm². Opsi 26 adalah keliling, bukan luas.',
                    maxLines: 4,
                  ),
                  PratinjauRumus(_explanationController, fontSize: 12.5),
                  const Gap(8),
                  Text(
                    'Siswa baru bisa membaca pembahasan setelah kamu membukanya di halaman Kelola Soal.',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: context.warna.teksKedua),
                  ),
                ],
              ),
            ),
            const Gap(14),
            StepperCard(
              label: 'Bobot poin',
              value: '$_pointsText poin',
              onDown: () => _bumpPoints(-0.5),
              onUp: () => _bumpPoints(0.5),
            ),
          ],
        ),
      ),
    );
  }
}
