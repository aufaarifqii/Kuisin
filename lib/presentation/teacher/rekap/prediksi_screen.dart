import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';

import '../../../core/constants/app_colors.dart';
import '../../../domain/entities/ml.dart';
import '../../../domain/entities/subject.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/button_3d.dart';
import '../../shared/widgets/kiko_view.dart';
import '../../shared/widgets/puffy_card.dart';
import '../../shared/widgets/ui_states.dart';
import '../class_management/class_providers.dart';
import 'prediksi_providers.dart';
import 'rekap_format.dart';
import 'rekap_table.dart';
import '../../../core/theme/warna_kuisin.dart';

const _merah = Color(0xFFDC2626);

const _bulan = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

String _tanggal(DateTime d) {
  final jam = d.hour.toString().padLeft(2, '0');
  final menit = d.minute.toString().padLeft(2, '0');
  return '${d.day} ${_bulan[d.month - 1]} ${d.year}, $jam.$menit';
}

String _persen(double v) =>
    '${(v * 100).toStringAsFixed(1).replaceAll('.', ',')}%';

String _koma(double v, [int desimal = 2]) =>
    v.toStringAsFixed(desimal).replaceAll('.', ',');

/// Di bawah jumlah siswa ini perkiraan nilai masih kasar.
const _siswaCukup = 40;

/// Kotak kuning untuk catatan penting.
class _Catatan extends StatelessWidget {
  const _Catatan(this.teks);
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.latarNada(const Color(0xFFFFF3CD)),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.tepiNada(const Color(0xFFFFE08A)), width: 2),
      ),
      child: Text(teks, style: const TextStyle(fontSize: 12, height: 1.45)),
    );
  }
}
/// Peringatan dini dengan machine learning.
///
/// Tampilan utama sengaja memakai bahasa sehari-hari: siapa yang perlu
/// dibantu, perkiraan nilainya, dan alasannya. Metrik dan perbandingan
/// keempat algoritma (regresi linear, regresi logistik, naive bayes, SVM)
/// ada di bagian "Detail teknis" untuk laporan, khusus akun admin.
class PrediksiView extends ConsumerStatefulWidget {
  const PrediksiView({super.key});

  @override
  ConsumerState<PrediksiView> createState() => _PrediksiViewState();
}

class _PrediksiViewState extends ConsumerState<PrediksiView> {
  final _kkmCtrl = TextEditingController(text: '75');
  bool _kkmDiubah = false;
  String? _subjectId;

  @override
  void dispose() {
    _kkmCtrl.dispose();
    super.dispose();
  }

  Future<void> _latih() async {
    final kkm = double.tryParse(_kkmCtrl.text.trim().replaceAll(',', '.'));
    if (kkm == null || kkm <= 0 || kkm > 100) {
      _pesan('KKM harus angka 1–100.', AppColors.error);
      return;
    }
    final galat = await ref
        .read(latihControllerProvider.notifier)
        .latih(kkm: kkm);
    if (!mounted) return;
    _pesan(
      galat ?? 'Tebakan sudah diperbarui.',
      galat == null ? AppColors.success : AppColors.error,
    );
  }

  void _pesan(String teks, Color warna) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(teks), backgroundColor: warna),
    );
  }

  @override
  Widget build(BuildContext context) {
    // KKM mengikuti model terakhir, kecuali guru sedang mengubahnya.
    ref.listen(pelatihanTerbaruProvider, (_, next) {
      final p = next.valueOrNull;
      if (p != null && !_kkmDiubah) _kkmCtrl.text = _koma(p.kkm, 0);
    });
    final pelatihan = ref.watch(pelatihanTerbaruProvider);
    final melatih = ref.watch(latihControllerProvider).isLoading;
    final admin = ref.watch(isAdminProvider).valueOrNull ?? false;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
      children: [
        const _Pengantar(),
        const Gap(16),
        pelatihan.when(
          data: (p) => p == null
              ? _Mulai(
                  kkmCtrl: _kkmCtrl,
                  sibuk: melatih,
                  onMulai: _latih,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _BagianSiswa(
                      subjectId: _subjectId,
                      onPilih: (id) => setState(() => _subjectId = id),
                    ),
                    if (admin && p.dataSiswa.terlatih) ...[
                      const Gap(18),
                      _SeberapaTepat(p: p),
                    ],
                    const Gap(14),
                    _Perbarui(
                      kkmCtrl: _kkmCtrl,
                      sibuk: melatih,
                      dilatihPada: p.dilatihPada,
                      // Admin sudah melihat penjelasan lengkapnya di
                      // "Seberapa tepat tebakannya?".
                      catatan: !admin &&
                              p.dataSiswa.terlatih &&
                              p.dataSiswa.jumlahData < _siswaCukup
                          ? 'Perkiraan akan makin tepat setelah lebih '
                              'banyak siswa mengikuti UTS/UAS.'
                          : null,
                      onKkmDiubah: () => _kkmDiubah = true,
                      onPerbarui: _latih,
                    ),
                    if (admin) ...[
                      const Gap(14),
                      _DetailTeknis(
                        p: p,
                        sibuk: melatih,
                        subjectId: _subjectId,
                        onLatih: _latih,
                      ),
                    ],
                  ],
                ),
          loading: () => const SkeletonList(count: 2, label: 'Memuat...'),
          error: (err, _) => ErrorState.from(
            err,
            title: isNetworkError(err) ? null : 'Gagal memuat tebakan',
            onRetry: () async => ref.invalidate(pelatihanTerbaruProvider),
          ),
        ),
      ],
    );
  }
}

