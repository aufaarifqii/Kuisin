import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import '../../../core/constants/app_colors.dart';
import '../../../domain/entities/quiz.dart';
import '../../shared/widgets/button_3d.dart';
import '../../shared/widgets/kiko_view.dart';
import '../../shared/widgets/puffy_card.dart';
import '../../shared/widgets/app_icon.dart';
import '../../../core/theme/warna_kuisin.dart';

/// Layar konfirmasi sebelum mulai kuis.
/// Menutup dengan `true` bila siswa menekan tombol mulai.
class QuizConfirmScreen extends StatefulWidget {
  const QuizConfirmScreen({super.key, required this.quiz});

  final Quiz quiz;

  @override
  State<QuizConfirmScreen> createState() => _QuizConfirmScreenState();
}

class _QuizConfirmScreenState extends State<QuizConfirmScreen> {
  bool _agreed = false;

  @override
  Widget build(BuildContext context) {
    final quiz = widget.quiz;
    final top = MediaQuery.viewPaddingOf(context).top;
    final hasDesc = quiz.description != null && quiz.description!.isNotEmpty;

    return Scaffold(
      backgroundColor: context.warna.latar,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // Hero + stat menimpa tepi hero
                  SizedBox(
                    height: 200 + top + 40,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          left: 0,
                          right: 0,
                          top: 0,
                          height: 200 + top,
                          child: Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFFFF8A1F), Color(0xFFFF5500)],
                              ),
                              borderRadius: BorderRadius.vertical(
                                  bottom: Radius.circular(36)),
                            ),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Positioned(
                                  right: -60,
                                  top: -70,
                                  child: Container(
                                    width: 190,
                                    height: 190,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Color(0x1FFFFFFF),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: 4,
                                  top: top + 4,
                                  child: IconButton(
                                    tooltip: 'Kembali',
                                    icon: const AppIcon(Icons.arrow_back_rounded,
                                        color: Colors.white),
                                    onPressed: () => Navigator.maybePop(context),
                                  ),
                                ),
                                Positioned(
                                  left: 24,
                                  top: top + 62,
                                  width: 220,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Siap mengerjakan?',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const Gap(2),
                                      Text(
                                        quiz.title,
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.w800,
                                          height: 1.25,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Positioned(
                                  right: 10,
                                  top: 52,
                                  child: KikoView(
                                      mood: KikoMood.semangat, size: 112),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 20,
                          right: 20,
                          top: 200 + top - 34,
                          child: PuffyCard(
                            radius: 24,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: IntrinsicHeight(
                            child: Row(
                            children: [
                              _stat('${quiz.questionCount}', 'Soal',
                                  context.warna.aksenLembut,
                                  context.warna.tepiAksen,
                                  context.tepiNada(const Color(0xFFFFC79B)),
                                  context.teksNada(const Color(0xFF4A1C00))),
                              VerticalDivider(
                                  width: 1.5,
                                  thickness: 1.5,
                                  color: context.warna.tepi),
                              _stat(
                                  quiz.hasTimeLimit
                                      ? '${quiz.timeLimitMinutes}'
                                      : '∞',
                                  quiz.hasTimeLimit ? 'Menit' : 'Tanpa batas',
                                  context.latarNada(const Color(0xFFFFF3CD)),
                                  context.tepiNada(const Color(0xFFFFE08A)),
                                  context.tepiNada(const Color(0xFFFFD35A)),
                                  context.teksNada(const Color(0xFF4A3200))),
                              VerticalDivider(
                                  width: 1.5,
                                  thickness: 1.5,
                                  color: context.warna.tepi),
                              _stat('${quiz.maxAttempts}x', 'Maks. coba',
                                  context.latarNada(const Color(0xFFD1FAE5)),
                                  context.tepiNada(const Color(0xFFA7F0CC)),
                                  context.tepiNada(const Color(0xFF86E6B8)),
                                  context.teksNada(const Color(0xFF065F46))),
                            ],
                          ),
                          ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (hasDesc) ...[
                          PuffyCard(
                            radius: 26,
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _label('Tentang kuis'),
                                const Gap(8),
                                Text(
                                  quiz.description!,
                                  style: TextStyle(
                                    fontSize: 14,
                                    height: 1.5,
                                    color: context.warna.teksKedua,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Gap(16),
                        ],
                        PuffyCard(
                          radius: 26,
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label('Aturan selama ujian'),
                              const Gap(14),
                              if (quiz.hasTimeLimit) ...[
                                _rule(Icons.timer_outlined,
                                    'Waktu mulai berjalan begitu kamu menekan tombol mulai dan tidak bisa dijeda.'),
                                const Gap(14),
                              ],
                              _rule(Icons.exit_to_app_rounded,
                                  'Jangan keluar dari aplikasi. Setiap keluar dicatat, dan pelanggaran berulang bisa membatalkan ujian.'),
                              const Gap(14),
                              _rule(Icons.save_alt_rounded,
                                  'Jawabanmu tersimpan otomatis selama kamu mengerjakan.'),
                            ],
                          ),
                        ),
                        const Gap(16),

                        // Persetujuan
                        GestureDetector(
                          onTap: () => setState(() => _agreed = !_agreed),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: _agreed
                                  ? context.warna.suksesLembut
                                  : context.warna.permukaan,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: _agreed
                                    ? context.tepiNada(const Color(0xFFA7F0CC))
                                    : context.warna.tepi,
                                width: 2,
                              ),
                            ),
                            child: Row(
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 150),
                                  width: 26,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    color: _agreed
                                        ? AppColors.success
                                        : context.warna.permukaan,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: _agreed
                                          ? AppColors.success
                                          : context.tepiNada(const Color(0xFFD9C9BA)),
                                      width: 2,
                                    ),
                                  ),
                                  child: _agreed
                                      ? const AppIcon(Icons.check_rounded,
                                          size: 18, color: Colors.white)
                                      : null,
                                ),
                                const Gap(12),
                                const Expanded(
                                  child: Text(
                                    'Saya sudah membaca aturan dan siap mengerjakan dengan jujur.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          Container(
            padding: EdgeInsets.fromLTRB(
                20, 14, 20, 14 + MediaQuery.of(context).padding.bottom),
            decoration: BoxDecoration(
              color: context.warna.latar,
              border: Border(
                  top: BorderSide(color: context.warna.tepi, width: 2)),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Button3D(
                    label: 'Batal',
                    height: 56,
                    color: context.warna.permukaan,
                    shadowColor: context.warna.bayanganKartu,
                    textColor: context.warna.teks,
                    onPressed: () => Navigator.pop(context, false),
                  ),
                ),
                const Gap(12),
                Expanded(
                  flex: 3,
                  child: Button3D(
                    label: 'Mulai Kuis',
                    icon: Icons.play_arrow_rounded,
                    height: 56,
                    onPressed:
                        _agreed ? () => Navigator.pop(context, true) : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(String text) => Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: context.warna.teksKedua,
        ),
      );

  Widget _rule(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: context.warna.aksenLembut,
            borderRadius: BorderRadius.circular(12),
          ),
          child: AppIcon(icon, size: 20, color: context.warna.aksenTeks),
        ),
        const Gap(12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              height: 1.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _stat(String value, String label, Color bg, Color border,
      Color shadow, Color fg) {
    // Aturan visual v3.1: angka di kartu putih bersekat, tanpa kotak warna.
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          children: [
            Text(value,
                style: const TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w800, height: 1.2)),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.warna.teksKedua)),
          ],
        ),
      ),
    );
  }
}
