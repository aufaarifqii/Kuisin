import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/kata_sandi.dart';
import '../shared/widgets/kuisin_text_field.dart';
import '../shared/widgets/kuisin_button.dart';
import '../shared/widgets/kiko_view.dart';
import '../shared/widgets/app_icon.dart';
import '../../core/theme/warna_kuisin.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _errorMessage;
  String? _successMessage;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final res = await Supabase.instance.client.auth.signUp(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
        data: {'full_name': _nameCtrl.text.trim()},
      );

      if (!mounted) return;
      // Email yang sudah terdaftar: Supabase membalas "berhasil" tanpa sesi
      // dan tanpa identitas, dan tidak mengirim email apa pun.
      if (res.session == null && (res.user?.identities?.isEmpty ?? false)) {
        setState(() {
          _errorMessage =
              'Email ini sudah terdaftar. Silakan masuk, atau pakai Lupa Kata Sandi.';
          _isLoading = false;
        });
        return;
      }
      // "Confirm email" mati di Supabase: pengguna langsung masuk dan router
      // memindahkannya ke dashboard. Pesan cek email hanya bila konfirmasi
      // email dinyalakan (sesi belum ada).
      setState(() {
        _successMessage = res.session != null
            ? 'Pendaftaran berhasil! Membuka Kuisin...'
            : 'Pendaftaran berhasil! Periksa email Anda untuk konfirmasi.';
        _isLoading = false;
      });
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = _mapAuthError(e.message);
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
    if (message.contains('already registered')) {
      return 'Email ini sudah terdaftar. Silakan masuk.';
    }
    if (message.contains('weak password') || message.contains('Password')) {
      return 'Kata sandi terlalu lemah. Gunakan minimal 8 karakter berisi '
          'huruf dan angka.';
    }
    return 'Terjadi kesalahan. Silakan coba lagi.';
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.viewPaddingOf(context).top;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        context.go(AppRoutes.login);
      },
      child: Scaffold(
        backgroundColor: context.warna.latar,
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Hero oranye
            Align(
              alignment: Alignment.topCenter,
              heightFactor: (216 + topInset) / (252 + topInset),
              child: Container(
                height: 252 + topInset,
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
                      left: -80,
                      top: -90,
                      child: Container(
                        width: 240,
                        height: 240,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0x1FFFFFFF),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 24,
                      right: 150,
                      top: 56 + topInset,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Buat akun',
                            style: Theme.of(context)
                                .textTheme
                                .headlineLarge
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  height: 1.15,
                                ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Lengkapi data Anda untuk mendaftar akun baru.',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      right: 12,
                      top: 50 + topInset,
                      child: const KikoView(
                        mood: KikoMood.semangat,
                        size: 130,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Lembar form
            Container(
              decoration: BoxDecoration(
                color: context.warna.latar,
                borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
              ),
              padding: const EdgeInsets.fromLTRB(24, 30, 24, 16),
              child:
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    KuisinTextField(
                      controller: _nameCtrl,
                      label: AppStrings.fullName,
                      hint: 'Nama lengkap Anda',
                      prefixIcon: Icons.person_outline,
                      textInputAction: TextInputAction.next,
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? AppStrings.errorRequired
                          : null,
                    ),
                    const SizedBox(height: 20),
                    KuisinTextField(
                      controller: _emailCtrl,
                      label: AppStrings.email,
                      hint: 'contoh@email.com',
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      prefixIcon: Icons.email_outlined,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return AppStrings.errorRequired;
                        }
                        if (!v.contains('@')) return AppStrings.errorInvalidEmail;
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    KuisinTextField(
                      controller: _passwordCtrl,
                      label: AppStrings.password,
                      hint: 'Min. 8 karakter, huruf & angka',
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.next,
                      prefixIcon: Icons.lock_outline,
                      suffixIcon: IconButton(
                        icon: AppIcon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: context.warna.teksKedua,
                        ),
                        onPressed: () =>
                            setState(() => _obscurePassword = !_obscurePassword),
                      ),
                      validator: validasiKataSandi,
                    ),
                    const SizedBox(height: 20),
                    KuisinTextField(
                      controller: _confirmPasswordCtrl,
                      label: AppStrings.confirmPassword,
                      hint: 'Ulangi kata sandi',
                      obscureText: _obscureConfirm,
                      textInputAction: TextInputAction.done,
                      prefixIcon: Icons.lock_reset_outlined,
                      suffixIcon: IconButton(
                        icon: AppIcon(
                          _obscureConfirm
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: context.warna.teksKedua,
                        ),
                        onPressed: () =>
                            setState(() => _obscureConfirm = !_obscureConfirm),
                      ),
                      onFieldSubmitted: (_) => _register(),
                      validator: (v) {
                        if (v == null || v.isEmpty) return AppStrings.errorRequired;
                        if (v != _passwordCtrl.text) {
                          return AppStrings.errorPasswordMismatch;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 8),

                    // Info: pendaftaran sebagai siswa saja
                    Container(
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: context.warna.infoLembut,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                            color: AppColors.info.withAlpha(70), width: 2),
                      ),
                      child: Row(
                        children: [
                          const AppIcon(Icons.info_outline,
                              color: AppColors.info, size: 18),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Akun baru akan terdaftar sebagai siswa. '
                              'Akun guru dibuat oleh admin.',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: AppColors.info),
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (_errorMessage != null) ...[
                      const SizedBox(height: 12),
                      _Banner(
                        message: _errorMessage!,
                        isError: true,
                      ),
                    ],
                    if (_successMessage != null) ...[
                      const SizedBox(height: 12),
                      _Banner(
                        message: _successMessage!,
                        isError: false,
                      ),
                    ],
                    const SizedBox(height: 24),
                    KuisinButton(
                      label: AppStrings.register,
                      isLoading: _isLoading,
                      onPressed: _register,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          AppStrings.alreadyHaveAccount,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        TextButton(
                          onPressed: () => context.go(AppRoutes.login),
                          child: Text(
                            AppStrings.loginHere,
                            style: TextStyle(
                              color: context.warna.aksenTeks,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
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

class _Banner extends StatelessWidget {
  const _Banner({required this.message, required this.isError});
  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isError ? context.warna.galatLembut : context.warna.suksesLembut,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: (isError ? AppColors.error : AppColors.success).withAlpha(90),
          width: 2,
        ),
      ),
      child: Row(
        children: [
          AppIcon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            color: isError ? AppColors.error : AppColors.success,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: isError ? AppColors.error : AppColors.success,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