class _Judul extends StatelessWidget {
  const _Judul(this.teks);
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        teks.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: .6,
          color: context.warna.teksKedua,
        ),
      ),
    );
  }
}

TextStyle _teksKecil(BuildContext context) => TextStyle(
  fontSize: 12,
  height: 1.45,
  color: context.warna.teksKedua,
);

// ── Bagian sederhana ────────────────────────────────────────────

class _Pengantar extends StatelessWidget {
  const _Pengantar();

  @override
  Widget build(BuildContext context) {
    return PuffyCard(
      padding: EdgeInsets.all(16),
      child: Row(
        children: [
          KikoView(mood: KikoMood.pikir, size: 60, animate: false),
          Gap(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Siapa yang perlu dibantu?',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                ),
                Gap(4),
                Text(
                  'Kuisin memperkirakan nilai UTS/UAS siswa dari nilai '
                  'harian mereka, lalu menandai siapa yang mungkin belum tuntas.',
                  style: _teksKecil(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KolomKkm extends StatelessWidget {
  const _KolomKkm({required this.ctrl, this.onDiubah});
  final TextEditingController ctrl;
  final VoidCallback? onDiubah;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 84,
      child: TextField(
        controller: ctrl,
        onChanged: (_) => onDiubah?.call(),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
        decoration: InputDecoration(
          labelText: 'KKM',
          isDense: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }
}

class _Mulai extends StatelessWidget {
  const _Mulai({
    required this.kkmCtrl,
    required this.sibuk,
    required this.onMulai,
  });

  final TextEditingController kkmCtrl;
  final bool sibuk;
  final VoidCallback onMulai;

  @override
  Widget build(BuildContext context) {
    return PuffyCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Ayo mulai',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
          ),
          const Gap(4),
          Text(
            'Isi KKM mapel Anda, lalu tekan Mulai.',
            style: _teksKecil(context),
          ),
          const Gap(14),
          Row(
            children: [
              _KolomKkm(ctrl: kkmCtrl),
              const Gap(12),
              Expanded(
                child: Button3D(
                  label: sibuk ? 'Menyiapkan...' : 'Mulai',
                  icon: Icons.auto_awesome_rounded,
                  height: 50,
                  fontSize: 15,
                  onPressed: sibuk ? null : onMulai,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BagianSiswa extends ConsumerWidget {
  const _BagianSiswa({required this.subjectId, required this.onPilih});

  final String? subjectId;
  final ValueChanged<String> onPilih;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mapelAsync = ref.watch(teacherSubjectsProvider);

    return mapelAsync.when(
      data: (mapel) {
        if (mapel.isEmpty) {
          return PuffyCard(
            padding: EdgeInsets.all(16),
            child: Text(
              'Anda belum mengampu mata pelajaran, jadi belum ada siswa '
              'yang bisa ditebak.',
              style: _teksKecil(context),
            ),
          );
        }
        // Langsung tampilkan mapel pertama supaya guru tidak perlu
        // mengetuk apa pun untuk melihat hasil.
        final aktif = mapel.any((m) => m.id == subjectId)
            ? subjectId!
            : mapel.first.id;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (mapel.length > 1) ...[
              _PilihMapel(mapel: mapel, terpilih: aktif, onPilih: onPilih),
              const Gap(14),
            ],
            _DaftarSiswa(subjectId: aktif),
          ],
        );
      },
      loading: () => const SkeletonList(count: 1, label: 'Memuat mapel...'),
      error: (err, _) => ErrorState.from(
        err,
        onRetry: () async => ref.invalidate(teacherSubjectsProvider),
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
  final String terpilih;
  final ValueChanged<String> onPilih;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final m in mapel)
          _Chip(label: m.name, aktif: m.id == terpilih, onTap: () => onPilih(m.id)),
      ],
    );
  }
}

/// Warna latar, garis, dan teks untuk tiap status.
(Color, Color, Color) _warnaStatus(BuildContext context, StatusRisiko s) => switch (s) {
      StatusRisiko.perluDibantu =>
        (context.latarNada(const Color(0xFFFDECEC)), context.tepiNada(const Color(0xFFF8C4C4)), context.teksNada(const Color(0xFF991B1B))),
      StatusRisiko.perhatikan =>
        (context.latarNada(const Color(0xFFFFF3CD)), context.tepiNada(const Color(0xFFFFE08A)), context.teksNada(const Color(0xFF92400E))),
      StatusRisiko.aman =>
        (context.latarNada(const Color(0xFFE7F8EF)), context.tepiNada(const Color(0xFFA7F0CC)), context.teksNada(const Color(0xFF065F46))),
      StatusRisiko.belumAdaData =>
        (context.latarNada(const Color(0xFFF4F1EE)), context.tepiNada(const Color(0xFFE7E0D8)), context.warna.teksKedua),
    };

class _DaftarSiswa extends ConsumerWidget {
  const _DaftarSiswa({required this.subjectId});
  final String subjectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasil = ref.watch(prediksiProvider(subjectId));

    return hasil.when(
      loading: () => const SkeletonList(count: 3, label: 'Menebak nilai siswa...'),
      error: (err, _) => ErrorState.from(
        err,
        title: isNetworkError(err) ? null : 'Gagal menebak',
        onRetry: () async => ref.invalidate(prediksiProvider(subjectId)),
      ),
      data: (h) {
        if (h.alasan != null) return _BelumBisaMenebak(alasan: h.alasan!);
        if (h.siswa.isEmpty) {
          return PuffyCard(
            padding: EdgeInsets.all(16),
            child: Text('Belum ada siswa di kelas mapel ini.', style: _teksKecil(context)),
          );
        }

        final urut = h.urutRisiko;
        final jumlah = {
          for (final s in StatusRisiko.values)
            s: urut.where((x) => x.status(h.kkm) == s).length,
        };

        if (jumlah[StatusRisiko.belumAdaData] == urut.length) {
          return const _BelumAdaNilai();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _RingkasanStatus(jumlah: jumlah),
            const Gap(12),
            for (final s in urut) ...[
              _KartuSiswa(siswa: s, kkm: h.kkm),
              const Gap(8),
            ],
            const Gap(4),
            Text(
              'Perlu dibantu: kemungkinan besar nilainya di bawah KKM '
              '${_koma(h.kkm, 0)}.\n'
              'Perhatikan: ada kemungkinan di bawah KKM.\n'
              'Ini hanya perkiraan untuk membantu Anda, bukan penilaian akhir.',
              style: _teksKecil(context),
            ),
          ],
        );
      },
    );
  }
}

class _BelumBisaMenebak extends StatelessWidget {
  const _BelumBisaMenebak({required this.alasan});
  final String alasan;

  @override
  Widget build(BuildContext context) {
    return PuffyCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          const KikoView(mood: KikoMood.pikir, size: 72, animate: false),
          const Gap(8),
          const Text(
            'Belum bisa menebak nilai',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
          ),
          const Gap(6),
          Text(
            'Kuisin hanya belajar dari nilai siswa Anda sendiri. $alasan\n'
            'Setelah UTS/UAS dinilai, tekan "Perbarui tebakan".',
            textAlign: TextAlign.center,
            style: _teksKecil(context),
          ),
        ],
      ),
    );
  }
}

class _BelumAdaNilai extends StatelessWidget {
  const _BelumAdaNilai();

  @override
  Widget build(BuildContext context) {
    return PuffyCard(
      padding: EdgeInsets.all(18),
      child: Column(
        children: [
          KikoView(mood: KikoMood.senyum, size: 72, animate: false),
          Gap(8),
          Text(
            'Belum ada nilai harian',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
          ),
          Gap(6),
          Text(
            'Buat kuis berjenis Ulangan Harian atau Latihan, lalu tunggu '
            'siswa mengerjakannya.',
            textAlign: TextAlign.center,
            style: _teksKecil(context),
          ),
        ],
      ),
    );
  }
}

class _RingkasanStatus extends StatelessWidget {
  const _RingkasanStatus({required this.jumlah});
  final Map<StatusRisiko, int> jumlah;

  @override
  Widget build(BuildContext context) {
    Widget kotak(StatusRisiko s) {
      final (latar, garis, teks) = _warnaStatus(context, s);
      return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            color: latar,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: garis, width: 2),
          ),
          child: Column(
            children: [
              Text(
                '${jumlah[s]}',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: teks),
              ),
              Text(
                s.label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: teks),
              ),
            ],
          ),
        ),
      );
    }

