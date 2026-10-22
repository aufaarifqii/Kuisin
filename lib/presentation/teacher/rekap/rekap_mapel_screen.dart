import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';

import '../../../core/constants/app_colors.dart';
import '../../../domain/entities/rekap_mapel.dart';
import '../../../domain/entities/subject.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/button_3d.dart';
import '../../shared/widgets/kiko_view.dart';
import '../../shared/widgets/puffy_card.dart';
import '../../shared/widgets/ui_states.dart';
import '../class_management/class_providers.dart';
import 'rekap_excel.dart';
import 'rekap_excel_sheet.dart';
import 'rekap_format.dart';
import 'rekap_providers.dart';
import 'rekap_table.dart';
import '../../../core/theme/warna_kuisin.dart';


/// Sisi guru mapel: hitung rekap nilai satu mapel lalu kirim ke wali kelas.
///
/// Tabelnya mengikuti bentuk buku rekap sekolah — satu kolom per kuis,
/// dikelompokkan menurut jenisnya, ditutup kolom Jumlah dan Rata2.
class RekapMapelView extends ConsumerStatefulWidget {
  const RekapMapelView({super.key});

  @override
  ConsumerState<RekapMapelView> createState() => _RekapMapelViewState();
}

class _RekapMapelViewState extends ConsumerState<RekapMapelView> {
  String? _subjectId;

  void _pilihMapel(String id) {
    setState(() => _subjectId = id);
    ref.read(rekapMapelControllerProvider.notifier).reset();
  }

  Future<void> _generate() async {
    final id = _subjectId;
    if (id == null) return;
    await ref.read(rekapMapelControllerProvider.notifier).generate(id);

    final state = ref.read(rekapMapelControllerProvider);
    if (!mounted) return;
    state.whenOrNull(
      error: (err, _) => _pesan(
        '$err'.replaceFirst('Exception: ', ''),
        warna: AppColors.error,
      ),
    );
  }

