import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import '../../shared/widgets/teks_rumus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_selector/file_selector.dart';
import 'package:open_file/open_file.dart';

import '../../../core/constants/app_colors.dart';
import '../../../data/datasources/ai_generator_service.dart';
import '../../shared/widgets/button_3d.dart';
import '../../shared/widgets/kiko_view.dart';
import '../../shared/widgets/motion.dart';
import 'question_ui.dart';
import 'question_providers.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/ui_states.dart';
import '../../../core/theme/warna_kuisin.dart';

class AiQuestionGeneratorSheet extends ConsumerStatefulWidget {
  const AiQuestionGeneratorSheet({super.key, required this.quizId});
  final String quizId;

  @override
  ConsumerState<AiQuestionGeneratorSheet> createState() =>
      _AiQuestionGeneratorSheetState();
}

class _AiQuestionGeneratorSheetState
    extends ConsumerState<AiQuestionGeneratorSheet> {
  final _topicController = TextEditingController();
  final _jumlahController = TextEditingController(text: '5');

  int _questionCount = 5;

  // Progres pembuatan bertahap (jumlah besar dibuat 20 soal per tahap).
  int _progresSelesai = 0;
  int _progresTarget = 0;
  String _difficulty = 'Sedang';
  bool _includeMc = true;
  bool _includeEssay = true;

  final List<File> _attachedFiles = [];
  final List<String> _fileNames = [];
  final List<String> _mimeTypes = [];

  bool _isGenerating = false;
  bool _isSaving = false;
  String? _errorMessage;

  List<GeneratedQuestion>? _generatedQuestions;
  Set<int> _selectedIndices = {};

  // Sortir kartu: null = belum, true = simpan, false = buang.
  List<bool?> _decisions = [];
  int _deckPos = 0;
  final List<int> _history = [];

  @override
  void dispose() {
    _topicController.dispose();
    _jumlahController.dispose();
    super.dispose();
  }

  Future<void> _processPickedFiles(List<XFile> files) async {
    if (files.isEmpty) return;
    if (_attachedFiles.length + files.length > 10) {
      setState(() => _errorMessage = 'Maksimal 10 file lampiran per *submit*.');
      return;
    }

    for (final xf in files) {
      final len = await xf.length();
      if (len > 10 * 1024 * 1024) {
        setState(() => _errorMessage = 'File ${xf.name} melebihi batas ukuran maksimal 10MB.');
        return;
      }

      final file = File(xf.path);
      final name = xf.name;
      String mime = 'image/jpeg';
      final lower = name.toLowerCase();
      if (lower.endsWith('.png')) {
        mime = 'image/png';
      } else if (lower.endsWith('.pdf')) {
        mime = 'application/pdf';
      } else if (lower.endsWith('.txt')) {
        mime = 'text/plain';
      }

      setState(() {
        _attachedFiles.add(file);
        _fileNames.add(name);
        _mimeTypes.add(mime);
        _errorMessage = null;
      });
    }
  }

  /// Sisi terpanjang foto materi. Gemini memperkecil gambar ke kisaran ini
  /// sebelum membacanya, jadi foto kamera ukuran penuh (3–5 MB, diunggah
  /// ulang di setiap tahap) hanya memperlambat tanpa menambah mutu soal.
  static const double _sisiFotoMaks = 1600;

  Future<void> _pickImages(ImageSource source) async {
    try {
      final picker = ImagePicker();
      if (source == ImageSource.gallery) {
        final pickedList = await picker.pickMultiImage(
            imageQuality: 80, maxWidth: _sisiFotoMaks, maxHeight: _sisiFotoMaks);
        if (pickedList.isNotEmpty) {
          final xFiles = pickedList.map((e) => XFile(e.path)).toList();
          await _processPickedFiles(xFiles);
        }
      } else {
        final picked = await picker.pickImage(
            source: source,
            imageQuality: 80,
            maxWidth: _sisiFotoMaks,
            maxHeight: _sisiFotoMaks);
        if (picked != null) {
          await _processPickedFiles([XFile(picked.path)]);
        }
      }
    } catch (e) {
      setState(() => _errorMessage = pesanGalat(e, 'Gagal mengambil gambar.'));
    }
  }

  Future<void> _pickDocuments() async {
    try {
      const XTypeGroup pdfGroup = XTypeGroup(
        label: 'PDFs and Text Files',
        extensions: <String>['pdf', 'txt'],
      );
      final List<XFile> files = await openFiles(acceptedTypeGroups: <XTypeGroup>[pdfGroup]);
      if (files.isNotEmpty) {
        await _processPickedFiles(files);
      }
    } catch (e) {
      setState(() => _errorMessage = pesanGalat(e, 'Gagal mengambil dokumen.'));
    }
  }

  Future<void> _generate() async {
    final topic = _topicController.text.trim();
    // Validasi panjang topik dihapus agar guru bisa menempelkan (paste) modul yang panjang
    // Kotak galat ada di ujung bawah formulir, sering di luar layar.
    // Snackbar memberi tahu guru saat itu juga kenapa tombolnya ditolak.
    void tolak(String pesan) {
      setState(() => _errorMessage = pesan);
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      _beriTahu(pesan);
    }

    if (topic.isEmpty) {
      tolak('Materi / topik kuis tidak boleh kosong.');
      return;
    }

    if (!_includeMc && !_includeEssay) {
      tolak('Pilih setidaknya satu tipe soal (Pilihan Ganda atau Esai).');
      return;
    }

    if (!_jumlahValid) {
      tolak('Jumlah soal harus 1 sampai ${AiGeneratorService.maksSoal}.');
      return;
    }

    setState(() {
      _isGenerating = true;
      _errorMessage = null;
      _progresSelesai = 0;
      _progresTarget = _questionCount;
    });

    try {
      List<Map<String, String>>? attachmentsList;
      if (_attachedFiles.isNotEmpty) {
        attachmentsList = [];
        for (int i = 0; i < _attachedFiles.length; i++) {
          final bytes = await _attachedFiles[i].readAsBytes();
          attachmentsList.add({
            'base64_data': base64Encode(bytes),
            'mime_type': _mimeTypes[i],
          });
        }
      }

      final results = await AiGeneratorService.generateQuestions(
        topic: topic,
        questionCount: _questionCount,
        difficulty: _difficulty,
        includeMultipleChoice: _includeMc,
        includeEssay: _includeEssay,
        attachments: attachmentsList,
        onProgress: (selesai, target) {
          if (!mounted) return;
          setState(() {
            _progresSelesai = selesai;
            _progresTarget = target;
          });
        },
      );

      if (!mounted) return;
      _tampilkanHasil(results);
      if (results.length < _questionCount) {
        _beriTahu('AI hanya berhasil membuat ${results.length} soal yang '
            'berbeda dari materi ini. Coba tambah materi agar soal lebih '
            'bervariasi.');
      }
    } on AiGeneratorException catch (e) {
      if (!mounted) return;
      if (e.sebagian.isNotEmpty) {
        // Sebagian tahap sudah berhasil: jangan buang soal yang sudah jadi.
        _tampilkanHasil(e.sebagian);
        _beriTahu('${e.sebagian.length} dari $_questionCount soal berhasil '
            'dibuat. ${e.message}');
      } else {
        setState(() => _isGenerating = false);
        tolak(e.message);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isGenerating = false);
      tolak(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _tampilkanHasil(List<GeneratedQuestion> results) {
    setState(() {
      _isGenerating = false;
      _generatedQuestions = results;
      _selectedIndices = {};
      _decisions = List<bool?>.filled(results.length, null);
      _deckPos = 0;
      _history.clear();
    });
  }

  void _beriTahu(String pesan) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(pesan), duration: const Duration(seconds: 6)),
    );
  }

  /// Ubah jumlah soal dari tombol −/+ atau chip cepat.
  void _setJumlah(int n) {
    final nilai = n.clamp(1, AiGeneratorService.maksSoal);
    setState(() => _questionCount = nilai);
    final teks = '$nilai';
    if (_jumlahController.text != teks) {
      _jumlahController.value = TextEditingValue(
        text: teks,
        selection: TextSelection.collapsed(offset: teks.length),
      );
    }
  }

  /// Jumlah yang diketik guru. Kosong/di luar batas tidak langsung dipaksa,
  /// supaya guru bisa menghapus angka lalu mengetik yang baru.
  void _ketikJumlah(String teks) {
    final n = int.tryParse(teks);
    if (n != null && n >= 1 && n <= AiGeneratorService.maksSoal) {
      setState(() => _questionCount = n);
    } else {
      setState(() {}); // menampilkan peringatan batas
    }
  }

  bool get _jumlahValid {
    final n = int.tryParse(_jumlahController.text);
    return n != null && n >= 1 && n <= AiGeneratorService.maksSoal;
  }

  Future<void> _saveSelectedQuestions() async {
    if (_generatedQuestions == null || _selectedIndices.isEmpty) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final questionsToSave = _selectedIndices
          .map((idx) => _generatedQuestions![idx])
          .toList();

      final currentQuestions = await ref
          .read(questionRemoteDataSourceProvider)
          .getQuestionsByQuizId(widget.quizId);

      int startOrder = 0;
      if (currentQuestions.isNotEmpty) {
        final maxOrder = currentQuestions
            .map((q) => q.orderIndex)
            .reduce((a, b) => a > b ? a : b);
        startOrder = maxOrder + 1;
      }

      for (int i = 0; i < questionsToSave.length; i++) {
        final gq = questionsToSave[i];
        await ref.read(questionRemoteDataSourceProvider).addQuestion(
              quizId: widget.quizId,
              type: gq.type,
              text: gq.text,
              points: gq.points,
              orderIndex: startOrder + i,
              optionTexts: gq.isMultipleChoice ? gq.options : null,
              correctOptionIndex:
                  gq.isMultipleChoice ? gq.correctOptionIndex : null,
              explanation: gq.explanation,
              topik: gq.topik,
              level: gq.level,
            );
      }

      ref.invalidate(quizQuestionsProvider(widget.quizId));

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${questionsToSave.length} soal AI berhasil ditambahkan ke kuis!',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorMessage = pesanGalat(e, 'Gagal menyimpan soal.');
        });
      }
    }
  }

  void _decide(bool keep) {
    if (_generatedQuestions == null || _deckPos >= _decisions.length) return;
    setState(() {
      _decisions[_deckPos] = keep;
      _history.add(_deckPos);
      _deckPos++;
    });
  }

  void _undo() {
    if (_history.isEmpty) return;
    setState(() {
      final last = _history.removeLast();
      _decisions[last] = null;
      _deckPos = last;
    });
  }

  void _resort() {
    setState(() {
      _decisions = List<bool?>.filled(_decisions.length, null);
      _deckPos = 0;
      _history.clear();
    });
  }

  Future<void> _saveKept() async {
    _selectedIndices = {
      for (var i = 0; i < _decisions.length; i++)
        if (_decisions[i] == true) i
    };
    if (_selectedIndices.isEmpty) {
      setState(() => _errorMessage = 'Belum ada soal yang disimpan.');
      return;
    }
    await _saveSelectedQuestions();
  }

  Widget _errorBox() => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: context.warna.galatLembut,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.error.withAlpha(120), width: 2),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppIcon(Icons.error_outline_rounded,
                color: AppColors.error, size: 20),
            const Gap(10),
            Expanded(
              child: Text(
                _errorMessage!,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: context.teksNada(AppColors.onErrorContainer),
                ),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final inSort = _generatedQuestions != null;
    final kept = _decisions.where((d) => d == true).length;
    final dropped = _decisions.where((d) => d == false).length;
    final bottomPad = 16 + MediaQuery.viewPaddingOf(context).bottom;

    if (inSort) {
      final total = _generatedQuestions!.length;
      final done = _deckPos >= total;
      return PopScope(
        canPop: !_isSaving,
        child: DesignPage(
          title: 'Pilih Soal',
          subtitle: done
              ? 'Ringkasan hasil sortir'
              : 'Simpan yang bagus, buang yang kurang pas',
          gradientTop: context.latarNada(const Color(0xFFFFF3C4)),
          trailing: Opacity(
            opacity: _history.isEmpty ? 0.4 : 1,
            child: RoundIconBtn(
              icon: Icons.undo_rounded,
              tooltip: 'Urungkan',
              onTap: _history.isEmpty ? null : _undo,
            ),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        for (var i = 0; i < total; i++)
                          Expanded(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              height: 8,
                              margin: EdgeInsets.only(
                                  right: i == total - 1 ? 0 : 5),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(4),
                                color: _decisions[i] == true
                                    ? AppColors.success
                                    : _decisions[i] == false
                                        ? const Color(0xFFEF4444)
                                        : (i == _deckPos
                                            ? const Color(0xFFFFC107)
                                            : context.latarNada(const Color(0xFFF3E3D0))),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const Gap(10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('$dropped dibuang',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: context.teksNada(const Color(0xFFB91C1C)))),
                        Text('$kept disimpan',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: context.teksNada(const Color(0xFF065F46)))),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: done ? _buildSummary(kept, dropped) : _buildDeckCard(),
              ),
            ],
          ),
          bottom: Padding(
            padding: EdgeInsets.fromLTRB(20, 12, 20, bottomPad),
            child: done
                ? Row(
                    children: [
                      SizedBox(
                        width: 60,
                        child: _actBtn(
                          icon: Icons.repeat_rounded,
                          bg: context.warna.permukaan,
                          border: context.warna.tepi,
                          shadow: context.warna.bayanganKartu,
                          fg: context.warna.teks,
                          onTap: _isSaving ? null : _resort,
                        ),
                      ),
                      const Gap(12),
                      Expanded(
                        child: Button3D(
                          label: _isSaving
                              ? 'Menyimpan...'
                              : 'Masukkan $kept Soal',
                          icon: Icons.check_rounded,
                          onPressed:
                              _isSaving || kept == 0 ? null : _saveKept,
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(
                        child: _actBtn(
                          icon: Icons.close_rounded,
                          label: 'Buang',
                          bg: context.latarNada(const Color(0xFFFEE2E2)),
                          border: context.tepiNada(const Color(0xFFFCA5A5)),
                          shadow: context.tepiNada(const Color(0xFFF2B8B8)),
                          fg: context.teksNada(const Color(0xFFB91C1C)),
                          onTap: () => _decide(false),
                        ),
                      ),
                      const Gap(12),
                      Expanded(
                        child: _actBtn(
                          icon: Icons.check_rounded,
                          label: 'Simpan',
                          bg: AppColors.success,
                          border: context.teksNada(const Color(0xFF0B8A60)),
                          shadow: context.teksNada(const Color(0xFF0B8A60)),
                          fg: Colors.white,
                          onTap: () => _decide(true),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      );
    }

    return PopScope(
      canPop: !_isGenerating,
      child: DesignPage(
        title: 'Buat dengan AI',
        subtitle: _isGenerating
            ? 'AI sedang merancang soal'
            : 'Rancang soal otomatis dari materi',
        gradientTop: context.latarNada(const Color(0xFFFFF3C4)),
        trailing: TagChip('AI',
            bg: context.latarNada(const Color(0xFFFFF3CD)), fg: context.teksNada(const Color(0xFF4A3200))),
        body: _isGenerating ? _buildGeneratingView() : _buildInputForm(),
        bottom: _isGenerating
            ? null
            : Padding(
                padding: EdgeInsets.fromLTRB(16, 10, 16, bottomPad),
                child: _goldButton(),
              ),
      ),
    );
  }

  Widget _goldButton() {
    return Tekan3D(
      onTap: _generate,
      label: 'Buat $_questionCount Soal',
      builder: (context, down) => Container(
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: context.teksNada(const Color(0xFFE0A400)), width: 2),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [context.tepiNada(const Color(0xFFFFD84D)), Color(0xFFFFC107)],
          ),
          boxShadow: [
            BoxShadow(color: context.teksNada(const Color(0xFFC98F00)), offset: Offset(0, down ? 0 : 5)),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon(Icons.auto_awesome_rounded, size: 20, color: context.teksNada(const Color(0xFF4A3200))),
            const Gap(8),
            Text('Buat $_questionCount Soal',
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w800, color: context.teksNada(const Color(0xFF4A3200)))),
          ],
        ),
      ),
    );
  }

  Widget _actBtn({
    required IconData icon,
    String? label,
    required Color bg,
    required Color border,
    required Color shadow,
    required Color fg,
    VoidCallback? onTap,
  }) {
    return Tekan3D(
      onTap: onTap,
      label: label,
      builder: (context, down) => Container(
        height: 60,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: border, width: 2),
          boxShadow: [BoxShadow(color: shadow, offset: Offset(0, down ? 0 : 5))],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon(icon, size: 22, color: fg),
            if (label != null) ...[
              const Gap(8),
              Text(label,
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w800, color: fg)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDeckCard() {
    final q = _generatedQuestions![_deckPos];
    const letters = ['A', 'B', 'C', 'D', 'E', 'F'];
    final pts = q.points == q.points.truncateToDouble()
        ? q.points.toStringAsFixed(0)
        : q.points.toString();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      children: [
        FadeUp(
          key: ValueKey('deck-$_deckPos'),
          offset: 24,
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
            decoration: BoxDecoration(
              color: context.warna.permukaan,
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: context.warna.tepi, width: 2),
              boxShadow: [
                BoxShadow(color: context.warna.bayanganKartu, offset: Offset(0, 6)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    q.isMultipleChoice
                        ? const TagChip('Pilihan Ganda')
                        : TagChip('Esai',
                            bg: context.latarNada(const Color(0xFFFFF3CD)), fg: context.teksNada(const Color(0xFF4A3200))),
                    const Gap(8),
                    TagChip('$pts poin',
                        bg: context.latarNada(const Color(0xFFD1FAE5)),
                        fg: context.teksNada(const Color(0xFF065F46))),
                    const Spacer(),
                    Text('${_deckPos + 1} / ${_generatedQuestions!.length}',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: context.warna.teksKedua)),
                  ],
                ),
                const Gap(14),
                TeksRumus(q.text,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        height: 1.5)),
                const Gap(18),
                if (q.isMultipleChoice)
                  ...List.generate(q.options.length, (i) {
                    final ok = q.correctOptionIndex == i;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: ok
                            ? context.latarNada(const Color(0xFFD1FAE5))
                            : context.warna.permukaanLembut,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: ok ? AppColors.success : context.warna.permukaan,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              i < letters.length ? letters[i] : '${i + 1}',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: ok
                                      ? Colors.white
                                      : context.warna.aksenTeks),
                            ),
                          ),
                          const Gap(12),
                          Expanded(
                            child: TeksRumus(q.options[i],
                                style: TextStyle(
                                    fontSize: 14,
                                    fontWeight:
                                        ok ? FontWeight.w800 : FontWeight.w600,
                                    color: ok
                                        ? context.teksNada(const Color(0xFF065F46))
                                        : context.warna.teks,
                                    height: 1.4)),
                          ),
                        ],
                      ),
                    );
                  })
                else if ((q.explanation ?? '').isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: context.latarNada(const Color(0xFFFFF8DC)),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: TeksRumus(q.explanation!,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: context.teksNada(const Color(0xFF4A3200)),
                            height: 1.4)),
                  ),
                const Gap(8),
                Row(
                  children: [
                    AppIcon(Icons.check_rounded,
                        size: 16, color: context.warna.teksKedua),
                    const Gap(8),
                    Expanded(
                      child: Text(
                        [
                          q.isMultipleChoice
                              ? 'Kunci: ${q.correctOptionIndex != null && q.correctOptionIndex! < letters.length ? letters[q.correctOptionIndex!] : '-'}'
                              : 'Esai dinilai manual olehmu',
                          if (q.topik != null) q.topik!,
                          if (q.level != null) '${q.level!.kode} ${q.level!.label}',
                        ].join('  ·  '),
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: context.warna.teksKedua),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummary(int kept, int dropped) {
    final keptList = [
      for (var i = 0; i < _decisions.length; i++)
        if (_decisions[i] == true) _generatedQuestions![i]
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      children: [
        FadeUp(
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: context.warna.suksesLembut,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const AppIcon(Icons.check_rounded,
                    size: 28, color: Color(0xFF0B8A5F)),
              ),
              const Gap(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Selesai disortir!',
                        style: TextStyle(
                            fontSize: 21, fontWeight: FontWeight.w800)),
                    Text('$kept soal masuk, $dropped dibuang.',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: context.warna.teksKedua)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Gap(16),
        if (_errorMessage != null) ...[_errorBox(), const Gap(12)],
        ...List.generate(keptList.length, (i) {
          final q = keptList[i];
          return FadeUp(
            delay: Duration(milliseconds: 60 * i),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: context.warna.permukaan,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: context.tepiNada(const Color(0xFFA7EBCB)), width: 2),
              ),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.success,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text('${i + 1}',
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Colors.white)),
                  ),
                  const Gap(10),
                  Expanded(
                    child: TeksRumus(q.text,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            height: 1.4)),
                  ),
                  const Gap(8),
                  TagChip(q.isMultipleChoice ? 'PG' : 'Esai'),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildGeneratingView() {
    final target = _progresTarget == 0 ? _questionCount : _progresTarget;
    final jumlahTahap =
        (target / AiGeneratorService.ukuranTahap).ceil().clamp(1, 99);
    final bertahap = jumlahTahap > 1;
    final perkiraanDetik = jumlahTahap * 15;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Bob(child: KikoView(mood: KikoMood.pikir, size: 104)),
            const Gap(16),
            Text(
              bertahap
                  ? 'Sudah $_progresSelesai dari $target soal...'
                  : 'Sedang membuat soal...',
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
            ),
            const Gap(6),
            Text(
              bertahap
                  ? 'Dibuat bertahap, $jumlahTahap tahap. Perkiraan sekitar '
                      '${perkiraanDetik < 60 ? '$perkiraanDetik detik' : '${(perkiraanDetik / 60).ceil()} menit'}. '
                      'Jangan tutup halaman ini ya.'
                  : 'Biasanya butuh sekitar 10 detik. Jangan tutup halaman ini ya.',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: context.warna.teksKedua,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const Gap(22),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: double.infinity,
                height: 14,
                child: LinearProgressIndicator(
                  // Satu tahap: animasi tak tentu. Bertahap: isi sesuai progres,
                  // tapi tetap bergerak sedikit agar tidak terlihat macet.
                  value: bertahap
                      ? (_progresSelesai / target).clamp(0.04, 1.0)
                      : null,
                  backgroundColor: context.latarNada(const Color(0xFFF3E3D0)),
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Jumlah soal: bisa diketik langsung, −/+ untuk penyesuaian kecil,
  /// dan chip cepat untuk jumlah yang sering dipakai.
  Widget _kartuJumlahSoal() {
    const pilihanCepat = [5, 10, 20, 30, 50];
    final valid = _jumlahValid;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(
        color: context.warna.permukaan,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.warna.tepi, width: 2),
        boxShadow: [BoxShadow(color: context.warna.bayanganKartu, offset: Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FormLabel('Jumlah soal'),
          const Gap(6),
          Row(
            children: [
              SizedBox(
                width: 84,
                child: TextField(
                  controller: _jumlahController,
                  onChanged: _ketikJumlah,
                  // Saat keluar dari kolom, kembalikan ke angka sah terakhir.
                  onTapOutside: (_) {
                    FocusScope.of(context).unfocus();
                    if (!_jumlahValid) _setJumlah(_questionCount);
                  },
                  onSubmitted: (_) {
                    if (!_jumlahValid) _setJumlah(_questionCount);
                  },
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  maxLength: 3,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                  decoration: InputDecoration(
                    counterText: '',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: valid ? context.warna.tepi : AppColors.error,
                        width: 2,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: valid ? AppColors.primary : AppColors.error,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ),
              const Gap(10),
              const Text(
                'soal',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              StepBtn(
                icon: Icons.remove_rounded,
                onTap: () => _setJumlah(_questionCount - 1),
                tooltip: 'Kurangi',
              ),
              const Gap(10),
              StepBtn(
                icon: Icons.add_rounded,
                onTap: () => _setJumlah(_questionCount + 1),
                tooltip: 'Tambah',
              ),
            ],
          ),
          const Gap(12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final n in pilihanCepat)
                PickChip(
                  label: '$n',
                  selected: valid && _questionCount == n,
                  onTap: () {
                    FocusScope.of(context).unfocus();
                    _setJumlah(n);
                  },
                ),
            ],
          ),
          const Gap(10),
          Text(
            !valid
                ? 'Isi angka 1 sampai ${AiGeneratorService.maksSoal}.'
                : _questionCount > AiGeneratorService.ukuranTahap
                    ? 'Lebih dari ${AiGeneratorService.ukuranTahap} soal dibuat '
                        'bertahap — butuh waktu sedikit lebih lama.'
                    : 'Maksimal ${AiGeneratorService.maksSoal} soal sekali buat.',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.4,
              color: valid ? context.warna.teksKedua : AppColors.error,
            ),
          ),
        ],
      ),
    );
  }

  Widget _srcBtn(IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: Tekan3D(
        onTap: onTap,
        label: label,
        depth: 3,
        builder: (context, down) => Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          decoration: BoxDecoration(
            color: context.latarNada(const Color(0xFFFFF8DC)),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.tepiNada(const Color(0xFFFBEBA8)), width: 2),
            boxShadow: [
              BoxShadow(color: context.tepiNada(const Color(0xFFF2DA8C)), offset: Offset(0, down ? 0 : 3)),
            ],
          ),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFC107),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(child: AppIcon(icon, size: 20, color: context.teksNada(const Color(0xFF4A3200)))),
              ),
              const Gap(6),
              Text(label,
                  style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w800, color: context.teksNada(const Color(0xFF4A3200)))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputForm() {
    return ListView(
      padding: EdgeInsets.fromLTRB(
          16, 18, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
      children: [
        // Petunjuk singkat tanpa maskot (aturan visual v3.1)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Unggah materi',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const Gap(2),
            Text(
                'Foto buku, PDF, atau tulis materinya. AI akan membaca lalu membuatkan soalnya.',
                style: TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: context.warna.teksKedua)),
          ],
        ),
        const Gap(14),

        // Bahan materi
        FormCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const FormLabel('Bahan materi'),
                  Text('${_attachedFiles.length} dari 10 lampiran',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: context.warna.teksKedua)),
                ],
              ),
              const Gap(10),
              Row(
                children: [
                  _srcBtn(Icons.photo_camera_outlined, 'Kamera',
                      () => _pickImages(ImageSource.camera)),
                  const Gap(8),
                  _srcBtn(Icons.image_outlined, 'Galeri',
                      () => _pickImages(ImageSource.gallery)),
                  const Gap(8),
                  _srcBtn(Icons.upload_file_rounded, 'PDF / TXT',
                      _pickDocuments),
                ],
              ),
              const Gap(8),
              Text('Mendukung JPG, PNG, PDF, TXT. Maks. 10 MB per file.',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: context.warna.teksKedua)),
              ...List.generate(_attachedFiles.length, (i) {
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () async {
                      try {
                        await OpenFile.open(_attachedFiles[i].path);
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(pesanGalat(e, 'Tidak dapat membuka file.'))),
                          );
                        }
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: context.warna.permukaanLembut,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                            color: context.latarNada(const Color(0xFFFFE0C2)), width: 2),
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
                            child: Center(
                              child: AppIcon(
                                _mimeTypes[i].startsWith('image/')
                                    ? Icons.image_outlined
                                    : Icons.description_outlined,
                                size: 22,
                                color: context.warna.aksenTeks,
                              ),
                            ),
                          ),
                          const Gap(10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(_fileNames[i],
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800)),
                                Text('Siap dibaca AI',
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: context.warna.teksKedua)),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Hapus lampiran',
                            icon: AppIcon(Icons.close_rounded,
                                size: 20, color: context.teksNada(const Color(0xFFB91C1C))),
                            onPressed: () => setState(() {
                              _attachedFiles.removeAt(i);
                              _fileNames.removeAt(i);
                              _mimeTypes.removeAt(i);
                            }),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        const Gap(14),

        FormCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FormLabel('Materi / arahan'),
              const Gap(8),
              DesignField(
                controller: _topicController,
                hint:
                    'Contoh: Teks prosedur, fokus ke kata penghubung. Atau tulis "Buat soal dari file terlampir".',
                maxLines: 3,
                focus: context.teksNada(const Color(0xFFE0A400)),
              ),
            ],
          ),
        ),
        const Gap(14),

        FormCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FormLabel('Jenis soal'),
              const Gap(8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  PickChip(
                    label: 'Pilihan Ganda',
                    selected: _includeMc,
                    onTap: () => setState(() => _includeMc = !_includeMc),
                  ),
                  PickChip(
                    label: 'Esai',
                    selected: _includeEssay,
                    onTap: () =>
                        setState(() => _includeEssay = !_includeEssay),
                  ),
                ],
              ),
              const Gap(16),
              const FormLabel('Tingkat kesulitan'),
              const Gap(8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final d in const ['Mudah', 'Sedang', 'Sulit'])
                    PickChip(
                      label: d,
                      selected: _difficulty == d,
                      onTap: () => setState(() => _difficulty = d),
                    ),
                ],
              ),
            ],
          ),
        ),
        const Gap(14),

        _kartuJumlahSoal(),

        if (_errorMessage != null) ...[const Gap(14), _errorBox()],
      ],
    );
  }
}