    final belum = jumlah[StatusRisiko.belumAdaData] ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            kotak(StatusRisiko.perluDibantu),
            const Gap(8),
            kotak(StatusRisiko.perhatikan),
            const Gap(8),
            kotak(StatusRisiko.aman),
          ],
        ),
        if (belum > 0) ...[
          const Gap(8),
          Text(
            '$belum siswa belum punya nilai harian.',
            style: _teksKecil(context),
          ),
        ],
      ],
    );
  }
}

class _KartuSiswa extends StatelessWidget {
  const _KartuSiswa({required this.siswa, required this.kkm});
  final PrediksiSiswa siswa;
  final double kkm;

  @override
  Widget build(BuildContext context) {
    final status = siswa.status(kkm);
    final (latar, garis, teks) = _warnaStatus(context, status);
    final alasan = status == StatusRisiko.perluDibantu ||
            status == StatusRisiko.perhatikan
        ? siswa.alasan(kkm)
        : const <String>[];

    Widget angka(String label, double? nilai, {bool sorot = false}) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 11, color: context.warna.teksKedua)),
              Text(
                nilai == null ? '–' : nilai.round().toString(),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: sorot && nilai != null && nilai < kkm ? _merah : context.warna.teks,
                ),
              ),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.warna.permukaan,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: garis, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  siswa.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
                ),
              ),
              const Gap(8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: latar,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  status.label,
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: teks),
                ),
              ),
            ],
          ),
          const Gap(10),
          if (siswa.cukupData)
            Row(
              children: [
                angka('Perkiraan ujian', siswa.prediksiNilai, sorot: true),
                angka('Rata-rata harian', siswa.rataHarian),
                if (siswa.nilaiUjianAktual != null)
                  angka('Nilai ujian', siswa.nilaiUjianAktual),
              ],
            )
          else
            Text(
              'Belum punya nilai harian.',
              style: _teksKecil(context),
            ),
          if (alasan.isNotEmpty) ...[
            const Gap(10),
            for (final a in alasan)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('•  ', style: TextStyle(fontSize: 12.5, color: teks)),
                    Expanded(
                      child: Text(a, style: const TextStyle(fontSize: 12.5, height: 1.35)),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _SeberapaTepat extends StatelessWidget {
  const _SeberapaTepat({required this.p});
  final PelatihanMl p;

  @override
  Widget build(BuildContext context) {
    final m = p.logistik;
    final benar = m.tp + m.tn;
    final total = m.tp + m.tn + m.fp + m.fn;
    final tidakTuntas = m.tp + m.fn;

    String? fiturUtama;
    if (p.bobotLogistik.isNotEmpty && p.fitur.length >= p.bobotLogistik.length) {
      var i = 0;
      for (var j = 1; j < p.bobotLogistik.length; j++) {
        if (p.bobotLogistik[j].abs() > p.bobotLogistik[i].abs()) i = j;
      }
      fiturUtama = labelFiturMl[p.fitur[i]] ?? p.fitur[i];
    }

    Widget baris(IconData ikon, String teks) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIcon(ikon, size: 18, color: context.warna.aksenTeks),
              const Gap(10),
              Expanded(
                child: Text(teks, style: const TextStyle(fontSize: 13, height: 1.4)),
              ),
            ],
          ),
        );

    return PuffyCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Judul('Seberapa tepat tebakannya?'),
          baris(Icons.check_circle_outline_rounded,
              'Saat diuji, tebakannya benar untuk $benar dari $total siswa.'),
          if (tidakTuntas > 0)
            baris(Icons.flag_outlined,
                'Dari $tidakTuntas siswa yang ternyata tidak tuntas, '
                '${m.tp} berhasil ditandai lebih awal.'),
          baris(Icons.straighten_rounded,
              'Perkiraan nilai ujian rata-rata meleset sekitar '
              '${p.linear.mae.round()} poin.'),
          if (fiturUtama != null)
            baris(Icons.insights_rounded, 'Paling menentukan: $fiturUtama.'),
          if (p.dataSiswa.jumlahData < _siswaCukup)
            _Catatan(
              'Kuisin baru belajar dari ${p.dataSiswa.jumlahData} siswa Anda. '
              'Tebakan makin tepat setelah lebih banyak siswa menyelesaikan '
              'UTS/UAS.',
            ),
        ],
      ),
    );
  }
}

