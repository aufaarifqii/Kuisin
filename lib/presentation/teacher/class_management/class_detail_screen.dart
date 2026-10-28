import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:gap/gap.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_colors.dart';
import '../../../domain/entities/class_room.dart';
import '../../../domain/entities/class_teacher.dart';
import '../../../domain/entities/subject.dart';
import '../../../domain/entities/user_profile.dart';
import '../../shared/widgets/button_3d.dart';
import '../../shared/widgets/kiko_view.dart';
import '../../shared/widgets/kuisin_text_field.dart';
import '../../shared/widgets/puffy_card.dart';
import 'class_providers.dart';
import 'teacher_class_list_screen.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/icon_picker.dart';
import '../../../core/constants/kuisin_icons.dart';
import '../../shared/widgets/ui_states.dart';
import '../../../core/theme/warna_kuisin.dart';

class _Tone {
  const _Tone(this.card, this.border, this.shadow, this.fg);
  final Color card;
  final Color border;
  final Color shadow;
  final Color fg;

  /// Versi untuk mode yang aktif (sama persis di mode terang).
  _Tone sesuai(BuildContext context) => _Tone(
        context.latarNada(card),
        context.tepiNada(border),
        context.tepiNada(shadow),
        fg == const Color(0xFFD95200)
            ? context.warna.aksenTeks
            : context.teksNada(fg),
      );
}

// pindah_warna: lewati
const _tones = [
  _Tone(Color(0xFFFFEBDC), Color(0xFFFFD2AE), Color(0xFFFFC79B),
      Color(0xFFD95200)),
  _Tone(Color(0xFFFFF3CD), Color(0xFFFFE08A), Color(0xFFFFD35A),
      Color(0xFFB45309)),
  _Tone(Color(0xFFD1FAE5), Color(0xFFA7F0CC), Color(0xFF86E6B8),
      Color(0xFF065F46)),
  _Tone(Color(0xFFFEE2E2), Color(0xFFFBC2C2), Color(0xFFF8A9A9),
      Color(0xFF991B1B)),
];
// pindah_warna: selesai

class ClassDetailScreen extends ConsumerWidget {
  const ClassDetailScreen({super.key, required this.classId});
  final String classId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    final classAsync = ref.watch(classDetailProvider(classId));
    final studentsAsync = ref.watch(classStudentsProvider(classId));
    final teachersAsync = ref.watch(classTeachersProvider(classId));
    final subjectsAsync = ref.watch(classSubjectsProvider(classId));

