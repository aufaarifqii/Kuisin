import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import '../../../core/constants/app_colors.dart';
import 'button_3d.dart';
import 'kiko_view.dart';
import '../../../core/theme/warna_kuisin.dart';


/// Tebak apakah error berasal dari koneksi (bukan dari server/logic).
bool isNetworkError(Object error) {
  if (error is SocketException || error is TimeoutException) return true;
  final t = error.toString().toLowerCase();
  return t.contains('socketexception') ||
      t.contains('failed host lookup') ||
      t.contains('network is unreachable') ||
      t.contains('connection refused') ||
      t.contains('clientexception') ||
      t.contains('timeout');
}

/// Pesan error yang aman ditampilkan ke pengguna. Pesan buatan aplikasi
/// (`Exception('...')` berbahasa Indonesia) diteruskan apa adanya; galat
/// teknis dari Supabase/Dart diganti [cadangan] supaya pengguna tidak
/// melihat teks seperti "PostgrestException(code: 42501 ...)".
String pesanGalat(Object error, String cadangan) {
  if (isNetworkError(error)) {
    return 'Tidak ada koneksi internet. Periksa jaringanmu lalu coba lagi.';
  }
  final teks = error.toString();
  if (error is Exception && teks.startsWith('Exception: ')) {
    final isi = teks.substring('Exception: '.length).trim();
    final teknis = RegExp(r'Exception|Error\b|code:|null check|type .* is not',
            caseSensitive: false)
        .hasMatch(isi);
    if (isi.isNotEmpty && !teknis) return isi;
  }
  return cadangan;
}

/// Kotak abu berkilau untuk skeleton.
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({super.key, this.width, required this.height, this.radius = 10});
  final double? width;
  final double height;
  final double radius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final x = -1.0 + 3.0 * _c.value;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(x - 1, 0),
              end: Alignment(x + 1, 0),
              colors: [
                context.latarNada(const Color(0xFFF6EBDD)),
                context.latarNada(const Color(0xFFFFF8EF)),
                context.latarNada(const Color(0xFFF6EBDD)),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Satu baris kartu skeleton (ikon + 3 garis).
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.warna.permukaan,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.warna.tepi, width: 2),
        boxShadow: [
          BoxShadow(color: context.warna.bayanganKartu, offset: Offset(0, 4)),
        ],
      ),
      child: const Row(
        children: [
          SkeletonBox(width: 56, height: 56, radius: 20),
          Gap(14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(height: 14),
                Gap(10),
                SkeletonBox(width: 120, height: 12),
                Gap(10),
                SkeletonBox(width: 90, height: 24, radius: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Daftar skeleton + keterangan kecil di bawah.
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 3, this.label = 'Memuat...'});
  final int count;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: Column(
        children: [
          for (var i = 0; i < count; i++) ...[
            const SkeletonCard(),
            const Gap(14),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: AppColors.primary,
                ),
              ),
              const Gap(8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: context.warna.teksKedua,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Loading layar penuh: Kiko melompat + titik-titik memantul.
class FullLoading extends StatefulWidget {
  const FullLoading({
    super.key,
    this.title = 'Sebentar ya...',
    this.subtitle = 'Sedang menyiapkan semuanya.',
  });
  final String title;
  final String subtitle;

  @override
  State<FullLoading> createState() => _FullLoadingState();
}

class _FullLoadingState extends State<FullLoading>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _c,
              builder: (context, child) {
                final dy = -10 * (0.5 - (_c.value - 0.5).abs()) * 2;
                return Transform.translate(offset: Offset(0, dy), child: child);
              },
              child: const KikoView(
                  mood: KikoMood.semangat, size: 112, animate: false),
            ),
            const Gap(16),
            Text(
              widget.title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const Gap(4),
            Text(
              widget.subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: context.warna.teksKedua,
              ),
            ),
            const Gap(20),
            AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                return SizedBox(
                  height: 30,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < 3; i++) ...[
                        if (i > 0) const Gap(10),
                        _bounceDot(i),
                      ],
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _bounceDot(int i) {
    final t = ((_c.value - i * 0.15) % 1.0 + 1.0) % 1.0;
    final up = t < 0.5 ? (0.5 - (t - 0.25).abs() * 2).clamp(0.0, 0.5) * 2 : 0.0;
    return Transform.translate(
      offset: Offset(0, -14 * up),
      child: Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: i == 1 ? const Color(0xFFFFC107) : AppColors.primary,
        ),
      ),
    );
  }
}

/// Kartu error ramah: offline (Kiko sedih) atau server (Kiko terkejut).
class ErrorState extends StatefulWidget {
  const ErrorState({
    super.key,
    required this.onRetry,
    this.offline = false,
    this.title,
    this.message,
  });

  final Future<void> Function() onRetry;
  final bool offline;
  final String? title;
  final String? message;

  /// Bangun otomatis dari objek error.
  factory ErrorState.from(
    Object error, {
    Key? key,
    required Future<void> Function() onRetry,
    String? title,
  }) {
    return ErrorState(
      key: key,
      onRetry: onRetry,
      offline: isNetworkError(error),
      title: title,
    );
  }

  @override
  State<ErrorState> createState() => _ErrorStateState();
}

class _ErrorStateState extends State<ErrorState> {
  bool _busy = false;
  int _tries = 0;

  Future<void> _retry() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.onRetry();
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _tries++;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final off = widget.offline;
    final title = widget.title ??
        (off ? 'Yah, koneksimu terputus' : 'Gagal memuat data');
    final message = widget.message ??
        (off
            ? 'Server tidak bisa dijangkau. Periksa Wi-Fi atau kuota datamu, lalu coba lagi.'
            : 'Server sedang tidak merespons. Ini bukan salahmu, coba lagi sebentar lagi.');
    final red = context.tepiNada(const Color(0xFFFCA5A5));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      decoration: BoxDecoration(
        color: context.warna.permukaan,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: off ? context.warna.tepi : red, width: 2),
        boxShadow: [
          BoxShadow(
            color: off ? context.warna.bayanganKartu : red,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          KikoView(
            mood: off ? KikoMood.sedih : KikoMood.terkejut,
            size: off ? 104 : 88,
          ),
          const Gap(12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const Gap(6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              fontWeight: FontWeight.w600,
              color: context.warna.teksKedua,
            ),
          ),
          const Gap(16),
          Button3D(
            label: _busy ? 'Mencoba lagi...' : 'Coba Lagi',
            icon: _busy ? null : Icons.refresh_rounded,
            height: 52,
            onPressed: _busy ? null : _retry,
          ),
          if (_tries > 0 && !_busy) ...[
            const Gap(10),
            Text(
              'Percobaan ke-$_tries belum berhasil.',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: context.warna.teksKedua,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
