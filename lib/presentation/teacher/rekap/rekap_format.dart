import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../domain/entities/rekap_mapel.dart';
import 'rekap_providers.dart';
import '../../../core/theme/warna_kuisin.dart';

/// Angka pada buku rekap memakai koma sebagai pemisah desimal.
String _koma(String s) => s.replaceAll('.', ',');

/// Nilai satu kuis / satu mapel (skala 0–100). Null = belum ada nilai.
String? nilaiSel(double? n) => n == null ? null : _koma(n.toStringAsFixed(1));

/// Kolom "Jumlah" — bisa mencapai ribuan, jadi cukup satu desimal.
String? jumlahSel(double? n) => n == null ? null : _koma(n.toStringAsFixed(1));

/// Kolom "Rata2" — dua desimal, mengikuti kebiasaan buku rekap sekolah.
String? rataSel(double? n) => n == null ? null : _koma(n.toStringAsFixed(2));

/// Teks rata-rata untuk ditampilkan di luar tabel.
String angkaRekap(double? n) => rataSel(n) ?? '—';

/// Dialog pengisian kolom JK. Mengembalikan true bila ada perubahan tersimpan.
Future<bool> pilihGender(
  BuildContext context,
  WidgetRef ref, {
  required String studentId,
  required String nama,
  required Gender? sekarang,
}) async {
  final pilihan = await showModalBottomSheet<_HasilGender>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _SheetGender(nama: nama, sekarang: sekarang),
  );

  if (pilihan == null || !context.mounted) return false;

  final simpan = ref.read(setGenderProvider);
  final galat = await simpan(studentId, pilihan.gender);

  if (!context.mounted) return galat == null;

  if (galat != null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(galat), backgroundColor: AppColors.error),
    );
    return false;
  }
  return true;
}

class _HasilGender {
  const _HasilGender(this.gender);
  final Gender? gender;
}

class _SheetGender extends StatelessWidget {
  const _SheetGender({required this.nama, required this.sekarang});

  final String nama;
  final Gender? sekarang;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        decoration: BoxDecoration(
          color: context.warna.permukaan,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: context.warna.tepi, width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Jenis kelamin',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Text(
              nama,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: context.warna.teksKedua,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _Pilihan(
                    label: 'Laki-laki',
                    kode: 'L',
                    aktif: sekarang == Gender.lakiLaki,
                    onTap: () => Navigator.pop(
                      context,
                      const _HasilGender(Gender.lakiLaki),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Pilihan(
                    label: 'Perempuan',
                    kode: 'P',
                    aktif: sekarang == Gender.perempuan,
                    onTap: () => Navigator.pop(
                      context,
                      const _HasilGender(Gender.perempuan),
                    ),
                  ),
                ),
              ],
            ),
            if (sekarang != null) ...[
              const SizedBox(height: 10),
              Center(
                child: TextButton(
                  onPressed: () =>
                      Navigator.pop(context, const _HasilGender(null)),
                  child: const Text('Kosongkan'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Pilihan extends StatelessWidget {
  const _Pilihan({
    required this.label,
    required this.kode,
    required this.aktif,
    required this.onTap,
  });

  final String label;
  final String kode;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: aktif ? context.warna.aksenLembut : context.warna.permukaan,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: aktif ? AppColors.primary : context.warna.tepi,
            width: aktif ? 3 : 2,
          ),
        ),
        child: Column(
          children: [
            Text(
              kode,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: aktif
                    ? context.teksNada(AppColors.onPrimaryContainer)
                    : context.warna.teksKedua,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: aktif
                    ? context.teksNada(AppColors.onPrimaryContainer)
                    : context.warna.teksKedua,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
