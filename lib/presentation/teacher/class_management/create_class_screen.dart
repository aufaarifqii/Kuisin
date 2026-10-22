import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/periode.dart';
import '../../shared/widgets/button_3d.dart';
import '../../shared/widgets/kiko_view.dart';
import '../../shared/widgets/kuisin_text_field.dart';
import 'class_providers.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/icon_picker.dart';
import 'periode_picker.dart';
import '../../shared/widgets/ui_states.dart';
import '../../../core/theme/warna_kuisin.dart';

class CreateClassScreen extends ConsumerStatefulWidget {
  const CreateClassScreen({super.key});

  @override
  ConsumerState<CreateClassScreen> createState() => _CreateClassScreenState();
}

class _CreateClassScreenState extends ConsumerState<CreateClassScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  bool _isLoading = false;
  String? _icon;
  // Otomatis sesuai tanggal: Juli–Desember ganjil, Januari–Juni genap.
  Periode _periode = Periode.sekarang;

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final newClass =
          await ref.read(classControllerProvider.notifier).createClass(
                name: _nameController.text.trim(),
                description: _descController.text.trim().isEmpty
                    ? null
                    : _descController.text.trim(),
                icon: _icon,
                tahunAjaran: _periode.tahunAjaran,
                semester: _periode.semester,
              );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Kelas "${newClass?.name}" berhasil dibuat dengan Kode: ${newClass?.joinCode}',
            ),
          ),
        );
        context.pop();
      }
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(pesanGalat(err, 'Gagal membuat kelas.')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.warna.latar,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              12,
              MediaQuery.viewPaddingOf(context).top + 8,
              20,
              20,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFF8A1F), Color(0xFFFF5500)],
              ),
              borderRadius:
                  BorderRadius.vertical(bottom: Radius.circular(32)),
            ),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Kembali',
                  icon: const AppIcon(Icons.arrow_back_rounded,
                      color: Colors.white),
                  onPressed: () => context.pop(),
                ),
                const Expanded(
                  child: Text(
                    'Buat Kelas Baru',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
                const KikoView(mood: KikoMood.semangat, size: 64),
              ],
            ),
          ),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text(
                    'Informasi Kelas',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                  const Gap(4),
                  Text(
                    'Kode kelas akan dibuat otomatis agar siswa dapat bergabung.',
                    style: TextStyle(
                      fontSize: 13,
                      color: context.warna.teksKedua,
                    ),
                  ),
                  const Gap(20),
                  KuisinTextField(
                    controller: _nameController,
                    label: 'Nama Kelas',
                    hint: 'Contoh: Kelas X IPA 1',
                    prefixIcon: Icons.school_rounded,
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Nama kelas wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const Gap(16),
                  KuisinTextField(
                    controller: _descController,
                    label: 'Deskripsi Kelas (Opsional)',
                    hint: 'Contoh: Kelas unggulan IPA',
                    prefixIcon: Icons.notes_rounded,
                    maxLines: 3,
                  ),
                  const Gap(16),
                  PeriodePicker(
                    value: _periode,
                    onChanged: (p) => setState(() => _periode = p),
                  ),
                  const Gap(16),
                  IconPickerField(
                    value: _icon,
                    fallback: 'users',
                    title: 'Ikon Kelas',
                    label: 'Ikon kelas',
                    onChanged: (k) => setState(() => _icon = k),
                  ),
                ],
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
              label: _isLoading ? 'Menyimpan...' : 'Buat Kelas',
              icon: Icons.check_circle_rounded,
              onPressed: _isLoading ? null : _submit,
            ),
          ),
        ],
      ),
    );
  }
}
