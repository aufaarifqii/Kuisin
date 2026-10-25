import '../constants/app_strings.dart';

/// Validasi kata sandi baru, sama dengan aturan Supabase Auth proyek ini:
/// minimal 8 karakter, berisi huruf kecil, huruf besar, dan angka
/// ("Lowercase, uppercase letters and digits").
String? validasiKataSandi(String? v) {
  if (v == null || v.isEmpty) return AppStrings.errorRequired;
  if (v.length < 8) return AppStrings.errorPasswordTooShort;
  if (!RegExp(r'[a-z]').hasMatch(v) ||
      !RegExp(r'[A-Z]').hasMatch(v) ||
      !RegExp(r'\d').hasMatch(v)) {
    return AppStrings.errorPasswordWeak;
  }
  return null;
}