  Future<void> _kirim(RekapMapel rekap) async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Kirim ke wali kelas?'),
        content: Text(
          'Setelah dikirim, nilai pada rekap ini tidak bisa diubah lagi — '
          'termasuk oleh Anda sendiri. Pastikan semua kuis sudah dinilai.\n\n'
          '${rekap.siswaBernilai} dari ${rekap.siswa.length} siswa punya nilai.',
          style: const TextStyle(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Kirim'),
          ),
        ],
      ),
    );

    if (setuju != true) return;

    final berhasil = await ref
        .read(rekapMapelControllerProvider.notifier)
        .kirim(rekap.subjectId, rekap.rekapId);

    if (!mounted) return;
    if (berhasil) {
      _pesan('Rekap terkirim ke wali kelas.', warna: AppColors.success);
    } else {
      final err = ref.read(rekapMapelControllerProvider).error;
      _pesan('$err'.replaceFirst('Exception: ', ''), warna: AppColors.error);
    }
  }

  Future<void> _eksporExcel(RekapMapel rekap) {
    return eksporRekapExcel(
      context,
      namaFile: namaFileRekapMapel(rekap),
      keterangan: [
        'Rekap nilai',
        if (rekap.subjectName != null) rekap.subjectName!,
        if (rekap.className != null) 'kelas ${rekap.className}',
      ].join(' '),
      buat: (sekolah) => buatExcelRekapMapel(rekap, namaSekolah: sekolah),
    );
  }

  Future<void> _ubahGender(RekapMapelSiswa siswa) async {
    final berubah = await pilihGender(
      context,
      ref,
      studentId: siswa.studentId,
      nama: siswa.fullName,
      sekarang: siswa.gender,
    );
    if (!berubah || _subjectId == null) return;
    // JK dibaca lewat join ke profiles, jadi cukup muat ulang rekapnya.
    ref.invalidate(rekapMapelProvider(_subjectId!));
  }

  void _pesan(String teks, {required Color warna}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(teks), backgroundColor: warna),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mapelAsync = ref.watch(teacherSubjectsProvider);
    final aksi = ref.watch(rekapMapelControllerProvider);

    // Rekap tersimpan dipakai saat layar baru dibuka; hasil generate menimpanya.
    final tersimpan = _subjectId == null
        ? const AsyncValue<RekapMapel?>.data(null)
        : ref.watch(rekapMapelProvider(_subjectId!));

    final rekap = aksi.valueOrNull ?? tersimpan.valueOrNull;
    final sibuk = aksi.isLoading;

    return mapelAsync.when(
      data: (mapel) {
        if (mapel.isEmpty) return const _BelumAdaMapel();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
          children: [
            _PilihMapel(
              mapel: mapel,
              terpilih: _subjectId,
              onPilih: _pilihMapel,
            ),
            if (_subjectId != null) ...[
              const Gap(18),
              if (tersimpan.isLoading && aksi.valueOrNull == null)
                const SkeletonList(count: 2, label: 'Memuat rekap...')
              else ...[
                _TombolAksi(
                  rekap: rekap,
                  sibuk: sibuk,
                  onGenerate: _generate,
                  onKirim: rekap == null ? null : () => _kirim(rekap),
                ),
                if (rekap != null && rekap.siswa.isNotEmpty) ...[
                  const Gap(12),
                  TombolEksporExcel(
                    onPressed: sibuk ? null : () => _eksporExcel(rekap),
                  ),
                ],
                if (rekap != null) ...[
                  const Gap(16),
                  _PeringatanQuiz(rekap: rekap),
                  _TabelRekapMapel(rekap: rekap, onTapSiswa: _ubahGender),
                ],
              ],
            ],
          ],
        );
      },
      loading: () => const FullLoading(
        title: 'Sebentar ya...',
        subtitle: 'Sedang mengambil daftar mata pelajaranmu.',
      ),
      error: (err, _) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ErrorState.from(
            err,
            title: isNetworkError(err) ? null : 'Gagal memuat mata pelajaran',
            onRetry: () async => ref.invalidate(teacherSubjectsProvider),
          ),
        ),
      ),
    );
  }
}

