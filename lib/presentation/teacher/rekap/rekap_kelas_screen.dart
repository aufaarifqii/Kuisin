import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';

import '../../../core/constants/app_colors.dart';
import '../../../domain/entities/class_room.dart';
import '../../../domain/entities/rekap_kelas.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/button_3d.dart';
import '../../shared/widgets/kiko_view.dart';
import '../../shared/widgets/puffy_card.dart';
import '../../shared/widgets/ui_states.dart';
import 'rekap_excel.dart';
import 'rekap_excel_sheet.dart';
import 'rekap_format.dart';
import 'rekap_providers.dart';
import 'rekap_table.dart';
import '../../../core/theme/warna_kuisin.dart';


/// Sisi wali kelas: menyusun satu buku rekap kelas dari rekap yang sudah
/// dikirim para guru mapel.
///
/// Wali kelas tidak menghitung nilai apa pun sendiri — angkanya diambil
/// apa adanya dari rekap tiap guru mapel, lalu dijumlah dan diperingkat.
class RekapKelasView extends ConsumerStatefulWidget {
  const RekapKelasView({super.key});

  @override
  ConsumerState<RekapKelasView> createState() => _RekapKelasViewState();
}

class _RekapKelasViewState extends ConsumerState<RekapKelasView> {
  String? _classId;

  void _pilihKelas(String id) {
    setState(() => _classId = id);
    ref.read(rekapKelasControllerProvider.notifier).reset();
  }

  Future<void> _generate() async {
    final id = _classId;
    if (id == null) return;
    await ref.read(rekapKelasControllerProvider.notifier).generate(id);

    final state = ref.read(rekapKelasControllerProvider);
    if (!mounted) return;
    state.whenOrNull(
      error: (err, _) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$err'.replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      ),
    );
  }

  Future<void> _eksporExcel(RekapKelas rekap) {
    return eksporRekapExcel(
      context,
      namaFile: namaFileRekapKelas(rekap),
      keterangan: 'Rekap nilai kelas ${rekap.className ?? ''}'.trim(),
      buat: (sekolah) => buatExcelRekapKelas(rekap, namaSekolah: sekolah),
    );
  }

  Future<void> _ubahGender(RekapKelasSiswa siswa) async {
    final berubah = await pilihGender(
      context,
      ref,
      studentId: siswa.studentId,
      nama: siswa.fullName,
      sekarang: siswa.gender,
    );
    if (!berubah || _classId == null) return;
    ref.invalidate(rekapKelasProvider(_classId!));
  }

  @override
  Widget build(BuildContext context) {
    final kelasAsync = ref.watch(kelasWaliProvider);
    final aksi = ref.watch(rekapKelasControllerProvider);

    final tersimpan = _classId == null
        ? const AsyncValue<RekapKelas?>.data(null)
        : ref.watch(rekapKelasProvider(_classId!));

    final rekap = aksi.valueOrNull ?? tersimpan.valueOrNull;
    final sibuk = aksi.isLoading;

    return kelasAsync.when(
      data: (kelas) {
        if (kelas.isEmpty) return const _BukanWaliKelas();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
          children: [
            _PilihKelas(
              kelas: kelas,
              terpilih: _classId,
              onPilih: _pilihKelas,
            ),
            if (_classId != null) ...[
              const Gap(18),
              if (tersimpan.isLoading && aksi.valueOrNull == null)
                const SkeletonList(count: 2, label: 'Memuat rekap kelas...')
              else ...[
                Button3D(
                  label: sibuk
                      ? 'Menyusun...'
                      : (rekap == null ? 'Susun Rekap Kelas' : 'Susun Ulang'),
                  icon: Icons.table_chart_rounded,
                  onPressed: sibuk ? null : _generate,
                ),
                if (rekap != null &&
                    !rekap.kosong &&
                    rekap.siswa.isNotEmpty) ...[
                  const Gap(12),
                  TombolEksporExcel(
                    onPressed: sibuk ? null : () => _eksporExcel(rekap),
                  ),
                ],
                if (rekap != null) ...[
                  const Gap(16),
                  _StatusMapel(rekap: rekap),
                  _TabelRekapKelas(rekap: rekap, onTapSiswa: _ubahGender),
                ] else ...[
                  const Gap(16),
                  const _BelumDisusun(),
                ],
              ],
            ],
          ],
        );
      },
      loading: () => const FullLoading(
        title: 'Sebentar ya...',
        subtitle: 'Sedang mengambil kelas yang Anda ampu.',
      ),
      error: (err, _) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ErrorState.from(
            err,
            title: isNetworkError(err) ? null : 'Gagal memuat daftar kelas',
            onRetry: () async => ref.invalidate(kelasWaliProvider),
          ),
        ),
      ),
    );
  }
}

