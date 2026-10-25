import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/kata_sandi.dart';
import '../shared/widgets/app_icon.dart';
import '../shared/widgets/kiko_view.dart';
import '../shared/widgets/kuisin_button.dart';
import '../shared/widgets/kuisin_text_field.dart';
import '../../core/theme/warna_kuisin.dart';

/// Dibuka setelah kode "Lupa Kata Sandi" dari email terverifikasi. Supabase sudah memasukkan
/// pengguna dengan sesi pemulihan; di sini ia wajib membuat sandi baru
/// sebelum bisa memakai aplikasi.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _isLoading = false;
  bool _obscure = true;
  String? _errorMessage;

  @override
  void dispose() {
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final supabase = Supabase.instance.client;
    try {
      await supabase.auth.updateUser(
        UserAttributes(password: _passwordCtrl.text),
      );
      passwordRecoveryPending = false;
      final tujuan = await getRoleBasedRoute(supabase);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kata sandi baru tersimpan.'),
          backgroundColor: AppColors.success,
        ),
      );
      context.go(tujuan);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.message.contains('different from the old')
            ? 'Kata sandi baru harus berbeda dari yang lama.'
            : e.message.toLowerCase().contains('password')
                ? 'Kata sandi terlalu lemah. Gunakan minimal 8 karakter '
                    'berisi huruf kecil, huruf besar, dan angka.'
                : 'Sesi reset sudah habis. Minta kode baru dari halaman masuk.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = AppStrings.errorNetworkGeneral;
      });
    }
  }

  Future<void> _batal() async {
    passwordRecoveryPending = false;
    await Supabase.instance.client.auth.signOut();
    if (mounted) context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _batal();
      },
      child: Scaffold(
        backgroundColor: context.warna.latar,
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: KikoView(mood: KikoMood.pikir, size: 112)),
                  const Gap(12),
                  const Text(
                    'Buat Kata Sandi Baru',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                  const Gap(6),
                  Text(
                    'Masukkan kata sandi baru untuk akun '
                    '${Supabase.instance.client.auth.currentUser?.email ?? 'Anda'}.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: context.warna.teksKedua,
                    ),
                  ),
                  const Gap(24),
                  KuisinTextField(
                    controller: _passwordCtrl,
                    label: 'Kata Sandi Baru',
                    hint: 'Min. 8 karakter, huruf besar, kecil & angka',
                    obscureText: _obscure,
                    textInputAction: TextInputAction.next,
                    prefixIcon: Icons.lock_outline,
                    suffixIcon: IconButton(
                      icon: AppIcon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: context.warna.teksKedua,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                    validator: validasiKataSandi,
                  ),
                  const Gap(20),
                  KuisinTextField(
                    controller: _confirmCtrl,
                    label: AppStrings.confirmPassword,
                    hint: 'Ulangi kata sandi baru',
                    obscureText: _obscure,
                    textInputAction: TextInputAction.done,
                    prefixIcon: Icons.lock_reset_outlined,
                    onFieldSubmitted: (_) => _simpan(),
                    validator: (v) {
                      if (v == null || v.isEmpty) return AppStrings.errorRequired;
                      if (v != _passwordCtrl.text) {
                        return AppStrings.errorPasswordMismatch;
                      }
                      return null;
                    },
                  ),
                  if (_errorMessage != null) ...[
                    const Gap(16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: context.warna.galatLembut,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                            color: AppColors.error.withAlpha(90), width: 2),
                      ),
                      child: Row(
                        children: [
                          const AppIcon(Icons.error_outline,
                              color: AppColors.error, size: 20),
                          const Gap(10),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(
                                  fontSize: 13, color: AppColors.error),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const Gap(24),
                  KuisinButton(
                    label: 'Simpan Kata Sandi',
                    isLoading: _isLoading,
                    onPressed: _simpan,
                  ),
                  const Gap(8),
                  TextButton(
                    onPressed: _isLoading ? null : _batal,
                    child: const Text('Batal'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