class _Perbarui extends StatelessWidget {
  const _Perbarui({
    required this.kkmCtrl,
    required this.sibuk,
    required this.dilatihPada,
    required this.onKkmDiubah,
    required this.onPerbarui,
    this.catatan,
  });

  final TextEditingController kkmCtrl;
  final bool sibuk;
  final DateTime dilatihPada;
  final String? catatan;
  final VoidCallback onKkmDiubah;
  final VoidCallback onPerbarui;

  @override
  Widget build(BuildContext context) {
    return PuffyCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _KolomKkm(ctrl: kkmCtrl, onDiubah: onKkmDiubah),
              const Gap(12),
              Expanded(
                child: Button3D(
                  label: sibuk ? 'Memperbarui...' : 'Perbarui tebakan',
                  icon: Icons.refresh_rounded,
                  height: 50,
                  fontSize: 14,
                  onPressed: sibuk ? null : onPerbarui,
                ),
              ),
            ],
          ),
          const Gap(8),
          Text(
            'Tekan setelah ada nilai baru atau KKM diubah.\n'
            'Terakhir diperbarui: ${_tanggal(dilatihPada)}',
            style: _teksKecil(context),
          ),
          if (catatan != null) ...[
            const Gap(6),
            Text(
              catatan!,
              style: TextStyle(
                fontSize: 12,
                height: 1.45,
                fontWeight: FontWeight.w700,
                color: context.teksNada(const Color(0xFF92400E)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Detail teknis (untuk laporan) ───────────────────────────────

class _DetailTeknis extends StatelessWidget {
  const _DetailTeknis({
    required this.p,
    required this.sibuk,
    required this.subjectId,
    required this.onLatih,
  });

  final PelatihanMl p;
  final bool sibuk;
  final String? subjectId;
  final VoidCallback onLatih;

  @override
  Widget build(BuildContext context) {
    return PuffyCard(
      padding: EdgeInsets.zero,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
          shape: const RoundedRectangleBorder(),
          title: const Text(
            'Detail teknis (untuk laporan)',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
          ),
          subtitle: Text(
            'Empat algoritma ML: kegunaan masing-masing, data latih, dan '
            'hasil evaluasinya.',
            style: TextStyle(fontSize: 11.5, color: context.warna.teksKedua),
          ),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _KartuLatih(sibuk: sibuk, onLatih: onLatih),
            const Gap(14),
            _IsiDetailTeknis(p: p, subjectId: subjectId),
          ],
        ),
      ),
    );
  }
}

class _KartuLatih extends StatelessWidget {
  const _KartuLatih({required this.sibuk, required this.onLatih});

  final bool sibuk;
  final VoidCallback onLatih;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Judul('Data latih'),
        Text(
          'Hanya data siswa sungguhan dari mapel dan kuis yang Anda ampu. '
          'Model yang datanya belum cukup dilewati dan diberi keterangan '
          'apa yang masih kurang.',
          style: _teksKecil(context),
        ),
        const Gap(12),
        Button3D(
          label: sibuk ? 'Melatih...' : 'Latih Model',
          icon: Icons.model_training_rounded,
          height: 46,
          fontSize: 14,
          onPressed: sibuk ? null : onLatih,
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.aktif, required this.onTap});

  final String label;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: aktif ? context.warna.aksenLembut : context.warna.permukaan,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: aktif ? AppColors.primary : context.warna.tepi,
            width: aktif ? 2.5 : 2,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: aktif ? context.teksNada(AppColors.onPrimaryContainer) : context.warna.teks,
          ),
        ),
      ),
    );
  }
}

