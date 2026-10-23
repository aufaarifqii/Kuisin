import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/supabase_config.dart';
import '../../../core/utils/akun.dart';
import '../../../core/router/app_router.dart';
import '../shared/widgets/kuisin_text_field.dart';
import '../shared/widgets/kuisin_button.dart';
import '../shared/widgets/app_icon.dart';
import 'verify_reset_code_screen.dart';
import '../../core/theme/warna_kuisin.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;
  final _emailFocus = FocusNode();
  final _passFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _passFocus.addListener(_onFocusChanged);
    _emailFocus.addListener(_onFocusChanged);
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _passFocus.dispose();
    _emailFocus.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await Supabase.instance.client.auth.signInWithPassword(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
      );

      if (!mounted) return;

      if (response.session == null) {
        setState(() {
          _errorMessage = 'Email atau kata sandi salah.';
          _isLoading = false;
        });
        return;
      }

      // Navigasi langsung sesuai peran pengguna
      final targetRoute = await getRoleBasedRoute(Supabase.instance.client);
      if (!mounted) return;
      context.go(targetRoute);
    } on AuthException catch (e) {
      var pesan = _mapAuthError(e.message);
      // Supabase tidak membedakan email tak dikenal dan sandi salah.
      if (e.message.contains('Invalid login credentials')) {
        final terdaftar = await emailTerdaftar(_emailCtrl.text);
        if (terdaftar == false) {
          pesan = 'Email ini belum terdaftar. Periksa ejaannya, atau daftar dulu.';
        } else if (terdaftar == true) {
          pesan = 'Kata sandi salah. Coba lagi atau pakai Lupa Kata Sandi.';
        }
      }
      if (!mounted) return;
      setState(() {
        _errorMessage = pesan;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = AppStrings.errorNetworkGeneral;
        _isLoading = false;
      });
    }
  }

  String _mapAuthError(String message) {
    if (message.contains('Invalid login credentials')) {
      return 'Email atau kata sandi salah.';
    }
    if (message.contains('Email not confirmed')) {
      return 'Email belum dikonfirmasi. Periksa kotak masuk Anda.';
    }
    if (message.contains('network') || message.contains('connection')) {
      return AppStrings.errorNetworkGeneral;
    }
    return 'Terjadi kesalahan. Silakan coba lagi.';
  }

  void _showForgotPasswordDialog() {
    final resetEmailCtrl = TextEditingController(text: _emailCtrl.text.trim());
    bool isResetLoading = false;
    String? resetError;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: context.warna.aksenLembut,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const AppIcon(Icons.lock_reset_rounded,
                    color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              const Text('Lupa Kata Sandi?'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Masukkan email terdaftar Anda. Kami akan mengirimkan kode untuk membuat kata sandi baru.',
                style: TextStyle(fontSize: 13, color: context.warna.teksKedua),
              ),
              const SizedBox(height: 16),
              KuisinTextField(
                controller: resetEmailCtrl,
                label: AppStrings.email,
                hint: 'contoh@email.com',
                keyboardType: TextInputType.emailAddress,
                prefixIcon: Icons.email_outlined,
              ),
              if (resetError != null) ...[
                const SizedBox(height: 10),
                Text(
                  resetError!,
                  style: const TextStyle(fontSize: 12, color: AppColors.error),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: isResetLoading
                  ? null
                  : () async {
                      final email = resetEmailCtrl.text.trim();
                      if (email.isEmpty || !email.contains('@')) {
                        setDialogState(() {
                          resetError = 'Masukkan alamat email yang valid.';
                        });
                        return;
                      }

                      setDialogState(() {
                        isResetLoading = true;
                        resetError = null;
                      });

                      // Supabase diam saja bila email tidak terdaftar;
                      // beri tahu pengguna alih-alih menunggu kode yang
                      // tidak akan datang.
                      if (await emailTerdaftar(email) == false) {
                        setDialogState(() {
                          isResetLoading = false;
                          resetError =
                              'Email ini belum terdaftar di Kuisin. Periksa ejaannya, atau daftar dulu.';
                        });
                        return;
                      }

                      try {
                        await Supabase.instance.client.auth
                            .resetPasswordForEmail(
                          email,
                          // Di web, Supabase memakai Site URL bawaan.
                          redirectTo: kIsWeb
                              ? null
                              : SupabaseConfig.passwordResetRedirect,
                        );

                        if (dialogCtx.mounted) {
                          Navigator.pop(dialogCtx);
                        }

                        // Lanjut ke layar input kode dari email.
                        if (mounted) {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  VerifyResetCodeScreen(email: email),
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() {
                          isResetLoading = false;
                          resetError =
                              'Gagal mengirim email reset. Periksa kembali alamat email Anda.';
                        });
                      }
                    },
              child: isResetLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.white,
                      ),
                    )
                  : const Text('Kirim Kode'),
            ),
          ],
        ),
      ),
    );
  }

  DateTime? _lastBackPressTime;

  bool _handleBackPress() {
    final now = DateTime.now();
    if (_lastBackPressTime == null ||
        now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
      _lastBackPressTime = now;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              AppIcon(Icons.info_outline_rounded,
                  color: Theme.of(context).snackBarTheme.contentTextStyle?.color,
                  size: 18),
              SizedBox(width: 10),
              Text('Ketuk lagi untuk keluar'),
            ],
          ),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final mode = _passFocus.hasFocus
        ? (_obscurePassword ? _KikoMode.cover : _KikoMode.peek)
        : _KikoMode.open;
    final topInset = MediaQuery.viewPaddingOf(context).top;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final shouldExit = _handleBackPress();
        if (shouldExit) {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: context.warna.latar,
        body: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Bagian oranye + Kiko
              Align(
                alignment: Alignment.topCenter,
                heightFactor: (_kikoTop + _kikoHeight + topInset) /
                    (_kikoTop + _kikoHeight + 36 + topInset),
                child: Container(
                  height: _kikoTop + _kikoHeight + 36 + topInset,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFFF8A1F), Color(0xFFFF5500)],
                    ),
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: -90,
                        top: -100,
                        child: Container(
                          width: 260,
                          height: 260,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0x1FFFFFFF),
                          ),
                        ),
                      ),
                      Positioned(
                        right: -60,
                        top: 90 + topInset,
                        child: Container(
                          width: 180,
                          height: 180,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0x1AFFFFFF),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 34 + topInset,
                        left: 0,
                        right: 0,
                        child: Column(
                          children: [
                            Text(
                              'Kuisin',
                              style: Theme.of(context)
                                  .textTheme
                                  .displaySmall
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontSize: 44,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -.5,
                                    height: 1.1,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Belajar seru, progres terukur.',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyLarge
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      // Garis potong gambar Kiko pas di tepi atas lembar form,
                      // jadi Kiko terlihat mengintip dari balik form.
                      Positioned(
                        top: _kikoTop + topInset,
                        left: 0,
                        right: 0,
                        child: Center(child: _KikoPeek(mode: mode)),
                      ),
                    ],
                  ),
                ),
              ),

              // Lembar form
              Container(
                decoration: BoxDecoration(
                  color: context.warna.latar,
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(36)),
                ),
                padding: const EdgeInsets.fromLTRB(24, 30, 24, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Selamat datang!',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                                fontSize: 24, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Masuk ke akun Anda untuk melanjutkan.',
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: context.warna.teksKedua),
                      ),
                      const SizedBox(height: 26),
                      KuisinTextField(
                        controller: _emailCtrl,
                        focusNode: _emailFocus,
                        label: AppStrings.email,
                        hint: 'contoh@email.com',
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        prefixIcon: Icons.email_outlined,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return AppStrings.errorRequired;
                          }
                          if (!v.contains('@')) {
                            return AppStrings.errorInvalidEmail;
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 22),
                      KuisinTextField(
                        controller: _passwordCtrl,
                        focusNode: _passFocus,
                        label: AppStrings.password,
                        hint: 'Masukkan kata sandi',
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        prefixIcon: Icons.lock_outline,
                        suffixIcon: IconButton(
                          tooltip: _obscurePassword
                              ? 'Tampilkan kata sandi'
                              : 'Sembunyikan kata sandi',
                          icon: AppIcon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: context.warna.aksenTeks,
                          ),
                          onPressed: () {
                            setState(() => _obscurePassword = !_obscurePassword);
                            _passFocus.requestFocus();
                          },
                        ),
                        onFieldSubmitted: (_) => _login(),
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return AppStrings.errorRequired;
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _showForgotPasswordDialog,
                          child: Text(
                            AppStrings.forgotPassword,
                            style: TextStyle(
                              color: context.warna.aksenTeks,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: 8),
                        _ErrorBanner(message: _errorMessage!),
                      ],
                      const SizedBox(height: 16),
                      KuisinButton(
                        label: AppStrings.login,
                        isLoading: _isLoading,
                        showArrow: true,
                        onPressed: _login,
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            AppStrings.dontHaveAccount,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: context.warna.teksKedua),
                          ),
                          TextButton(
                            onPressed: () => context.go(AppRoutes.register),
                            child: Text(
                              AppStrings.registerHere,
                              style: TextStyle(
                                color: context.warna.aksenTeks,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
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

enum _KikoMode { open, cover, peek }

/// Lebar kepala Kiko di halaman login (sebelumnya kepala sekitar 115 px).
const double _kikoSize = 210;

/// Tinggi bagian Kiko yang terlihat di atas form (kepala sampai dagu).
const double _kikoHeight = _kikoSize * 908 / 877;

/// Jarak atas Kiko di bagian oranye (di bawah judul).
const double _kikoTop = 108;

/// Kiko mengintip dari balik lembar form: tangan menutup mata saat kata
/// sandi disembunyikan, dan mengintip saat kata sandi ditampilkan.
class _KikoPeek extends StatelessWidget {
  const _KikoPeek({required this.mode});

  final _KikoMode mode;

  @override
  Widget build(BuildContext context) {
    // Semua posisi di bawah memakai satuan piksel gambar sumber kiko_intip
    // (1000 x 908, lebar kepala tanpa pensil 877).
    const size = _kikoSize;
    const u = size / 877;
    const away = Offset(0, 1.25);
    final leftOffset = mode == _KikoMode.open
        ? away
        // Mengintip: tangan kiri turun sampai mata kiri terlihat (mata kanan
        // Kiko sedang berkedip).
        : mode == _KikoMode.peek
            ? const Offset(0, .3)
            : Offset.zero;
    final rightOffset = mode == _KikoMode.open ? away : Offset.zero;
    final leftTurns = mode == _KikoMode.peek ? -8 / 360 : 0.0;
    const dur = Duration(milliseconds: 500);
    const curve = Curves.easeOutBack;
    final circle = size * 1.15;

    return Semantics(
      label: mode == _KikoMode.cover
          ? 'Maskot menutup mata'
          : mode == _KikoMode.peek
              ? 'Maskot mengintip'
              : 'Maskot membuka mata',
      child: SizedBox(
        width: size,
        height: _kikoHeight,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Lingkaran putih lembut di belakang
            Positioned(
              left: (size - circle) / 2,
              top: -size * .08,
              child: Container(
                width: circle,
                height: circle,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0x47FFFFFF),
                ),
              ),
            ),
            // Hanya tepi bawah yang dipotong (garis lembar form); pensil dan
            // tangan boleh lewat ke samping.
            ClipRect(
              clipper: const _PotongBawah(),
              child: SizedBox(
                width: size,
                height: _kikoHeight,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 0,
                      top: 0,
                      width: 1000 * u,
                      height: 908 * u,
                      child: AnimatedRotation(
                        turns: mode == _KikoMode.peek ? -4 / 360 : 0,
                        duration: dur,
                        curve: curve,
                        child: Image.asset(
                          'assets/images/kiko/kiko_intip.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    // Telapak tepat di atas mata kiri (346, 600) dan kanan
                    // (645, 570); lengan masuk dari samping bawah.
                    Positioned(
                      left: 84 * u,
                      top: 429 * u,
                      width: 415 * u,
                      height: 571 * u,
                      child: AnimatedSlide(
                        offset: leftOffset,
                        duration: dur,
                        curve: curve,
                        child: AnimatedRotation(
                          turns: leftTurns,
                          duration: dur,
                          curve: curve,
                          child: const _KikoHand('kiri'),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 490 * u,
                      top: 397 * u,
                      width: 415 * u,
                      height: 569 * u,
                      child: AnimatedSlide(
                        offset: rightOffset,
                        duration: dur,
                        curve: curve,
                        child: const _KikoHand('kanan'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PotongBawah extends CustomClipper<Rect> {
  const _PotongBawah();

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(-size.width, -size.height, size.width * 2, size.height);

  @override
  bool shouldReclip(_PotongBawah oldClipper) => false;
}

class _KikoHand extends StatelessWidget {
  const _KikoHand(this.side);

  /// Sisi layar: 'kiri' atau 'kanan'.
  final String side;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/kiko/kiko_tangan_$side.png',
      fit: BoxFit.contain,
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: context.warna.galatLembut,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.error.withAlpha(90), width: 2),
      ),
      child: Row(
        children: [
          const AppIcon(Icons.error_outline, color: AppColors.error, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.error,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
