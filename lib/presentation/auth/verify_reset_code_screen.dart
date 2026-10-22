import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/supabase_config.dart';
import '../../../core/router/app_router.dart';
import '../shared/widgets/app_icon.dart';
import '../shared/widgets/kiko_view.dart';
import '../shared/widgets/kuisin_button.dart';
import '../../core/theme/warna_kuisin.dart';

/// Langkah 2 lupa kata sandi: pengguna mengetik kode dari email.
/// Bila kode benar, Supabase membuat sesi pemulihan lalu router membawa
/// pengguna ke [AppRoutes.resetPassword] untuk membuat sandi baru.
class VerifyResetCodeScreen extends StatefulWidget {
  const VerifyResetCodeScreen({super.key, required this.email});
  final String email;

  @override
  State<VerifyResetCodeScreen> createState() => _VerifyResetCodeScreenState();
}

class _VerifyResetCodeScreenState extends State<VerifyResetCodeScreen> {
  final _codeCtrl = TextEditingController();
  final _focus = FocusNode();
  bool _isLoading = false;
  String? _errorMessage;

  // Jeda sebelum boleh minta kode lagi (Supabase membatasi pengiriman email).
  static const _cooldown = 60;
  int _wait = _cooldown;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeCtrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _wait = _cooldown);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      if (_wait <= 1) {
        t.cancel();
        setState(() => _wait = 0);
      } else {
        setState(() => _wait--);
      }
    });
  }

  Future<void> _verify() async {
    final code = _codeCtrl.text.trim();
    if (code.length < 6) {
      setState(() => _errorMessage = 'Masukkan kode lengkap dari email.');
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    // Ditandai sebelum verifikasi, supaya saat sesi masuk router langsung
    // mengarahkan ke layar buat kata sandi baru (bukan ke beranda).
    passwordRecoveryPending = true;
    try {
      await Supabase.instance.client.auth.verifyOTP(
        email: widget.email,
        token: code,
        type: OtpType.recovery,
      );
      if (mounted) context.go(AppRoutes.resetPassword);
    } on AuthException catch (e) {
      passwordRecoveryPending = false;
      if (!mounted) return;
      final m = e.message.toLowerCase();
      setState(() {
        _isLoading = false;
        _errorMessage = m.contains('expired')
            ? 'Kode sudah kedaluwarsa. Minta kode baru di bawah.'
            : 'Kode salah. Periksa lagi email terbaru dari Kuisin.';
      });
    } catch (_) {
      passwordRecoveryPending = false;
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = AppStrings.errorNetworkGeneral;
      });
    }
  }

  /// Ambil kode dari clipboard, mis. setelah siswa menekan "Copy code"
  /// di Gmail, lalu langsung verifikasi.
  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final kode = RegExp(r'\d{6,10}').firstMatch(data?.text ?? '')?.group(0);
    if (!mounted) return;
    if (kode == null) {
      setState(() => _errorMessage =
          'Belum ada kode yang tersalin. Salin kode dari email dulu, ya.');
      return;
    }
    _codeCtrl.text = kode;
    await _verify();
  }

  Future<void> _resend() async {
    if (_wait > 0) return;
    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(
        widget.email,
        redirectTo: kIsWeb ? null : SupabaseConfig.passwordResetRedirect,
      );
      if (!mounted) return;
      _codeCtrl.clear();
      _startCooldown();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kode baru dikirim ke ${widget.email}.'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage =
          'Gagal mengirim ulang kode. Coba lagi sebentar lagi.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.warna.latar,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [context.warna.aksenLembut, context.warna.latar],
            stops: [0, 0.3],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Material(
                    color: context.warna.permukaan,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                          color: context.warna.tepi, width: 2),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: _isLoading ? null : () => Navigator.maybePop(context),
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Center(
                          child: AppIcon(Icons.arrow_back_rounded, size: 22),
                        ),
                      ),
                    ),
                  ),
                ),
                const Gap(8),
                const Center(child: KikoView(mood: KikoMood.pikir, size: 104)),
                const Gap(12),
                const Text(
                  'Masukkan Kode',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                ),
                const Gap(6),
                Text.rich(
                  TextSpan(
                    text: 'Kami sudah mengirim kode reset kata sandi ke ',
                    children: [
                      TextSpan(
                        text: widget.email,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: context.warna.teks,
                        ),
                      ),
                      const TextSpan(text: '. Cek juga folder spam, ya.'),
                    ],
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: context.warna.teksKedua,
                  ),
                ),
                const Gap(24),

                // Kolom kode besar bergaya kotak kode di email.
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 14, 12, 6),
                  decoration: BoxDecoration(
                    color: context.warna.permukaanLembut,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: _errorMessage != null
                          ? AppColors.error
                          : context.warna.tepiAksen,
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'KODE DARI EMAIL',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                          color: context.warna.aksenTeks,
                        ),
                      ),
                      TextField(
                        controller: _codeCtrl,
                        focusNode: _focus,
                        autofocus: true,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        maxLength: 10,
                        autofillHints: const [AutofillHints.oneTimeCode],
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (_) {
                          if (_errorMessage != null) {
                            setState(() => _errorMessage = null);
                          }
                        },
                        onSubmitted: (_) => _verify(),
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 8,
                          color: context.warna.teks,
                        ),
                        decoration: InputDecoration(
                          hintText: '••••••',
                          hintStyle: TextStyle(
                            fontSize: 32,
                            letterSpacing: 8,
                            color: context.warna.teksKedua.withAlpha(90),
                          ),
                          counterText: '',
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          contentPadding: EdgeInsets.symmetric(vertical: 8),
                        ),
                      ),
                    ],
                  ),
                ),
                const Gap(8),
                Center(
                  child: TextButton.icon(
                    onPressed: _isLoading ? null : _paste,
                    icon: const AppIcon(Icons.content_paste_rounded, size: 18),
                    label: const Text(
                      'Tempel kode',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                if (_errorMessage != null) ...[
                  const Gap(12),
                  Row(
                    children: [
                      const AppIcon(Icons.error_outline,
                          color: AppColors.error, size: 18),
                      const Gap(8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const Gap(24),
                KuisinButton(
                  label: 'Verifikasi Kode',
                  isLoading: _isLoading,
                  onPressed: _verify,
                ),
                const Gap(14),
                Center(
                  child: _wait > 0
                      ? Text(
                          'Kirim ulang kode dalam $_wait detik',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: context.warna.teksKedua,
                          ),
                        )
                      : TextButton(
                          onPressed: _isLoading ? null : _resend,
                          child: const Text(
                            'Belum dapat kode? Kirim ulang',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
