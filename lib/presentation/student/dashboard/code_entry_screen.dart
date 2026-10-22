import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';

import '../../../core/constants/app_colors.dart';
import '../../../domain/entities/quiz.dart';
import '../../shared/widgets/button_3d.dart';
import '../../shared/widgets/kiko_view.dart';
import '../student_quiz_providers.dart';
import '../../shared/widgets/app_icon.dart';
import '../../../core/theme/warna_kuisin.dart';

/// Hasil dari layar masukkan kode.
/// - [quiz] + [code] terisi bila siswa memilih mengerjakan kuis.
/// - [joinedClassName] terisi bila siswa berhasil bergabung ke kelas.
class CodeEntryResult {
  const CodeEntryResult({this.quiz, this.code, this.joinedClassName});
  final Quiz? quiz;
  final String? code;
  final String? joinedClassName;
}

enum _EntryState { idle, loading, error, ok }

class CodeEntryScreen extends ConsumerStatefulWidget {
  const CodeEntryScreen({super.key, this.initialTab = 0});

  /// 0 = Kode Kelas, 1 = Kode Kuis
  final int initialTab;

  @override
  ConsumerState<CodeEntryScreen> createState() => _CodeEntryScreenState();
}

class _CodeEntryScreenState extends ConsumerState<CodeEntryScreen> {
  static const _classCodeLength = 6;

  final _controller = TextEditingController();
  late int _tab = widget.initialTab;
  _EntryState _state = _EntryState.idle;
  String? _error;

  // Hasil sukses
  Quiz? _foundQuiz;
  String? _joinedClassName;

  bool get _isClass => _tab == 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _clean(String raw, {required String fallback}) {
    if (raw.contains('Exception: ')) {
      final msg = raw.replaceFirst('Exception: ', '');
      if (msg.isNotEmpty) return msg;
    }
    return fallback;
  }

  void _switchTab(int i) {
    if (_state == _EntryState.loading || i == _tab) return;
    setState(() {
      _tab = i;
      _controller.clear();
      _state = _EntryState.idle;
      _error = null;
      _foundQuiz = null;
      _joinedClassName = null;
    });
  }

