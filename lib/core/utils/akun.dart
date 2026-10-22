import 'package:supabase_flutter/supabase_flutter.dart';

/// Apakah [email] sudah punya akun Kuisin (fungsi `email_terdaftar`,
/// migration 026). Null bila tidak bisa dipastikan, mis. offline atau
/// migration belum dijalankan; pemanggil lalu memakai perilaku lama.
Future<bool?> emailTerdaftar(String email) async {
  try {
    final hasil = await Supabase.instance.client
        .rpc('email_terdaftar', params: {'p_email': email.trim()});
    return hasil is bool ? hasil : null;
  } catch (_) {
    return null;
  }
}