// ── Detail teknis per algoritma ─────────────────────────────────

/// Satu algoritma: kegunaannya, tempat hasilnya muncul, data latihnya,
/// lalu metrik evaluasinya.
class _BagianAlgoritma extends StatelessWidget {
  const _BagianAlgoritma({
    required this.nomor,
    required this.nama,
    required this.kegunaan,
    required this.dipakaiDi,
    required this.data,
    required this.children,
  });

  final int nomor;
  final String nama;
  final String kegunaan;
  final String dipakaiDi;
  final InfoDataMl data;

  /// Metrik & bobot; hanya ditampilkan bila model sudah terlatih.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.latarNada(const Color(0xFFFFFBF6)),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.warna.tepi, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$nomor',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
              const Gap(10),
              Expanded(
                child: Text(
                  nama,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
          const Gap(8),
          Text(kegunaan, style: const TextStyle(fontSize: 12.5, height: 1.4)),
          const Gap(4),
          Text('Muncul di: $dipakaiDi', style: _teksKecil(context)),
          if (data.terlatih) ...[
            Text(
              'Data nyata: ${data.jumlahData} · ${data.jumlahLatih} latih / '
              '${data.jumlahUji} uji',
              style: _teksKecil(context),
            ),
            const Gap(12),
            ...children,
          ] else ...[
            const Gap(10),
            _Catatan('Belum dilatih. ${data.alasan}'),
          ],
        ],
      ),
    );
  }
}

class _BarisMetrik extends StatelessWidget {
  const _BarisMetrik(this.nilai);

