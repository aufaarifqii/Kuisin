import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_colors.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/button_3d.dart';
import 'rekap_excel.dart';
import '../../../core/theme/warna_kuisin.dart';

const _kunciNamaSekolah = 'rekap_nama_sekolah';

/// Menanyakan nama sekolah (untuk judul buku rekap) dan pilihan
/// buka/bagikan, lalu membuat file Excel lewat [buat].
Future<void> eksporRekapExcel(
  BuildContext context, {
  required String namaFile,
  required String keterangan,
  required List<int> Function(String? namaSekolah) buat,
}) async {
  final sekolahTersimpan = await _bacaNamaSekolah();
  if (!context.mounted) return;

  final pilihan = await showModalBottomSheet<_Pilihan>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _SheetExcel(
      namaFile: namaFile,
      namaSekolah: sekolahTersimpan,
    ),
  );
  if (pilihan == null || !context.mounted) return;

  final pesan = ScaffoldMessenger.of(context);
  final sekolah = pilihan.namaSekolah.trim();
  await _simpanNamaSekolah(sekolah);

  void galat(String teks) => pesan.showSnackBar(
        SnackBar(content: Text(teks), backgroundColor: AppColors.error),
      );

  try {
    final file = await simpanExcel(
      namaFile,
      buat(sekolah.isEmpty ? null : sekolah),
    );
    switch (pilihan.aksi) {
      case _Aksi.buka:
        final gagal = await file.buka();
        if (gagal != null) galat(gagal);
      case _Aksi.bagikan:
        await file.bagikan(keterangan: keterangan);
    }
  } catch (e) {
    galat('Gagal membuat file Excel: ${'$e'.replaceFirst('Exception: ', '')}');
  }
}

Future<String> _bacaNamaSekolah() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kunciNamaSekolah) ?? '';
  } catch (_) {
    return '';
  }
}

Future<void> _simpanNamaSekolah(String nama) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kunciNamaSekolah, nama);
  } catch (_) {
    // Hanya kenyamanan; judul tetap dibuat walau nama gagal diingat.
  }
}

enum _Aksi { buka, bagikan }

class _Pilihan {
  const _Pilihan(this.aksi, this.namaSekolah);
  final _Aksi aksi;
  final String namaSekolah;
}

class _SheetExcel extends StatefulWidget {
  const _SheetExcel({required this.namaFile, required this.namaSekolah});

  final String namaFile;
  final String namaSekolah;

  @override
  State<_SheetExcel> createState() => _SheetExcelState();
}

class _SheetExcelState extends State<_SheetExcel> {
  late final _sekolah = TextEditingController(text: widget.namaSekolah);

  @override
  void dispose() {
    _sekolah.dispose();
    super.dispose();
  }

  void _pilih(_Aksi aksi) =>
      Navigator.pop(context, _Pilihan(aksi, _sekolah.text));

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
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
                'Ekspor ke Excel',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const Gap(4),
              Text(
                widget.namaFile,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: context.warna.teksKedua,
                ),
              ),
              const Gap(14),
              TextField(
                controller: _sekolah,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Nama sekolah (untuk judul)',
                  hintText: 'mis. SMP Negeri 1 Bandung',
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const Gap(14),
              if (!kIsWeb) ...[
                _TombolPilihan(
                  icon: Icons.description_rounded,
                  judul: 'Buka file',
                  keterangan: 'Lihat di Excel, Google Sheets, atau WPS Office.',
                  onTap: () => _pilih(_Aksi.buka),
                ),
                const Gap(10),
              ],
              _TombolPilihan(
                icon: Icons.share_rounded,
                judul: kIsWeb ? 'Unduh' : 'Bagikan',
                keterangan: kIsWeb
                    ? 'Simpan file .xlsx ke komputer.'
                    : 'Kirim lewat WhatsApp, email, atau simpan ke Drive.',
                onTap: () => _pilih(_Aksi.bagikan),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TombolPilihan extends StatelessWidget {
  const _TombolPilihan({
    required this.icon,
    required this.judul,
    required this.keterangan,
    required this.onTap,
  });

  final IconData icon;
  final String judul;
  final String keterangan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.warna.tepi, width: 2),
          ),
          child: Row(
            children: [
              AppIcon(icon, size: 22, color: AppColors.primary),
              const Gap(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      judul,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Gap(2),
                    Text(
                      keterangan,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.warna.teksKedua,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tombol "Ekspor ke Excel" yang sama di layar guru mapel & wali kelas.
class TombolEksporExcel extends StatelessWidget {
  const TombolEksporExcel({super.key, required this.onPressed});
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Button3D(
      label: 'Ekspor ke Excel',
      icon: Icons.save_alt_rounded,
      height: 48,
      fontSize: 15,
      color: context.warna.permukaan,
      textColor: context.warna.teks,
      shadowColor: context.warna.bayanganKartu,
      onPressed: onPressed,
    );
  }
}