    return classAsync.when(
      data: (classRoom) {
        final isWaliKelas = classRoom.teacherId == currentUserId;
        final teachers = teachersAsync.value ?? [];
        final myTeacherRecord =
            teachers.where((t) => t.teacherId == currentUserId).firstOrNull;
        final canManageStudents =
            isWaliKelas || (myTeacherRecord?.canManageStudents == true);

        return DefaultTabController(
          length: 3,
          child: Scaffold(
            backgroundColor: context.warna.latar,
            floatingActionButton: Builder(
              builder: (ctx) {
                final tc = DefaultTabController.of(ctx);
                return AnimatedBuilder(
                  animation: tc,
                  builder: (_, __) => AnimatedScale(
                    scale: tc.index == 0 ? 1 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: SizedBox(
                      width: 210,
                      child: Button3D(
                        label: 'Buat Mapel Baru',
                        icon: Icons.add_rounded,
                        radius: 999,
                        onPressed: tc.index == 0
                            ? () => _showCreateSubjectDialog(
                                context, ref, classId)
                            : null,
                      ),
                    ),
                  ),
                );
              },
            ),
            body: Column(
              children: [
                _DetailHero(
                  classRoom: classRoom,
                  isWaliKelas: isWaliKelas,
                  onBack: () => Navigator.maybePop(context),
                  onEdit: () => showEditClassDialog(context, ref, classRoom),
                  onRefresh: () {
                    ref.invalidate(classDetailProvider(classId));
                    ref.invalidate(classStudentsProvider(classId));
                    ref.invalidate(classTeachersProvider(classId));
                    ref.invalidate(classSubjectsProvider(classId));
                  },
                ),

                // Tab pill (menumpuk ke hero)
                Transform.translate(
                  offset: const Offset(0, -24),
                  child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: context.warna.permukaan,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                          color: context.warna.tepi, width: 2),
                      boxShadow: [
                        BoxShadow(
                            color: context.warna.bayanganKartu, offset: Offset(0, 4)),
                      ],
                    ),
                    child: TabBar(
                      dividerColor: Colors.transparent,
                      indicatorSize: TabBarIndicatorSize.tab,
                      indicator: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: const [
                          BoxShadow(
                              color: Color(0xFFC24A00), offset: Offset(0, 3)),
                        ],
                      ),
                      labelColor: Colors.white,
                      unselectedLabelColor: context.warna.teksKedua,
                      labelStyle: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w800),
                      unselectedLabelStyle: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w800),
                      tabs: const [
                        Tab(height: 40, text: 'Mapel'),
                        Tab(height: 40, text: 'Siswa'),
                        Tab(height: 40, text: 'Guru'),
                      ],
                    ),
                  ),
                ),
                ),

                if (!isWaliKelas)
                  Transform.translate(
                    offset: const Offset(0, -10),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                      child: _MapelCodeRow(code: classRoom.joinCode, name: classRoom.name),
                    ),
                  ),
                Expanded(
                  child: Transform.translate(
                    offset: const Offset(0, -14),
                    child: TabBarView(
                    children: [
                      _SubjectsTab(
                        classId: classId,
                        isWaliKelas: isWaliKelas,
                        currentUserId: currentUserId,
                        subjectsAsync: subjectsAsync,
                      ),
                      _StudentsTab(
                        classId: classId,
                        className: classRoom.name,
                        joinCode: classRoom.joinCode,
                        canManageStudents: canManageStudents,
                        studentsAsync: studentsAsync,
                      ),
                      _TeachersTab(
                        classId: classId,
                        classRoom: classRoom,
                        isWaliKelas: isWaliKelas,
                        currentUserId: currentUserId,
                        teachersAsync: teachersAsync,
                      ),
                    ],
                  ),
                  ),
                ),

              ],
            ),
          ),
        );
      },
      loading: () => Scaffold(
        backgroundColor: context.warna.latar,
        body: Center(child: KikoView(mood: KikoMood.pikir, size: 104)),
      ),
      error: (err, _) => Scaffold(
        backgroundColor: context.warna.latar,
        appBar: AppBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const KikoView(mood: KikoMood.sedih, size: 104),
                const Gap(12),
                Text(
                  pesanGalat(err, 'Gagal memuat kelas.'),
                  textAlign: TextAlign.center,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailHero extends StatelessWidget {
  const _DetailHero({
    required this.classRoom,
    required this.isWaliKelas,
    required this.onBack,
    required this.onEdit,
    required this.onRefresh,
  });

  final ClassRoom classRoom;
  final bool isWaliKelas;
  final VoidCallback onBack;
  final VoidCallback onEdit;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final desc = (classRoom.description != null &&
            classRoom.description!.trim().isNotEmpty)
        ? classRoom.description!.trim()
        : (isWaliKelas
            ? 'Wali Kelas: ${classRoom.teacherName ?? 'Guru'}'
            : 'Kamu mengajar di kelas ini.');
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      padding: EdgeInsets.fromLTRB(
          16, MediaQuery.viewPaddingOf(context).top + 10, 16, 44),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF8A1F), Color(0xFFFF5500)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _HeroBtn(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Kembali',
                onTap: onBack,
              ),
              const Spacer(),
              PopupMenuButton<String>(
                tooltip: 'Menu kelas',
                onSelected: (v) {
                  if (v == 'edit') onEdit();
                  if (v == 'refresh') onRefresh();
                },
                itemBuilder: (_) => [
                  if (isWaliKelas)
                    const PopupMenuItem(
                        value: 'edit', child: Text('Edit kelas')),
                  const PopupMenuItem(
                      value: 'refresh', child: Text('Segarkan data')),
                ],
                child: const _HeroBtn(icon: Icons.more_horiz_rounded),
              ),
            ],
          ),
          const Gap(4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  classRoom.name,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.2,
                  ),
                ),
                const Gap(2),
                Text(
                  classRoom.periode.label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                Text(
                  desc,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                if (isWaliKelas)
                  ...[
                const Gap(12),
                Row(
                  children: [
                    Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: const Color(0x38FFFFFF),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Kode',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white)),
                          const Gap(8),
                          Text(
                            classRoom.joinCode,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2.8,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Gap(8),
                    Expanded(
                      child: Tekan3D(
                        depth: 4,
                        onTap: () => shareClassCode(
                            context, classRoom.name, classRoom.joinCode),
                        builder: (_, down) => Container(
                          height: 44,
                          decoration: BoxDecoration(
                            color: context.warna.permukaan,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                  color: context.tepiNada(const Color(0xFFFFC79B)),
                                  offset: Offset(0, down ? 0 : 4)),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AppIcon(Icons.share_rounded,
                                  size: 18, color: context.warna.aksenTeks),
                              Gap(6),
                              Text(
                                'Salin & Bagikan',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: context.warna.aksenTeks,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                  ]
                else
                  ...[
                const Gap(14),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: context.warna.permukaan,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text('Guru Mapel',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: context.warna.aksenTeks)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0x38FFFFFF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                          'Wali Kelas: ${classRoom.teacherName ?? 'Guru'}',
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Colors.white)),
                    ),
                  ],
                ),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Salin kode kelas lalu buka menu bagikan bawaan HP.
Future<void> shareClassCode(
    BuildContext context, String className, String code) async {
  await Clipboard.setData(ClipboardData(text: code));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Kode kelas $code disalin!')),
  );
  try {
    await SharePlus.instance.share(
      ShareParams(
        text:
            'Yuk gabung ke kelas "$className" di Kuisin! Masukkan kode kelas: $code',
        subject: 'Kode kelas $className',
      ),
    );
  } catch (_) {
    // Menu bagikan gagal dibuka; kode tetap sudah tersalin.
  }
}

class _MapelCodeRow extends StatelessWidget {
  const _MapelCodeRow({required this.code, required this.name});
  final String code;
  final String name;

  @override
  Widget build(BuildContext context) {
    return PuffyCard(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(
        children: [
          Text('Kode kelas',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: context.warna.teksKedua)),
          const Gap(10),
          Expanded(
            child: Text(code,
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 3)),
          ),
          SizedBox(
            width: 130,
            child: Button3D(
              label: 'Bagikan',
              icon: Icons.share_rounded,
              height: 42,
              fontSize: 13,
              radius: 15,
              onPressed: () => shareClassCode(context, name, code),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroBtn extends StatelessWidget {
  const _HeroBtn({required this.icon, this.onTap, this.tooltip});
  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: const Color(0x38FFFFFF),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Center(child: AppIcon(icon, size: 22, color: Colors.white)),
    );
    if (onTap == null) return box;
    return Tooltip(
      message: tooltip ?? '',
      child: Tekan3D(depth: 0, onTap: onTap, builder: (_, __) => box),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({
    required this.mood,
    required this.title,
    required this.subtitle,
  });
  final KikoMood mood;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            KikoView(mood: mood, size: 104),
            const Gap(14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const Gap(6),
            Text(
              subtitle,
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

Widget _loadingKiko() =>
    const Center(child: KikoView(mood: KikoMood.pikir, size: 100));

Widget _errorBox(String text) => _Empty(
      mood: KikoMood.sedih,
      title: 'Ada masalah',
      subtitle: text,
    );

class _KickButton extends StatelessWidget {
  const _KickButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tekan3D(
      depth: 0,
      onTap: onTap,
      builder: (_, __) => Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.latarNada(const Color(0xFFFEE2E2)),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.tepiNada(const Color(0xFFFBC2C2)), width: 2),
        ),
        child: Text(
          'Keluarkan',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: context.teksNada(const Color(0xFF991B1B)),
          ),
        ),
      ),
    );
  }
}

class _Initial extends StatelessWidget {
  const _Initial({required this.text, required this.tone});
  final String text;
  final _Tone tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: tone.card, shape: BoxShape.circle),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: tone.fg,
        ),
      ),
    );
  }
}

class _TeacherRow extends StatelessWidget {
  const _TeacherRow({
    required this.initial,
    required this.tone,
    required this.name,
    required this.isMe,
    required this.role,
    required this.roleBg,
    required this.roleFg,
    required this.perm,
    this.permToggle,
    this.permValue = false,
    this.onKick,
  });

  final String initial;
  final _Tone tone;
  final String name;
  final bool isMe;
  final String role;
  final Color roleBg;
  final Color roleFg;
  final String perm;
  final ValueChanged<bool>? permToggle;
  final bool permValue;
  final VoidCallback? onKick;

  Widget _chip(String t, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Text(t,
            style: TextStyle(
                fontSize: 11, fontWeight: FontWeight.w800, color: fg)),
      );

  @override
  Widget build(BuildContext context) {
    return PuffyCard(
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Initial(text: initial, tone: tone),
          const Gap(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(name,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w800)),
                    if (isMe)
                      _chip('Anda', context.warna.aksenLembut,
                          context.teksNada(const Color(0xFF4A1C00))),
                  ],
                ),
                const Gap(4),
                _chip(role, roleBg, roleFg),
                const Gap(2),
                Text(perm,
                    style: TextStyle(
                        fontSize: 12, color: context.warna.teksKedua)),
                if (permToggle != null)
                  Row(
                    children: [
                      const Text('Izinkan kelola siswa',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                      const Spacer(),
                      Transform.scale(
                        scale: 0.8,
                        child: Switch(
                          value: permValue,
                          activeTrackColor: AppColors.primary,
                          onChanged: permToggle,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          if (onKick != null) ...[
            const Gap(8),
            _KickButton(onTap: onKick!),
          ],
        ],
      ),
    );
  }
}

class _SubjectsTab extends ConsumerWidget {
  const _SubjectsTab({
    required this.classId,
    required this.isWaliKelas,
    required this.currentUserId,
    required this.subjectsAsync,
  });

  final String classId;
  final bool isWaliKelas;
  final String? currentUserId;
  final AsyncValue<List<Subject>> subjectsAsync;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return subjectsAsync.when(
      data: (subjects) {
        // Wali Kelas melihat seluruh mapel; Guru Mapel hanya mapel miliknya.
        final visibleSubjects = isWaliKelas
            ? subjects
            : subjects.where((s) => s.teacherId == currentUserId).toList();

        if (visibleSubjects.isEmpty) {
          return _Empty(
            mood: KikoMood.semangat,
            title: isWaliKelas
                ? 'Belum ada Mata Pelajaran'
                : 'Belum membuat Mata Pelajaran',
            subtitle: isWaliKelas
                ? 'Buat mata pelajaran untuk mengelompokkan kuis di kelas ini.'
                : 'Tekan "Buat Mapel Baru" di bawah untuk menambahkan mata pelajaran Anda.',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          itemCount: visibleSubjects.length,
          separatorBuilder: (_, __) => const Gap(12),
          itemBuilder: (ctx, i) {
            final subject = visibleSubjects[i];
            final isOwner = subject.teacherId == currentUserId;
            final tone = _tones[i % 3].sesuai(context);

            return PuffyCard(
              color: tone.card,
              borderColor: tone.border,
              shadowColor: tone.shadow,
              radius: 22,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  _SubjectIconButton(
                    iconKey: KuisinIcons.resolve(subject.icon,
                        KuisinIcons.guessFromName(subject.name)),
                    color: tone.fg,
                    // Hanya guru pengampu mapel yang boleh mengganti ikon.
                    onTap: isOwner
                        ? () => _changeSubjectIcon(context, ref, subject)
                        : null,
                  ),
                  const Gap(12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          subject.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Pengampu: ${subject.teacherName ?? (isOwner ? 'Anda' : 'Guru Mapel')}',
                          style: TextStyle(
                            fontSize: 12,
                            color: context.warna.teksKedua,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isOwner || isWaliKelas)
                    IconButton(
                      icon: const AppIcon(Icons.delete_outline_rounded,
                          color: AppColors.error),
                      tooltip: 'Hapus Mapel',
                      onPressed: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (dCtx) => AlertDialog(
                            title: const Text('Hapus Mata Pelajaran?'),
                            content: Text(
                              'Mata pelajaran "${subject.name}" akan dihapus.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dCtx, false),
                                child: const Text('Batal'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(dCtx, true),
                                style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.error),
                                child: const Text('Hapus'),
                              ),
                            ],
                          ),
                        );
                        if (confirm == true) {
                          await ref
                              .read(classControllerProvider.notifier)
                              .deleteSubject(
                                  classId: classId, subjectId: subject.id);
                        }
                      },
                    ),
                ],
              ),
            );
          },
        );
      },
      loading: _loadingKiko,
      error: (err, _) => _errorBox(pesanGalat(err, 'Gagal memuat mata pelajaran.')),
    );
  }
}