  /// Pasangan (label, angka 0–1).
  final List<(String, double)> nilai;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final (i, (label, v)) in nilai.indexed) ...[
          if (i > 0) const Gap(6),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: context.warna.permukaan,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: context.warna.tepi, width: 1.5),
              ),
              child: Column(
                children: [
                  Text(
                    _persen(v),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: context.warna.aksenTeks,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.5, color: context.warna.teksKedua),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Confusion matrix 2×2 dengan arti tiap kotak.
class _Matriks extends StatelessWidget {
  const _Matriks({required this.m, required this.positif, required this.negatif});
  final MetrikKlasifikasi m;
  final String positif;
  final String negatif;

  @override
  Widget build(BuildContext context) {
    Widget kotak(int n, String kode, String arti, bool benar) => Expanded(
          child: Container(
            margin: const EdgeInsets.all(3),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            decoration: BoxDecoration(
              color: benar ? context.latarNada(const Color(0xFFE7F8EF)) : context.latarNada(const Color(0xFFFDECEC)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  '$n',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: benar ? context.teksNada(const Color(0xFF059669)) : _merah,
                  ),
                ),
                Text(
                  '$kode · $arti',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, color: context.warna.teksKedua),
                ),
              ],
            ),
          ),
        );

    return Column(
      children: [
        Row(children: [
          kotak(m.tp, 'TP', '$positif, tertandai', true),
          kotak(m.fn, 'FN', '$positif, terlewat', false),
        ]),
        Row(children: [
          kotak(m.fp, 'FP', '$negatif, tertandai', false),
          kotak(m.tn, 'TN', '$negatif, tidak ditandai', true),
        ]),
      ],
    );
  }
}

/// Confusion matrix 3×3 naive bayes: baris = asli, kolom = tebakan.
class _Matriks3 extends StatelessWidget {
  const _Matriks3({required this.matriks});
  final List<List<int>> matriks;

  @override
  Widget build(BuildContext context) {
    const label = ['Mudah', 'Sedang', 'Sulit'];
    Widget sel(String t, {Color? warna, bool tebal = false}) => Expanded(
          child: Container(
            margin: const EdgeInsets.all(2),
            padding: const EdgeInsets.symmetric(vertical: 7),
            decoration: BoxDecoration(
              color: warna,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              t,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: tebal ? FontWeight.w900 : FontWeight.w700,
              ),
            ),
          ),
        );

    return Column(
      children: [
        Row(children: [
          sel('asli ↓ / tebak →', tebal: true),
          for (final l in label) sel(l, tebal: true),
        ]),
        for (var i = 0; i < 3 && i < matriks.length; i++)
          Row(children: [
            sel(label[i], tebal: true),
            for (var j = 0; j < 3 && j < matriks[i].length; j++)
              sel(
                '${matriks[i][j]}',
                warna: i == j ? context.latarNada(const Color(0xFFE7F8EF)) : context.latarNada(const Color(0xFFFDF1EC)),
              ),
          ]),
      ],
    );
  }
}

class _KartuRegresi extends StatelessWidget {
  const _KartuRegresi({required this.r});
  final MetrikRegresi r;

  @override
  Widget build(BuildContext context) {
    Widget stat(String nilai, String label) => Expanded(
          child: Column(
            children: [
              Text(
                nilai,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: context.warna.aksenTeks,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: context.warna.teksKedua,
                ),
              ),
            ],
          ),
        );

    return Column(
      children: [
        Row(
          children: [
            stat(_koma(r.mae, 1), 'MAE'),
            stat(_koma(r.rmse, 1), 'RMSE'),
            stat(_koma(r.r2), 'R²'),
          ],
        ),
        const Gap(8),
        Text(
          'Rata-rata tebakan nilai ujian meleset ±${_koma(r.mae, 1)} poin. '
          'Model menjelaskan ${_persen(r.r2.clamp(0, 1))} variasi nilai '
          'ujian dari nilai harian.',
          textAlign: TextAlign.center,
          style: _teksKecil(context),
        ),
      ],
    );
  }
}

class _BobotFitur extends StatelessWidget {
  const _BobotFitur({
    required this.fitur,
    required this.bobot,
    required this.label,
    required this.catatan,
  });

  final List<String> fitur;
  final List<double> bobot;
  final Map<String, String> label;
  final String catatan;

  @override
  Widget build(BuildContext context) {
    final n = fitur.length < bobot.length ? fitur.length : bobot.length;
    if (n == 0) return const SizedBox.shrink();

    final urut = List.generate(n, (i) => i)
      ..sort((a, b) => bobot[b].abs().compareTo(bobot[a].abs()));
    final maks = bobot[urut.first].abs();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final i in urut) ...[
          _BarisBobot(
            label: label[fitur[i]] ?? fitur[i],
            bobot: bobot[i],
            rasio: maks == 0 ? 0 : bobot[i].abs() / maks,
          ),
          const Gap(8),
        ],
        Text(catatan, style: _teksKecil(context)),
      ],
    );
  }
}