class _BukanWaliKelas extends StatelessWidget {
  const _BukanWaliKelas();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            KikoView(mood: KikoMood.sedih, size: 104),
            Gap(14),
            Text(
              'Anda belum jadi wali kelas',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            Gap(6),
            Text(
              'Halaman ini untuk wali kelas — yang membuat kelasnya sendiri '
              'di menu Kelas. Guru yang hanya mengampu mapel cukup memakai '
              'tab Mapel Saya.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: context.warna.teksKedua,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BelumDisusun extends StatelessWidget {
  const _BelumDisusun();

  @override
  Widget build(BuildContext context) {
    return PuffyCard(
      child: Column(
        children: [
          KikoView(mood: KikoMood.semangat, size: 88),
          Gap(10),
          Text(
            'Rekap kelas belum disusun',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          Gap(6),
          Text(
            'Tekan "Susun Rekap Kelas" untuk menggabungkan seluruh rekap '
            'yang sudah dikirim guru mapel menjadi satu buku rekap.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: context.warna.teksKedua,
            ),
          ),
        ],
      ),
    );
  }
}

class _PilihKelas extends StatelessWidget {
  const _PilihKelas({
    required this.kelas,
    required this.terpilih,
    required this.onPilih,
  });

  final List<ClassRoom> kelas;
  final String? terpilih;
  final ValueChanged<String> onPilih;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'KELAS YANG ANDA WALIKAN',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: .6,
            color: context.warna.teksKedua,
          ),
        ),
        const Gap(10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: kelas.map((k) {
            final on = k.id == terpilih;
            return GestureDetector(
              onTap: () => onPilih(k.id),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: on ? context.warna.aksenLembut : context.warna.permukaan,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: on ? AppColors.primary : context.warna.tepi,
                    width: on ? 3 : 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: on
                          ? context.tepiNada(const Color(0xFFFFC79B))
                          : context.warna.bayanganKartu,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(
                  k.name,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color:
                        on ? context.teksNada(AppColors.onPrimaryContainer) : context.warna.teks,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

/// Memberi tahu wali kelas mapel mana yang rekapnya belum masuk.
class _StatusMapel extends StatelessWidget {
  const _StatusMapel({required this.rekap});
  final RekapKelas rekap;

  @override
  Widget build(BuildContext context) {
    final belum = rekap.mapelBelumDikirim;

    if (belum.isEmpty && rekap.mapel.isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.latarNada(const Color(0xFFD1FAE5)),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.tepiNada(const Color(0xFFA7F0CC)), width: 2),
          ),
          child: Row(
            children: [
              AppIcon(
                Icons.check_circle_rounded,
                size: 20,
                color: context.teksNada(const Color(0xFF065F46)),
              ),
              const Gap(10),
              Expanded(
                child: Text(
                  'Lengkap — ${rekap.mapel.length} mata pelajaran sudah '
                  'mengirim rekapnya.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                    color: context.teksNada(const Color(0xFF065F46)),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: context.latarNada(const Color(0xFFFFF3CD)),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: context.tepiNada(const Color(0xFFFFE08A)), width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              rekap.mapel.isEmpty
                  ? 'Belum ada guru mapel yang mengirim rekap, jadi tabel '
                      'masih kosong.'
                  : '${belum.length} mata pelajaran belum mengirim rekap, '
                      'jadi kolomnya belum muncul.',
              style: const TextStyle(fontSize: 12.5, height: 1.45),
            ),
            if (belum.isNotEmpty) ...[
              const Gap(8),
              for (final m in belum)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    '• ${m.nama} — ${m.guru}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: context.warna.teksKedua,
                    ),
                  ),
                ),
              const Gap(4),
              Text(
                'Susun ulang setelah guru-guru tersebut mengirim rekapnya.',
                style: TextStyle(
                  fontSize: 11.5,
                  color: context.warna.teksKedua,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Tabel buku rekap satu kelas: satu kolom per mata pelajaran.
class _TabelRekapKelas extends StatelessWidget {
  const _TabelRekapKelas({required this.rekap, required this.onTapSiswa});

  final RekapKelas rekap;
  final ValueChanged<RekapKelasSiswa> onTapSiswa;

  static const _idJumlah = '__jumlah__';
  static const _idRata = '__rata__';
  static const _idRank = '__rank__';

  /// Lebar kolom agar nama mapel lengkap muat dalam dua baris kepala
  /// tanpa memotong kata.
  static double _lebarMapel(String nama) {
    final kata = nama.split(RegExp(r'\s+'));
    final terpanjang =
        kata.fold<int>(0, (n, k) => k.length > n ? k.length : n);
    final separuh = (nama.length / 2).ceil();
    final huruf = terpanjang > separuh ? terpanjang : separuh;
    return (huruf * 6.8 + 12).clamp(56, 124).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    if (rekap.siswa.isEmpty) {
      return const PuffyCard(
        child: Column(
          children: [
            KikoView(mood: KikoMood.sedih, size: 84),
            Gap(10),
            Text(
              'Belum ada siswa di kelas ini',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      );
    }

    if (rekap.kosong) return const SizedBox.shrink();

    final grup = <RekapGrup>[
      RekapGrup(
        label: 'MATA PELAJARAN',
        kolom: [
          for (final m in rekap.mapelUrutBaku)
            RekapKolom(
              id: m.subjectId,
              label: m.nama,
              judul: '${m.nama}\n${m.guru}',
              lebar: _lebarMapel(m.nama),
            ),
        ],
      ),
      const RekapGrup(
        label: 'HASIL',
        kolom: [
          RekapKolom(
            id: _idJumlah,
            label: 'Jumlah',
            judul: 'Jumlah nilai seluruh mapel',
            lebar: 58,
          ),
          RekapKolom(
            id: _idRata,
            label: 'Rata-rata',
            judul: 'Rata-rata seluruh mapel',
            lebar: 72,
            tebal: true,
          ),
          RekapKolom(
            id: _idRank,
            label: 'Rank',
            judul: 'Peringkat di kelas',
            lebar: 46,
            tebal: true,
          ),
        ],
      ),
    ];

    // Buku rekap sekolah diurutkan menurut peringkat, bukan abjad.
    final urut = rekap.siswaByRank;

    final baris = [
      for (var i = 0; i < urut.length; i++) _barisSiswa(urut[i], i + 1),
    ];

    final kaki = <RekapKaki>[
      RekapKaki(
        label: 'JUMLAH',
        sel: {
          for (final m in rekap.mapel)
            if (rekap.barisJumlah[m.subjectId] != null)
              m.subjectId: jumlahSel(rekap.barisJumlah[m.subjectId])!,
        },
      ),
      RekapKaki(
        label: 'RATA-RATA',
        sel: {
          for (final m in rekap.mapel)
            if (rekap.barisRataRata[m.subjectId] != null)
              m.subjectId: nilaiSel(rekap.barisRataRata[m.subjectId])!,
          _idRata: rataSel(_rataKelas()) ?? '',
        },
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RekapTable(
          grup: grup,
          baris: baris,
          kaki: kaki,
          pakaiJk: true,
          labelDuaBaris: true,
        ),
        const Gap(8),
        Text(
          'Diurutkan menurut peringkat. Ketuk baris siswa untuk mengisi '
          'jenis kelamin, '
          'dan tahan kepala kolom untuk melihat nama guru mapelnya.',
          style: TextStyle(
            fontSize: 11.5,
            height: 1.4,
            color: context.warna.teksKedua,
          ),
        ),
      ],
    );
  }

  RekapBaris _barisSiswa(RekapKelasSiswa s, int no) {
    return RekapBaris(
      id: s.studentId,
      no: no,
      nama: s.fullName,
      jk: s.gender?.value,
      onTap: () => onTapSiswa(s),
      sel: {
        for (final m in rekap.mapel)
          if (s.nilai(m.subjectId) != null)
            m.subjectId: nilaiSel(s.nilai(m.subjectId))!,
        if (s.jumlah != null) _idJumlah: jumlahSel(s.jumlah)!,
        if (s.rataRata != null) _idRata: rataSel(s.rataRata)!,
        if (s.rank != null) _idRank: '${s.rank}',
      },
    );
  }

  double? _rataKelas() {
    final nilai =
        rekap.siswa.map((s) => s.rataRata).whereType<double>().toList();
    if (nilai.isEmpty) return null;
    return nilai.reduce((a, b) => a + b) / nilai.length;
  }
}
