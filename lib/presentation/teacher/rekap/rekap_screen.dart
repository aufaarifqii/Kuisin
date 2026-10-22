import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';

import '../../../core/constants/app_colors.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/kiko_view.dart';
import '../../shared/widgets/motion.dart';
import 'prediksi_screen.dart';
import 'rekap_kelas_screen.dart';
import 'rekap_mapel_screen.dart';
import 'rekap_providers.dart';
import '../../../core/theme/warna_kuisin.dart';

/// Halaman Rekap Nilai:
///
///   Mapel Saya  — guru mapel menghitung nilai lalu mengirim ke wali kelas.
///   Wali Kelas  — wali kelas menggabungkan rekap yang masuk jadi satu buku.
///   Prediksi    — machine learning: perkiraan nilai ujian & siswa berisiko.
///
/// Tab Wali Kelas hanya muncul untuk guru yang benar-benar jadi wali kelas,
/// supaya guru mapel biasa tidak melihat menu yang tidak bisa dipakainya.
class RekapScreen extends ConsumerStatefulWidget {
  const RekapScreen({super.key});

  @override
  ConsumerState<RekapScreen> createState() => _RekapScreenState();
}

enum _Tab { mapel, wali, prediksi }

class _RekapScreenState extends ConsumerState<RekapScreen> {
  _Tab _tab = _Tab.mapel;

  Future<void> _bukaTab(_Tab tab) async {
    setState(() => _tab = tab);

    // Membuka tab wali kelas berarti pemberitahuan rekap masuk sudah dilihat.
    if (tab == _Tab.wali) {
      await ref.read(tandaiNotifDibacaProvider)();
      if (mounted) ref.invalidate(notifRekapBelumDibacaProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final waliAsync = ref.watch(kelasWaliProvider);
    final isWali = waliAsync.valueOrNull?.isNotEmpty ?? false;
    final belumDibaca = ref.watch(notifRekapBelumDibacaProvider).valueOrNull ?? 0;

    final tersedia = [_Tab.mapel, if (isWali) _Tab.wali, _Tab.prediksi];
    // Guru bisa berhenti jadi wali kelas saat tab itu sedang terbuka.
    final tab = tersedia.contains(_tab) ? _tab : _Tab.mapel;

    return Scaffold(
      backgroundColor: context.warna.latar,
      body: Column(
        children: [
          _Hero(subtitle: _subtitle(tab, isWali)),
          _PemilihTab(
            tersedia: tersedia,
            terpilih: tab,
            belumDibaca: belumDibaca,
            onPilih: _bukaTab,
          ),
          Expanded(
            // Ketiga tab tetap hidup supaya pilihan mapel/kelas tidak hilang
            // saat berpindah tab.
            child: IndexedStack(
              index: tab.index,
              children: const [RekapMapelView(), RekapKelasView(), PrediksiView()],
            ),
          ),
        ],
      ),
    );
  }

  String _subtitle(_Tab tab, bool isWali) {
    return switch (tab) {
      _Tab.wali => 'Gabungkan rekap dari semua guru mapel jadi satu buku.',
      _Tab.prediksi => 'Perkirakan nilai ujian dan siswa yang perlu didampingi.',
      _Tab.mapel => isWali
          ? 'Hitung nilai mapel yang Anda ampu, lalu kirim ke wali kelas.'
          : 'Hitung rata-rata nilai, lalu kirim ke wali kelas.',
    };
  }
}

class _PemilihTab extends StatelessWidget {
  const _PemilihTab({
    required this.tersedia,
    required this.terpilih,
    required this.belumDibaca,
    required this.onPilih,
  });

  final List<_Tab> tersedia;
  final _Tab terpilih;
  final int belumDibaca;
  final ValueChanged<_Tab> onPilih;

  static const _label = {
    _Tab.mapel: 'Mapel Saya',
    _Tab.wali: 'Wali Kelas',
    _Tab.prediksi: 'Prediksi',
  };

  static const _ikon = {
    _Tab.mapel: Icons.calculate_rounded,
    _Tab.wali: Icons.table_chart_rounded,
    _Tab.prediksi: Icons.insights_rounded,
  };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: context.warna.permukaan,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: context.warna.tepi, width: 2),
          boxShadow: [
            BoxShadow(color: context.warna.bayanganKartu, offset: Offset(0, 3)),
          ],
        ),
        child: Row(
          children: [
            for (final t in tersedia)
              Expanded(
                child: _Tombol(
                  label: _label[t]!,
                  ikon: _ikon[t]!,
                  aktif: t == terpilih,
                  lencana: t == _Tab.wali && t != terpilih ? belumDibaca : 0,
                  onTap: () => onPilih(t),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Tombol extends StatelessWidget {
  const _Tombol({
    required this.label,
    required this.ikon,
    required this.aktif,
    required this.onTap,
    this.lencana = 0,
  });

  final String label;
  final IconData ikon;
  final bool aktif;
  final VoidCallback onTap;
  final int lencana;

  @override
  Widget build(BuildContext context) {
    final warna =
        aktif ? context.teksNada(AppColors.onPrimaryContainer) : context.warna.teksKedua;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: aktif ? context.warna.aksenLembut : Colors.transparent,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Badge(
              isLabelVisible: lencana > 0,
              label: Text('$lencana'),
              child: AppIcon(ikon, size: 17, color: warna),
            ),
            const Gap(6),
            // Tiga tab di layar 320 px hanya menyisakan ~90 px per tombol.
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: warna,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.subtitle});
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.viewPaddingOf(context).top + 150,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFF8A1F), Color(0xFFFF5500)],
                ),
                borderRadius:
                    BorderRadius.vertical(bottom: Radius.circular(36)),
              ),
            ),
          ),
          Positioned(
            right: -60,
            top: -70,
            child: Container(
              width: 190,
              height: 190,
              decoration: const BoxDecoration(
                color: Color(0x1FFFFFFF),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 130,
            top: MediaQuery.viewPaddingOf(context).top + 28,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Rekap Nilai',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    height: 1.2,
                  ),
                ),
                const Gap(4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const Positioned(
            right: 8,
            bottom: 8,
            child: Bob(
              child: KikoView(mood: KikoMood.semangat, size: 96),
            ),
          ),
        ],
      ),
    );
  }
}
