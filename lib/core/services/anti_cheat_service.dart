import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AntiCheatService {
  AntiCheatService._();

  static const _channel = MethodChannel('id.kuisin.kuisin/anti_cheat');

  /// Mengaktifkan FLAG_SECURE (Blokir screenshot, rekam layar, & preview layar hitam)
  static Future<void> enableSecureScreen() async {
    try {
      await _channel.invokeMethod('enableSecureScreen');
    } catch (_) {
      // Abaikan jika platform non-Android/desktop
    }
  }

  /// Menonaktifkan FLAG_SECURE saat keluar dari layar kuis
  static Future<void> disableSecureScreen() async {
    try {
      await _channel.invokeMethod('disableSecureScreen');
    } catch (_) {
      // Abaikan jika platform non-Android/desktop
    }
  }

  /// Khusus untuk menonaktifkan Kiosk/LockTask sementara waktu (saat buka kamera/galeri)
  static Future<void> pauseLockTask() async {
    try {
      await _channel.invokeMethod('pauseLockTask');
    } catch (_) {}
  }

  /// Melanjutkan Kiosk/LockTask setelah selesai dari kamera/galeri
  static Future<void> resumeLockTask() async {
    try {
      await _channel.invokeMethod('resumeLockTask');
    } catch (_) {}
  }

  /// Mencatat indikasi kecurangan (misal: keluar aplikasi/pindah layar) ke Supabase
  static Future<int?> logViolation({
    required String attemptId,
    required String reason,
  }) async {
    try {
      final response = await Supabase.instance.client.rpc(
        'log_quiz_violation',
        params: {
          'p_attempt_id': attemptId,
          'p_reason': reason,
        },
      );
      if (response != null && response is Map) {
        return (response['violation_count'] as num?)?.toInt();
      }
    } catch (_) {}
    return null;
  }
}
