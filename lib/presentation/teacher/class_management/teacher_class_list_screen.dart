import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/router/app_router.dart';
import '../../../domain/entities/class_room.dart';
import '../../shared/widgets/button_3d.dart';
import '../../shared/widgets/kiko_view.dart';
import '../../shared/widgets/kuisin_text_field.dart';
import '../../shared/widgets/puffy_card.dart';
import '../../shared/widgets/motion.dart';
import '../../shared/widgets/ui_states.dart';
import 'class_detail_screen.dart';
import 'class_providers.dart';
import 'periode_picker.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/icon_picker.dart';
import '../../../core/constants/kuisin_icons.dart';
import '../../../core/theme/warna_kuisin.dart';

class TeacherClassListScreen extends ConsumerWidget {
  const TeacherClassListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final classesAsync = ref.watch(teacherClassesProvider);
    final classes = classesAsync.valueOrNull;
    final totalStudents =
        classes?.fold<int>(0, (sum, c) => sum + c.studentCount) ?? 0;
    final subtitle = classes == null
        ? 'Memuat kelas...'
        : '${classes.length} kelas · $totalStudents siswa';

    return Scaffold(
      backgroundColor: context.warna.latar,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [context.warna.aksenLembut, context.warna.latar],
            stops: [0, 0.3],
          ),
        ),
        child: Column(
        children: [
          _ClassHero(
            subtitle: subtitle,
            onJoin: () => showTeacherJoinClassDialog(context, ref),
            onRefresh: () => ref.invalidate(teacherClassesProvider),
          ),
          Expanded(
            child: classesAsync.when(
              data: (classes) {
                if (classes.isEmpty) {
                  return const _EmptyClasses();
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(teacherClassesProvider);
                    await ref.read(teacherClassesProvider.future);
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
                    itemCount: classes.length,
                    separatorBuilder: (_, __) => const Gap(14),
                    itemBuilder: (ctx, i) => FadeUp(
                      delay: Duration(milliseconds: 60 * i.clamp(0, 6)),
                      child: _ClassCard(classRoom: classes[i], tintIndex: i),
                    ),
                  ),
                );
              },
              loading: () => const SkeletonList(label: 'Memuat kelas...'),
              error: (err, _) => Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: ErrorState.from(
                    err,
                    title: isNetworkError(err) ? null : 'Kelas gagal dimuat',
                    onRetry: () async => ref.invalidate(teacherClassesProvider),
                  ),
                ),
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
              20,
              14,
              20,
              14 + MediaQuery.of(context).padding.bottom,
            ),
            decoration: BoxDecoration(
              color: context.warna.latar,
              border: Border(
                top: BorderSide(color: context.warna.tepi, width: 2),
              ),
            ),
            child: Button3D(
              label: 'Buat Kelas Baru',
              icon: Icons.add_rounded,
              onPressed: () => context.push(AppRoutes.teacherCreateClass),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _ClassHero extends StatelessWidget {
  const _ClassHero({
    required this.subtitle,
    required this.onJoin,
    required this.onRefresh,
  });

  final String subtitle;
  final VoidCallback onJoin;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.viewPaddingOf(context).top;
    return SizedBox(
      height: top + 168,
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
            right: 8,
            bottom: 10,
            child: const Bob(
              child: KikoView(mood: KikoMood.semangat, size: 96),
            ),
          ),
          Positioned(
            right: 4,
            top: top + 2,
            child: IconButton(
              icon: const AppIcon(Icons.refresh_rounded, color: Colors.white),
              tooltip: 'Segarkan',
              onPressed: onRefresh,
            ),
          ),
          Positioned(
            left: 20,
            right: 130,
            top: top + 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Kelas Saya',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    height: 1.2,
                  ),
                ),
                const Gap(2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const Gap(14),
                GestureDetector(
                  onTap: onJoin,
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    decoration: BoxDecoration(
                      color: context.warna.permukaan,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                            color: context.tepiNada(const Color(0xFFFFC79B)), offset: Offset(0, 4)),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIcon(Icons.key_rounded,
                            size: 18, color: context.warna.aksenTeks),
                        Gap(8),
                        Text(
                          'Gabung Kelas Guru',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: context.warna.aksenTeks,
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
    );
  }
}

class _EmptyClasses extends StatelessWidget {
  const _EmptyClasses();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            KikoView(mood: KikoMood.semangat, size: 104),
            Gap(16),
            Text(
              'Belum ada kelas',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            Gap(6),
            Text(
              'Buat kelas untuk mengelompokkan siswa dan membagikan kuis secara terarah.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: context.warna.teksKedua,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tint {
  const _Tint(this.card, this.border, this.shadow, this.icon);
  final Color card;
  final Color border;
  final Color shadow;
  final Color icon;

  /// Versi untuk mode yang aktif (sama persis di mode terang).
  _Tint sesuai(BuildContext context) => _Tint(
        context.latarNada(card),
        context.tepiNada(border),
        context.tepiNada(shadow),
        icon == const Color(0xFFD95200)
            ? context.warna.aksenTeks
            : context.teksNada(icon),
      );
}

// pindah_warna: lewati
const _tints = [
  _Tint(Color(0xFFFFF1E4), Color(0xFFFFD2AE), Color(0xFFFFD9B8),
      Color(0xFFD95200)),
  _Tint(Color(0xFFFFF8DC), Color(0xFFFDE68A), Color(0xFFF6E3A1),
      Color(0xFFB45309)),
  _Tint(Color(0xFFE8FAF1), Color(0xFFA7F3D0), Color(0xFFBFEFD9),
      Color(0xFF065F46)),
];
// pindah_warna: selesai

class _ClassCard extends ConsumerWidget {
  const _ClassCard({required this.classRoom, required this.tintIndex});
  final ClassRoom classRoom;
  final int tintIndex;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('Hapus Kelas?'),
        content: Text(
          'Kelas "${classRoom.name}" akan dihapus permanen beserta daftar anggotanya.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dCtx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(classControllerProvider.notifier).deleteClass(classRoom.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tint = _tints[tintIndex % _tints.length].sesuai(context);
    final me = Supabase.instance.client.auth.currentUser?.id;
    final isOwner = classRoom.teacherId == me;
    final hasDesc = classRoom.description != null &&
        classRoom.description!.trim().isNotEmpty;

    return PuffyCard(
      color: tint.card,
      borderColor: tint.border,
      shadowColor: tint.shadow,
      radius: 26,
      padding: const EdgeInsets.all(14),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ClassDetailScreen(classId: classRoom.id),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              KuisinIconBox(
                iconKey: KuisinIcons.resolve(classRoom.icon, 'users'),
                bg: context.warna.permukaan,
                fg: tint.icon,
              ),
              const Gap(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      classRoom.name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        height: 1.3,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      hasDesc
                          ? classRoom.description!.trim()
                          : 'Wali Kelas: ${classRoom.teacherName ?? 'Guru'}',
                      style: TextStyle(
                        fontSize: 12,
                        color: context.teksNada(const Color(0xFF4A3A30)),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (isOwner)
                PopupMenuButton<String>(
                  tooltip: 'Menu kelas',
                  padding: EdgeInsets.zero,
                  icon: const AppIcon(Icons.more_horiz_rounded, size: 22),
                  onSelected: (v) {
                    if (v == 'edit') showEditClassDialog(context, ref, classRoom);
                    if (v == 'delete') _delete(context, ref);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit kelas')),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text('Hapus kelas',
                          style: TextStyle(color: AppColors.error)),
                    ),
                  ],
                ),
            ],
          ),
          const Gap(10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _chip(
                isOwner ? 'Wali Kelas' : 'Guru Mapel',
                isOwner ? const Color(0xFFFF6B00) : context.latarNada(const Color(0xFFFFF3CD)),
                isOwner ? Colors.white : context.teksNada(const Color(0xFF4A3200)),
              ),
              _chip('${classRoom.studentCount} siswa', context.warna.permukaan,
                  context.teksNada(const Color(0xFF4A1C00))),
              _chip(classRoom.periode.label, context.warna.permukaan,
                  context.teksNada(const Color(0xFF4A1C00))),
            ],
          ),
          const Gap(10),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
            decoration: BoxDecoration(
              color: context.warna.permukaan,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: tint.border, width: 2),
            ),
            child: Row(
              children: [
                Text(
                  'Kode',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.warna.teksKedua,
                  ),
                ),
                const Gap(8),
                Expanded(
                  child: Text(
                    classRoom.joinCode,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2.8,
                    ),
                  ),
                ),
                _CopyButton(code: classRoom.joinCode),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String t, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Text(t,
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w800, color: fg)),
      );
}

