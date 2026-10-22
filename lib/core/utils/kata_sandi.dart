import '../constants/app_strings.dart';

/// Validasi kata sandi baru, sama dengan aturan Supabase Auth proyek ini:
/// minimal 8 karakter, berisi huruf dan angka ("Letters and digits").
String? validasiKataSandi(String? v) {
  if (v == null || v.isEmpty) return AppStrings.errorRequired;
  if (v.length < 8) return AppStrings.errorPasswordTooShort;
  if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) {
    return AppStrings.errorPasswordWeak;
  }
  return null;
}