class _BarisBobot extends StatelessWidget {
  const _BarisBobot({
    required this.label,
    required this.bobot,
    required this.rasio,
  });

  final String label;
  final double bobot;
  final double rasio;

  @override
  Widget build(BuildContext context) {
    final warna = bobot > 0 ? _merah : context.teksNada(const Color(0xFF059669));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              '${bobot > 0 ? '+' : ''}${_koma(bobot)}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: warna,
              ),
            ),
          ],
        ),
        const Gap(4),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: rasio,
            minHeight: 8,
            backgroundColor: context.latarNada(const Color(0xFFF6EDE3)),
            valueColor: AlwaysStoppedAnimation(warna),
          ),
        ),
      ],
    );
  }
}

class _KataPenentu extends StatelessWidget {
  const _KataPenentu({required this.kata});
  final List<List<String>> kata;

  @override
  Widget build(BuildContext context) {
    const label = ['Mudah', 'Sedang', 'Sulit'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < 3 && i < kata.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text.rich(
              TextSpan(children: [
                TextSpan(
                  text: '${label[i]}: ',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                TextSpan(text: kata[i].join(', ')),
              ]),
              style: const TextStyle(fontSize: 12, height: 1.4),
            ),
          ),
      ],
    );
  }
}

class _IsiDetailTeknis extends ConsumerWidget {
  const _IsiDetailTeknis({required this.p, required this.subjectId});
  final PelatihanMl p;
  final String? subjectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Sama seperti daftar siswa: tanpa pilihan, pakai mapel pertama.
    final aktif = subjectId ??
        ref.watch(teacherSubjectsProvider).valueOrNull?.firstOrNull?.id;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Dilatih ${_tanggal(p.dilatihPada)} · KKM ${_koma(p.kkm, 0)} · '
          'seed ${p.seed}. Setiap algoritma dipakai untuk kegunaan yang '
          'berbeda, dilatih dan diuji dengan data 80% latih / 20% uji.',
          style: _teksKecil(context),
        ),
        const Gap(14),
        _BagianAlgoritma(
          nomor: 1,
          nama: 'Regresi Linear',
          kegunaan: 'Memperkirakan nilai ujian (UTS/UAS) seorang siswa dari '
              'kebiasaannya di kuis harian. Keluarannya angka 0–100.',
          dipakaiDi: 'tab ini, angka "Perkiraan ujian" di kartu siswa',
          data: p.dataSiswa,
          children: [
            _KartuRegresi(r: p.linear),
            const Gap(12),
            _BobotFitur(
              fitur: p.fitur,
              bobot: p.bobotLinear,
              label: labelFiturMl,
              catatan: 'Bobot regresi linear: hijau menurunkan perkiraan nilai, '
                  'merah menaikkan. Fitur distandarisasi, jadi panjang batang '
                  'bisa dibandingkan langsung.',
            ),
          ],
        ),
        const Gap(12),
        _BagianAlgoritma(
          nomor: 2,
          nama: 'Regresi Logistik',
          kegunaan: 'Peringatan dini: menghitung peluang siswa tidak tuntas '
              '(nilai ujian di bawah KKM). Keluarannya peluang 0–100%.',
          dipakaiDi: 'tab ini, status "Perlu dibantu" (≥50%) dan "Perhatikan" (≥30%)',
          data: p.dataSiswa,
          children: [
            _BarisMetrik([
              ('Akurasi', p.logistik.akurasi),
              ('Presisi', p.logistik.presisi),
              ('Recall', p.logistik.recall),
              ('F1', p.logistik.f1),
            ]),
            const Gap(8),
            _Matriks(m: p.logistik, positif: 'Berisiko', negatif: 'Aman'),
            const Gap(6),
            Text(
              'Pembanding: menebak "aman" untuk semua siswa sudah benar '
              '${_persen(p.akurasiTebakAman)} — model harus di atas angka ini.',
              style: _teksKecil(context),
            ),
            const Gap(12),
            _BobotFitur(
              fitur: p.fitur,
              bobot: p.bobotLogistik,
              label: labelFiturMl,
              catatan: 'Merah = menaikkan risiko tidak tuntas, hijau = menurunkannya.',
            ),
          ],
        ),
        const Gap(12),
        _BagianAlgoritma(
          nomor: 3,
          nama: 'Naive Bayes',
          kegunaan: 'Menebak tingkat kesulitan soal baru (mudah/sedang/sulit) '
              'dari kata-kata di teks soalnya, sebelum ada siswa yang menjawab. '
              'Label latih: persentase skor siswa (>70% mudah, 30–70% sedang, '
              '<30% sulit).',
          dipakaiDi: 'daftar soal tiap kuis dan Analisis Butir Soal di analitik kuis',
          data: p.dataKesulitan,
          children: [
            _BarisMetrik([
              ('Akurasi', p.kesulitan.akurasi),
              ('F1 makro', p.kesulitan.f1Makro),
              ('Tebak terbanyak', p.kesulitan.akurasiTebakTerbanyak),
            ]),
            const Gap(8),
            _Matriks3(matriks: p.kesulitan.matriks),
            const Gap(10),
            const Text(
              'Kata yang paling menandai tiap tingkat:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
            const Gap(4),
            _KataPenentu(kata: p.kesulitan.kataPenentu),
          ],
        ),
        const Gap(12),
        _BagianAlgoritma(
          nomor: 4,
          nama: 'SVM',
          kegunaan: 'Menandai percobaan kuis yang mencurigakan (indikasi '
              'menyontek) dari lama mengerjakan, jumlah keluar aplikasi, dan '
              'lonjakan nilai. Label latih: tanda "curang/wajar" dari guru.',
          dipakaiDi: 'analitik kuis, bagian "Percobaan Mencurigakan"',
          data: p.dataCurang,
          children: [
            _BarisMetrik([
              ('Akurasi', p.curang.akurasi),
              ('Presisi', p.curang.presisi),
              ('Recall', p.curang.recall),
              ('F1', p.curang.f1),
            ]),
            const Gap(8),
            _Matriks(m: p.curang, positif: 'Curang', negatif: 'Wajar'),
            const Gap(12),
            _BobotFitur(
              fitur: p.fiturCurang,
              bobot: p.bobotCurang,
              label: labelFiturPercobaan,
              catatan: 'Bobot SVM: merah = membuat percobaan makin mencurigakan.',
            ),
          ],
        ),
        if (aktif != null && p.dataSiswa.terlatih) ...[
          const Gap(18),
          const _Judul('Tabel prediksi siswa lengkap'),
          _TabelPrediksi(subjectId: aktif),
        ],
      ],
    );
  }
}