class _CopyButton extends StatefulWidget {
  const _CopyButton({required this.code});
  final String code;

  @override
  State<_CopyButton> createState() => _CopyButtonState();
}

class _CopyButtonState extends State<_CopyButton> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        await Clipboard.setData(ClipboardData(text: widget.code));
        if (!mounted) return;
        setState(() => _copied = true);
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) setState(() => _copied = false);
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: _copied ? context.latarNada(const Color(0xFFD1FAE5)) : context.warna.permukaan,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
              color: _copied ? context.tepiNada(const Color(0xFFA7F0CC)) : context.warna.tepi,
              width: 2),
          boxShadow: [
            BoxShadow(color: context.warna.bayanganKartu, offset: Offset(0, 3)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(
              _copied ? Icons.check_rounded : Icons.copy_rounded,
              size: 16,
              color: _copied ? context.teksNada(const Color(0xFF065F46)) : context.warna.teks,
            ),
            const Gap(6),
            Text(
              _copied ? 'Tersalin' : 'Salin',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: _copied ? context.teksNada(const Color(0xFF065F46)) : context.warna.teks,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void showEditClassDialog(
    BuildContext context, WidgetRef ref, ClassRoom classRoom) {
  final nameCtrl = TextEditingController(text: classRoom.name);
  final descCtrl = TextEditingController(text: classRoom.description ?? '');
  final formKey = GlobalKey<FormState>();
  String? icon = classRoom.icon;
  var periode = classRoom.periode;
  bool isLoading = false;
  String? errorMessage;

  showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (dialogCtx, setDialogState) => AlertDialog(
        scrollable: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: context.warna.aksenLembut,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const AppIcon(Icons.edit_rounded, color: AppColors.primary),
            ),
            const Gap(10),
            const Text('Edit Kelas'),
          ],
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              KuisinTextField(
                controller: nameCtrl,
                label: 'Nama Kelas',
                hint: 'Contoh: Matematika 10-A',
                prefixIcon: Icons.school_rounded,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Nama kelas tidak boleh kosong.';
                  }
                  return null;
                },
              ),
              const Gap(14),
              KuisinTextField(
                controller: descCtrl,
                label: 'Deskripsi (Opsional)',
                hint: 'Keterangan tambahan kelas',
                prefixIcon: Icons.description_outlined,
                maxLines: 3,
              ),
              const Gap(14),
              PeriodePicker(
                value: periode,
                onChanged: (p) => setDialogState(() => periode = p),
              ),
              const Gap(14),
              IconPickerField(
                value: icon,
                fallback: 'users',
                title: 'Ikon Kelas',
                label: 'Ikon kelas',
                onChanged: (k) => setDialogState(() => icon = k),
              ),
              if (errorMessage != null) ...[
                const Gap(12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: context.warna.galatLembut,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    errorMessage!,
                    style:
                        const TextStyle(fontSize: 12, color: AppColors.error),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: isLoading
                ? null
                : () async {
                    if (!formKey.currentState!.validate()) return;
                    setDialogState(() {
                      isLoading = true;
                      errorMessage = null;
                    });

                    try {
                      await ref
                          .read(classControllerProvider.notifier)
                          .updateClass(
                            classId: classRoom.id,
                            name: nameCtrl.text.trim(),
                            description: descCtrl.text.trim(),
                            icon: icon,
                            tahunAjaran: periode.tahunAjaran,
                            semester: periode.semester,
                          );

                      if (dialogCtx.mounted) {
                        Navigator.pop(dialogCtx);
                      }

                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Kelas berhasil diperbarui!'),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      }
                    } catch (e) {
                      setDialogState(() {
                        isLoading = false;
                        errorMessage = pesanGalat(e, 'Gagal memperbarui kelas.');
                      });
                    }
                  },
            child: isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.white,
                    ),
                  )
                : const Text('Simpan'),
          ),
        ],
      ),
    ),
  );
}

