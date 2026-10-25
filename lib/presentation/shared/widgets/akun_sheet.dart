import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/kata_sandi.dart';
import 'app_icon.dart';
import 'kuisin_text_field.dart';
import 'ui_states.dart';
import '../../../core/theme/mode_tema.dart';
import '../../../core/theme/warna_kuisin.dart';

/// Panel "Akun" untuk siswa dan guru: nama & email, ubah nama, ganti kata
/// sandi, dan keluar. [onNamaBerubah] dipanggil setelah nama tersimpan agar
/// dashboard memuat ulang profil.
Future<void> tampilkanAkun(
  BuildContext context, {
  required String nama,
  required VoidCallback onKeluar,
  required Future<void> Function() onNamaBerubah,
}) {
  final email = Supabase.instance.client.auth.currentUser?.email ?? '';
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: context.warna.latar,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetCtx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: context.warna.aksenLembut,
                  child: Text(
                    nama.isNotEmpty ? nama.characters.first.toUpperCase() : '?',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const Gap(12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: context.warna.teksKedua),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Gap(18),
            _Pilihan(
              ikon: Icons.badge_outlined,
              judul: 'Ubah Nama',
              onTap: () async {
                Navigator.pop(sheetCtx);
                final berhasil = await _ubahNama(context, nama);
                if (berhasil) await onNamaBerubah();
              },
            ),
            const Gap(8),
            _Pilihan(
              ikon: Icons.lock_reset_rounded,
              judul: 'Ganti Kata Sandi',
              onTap: () {
                Navigator.pop(sheetCtx);
                _gantiSandi(context, email);
              },
            ),
            if (temaGelapSiap) ...[
              const Gap(8),
              _Pilihan(
                ikon: Icons.dark_mode_outlined,
                judul: 'Tampilan',
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _pilihTampilan(context);
                },
              ),
            ],
            const Gap(8),
            _Pilihan(
              ikon: Icons.logout_rounded,
              judul: 'Keluar',
              bahaya: true,
              onTap: () {
                Navigator.pop(sheetCtx);
                onKeluar();
              },
            ),
          ],
        ),
      ),
    ),
  );
}

/// Terang / Gelap / Ikuti sistem; pilihan tersimpan di HP.
Future<void> _pilihTampilan(BuildContext context) {
  final container = ProviderScope.containerOf(context, listen: false);
  const pilihan = [
    (ThemeMode.light, Icons.light_mode_outlined, 'Terang'),
    (ThemeMode.dark, Icons.dark_mode_outlined, 'Gelap'),
    (ThemeMode.system, Icons.brightness_auto_outlined, 'Ikuti sistem HP'),
  ];
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetCtx) => Consumer(
      builder: (ctx, ref, _) {
        final aktif = ref.watch(modeTemaProvider);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Tampilan',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const Gap(12),
                for (final (mode, ikon, label) in pilihan) ...[
                  _Pilihan(
                    ikon: ikon,
                    judul: label,
                    terpilih: mode == aktif,
                    onTap: () => container.read(modeTemaProvider.notifier).atur(mode),
                  ),
                  const Gap(8),
                ],
              ],
            ),
          ),
        );
      },
    ),
  );
}

class _Pilihan extends StatelessWidget {
  const _Pilihan({
    required this.ikon,
    required this.judul,
    required this.onTap,
    this.bahaya = false,
    this.terpilih,
  });

  final IconData ikon;
  final String judul;
  final VoidCallback onTap;
  final bool bahaya;

  /// Untuk daftar pilihan (mis. Tampilan): null = baris menu biasa.
  final bool? terpilih;

  @override
  Widget build(BuildContext context) {
    final warna = bahaya ? AppColors.error : context.warna.teks;
    return Material(
      color: context.warna.permukaan,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: terpilih == true ? AppColors.primary : context.warna.tepi,
          width: 2,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              AppIcon(ikon, size: 22, color: bahaya ? AppColors.error : AppColors.primary),
              const Gap(12),
              Expanded(
                child: Text(
                  judul,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: warna),
                ),
              ),
              if (terpilih == true)
                const AppIcon(Icons.check_circle_rounded, color: AppColors.primary)
              else if (terpilih == null && !bahaya)
                AppIcon(Icons.chevron_right_rounded, color: context.warna.teksKedua),
            ],
          ),
        ),
      ),
    );
  }
}

