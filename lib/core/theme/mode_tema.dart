import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Dark mode dikerjakan bertahap. Selama masih false, aplikasi selalu terang
/// dan pilihan "Tampilan" di panel Akun disembunyikan, supaya siswa tidak
/// melihat layar yang belum dipindahkan (belang terang-gelap).
/// Ubah ke true setelah semua layar memakai `context.warna`.
const temaGelapSiap = false;

/// Untuk mengecek layar saat pengerjaan dark mode:
/// `flutter run --dart-define=KUISIN_TEMA=gelap` (atau `terang`).
const _paksaTema = String.fromEnvironment('KUISIN_TEMA');

/// Mode tema pilihan pengguna, disimpan di HP.
class ModeTemaNotifier extends StateNotifier<ThemeMode> {
  ModeTemaNotifier() : super(_awal) {
    _muat();
  }

  static const _kunci = 'mode_tema';

  static ThemeMode get _awal => switch (_paksaTema) {
        'gelap' => ThemeMode.dark,
        'terang' => ThemeMode.light,
        _ => temaGelapSiap ? ThemeMode.system : ThemeMode.light,
      };

  Future<void> _muat() async {
    if (!temaGelapSiap || _paksaTema.isNotEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final tersimpan = prefs.getString(_kunci);
      if (tersimpan != null && mounted) {
        state = ThemeMode.values.byName(tersimpan);
      }
    } catch (_) {
      // Tetap memakai mode bawaan bila penyimpanan tidak bisa dibaca.
    }
  }

  Future<void> atur(ThemeMode mode) async {
    state = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kunci, mode.name);
    } catch (_) {}
  }
}

final modeTemaProvider =
    StateNotifierProvider<ModeTemaNotifier, ThemeMode>((ref) => ModeTemaNotifier());