// ── Tabel prediksi lengkap ──────────────────────────────────────

/// Keluaran regresi linear & logistik per siswa, berdampingan.
class _TabelPrediksi extends ConsumerWidget {
  const _TabelPrediksi({required this.subjectId});
  final String subjectId;

  static const _rata = 'rata';
  static const _pred = 'pred';
  static const _peluang = 'peluang';
  static const _aktual = 'aktual';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasil = ref.watch(prediksiProvider(subjectId));

    return hasil.when(
      loading: () => const SkeletonList(count: 2, label: 'Menghitung prediksi...'),
      error: (err, _) => ErrorState.from(
        err,
        title: isNetworkError(err) ? null : 'Prediksi gagal',
        onRetry: () async => ref.invalidate(prediksiProvider(subjectId)),
      ),
      data: (h) {
        if (h.siswa.isEmpty) {
          return Text('Belum ada siswa di kelas mapel ini.', style: _teksKecil(context));
        }
        final urut = h.urutRisiko;
        return RekapTable(
          grup: const [
            RekapGrup(label: 'HARIAN', kolom: [
              RekapKolom(id: _rata, label: 'Rata', judul: 'Rata-rata nilai harian', lebar: 50),
            ]),
            RekapGrup(label: 'LINEAR', kolom: [
              RekapKolom(
                id: _pred,
                label: 'Ujian',
                judul: 'Perkiraan nilai ujian (regresi linear)',
                lebar: 54,
                tebal: true,
              ),
            ]),
            RekapGrup(label: 'LOGISTIK', kolom: [
              RekapKolom(
                id: _peluang,
                label: 'Risiko',
                judul: 'Peluang tidak tuntas (regresi logistik)',
                lebar: 56,
                tebal: true,
              ),
            ]),
            RekapGrup(label: 'ASLI', kolom: [
              RekapKolom(id: _aktual, label: 'Ujian', judul: 'Nilai ujian sebenarnya', lebar: 54),
            ]),
          ],
          baris: [
            for (final (i, s) in urut.indexed)
              RekapBaris(
                id: s.studentId,
                no: i + 1,
                nama: s.status(h.kkm) == StatusRisiko.perluDibantu
                    ? '⚠ ${s.fullName}'
                    : s.fullName,
                sel: {
                  if (nilaiSel(s.rataHarian) != null) _rata: nilaiSel(s.rataHarian)!,
                  if (nilaiSel(s.prediksiNilai) != null) _pred: nilaiSel(s.prediksiNilai)!,
                  if (s.peluangBerisiko != null)
                    _peluang: '${(s.peluangBerisiko! * 100).round()}%',
                  if (nilaiSel(s.nilaiUjianAktual) != null)
                    _aktual: nilaiSel(s.nilaiUjianAktual)!,
                },
              ),
          ],
        );
      },
    );
  }
}
