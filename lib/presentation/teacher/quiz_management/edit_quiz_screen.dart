import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_enums.dart';
import '../../shared/widgets/ui_states.dart';
import '../../shared/widgets/button_3d.dart';
import '../../shared/widgets/kuisin_text_field.dart';
import '../../../core/constants/kuisin_icons.dart';
import '../../shared/widgets/icon_picker.dart';
import 'quiz_form_parts.dart';
import 'quiz_providers.dart';
import '../../../core/theme/warna_kuisin.dart';

class EditQuizScreen extends ConsumerStatefulWidget {
  const EditQuizScreen({super.key, required this.quizId});
  final String quizId;

  @override
  ConsumerState<EditQuizScreen> createState() => _EditQuizScreenState();
}

class _EditQuizScreenState extends ConsumerState<EditQuizScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descController;
  late TextEditingController _accessCodeController;
  late TextEditingController _timeLimitController;
  late TextEditingController _maxAttemptsController;

  QuizAccessMethod _accessMethod = QuizAccessMethod.code;
  bool _hasTimeLimit = false;
  final List<String> _selectedSubjectIds = [];
  bool _isLoading = false;
  bool _isInitialized = false;
  String? _icon;
  QuizJenis? _jenis;
  double? _bobot;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _descController = TextEditingController();
    _accessCodeController = TextEditingController();
    _timeLimitController = TextEditingController();
    _maxAttemptsController = TextEditingController();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _accessCodeController.dispose();
    _timeLimitController.dispose();
    _maxAttemptsController.dispose();
    super.dispose();
  }

  void _populateData() {
    final quizAsync = ref.read(quizDetailProvider(widget.quizId));
    final assignedSubjectsAsync =
        ref.read(quizAssignedSubjectsProvider(widget.quizId));

    quizAsync.whenData((quiz) {
      _titleController.text = quiz.title;
      _icon = quiz.icon;
      _jenis = quiz.jenis;
      _bobot = quiz.bobot;
      _descController.text = quiz.description ?? '';
      _accessCodeController.text = quiz.accessCode ?? '';
      _accessMethod = quiz.accessMethod;
      _hasTimeLimit = quiz.hasTimeLimit;
      if (quiz.hasTimeLimit) {
        _timeLimitController.text = quiz.timeLimitMinutes.toString();
      }
      _maxAttemptsController.text = quiz.maxAttempts.toString();

      assignedSubjectsAsync.whenData((subjects) {
        _selectedSubjectIds.clear();
        _selectedSubjectIds.addAll(subjects);
        setState(() => _isInitialized = true);
      });
    });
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

      await ref.read(quizControllerProvider.notifier).updateQuiz(
            quizId: widget.quizId,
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
          const SnackBar(content: Text('Pengaturan kuis berhasil disimpan!')),
        );
        context.pop();
      }
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(pesanGalat(err, 'Gagal memperbarui kuis.')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final quizAsync = ref.watch(quizDetailProvider(widget.quizId));

    return Scaffold(
      backgroundColor: context.warna.latar,
      body: DecoratedBox(
        decoration: quizFormBackground(context),
        child: Column(
        children: [
          QuizFormHero(
            title: 'Edit Pengaturan Kuis',
            subtitle: 'Ubah informasi, akses, dan waktu',
            onBack: () => context.pop(),
          ),
          Expanded(
            child: quizAsync.when(
              data: (quiz) {
                if (!_isInitialized) {
                  WidgetsBinding.instance
                      .addPostFrameCallback((_) => _populateData());
                }

                return Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                    children: [
                      const QuizSectionLabel('Informasi kuis'),
                      const Gap(12),
                      KuisinTextField(
                        controller: _titleController,
                        label: 'Judul Kuis',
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
                        prefixIcon: Icons.notes_rounded,
                        maxLines: 3,
                      ),
                      const Gap(16),
                      IconPickerField(
                        value: _icon,
                        fallback: KuisinIcons.guessFromName(
                            _titleController.text),
                        title: 'Ikon Kuis',
                        label: 'Ikon kuis',
                        onChanged: (k) => setState(() => _icon = k),
                      ),
                      const Gap(24),
                      const QuizSectionLabel(
                          'Jenis untuk rekap nilai (opsional)'),
                      const Gap(12),
                      JenisQuizPicker(
                        value: _jenis,
                        onChanged: (j) => setState(() => _jenis = j),
                        bobot: _bobot,
                        onBobotChanged: (b) => _bobot = b,
                      ),
                      const Gap(28),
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
                          label: 'Kode Akses Kuis',
                          prefixIcon: Icons.vpn_key_outlined,
                        ),
                      ],
                      if (needsSubjects(_accessMethod)) ...[
                        const Gap(24),
                        Row(
                          children: [
                            const Expanded(
                                child: QuizSectionLabel(
                                    'Mata pelajaran yang berhak')),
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
                      const Gap(28),
                      const QuizSectionLabel('Waktu & percobaan'),
                      const Gap(12),
                      QuizTimeSettings(
                        hasTimeLimit: _hasTimeLimit,
                        onTimeLimitChanged: (v) =>
                            setState(() => _hasTimeLimit = v),
                        timeLimitController: _timeLimitController,
                        maxAttemptsController: _maxAttemptsController,
                      ),
                    ],
                  ),
                );
              },
              loading: () => const FullLoading(title: 'Sebentar ya...', subtitle: 'Sedang menyiapkan data kuis.'),
              error: (err, _) => Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: ErrorState.from(
                    err,
                    title: isNetworkError(err) ? null : 'Gagal memuat kuis',
                    onRetry: () async {
                      ref.invalidate(quizDetailProvider(widget.quizId));
                    },
                  ),
                ),
              ),
            ),
          ),
          QuizFormDock(
            child: Button3D(
              label: _isLoading ? 'Menyimpan...' : 'Simpan Perubahan',
              icon: Icons.save_rounded,
              onPressed: _isLoading ? null : _submit,
            ),
          ),
        ],
      ),
      ),
    );
  }
}