class _BelumAdaMapel extends StatelessWidget {
  const _BelumAdaMapel();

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
              'Belum ada mata pelajaran',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            Gap(6),
            Text(
              'Buat mata pelajaran dulu di menu Kelas. Rekap nilai dihitung '
              'per mata pelajaran yang Anda ampu.',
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

class _PilihMapel extends StatelessWidget {
  const _PilihMapel({
    required this.mapel,
    required this.terpilih,
    required this.onPilih,
  });

  final List<Subject> mapel;
  final String? terpilih;
  final ValueChanged<String> onPilih;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'MATA PELAJARAN',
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
          children: mapel.map((m) {
            final on = m.id == terpilih;
            return GestureDetector(
              onTap: () => onPilih(m.id),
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
                  m.name,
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

class _TombolAksi extends StatelessWidget {
  const _TombolAksi({
    required this.rekap,
    required this.sibuk,
    required this.onGenerate,
    required this.onKirim,
  });

  final RekapMapel? rekap;
  final bool sibuk;
  final Future<void> Function() onGenerate;
  final VoidCallback? onKirim;

  @override
  Widget build(BuildContext context) {
    final terkunci = rekap?.terkunci ?? false;

    return Column(
      children: [
        if (rekap != null) ...[
          _BadgeStatus(status: rekap!.status),
          const Gap(12),
        ],
        Row(
          children: [
            Expanded(
              child: terkunci
                  ? Button3D(
                      label: 'Terkunci',
                      icon: Icons.lock_rounded,
                      color: context.warna.permukaan,
                      textColor: context.warna.teksKedua,
                      shadowColor: context.warna.bayanganKartu,
                      onPressed: null,
                    )
                  : Button3D(
                      label: sibuk
                          ? 'Menghitung...'
                          : (rekap == null ? 'Hitung Rekap' : 'Hitung Ulang'),
                      icon: Icons.calculate_rounded,
                      onPressed: sibuk ? null : onGenerate,
                    ),
            ),
            if (rekap != null && !terkunci) ...[
              const Gap(12),
              Expanded(
                child: Button3D(
                  label: 'Kirim',
                  icon: Icons.send_rounded,
                  color: AppColors.success,
                  shadowColor: context.teksNada(const Color(0xFF0B8A5F)),
                  onPressed: sibuk ? null : onKirim,
                ),
              ),
            ],
          ],
        ),
        if (terkunci) ...[
          const Gap(8),
          Text(
            'Rekap terkunci. Hubungi wali kelas bila ada nilai yang keliru.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: context.warna.teksKedua),
          ),
        ],
      ],
    );
  }
}

class _BadgeStatus extends StatelessWidget {
  const _BadgeStatus({required this.status});
  final RekapStatus status;

  @override
  Widget build(BuildContext context) {
    final terkirim = status.isTerkirim;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: terkirim ? context.latarNada(const Color(0xFFD1FAE5)) : context.latarNada(const Color(0xFFFFF3CD)),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: terkirim ? context.tepiNada(const Color(0xFFA7F0CC)) : context.tepiNada(const Color(0xFFFFE08A)),
          width: 2,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(
            terkirim ? Icons.lock_rounded : Icons.edit_note_rounded,
            size: 18,
            color: terkirim ? context.teksNada(const Color(0xFF065F46)) : context.teksNada(const Color(0xFFB45309)),
          ),
          const Gap(8),
          Text(
            status.label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color:
                  terkirim ? context.teksNada(const Color(0xFF065F46)) : context.teksNada(const Color(0xFFB45309)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Peringatan kenapa sebagian nilai mungkin terlihat kosong.
class _PeringatanQuiz extends StatelessWidget {
  const _PeringatanQuiz({required this.rekap});
  final RekapMapel rekap;

  @override
  Widget build(BuildContext context) {
    final tanpaJenis = rekap.quizTanpaJenis;
    final menunggu = rekap.siswa.fold<int>(0, (n, s) => n + s.belumDinilai);

    if (tanpaJenis.isEmpty && menunggu == 0) return const SizedBox.shrink();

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
            if (tanpaJenis.isNotEmpty) ...[
              Text(
                '${tanpaJenis.length} kuis belum diberi jenis, jadi tidak ikut '
                'dihitung: ${tanpaJenis.map((q) => q.title).join(', ')}.',
                style: const TextStyle(fontSize: 12.5, height: 1.45),
              ),
              const Gap(4),
              Text(
                'Buka Edit Kuis lalu pilih Ulangan Harian / Latihan / UTS / UAS.',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: context.warna.teksKedua,
                ),
              ),
            ],
            if (tanpaJenis.isNotEmpty && menunggu > 0) const Gap(10),
            if (menunggu > 0)
              Text(
                '$menunggu percobaan masih menunggu penilaian esai dan belum '
                'masuk rata-rata. Selesaikan di menu Penilaian dulu.',
                style: const TextStyle(fontSize: 12.5, height: 1.45),
              ),
          ],
        ),
      ),
    );
  }
}

/// Tabel buku rekap satu mapel.
class _TabelRekapMapel extends StatelessWidget {
  const _TabelRekapMapel({required this.rekap, required this.onTapSiswa});

  final RekapMapel rekap;
  final ValueChanged<RekapMapelSiswa> onTapSiswa;

  static const _idJumlah = '__jumlah__';
  static const _idRata = '__rata__';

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

    // Satu grup kolom per jenis kuis, lalu grup ringkasan di paling kanan.
    final grup = <RekapGrup>[
      for (final entry in rekap.kolomPerJenis)
        RekapGrup(
          label: entry.key,
          kolom: [
            for (final k in entry.value)
              RekapKolom(
                id: k.quizId,
                label: '${k.urutan}',
                judul: '${k.title}\nBobot ${_bobot(k)}',
                lebar: 46,
              ),
          ],
        ),
      const RekapGrup(
        label: 'HASIL',
        kolom: [
          RekapKolom(
            id: _idJumlah,
            label: 'Jumlah',
            judul: 'Jumlah seluruh nilai',
            lebar: 56,
          ),
          RekapKolom(
            id: _idRata,
            label: 'Rata-rata',
            judul: 'Rata-rata berbobot',
            lebar: 72,
            tebal: true,
          ),
        ],
      ),
    ];

    final baris = [
      for (var i = 0; i < rekap.siswa.length; i++)
        _barisSiswa(rekap.siswa[i], i + 1),
    ];

    final kaki = <RekapKaki>[
      RekapKaki(
        label: 'JUMLAH',
        sel: {
          for (final k in rekap.kolom)
            if (rekap.barisJumlah[k.quizId] != null)
              k.quizId: jumlahSel(rekap.barisJumlah[k.quizId])!,
        },
      ),
      RekapKaki(
        label: 'RATA-RATA',
        sel: {
          for (final k in rekap.kolom)
            if (rekap.barisRataRata[k.quizId] != null)
              k.quizId: nilaiSel(rekap.barisRataRata[k.quizId])!,
          _idRata: rataSel(_rataKelas()) ?? '',
        },
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (rekap.kolom.isEmpty)
          const _TanpaKolom()
        else
          RekapTable(grup: grup, baris: baris, kaki: kaki, pakaiJk: true),
        const Gap(8),
        Text(
          rekap.terkunci
              ? 'Ketuk baris siswa untuk mengisi jenis kelamin.'
              : 'Ketuk baris siswa untuk mengisi jenis kelamin. Geser tabel '
                  'ke kanan untuk melihat kolom Jumlah dan Rata-rata.',
          style: TextStyle(
            fontSize: 11.5,
            height: 1.4,
            color: context.warna.teksKedua,
          ),
        ),
      ],
    );
  }

  RekapBaris _barisSiswa(RekapMapelSiswa s, int no) {
    return RekapBaris(
      id: s.studentId,
      no: no,
      nama: s.fullName,
      jk: s.gender?.value,
      onTap: () => onTapSiswa(s),
      sel: {
        for (final k in rekap.kolom)
          if (s.nilai(k.quizId) != null) k.quizId: nilaiSel(s.nilai(k.quizId))!,
        if (s.jumlah != null) _idJumlah: jumlahSel(s.jumlah)!,
        if (s.rataRata != null) _idRata: rataSel(s.rataRata)!,
      },
    );
  }

  /// Rata-rata kelas dihitung hanya dari siswa yang sudah punya nilai.
  double? _rataKelas() {
    final nilai = rekap.siswa
        .map((s) => s.rataRata)
        .whereType<double>()
        .toList();
    if (nilai.isEmpty) return null;
    return nilai.reduce((a, b) => a + b) / nilai.length;
  }

  String _bobot(RekapKolomQuiz k) {
    final angka = k.bobot.toStringAsFixed(0);
    return k.bobotBawaan ? '$angka (bawaan)' : angka;
  }
}

class _TanpaKolom extends StatelessWidget {
  const _TanpaKolom();

  @override
  Widget build(BuildContext context) {
    return PuffyCard(
      child: Column(
        children: [
          KikoView(mood: KikoMood.sedih, size: 84),
          Gap(10),
          Text(
            'Belum ada kuis yang bisa direkap',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          Gap(6),
          Text(
            'Kuis baru masuk rekap setelah diberi jenis (Ulangan Harian, '
            'Latihan, UTS, atau UAS) di halaman Edit Kuis.',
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