Future<void> _changeSubjectIcon(
    BuildContext context, WidgetRef ref, Subject subject) async {
  final picked = await showKuisinIconPicker(
    context,
    current: KuisinIcons.resolve(
        subject.icon, KuisinIcons.guessFromName(subject.name)),
    title: 'Ikon ${subject.name}',
  );
  if (picked == null || picked == subject.icon) return;
  try {
    await ref.read(classControllerProvider.notifier).updateSubjectIcon(
          classId: subject.classId,
          subjectId: subject.id,
          icon: picked,
        );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ikon mapel diperbarui.')),
      );
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(pesanGalat(e, 'Gagal mengganti ikon.')),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }
}

/// Kotak ikon mapel. Bila [onTap] ada, tampil lencana pensil kecil
/// sebagai tanda bisa diketuk untuk mengganti ikon.
class _SubjectIconButton extends StatelessWidget {
  const _SubjectIconButton({
    required this.iconKey,
    required this.color,
    this.onTap,
  });

  final String iconKey;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final box = KuisinIconBox(
      iconKey: iconKey,
      size: 46,
      bg: context.warna.permukaan,
      fg: color,
    );
    if (onTap == null) return box;
    return Tooltip(
      message: 'Ganti ikon mapel',
      child: Tekan3D(
        depth: 0,
        onTap: onTap,
        builder: (_, __) => Stack(
          clipBehavior: Clip.none,
          children: [
            box,
            Positioned(
              right: -4,
              bottom: -4,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: context.warna.permukaan, width: 2),
                ),
                child: const Center(
                  child: AppIcon(Icons.edit_outlined,
                      size: 10, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StudentsTab extends ConsumerWidget {
  const _StudentsTab({
    required this.classId,
    required this.className,
    required this.joinCode,
    required this.canManageStudents,
    required this.studentsAsync,
  });

  final String classId;
  final String className;
  final String joinCode;
  final bool canManageStudents;
  final AsyncValue<List<UserProfile>> studentsAsync;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!canManageStudents) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        children: [
          PuffyCard(
            color: context.latarNada(const Color(0xFFFFF3CD)),
            borderColor: context.tepiNada(const Color(0xFFFFE08A)),
            shadowColor: context.tepiNada(const Color(0xFFFFD35A)),
            radius: 26,
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
            child: Column(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: context.warna.permukaan,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: context.tepiNada(const Color(0xFFFFD35A)), offset: Offset(0, 3)),
                    ],
                  ),
                  child: Center(
                    child: AppIcon(Icons.lock_outline_rounded,
                        size: 26, color: context.teksNada(const Color(0xFFB45309))),
                  ),
                ),
                const Gap(8),
                const Text(
                  'Akses Siswa Dibatasi',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const Gap(4),
                Text(
                  'Wali Kelas belum memberimu izin untuk melihat dan mengelola daftar siswa. Kamu tetap bisa mengelola mata pelajaranmu.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.5,
                    color: context.teksNada(const Color(0xFF4A3200)),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return studentsAsync.when(
      data: (students) {
        if (students.isEmpty) {
          return _Empty(
            mood: KikoMood.semangat,
            title: 'Belum ada siswa bergabung',
            subtitle:
                'Bagikan kode kelas "$joinCode" kepada siswa lewat tombol Salin & Bagikan di atas.',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          itemCount: students.length,
          separatorBuilder: (_, __) => const Gap(10),
          itemBuilder: (ctx, i) {
            final student = students[i];
            return PuffyCard(
              radius: 22,
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  _Initial(
                    text: student.fullName.isNotEmpty
                        ? student.fullName[0].toUpperCase()
                        : 'S',
                    tone: _tones[i % 4].sesuai(context),
                  ),
                  const Gap(12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          student.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Level ${student.xp ~/ 100 + 1} • ${student.xp} XP',
                          style: TextStyle(
                            fontSize: 12,
                            color: context.warna.teksKedua,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _KickButton(
                    onTap: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (dCtx) => AlertDialog(
                          title: const Text('Keluarkan Siswa?'),
                          content: Text(
                              'Keluarkan "${student.fullName}" dari kelas $className?'),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(dCtx, false),
                                child: const Text('Batal')),
                            FilledButton(
                              onPressed: () => Navigator.pop(dCtx, true),
                              style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.error),
                              child: const Text('Keluarkan'),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        await ref
                            .read(classControllerProvider.notifier)
                            .removeStudent(
                                classId: classId, studentId: student.id);
                      }
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
      loading: _loadingKiko,
      error: (err, _) => _errorBox(pesanGalat(err, 'Gagal memuat siswa.')),
    );
  }
}

class _TeachersTab extends ConsumerWidget {
  const _TeachersTab({
    required this.classId,
    required this.classRoom,
    required this.isWaliKelas,
    required this.currentUserId,
    required this.teachersAsync,
  });

  final String classId;
  final ClassRoom classRoom;
  final bool isWaliKelas;
  final String? currentUserId;
  final AsyncValue<List<ClassTeacher>> teachersAsync;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return teachersAsync.when(
      data: (teachers) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          children: [
            // Wali Kelas
            _TeacherRow(
              initial: (classRoom.teacherName ?? 'W').isNotEmpty
                  ? (classRoom.teacherName ?? 'W')[0].toUpperCase()
                  : 'W',
              tone: _tones[0].sesuai(context),
              name: classRoom.teacherName ?? 'Wali Kelas',
              isMe: classRoom.teacherId == currentUserId,
              role: 'Wali Kelas',
              roleBg: context.latarNada(const Color(0xFFFFF3CD)),
              roleFg: context.teksNada(const Color(0xFF4A3200)),
              perm: 'Pemilik kelas · akses penuh',
            ),
            const Gap(10),
            if (teachers.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'Belum ada Guru Mapel lain yang bergabung ke kelas ini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: context.warna.teksKedua,
                      fontSize: 13,
                    ),
                  ),
                ),
              )
            else
              ...teachers.asMap().entries.map((entry) {
                final teacher = entry.value;
                final tone = _tones[(entry.key + 1) % 4].sesuai(context);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _TeacherRow(
                    initial: teacher.teacherName != null &&
                            teacher.teacherName!.isNotEmpty
                        ? teacher.teacherName![0].toUpperCase()
                        : 'G',
                    tone: tone,
                    name: teacher.teacherName ?? 'Guru Mapel',
                    isMe: teacher.teacherId == currentUserId,
                    role: 'Guru Mapel',
                    roleBg: context.warna.aksenLembut,
                    roleFg: context.teksNada(const Color(0xFF4A1C00)),
                    perm: teacher.canManageStudents
                        ? 'Boleh mengelola siswa'
                        : 'Hanya melihat mapel sendiri',
                    permToggle: isWaliKelas
                        ? (val) async {
                            await ref
                                .read(classControllerProvider.notifier)
                                .updateTeacherPermissions(
                                  classId: classId,
                                  teacherId: teacher.teacherId,
                                  canManageStudents: val,
                                );
                          }
                        : null,
                    permValue: teacher.canManageStudents,
                    onKick: isWaliKelas
                        ? () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (dCtx) => AlertDialog(
                                title: const Text('Keluarkan Guru?'),
                                content: Text(
                                    'Keluarkan "${teacher.teacherName}" dari kelas ini?'),
                                actions: [
                                  TextButton(
                                      onPressed: () =>
                                          Navigator.pop(dCtx, false),
                                      child: const Text('Batal')),
                                  FilledButton(
                                    onPressed: () => Navigator.pop(dCtx, true),
                                    style: FilledButton.styleFrom(
                                        backgroundColor: AppColors.error),
                                    child: const Text('Keluarkan'),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true) {
                              await ref
                                  .read(classControllerProvider.notifier)
                                  .removeTeacher(
                                    classId: classId,
                                    teacherId: teacher.teacherId,
                                  );
                            }
                          }
                        : null,
                  ),
                );
              }),
            if (!isWaliKelas)
              Padding(
                padding: EdgeInsets.fromLTRB(6, 4, 6, 0),
                child: Row(
                  children: [
                    AppIcon(Icons.lock_outline_rounded,
                        size: 16, color: context.warna.teksKedua),
                    Gap(8),
                    Expanded(
                      child: Text(
                        'Hanya Wali Kelas yang dapat mengeluarkan guru.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: context.warna.teksKedua,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
      loading: _loadingKiko,
      error: (err, _) => _errorBox(pesanGalat(err, 'Gagal memuat guru.')),
    );
  }
}

void _showCreateSubjectDialog(BuildContext context, WidgetRef ref, String classId) {
  final nameCtrl = TextEditingController();
  final formKey = GlobalKey<FormState>();
  String? icon;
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
              child: const AppIcon(Icons.book_rounded, color: AppColors.primary),
            ),
            const Gap(10),
            const Text('Buat Mapel Baru'),
          ],
        ),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                KuisinTextField(
                  controller: nameCtrl,
                  label: 'Nama Mata Pelajaran',
                  hint: 'Contoh: Biologi, Matematika, B. Indonesia',
                  prefixIcon: Icons.menu_book_rounded,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Nama mapel tidak boleh kosong.';
                    }
                    return null;
                  },
                ),
                const Gap(14),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: nameCtrl,
                  builder: (_, v, __) => IconPickerField(
                    value: icon,
                    fallback: KuisinIcons.guessFromName(v.text),
                    title: 'Ikon Mapel',
                    label: 'Ikon mapel',
                    onChanged: (k) => setDialogState(() => icon = k),
                  ),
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
                          .createSubject(
                            classId: classId,
                            name: nameCtrl.text.trim(),
                            icon: icon,
                          );

                      if (dialogCtx.mounted) {
                        Navigator.pop(dialogCtx);
                      }

                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Mata Pelajaran berhasil dibuat!'),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      }
                    } catch (e) {
                      setDialogState(() {
                        isLoading = false;
                        errorMessage = pesanGalat(e, 'Gagal membuat mapel.');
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
