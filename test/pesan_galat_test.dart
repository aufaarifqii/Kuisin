import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:kuisin/presentation/shared/widgets/ui_states.dart';

void main() {
  group('pesanGalat', () {
    test('pesan buatan aplikasi diteruskan apa adanya', () {
      expect(
        pesanGalat(Exception('Kode kelas tidak ditemukan.'), 'cadangan'),
        'Kode kelas tidak ditemukan.',
      );
    });

    test('galat teknis Supabase diganti pesan cadangan', () {
      expect(
        pesanGalat(
          const PostgrestException(message: 'permission denied', code: '42501'),
          'Gagal membuat kuis.',
        ),
        'Gagal membuat kuis.',
      );
      // Exception yang membungkus galat teknis juga disembunyikan.
      expect(
        pesanGalat(
          Exception('PostgrestException(message: x, code: 23505)'),
          'Gagal menyimpan soal.',
        ),
        'Gagal menyimpan soal.',
      );
      expect(pesanGalat(StateError('boom'), 'Gagal.'), 'Gagal.');
    });

    test('masalah jaringan diberi pesan koneksi', () {
      expect(
        pesanGalat(const SocketException('Failed host lookup'), 'Gagal.'),
        contains('koneksi internet'),
      );
    });
  });
}
