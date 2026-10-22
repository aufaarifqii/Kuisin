import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_enums.dart';
import '../../shared/widgets/button_3d.dart';
import '../../shared/widgets/kuisin_text_field.dart';
import '../../../core/constants/kuisin_icons.dart';
import '../../shared/widgets/icon_picker.dart';
import 'quiz_form_parts.dart';
import 'quiz_providers.dart';
import '../../shared/widgets/ui_states.dart';
import '../../../core/theme/warna_kuisin.dart';

class CreateQuizScreen extends ConsumerStatefulWidget {
  const CreateQuizScreen({super.key});

  @override
  ConsumerState<CreateQuizScreen> createState() => _CreateQuizScreenState();
}

class _CreateQuizScreenState extends ConsumerState<CreateQuizScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _accessCodeController = TextEditingController();
  final _timeLimitController = TextEditingController();
  final _maxAttemptsController = TextEditingController(text: '1');

  QuizAccessMethod _accessMethod = QuizAccessMethod.code;
  bool _hasTimeLimit = false;
  final List<String> _selectedSubjectIds = [];
  bool _isLoading = false;
  int _step = 0;
  String? _icon;
  QuizJenis? _jenis;
  double? _bobot;

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _accessCodeController.dispose();
    _timeLimitController.dispose();
    _maxAttemptsController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if ((_accessMethod == QuizAccessMethod.classRoom ||
            _accessMethod == QuizAccessMethod.both) &&
        _selectedSubjectIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih minimal satu Mata Pelajaran untuk metode akses ini.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final timeLimit = _hasTimeLimit
          ? int.tryParse(_timeLimitController.text.trim())
          : null;
      final maxAttempts =
          int.tryParse(_maxAttemptsController.text.trim()) ?? 1;

      final createdQuiz =
          await ref.read(quizControllerProvider.notifier).createQuiz(
                title: _titleController.text.trim(),
                description: _descController.text.trim().isEmpty
                    ? null
                    : _descController.text.trim(),
                accessMethod: _accessMethod,
                accessCode: _accessCodeController.text.trim().isEmpty
                    ? null
                    : _accessCodeController.text.trim().toUpperCase(),
                timeLimitMinutes: timeLimit,
                maxAttempts: maxAttempts,
                targetSubjectIds: _selectedSubjectIds,
                icon: _icon,
                jenis: _jenis,
                bobot: _bobot,
              );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kuis berhasil dibuat sebagai Draft!')),
        );
        // Langsung arahkan guru untuk mengelola soal
        if (createdQuiz != null) {
          context.pushReplacement(
              '/teacher/quizzes/${createdQuiz.id}/questions');
        } else {
          context.pop();
        }
      }
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(pesanGalat(err, 'Gagal membuat kuis.')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _next() {
    if (!_formKey.currentState!.validate()) return;
    if (_step == 1 &&
        needsSubjects(_accessMethod) &&
        _selectedSubjectIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih minimal satu Mata Pelajaran untuk metode akses ini.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    if (_step < 2) {
      setState(() => _step++);
    } else {
      _submit();
    }
  }

  void _back() {
    if (_step > 0) {
      setState(() => _step--);
    } else {
      context.pop();
    }
  }

  Widget _stepBody() {
    switch (_step) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            KuisinTextField(
              controller: _titleController,
              label: 'Judul Kuis',
              hint: 'Contoh: Kuis Biologi Sel Bab 1',
              prefixIcon: Icons.title_rounded,
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Judul kuis wajib diisi';
                }
                return null;
              },
            ),
            const Gap(16),
            KuisinTextField(
              controller: _descController,
              label: 'Deskripsi / Petunjuk (Opsional)',
              hint: 'Tulis petunjuk pengerjaan bagi siswa...',
              prefixIcon: Icons.notes_rounded,
              maxLines: 4,
            ),
            const Gap(16),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _titleController,
              builder: (_, v, __) => IconPickerField(
                value: _icon,
                fallback: KuisinIcons.guessFromName(v.text),
                title: 'Ikon Kuis',
                label: 'Ikon kuis',
                onChanged: (k) => setState(() => _icon = k),
              ),
            ),
            const Gap(24),
            const QuizSectionLabel('Jenis untuk rekap nilai (opsional)'),
            const Gap(12),
            JenisQuizPicker(
              value: _jenis,
              onChanged: (j) => setState(() => _jenis = j),
              bobot: _bobot,
              onBobotChanged: (b) => _bobot = b,
            ),
          ],
        );
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const QuizSectionLabel('Metode akses'),
            const Gap(14),
            AccessMethodPicker(
              value: _accessMethod,
              onChanged: (m) => setState(() => _accessMethod = m),
            ),
            if (needsCode(_accessMethod)) ...[
              const Gap(24),
              KuisinTextField(
                controller: _accessCodeController,
                label: 'Kode Akses Kustom (Opsional)',
                hint: 'Kosongkan untuk generate otomatis',
                prefixIcon: Icons.vpn_key_outlined,
              ),
            ],
            if (needsSubjects(_accessMethod)) ...[
              const Gap(24),
              Row(
                children: [
                  const Expanded(
                      child: QuizSectionLabel('Mata pelajaran yang berhak')),
                  Text(
                    '${_selectedSubjectIds.length} dipilih',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: context.warna.aksenTeks,
                    ),
                  ),
                ],
              ),
              const Gap(12),
              SubjectPicker(
                selectedIds: _selectedSubjectIds,
                onToggle: (id, sel) => setState(() {
                  if (sel) {
                    _selectedSubjectIds.add(id);
                  } else {
                    _selectedSubjectIds.remove(id);
                  }
                }),
              ),
            ],
          ],
        );
      default:
        return QuizTimeSettings(
          hasTimeLimit: _hasTimeLimit,
          onTimeLimitChanged: (v) => setState(() => _hasTimeLimit = v),
          timeLimitController: _timeLimitController,
          maxAttemptsController: _maxAttemptsController,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _step == 2;

    return Scaffold(
      backgroundColor: context.warna.latar,
      body: DecoratedBox(
        decoration: quizFormBackground(context),
        child: Column(
        children: [
          QuizFormHero(
            title: 'Buat Kuis',
            subtitle: 'Langkah ${_step + 1} dari 3',
            onBack: _back,
          ),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                children: [
                  QuizStepper(current: _step),
                  const Gap(28),
                  _stepBody(),
                ],
              ),
            ),
          ),
          QuizFormDock(
            child: Row(
              children: [
                if (_step > 0) ...[
                  Expanded(
                    child: Button3D(
                      label: 'Kembali',
                      color: context.warna.permukaan,
                      shadowColor: context.warna.bayanganKartu,
                      textColor: context.warna.teks,
                      onPressed: _isLoading ? null : _back,
                    ),
                  ),
                  const Gap(12),
                ],
                Expanded(
                  flex: 2,
                  child: Button3D(
                    label: _isLoading
                        ? 'Menyimpan...'
                        : (isLast ? 'Buat Kuis & Isi Soal' : 'Lanjut'),
                    icon: isLast
                        ? Icons.check_circle_rounded
                        : Icons.arrow_forward_rounded,
                    onPressed: _isLoading ? null : _next,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}