/// True bila nama berhasil disimpan.
Future<bool> _ubahNama(BuildContext context, String namaLama) async {
  final ctrl = TextEditingController(text: namaLama);
  final formKey = GlobalKey<FormState>();
  var sibuk = false;
  String? galat;

  final hasil = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialog) {
        Future<void> simpan() async {
          if (!formKey.currentState!.validate()) return;
          setDialog(() {
            sibuk = true;
            galat = null;
          });
          final nama = ctrl.text.trim().replaceAll(RegExp(r'\s+'), ' ');
          try {
            final client = Supabase.instance.client;
            await client
                .from('profiles')
                .update({'full_name': nama})
                .eq('id', client.auth.currentUser!.id);
            // Ikut disimpan di metadata akun sebagai cadangan nama.
            await client.auth.updateUser(UserAttributes(data: {'full_name': nama}));
            if (ctx.mounted) Navigator.pop(ctx, true);
          } catch (e) {
            setDialog(() {
              sibuk = false;
              galat = pesanGalat(e, 'Gagal menyimpan nama. Coba lagi.');
            });
          }
        }

        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('Ubah Nama'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                KuisinTextField(
                  controller: ctrl,
                  label: AppStrings.fullName,
                  prefixIcon: Icons.person_outline,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => simpan(),
                  validator: (v) {
                    final t = (v ?? '').trim();
                    if (t.isEmpty) return AppStrings.errorRequired;
                    if (t.length < 2) return 'Nama terlalu pendek';
                    if (t.length > 60) return 'Nama maksimal 60 karakter';
                    return null;
                  },
                ),
                if (galat != null) ...[
                  const Gap(10),
                  Text(galat!, style: const TextStyle(fontSize: 12, color: AppColors.error)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: sibuk ? null : () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: sibuk ? null : simpan,
              child: sibuk
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.white),
                    )
                  : const Text('Simpan'),
            ),
          ],
        );
      },
    ),
  );

  ctrl.dispose();
  if (hasil == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Nama berhasil diubah.'), backgroundColor: AppColors.success),
    );
  }
  return hasil == true;
}

Future<void> _gantiSandi(BuildContext context, String email) async {
  final lamaCtrl = TextEditingController();
  final baruCtrl = TextEditingController();
  final ulangCtrl = TextEditingController();
  final formKey = GlobalKey<FormState>();
  var sibuk = false;
  var sembunyi = true;
  String? galat;

  final berhasil = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialog) {
        Future<void> simpan() async {
          if (!formKey.currentState!.validate()) return;
          setDialog(() {
            sibuk = true;
            galat = null;
          });
          final auth = Supabase.instance.client.auth;
          try {
            // Pastikan yang mengganti sandi memang pemilik akun, bukan orang
            // lain yang sedang memegang HP yang masih login.
            try {
              await auth.signInWithPassword(email: email, password: lamaCtrl.text);
            } on AuthException {
              setDialog(() {
                sibuk = false;
                galat = 'Kata sandi saat ini salah.';
              });
              return;
            }
            await auth.updateUser(UserAttributes(password: baruCtrl.text));
            if (ctx.mounted) Navigator.pop(ctx, true);
          } on AuthException catch (e) {
            setDialog(() {
              sibuk = false;
              galat = e.message.contains('different from the old')
                  ? 'Kata sandi baru harus berbeda dari yang lama.'
                  : 'Kata sandi terlalu lemah. Gunakan minimal 8 karakter berisi huruf kecil, huruf besar, dan angka.';
            });
          } catch (e) {
            setDialog(() {
              sibuk = false;
              galat = pesanGalat(e, 'Gagal mengganti kata sandi. Coba lagi.');
            });
          }
        }

        Widget mata() => IconButton(
              icon: AppIcon(
                sembunyi ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                color: context.warna.teksKedua,
              ),
              onPressed: () => setDialog(() => sembunyi = !sembunyi),
            );

        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('Ganti Kata Sandi'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  KuisinTextField(
                    controller: lamaCtrl,
                    label: 'Kata Sandi Saat Ini',
                    obscureText: sembunyi,
                    prefixIcon: Icons.lock_outline,
                    suffixIcon: mata(),
                    textInputAction: TextInputAction.next,
                    validator: (v) =>
                        (v == null || v.isEmpty) ? AppStrings.errorRequired : null,
                  ),
                  const Gap(14),
                  KuisinTextField(
                    controller: baruCtrl,
                    label: 'Kata Sandi Baru',
                    hint: 'Min. 8 karakter, huruf besar, kecil & angka',
                    obscureText: sembunyi,
                    prefixIcon: Icons.lock_reset_outlined,
                    textInputAction: TextInputAction.next,
                    validator: validasiKataSandi,
                  ),
                  const Gap(14),
                  KuisinTextField(
                    controller: ulangCtrl,
                    label: AppStrings.confirmPassword,
                    obscureText: sembunyi,
                    prefixIcon: Icons.lock_reset_outlined,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => simpan(),
                    validator: (v) {
                      if (v == null || v.isEmpty) return AppStrings.errorRequired;
                      if (v != baruCtrl.text) return AppStrings.errorPasswordMismatch;
                      return null;
                    },
                  ),
                  if (galat != null) ...[
                    const Gap(10),
                    Text(galat!, style: const TextStyle(fontSize: 12, color: AppColors.error)),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: sibuk ? null : () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: sibuk ? null : simpan,
              child: sibuk
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.white),
                    )
                  : const Text('Simpan'),
            ),
          ],
        );
      },
    ),
  );

  lamaCtrl.dispose();
  baruCtrl.dispose();
  ulangCtrl.dispose();
  if (berhasil == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Kata sandi berhasil diganti.'),
        backgroundColor: AppColors.success,
      ),
    );
  }
}