void showTeacherJoinClassDialog(BuildContext context, WidgetRef ref) {
  final codeController = TextEditingController();
  final formKey = GlobalKey<FormState>();
  bool isLoading = false;
  String? errorMessage;

  showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (dialogCtx, setDialogState) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: context.warna.aksenLembut,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const AppIcon(Icons.school_rounded, color: AppColors.primary),
            ),
            const Gap(10),
            const Text('Gabung Kelas Guru'),
          ],
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Masukkan kode kelas 6 karakter yang dibuat oleh Wali Kelas.',
                style: TextStyle(fontSize: 13, color: context.warna.teksKedua),
              ),
              const Gap(16),
              KuisinTextField(
                controller: codeController,
                label: 'Kode Kelas',
                hint: 'Contoh: X1Y2Z3',
                prefixIcon: Icons.key_rounded,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Kode kelas tidak boleh kosong.';
                  }
                  if (v.trim().length < 6) {
                    return 'Kode kelas minimal 6 karakter.';
                  }
                  return null;
                },
              ),
              if (errorMessage != null) ...[
                const Gap(12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: context.warna.galatLembut,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    errorMessage!,
                    style: const TextStyle(fontSize: 12, color: AppColors.error),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: isLoading
                ? null
                : () async {
                    if (!formKey.currentState!.validate()) return;
                    final code = codeController.text.trim();

                    setDialogState(() {
                      isLoading = true;
                      errorMessage = null;
                    });

                    try {
                      await ref
                          .read(classControllerProvider.notifier)
                          .joinClassAsTeacher(code);

                      if (dialogCtx.mounted) {
                        Navigator.pop(dialogCtx);
                      }

                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Berhasil bergabung ke kelas sebagai Guru Mata Pelajaran!',
                            ),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      }
                    } catch (e) {
                      setDialogState(() {
                        isLoading = false;
                        errorMessage = e.toString().replaceFirst('Exception: ', '');
                      });
                    }
                  },
            child: isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.white,
                    ),
                  )
                : const Text('Gabung'),
          ),
        ],
      ),
    ),
  );
}