  Future<void> _submit() async {
    if (_state == _EntryState.loading) return;

    // Setelah berhasil, tombol berfungsi sebagai tombol lanjut.
    if (_state == _EntryState.ok) {
      Navigator.pop(
        context,
        _isClass
            ? CodeEntryResult(joinedClassName: _joinedClassName)
            : CodeEntryResult(quiz: _foundQuiz, code: _controller.text.trim()),
      );
      return;
    }

    final code = _controller.text.trim();
    if (code.isEmpty) {
      setState(() {
        _state = _EntryState.error;
        _error = _isClass
            ? 'Kode kelas tidak boleh kosong.'
            : 'Kode kuis tidak boleh kosong.';
      });
      return;
    }
    if (_isClass && code.length < _classCodeLength) {
      setState(() {
        _state = _EntryState.error;
        _error = 'Kodenya belum lengkap. Isi $_classCodeLength karakter ya.';
      });
      return;
    }

    setState(() {
      _state = _EntryState.loading;
      _error = null;
    });

    try {
      if (_isClass) {
        final classRoom =
            await ref.read(studentControllerProvider.notifier).joinClass(code);
        if (!mounted) return;
        setState(() {
          _state = _EntryState.ok;
          _joinedClassName = classRoom?.name ?? 'kelas';
        });
      } else {
        final quiz = await ref
            .read(studentControllerProvider.notifier)
            .lookupQuizByCode(code);
        if (!mounted) return;
        setState(() {
          _state = _EntryState.ok;
          _foundQuiz = quiz;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _state = _EntryState.error;
        _error = _clean(
          e.toString(),
          fallback: _isClass
              ? 'Kode kelas tidak ditemukan. Cek lagi ke gurumu.'
              : 'Kode kuis tidak ditemukan atau kuis belum dipublikasikan.',
        );
      });
    }
  }

  KikoMood get _mood {
    switch (_state) {
      case _EntryState.loading:
        return KikoMood.pikir;
      case _EntryState.error:
        return KikoMood.sedih;
      case _EntryState.ok:
        return KikoMood.senang;
      case _EntryState.idle:
        return KikoMood.senyum;
    }
  }

  String get _buttonLabel {
    switch (_state) {
      case _EntryState.loading:
        return 'Memeriksa kode...';
      case _EntryState.ok:
        return _isClass ? 'Selesai' : 'Lanjut Kerjakan';
      case _EntryState.idle:
      case _EntryState.error:
        return _isClass ? 'Gabung Kelas' : 'Cari Kuis';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isErr = _state == _EntryState.error;
    final isOk = _state == _EntryState.ok;
    final borderColor = isErr
        ? AppColors.error
        : (isOk ? AppColors.success : context.warna.tepi);
    final shadowColor = isErr
        ? context.tepiNada(const Color(0xFFFCA5A5))
        : (isOk ? context.tepiNada(const Color(0xFFA7EBCB)) : context.warna.bayanganKartu);

    return Scaffold(
      backgroundColor: context.warna.latar,
      body: Column(
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              8,
              MediaQuery.viewPaddingOf(context).top + 8,
              20,
              20,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFF8A1F), Color(0xFFFF5500)],
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
            ),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Kembali',
                  icon: const AppIcon(Icons.arrow_back_rounded,
                      color: Colors.white),
                  onPressed: () => Navigator.maybePop(context),
                ),
                const Expanded(
                  child: Text(
                    'Masukkan Kode',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              children: [
                // Tab Kode Kelas / Kode Kuis
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: context.warna.permukaan,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: context.warna.tepi, width: 2),
                  ),
                  child: Row(
                    children: [
                      for (var i = 0; i < 2; i++)
                        Expanded(
                          child: GestureDetector(
                            onTap: () => _switchTab(i),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _tab == i
                                    ? AppColors.primary
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: _tab == i
                                    ? const [
                                        BoxShadow(
                                          color: Color(0xFFC24A00),
                                          offset: Offset(0, 3),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Text(
                                i == 0 ? 'Kode Kelas' : 'Kode Kuis',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: _tab == i
                                      ? Colors.white
                                      : context.warna.teksKedua,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const Gap(20),

                Center(child: KikoView(mood: _mood, size: 104)),
                const Gap(8),
                Text(
                  _isClass ? 'Masukkan kode kelas' : 'Masukkan kode kuis',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const Gap(6),
                Text(
                  _isClass
                      ? 'Minta kode $_classCodeLength karakter ke gurumu, lalu ketik di sini untuk bergabung.'
                      : 'Kode akses dari gurumu akan membuka kuis yang siap dikerjakan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: context.warna.teksKedua,
                  ),
                ),
                const Gap(22),

                // Kolom kode
                AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  decoration: BoxDecoration(
                    color: context.warna.permukaan,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: borderColor, width: 3),
                    boxShadow: [
                      BoxShadow(color: shadowColor, offset: const Offset(0, 5)),
                    ],
                  ),
                  child: TextField(
                    controller: _controller,
                    enabled: _state != _EntryState.loading && !isOk,
                    autofocus: true,
                    textAlign: TextAlign.center,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [
                      FilteringTextInputFormatter.deny(RegExp(r'\s')),
                      TextInputFormatter.withFunction(
                        (oldV, newV) => newV.copyWith(
                          text: newV.text.toUpperCase(),
                        ),
                      ),
                    ],
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 6,
                    ),
                    decoration: InputDecoration(
                      hintText: _isClass ? 'A8K9X2' : 'BI0LOG1',
                      hintStyle: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 6,
                        color: context.tepiNada(const Color(0xFFD9C9BA)),
                      ),
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 20),
                    ),
                    onChanged: (_) {
                      if (_state == _EntryState.error) {
                        setState(() {
                          _state = _EntryState.idle;
                          _error = null;
                        });
                      }
                    },
                    onSubmitted: (_) => _submit(),
                  ),
                ),

                // Pesan error
                if (isErr && _error != null) ...[
                  const Gap(12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: context.warna.galatLembut,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        const AppIcon(Icons.error_outline_rounded,
                            size: 20, color: AppColors.error),
                        const Gap(8),
                        Expanded(
                          child: Text(
                            _error!,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: context.teksNada(AppColors.onErrorContainer),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Pratinjau saat kode benar
                if (isOk) ...[
                  const Gap(16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: context.warna.suksesLembut,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                          color: context.tepiNada(const Color(0xFFA7EBCB)), width: 2),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            AppIcon(Icons.check_circle_rounded,
                                size: 18, color: context.teksNada(const Color(0xFF065F46))),
                            Gap(6),
                            Text(
                              'Kode ditemukan',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: context.teksNada(const Color(0xFF065F46)),
                              ),
                            ),
                          ],
                        ),
                        const Gap(8),
                        Text(
                          _isClass
                              ? 'Kamu bergabung ke ${_joinedClassName ?? 'kelas'}'
                              : (_foundQuiz?.title ?? 'Kuis'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        if (!_isClass && _foundQuiz != null) ...[
                          const Gap(8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              _Chip('${_foundQuiz!.questionCount} soal'),
                              _Chip(
                                _foundQuiz!.hasTimeLimit
                                    ? '${_foundQuiz!.timeLimitMinutes} menit'
                                    : 'Tanpa batas waktu',
                              ),
                              const _Chip('Mode Aman'),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Dock tombol
          Container(
            padding: EdgeInsets.fromLTRB(
              20,
              14,
              20,
              14 + MediaQuery.of(context).padding.bottom,
            ),
            decoration: BoxDecoration(
              color: context.warna.latar,
              border: Border(top: BorderSide(color: context.warna.tepi, width: 2)),
            ),
            child: Button3D(
              label: _buttonLabel,
              icon: isOk
                  ? Icons.arrow_forward_rounded
                  : (_isClass ? Icons.groups_rounded : Icons.search_rounded),
              color: isOk ? AppColors.success : AppColors.primary,
              shadowColor:
                  isOk ? context.teksNada(const Color(0xFF059669)) : const Color(0xFFC24A00),
              onPressed: _state == _EntryState.loading ? null : _submit,
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: context.warna.permukaan,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: context.teksNada(const Color(0xFF065F46)),
        ),
      ),
    );
  }
}
