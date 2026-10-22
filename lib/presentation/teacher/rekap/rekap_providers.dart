import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/datasources/rekap_remote_datasource.dart';
import '../../../domain/entities/class_room.dart';
import '../../../domain/entities/rekap_kelas.dart';
import '../../../domain/entities/rekap_mapel.dart';
import '../class_management/class_providers.dart';

final rekapRemoteDataSourceProvider = Provider<RekapRemoteDataSource>((ref) {
  return RekapRemoteDataSourceImpl(Supabase.instance.client);
});

// ── Guru mapel ────────────────────────────────────────────────

/// Rekap yang sudah tersimpan untuk satu mapel (tanpa menghitung ulang).
final rekapMapelProvider =
    FutureProvider.autoDispose.family<RekapMapel?, String>((ref, subjectId) {
  final source = ref.watch(rekapRemoteDataSourceProvider);
  return source.getRekapMapel(subjectId);
});

/// Aksi guru mapel: hitung rekap dan kirim ke wali kelas.
class RekapMapelController extends StateNotifier<AsyncValue<RekapMapel?>> {
  RekapMapelController(this._source, this._ref)
      : super(const AsyncValue.data(null));

  final RekapRemoteDataSource _source;
  final Ref _ref;

  Future<void> generate(String subjectId) async {
    state = const AsyncValue.loading();
    try {
      final hasil = await _source.generateRekapMapel(subjectId);
      state = AsyncValue.data(hasil);
      _ref.invalidate(rekapMapelProvider(subjectId));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Mengembalikan true jika pengiriman berhasil.
  Future<bool> kirim(String subjectId, String rekapId) async {
    final sebelumnya = state.valueOrNull;
    state = const AsyncValue.loading();
    try {
      await _source.kirimRekapMapel(rekapId);
      // Status terkunci di server; cerminkan juga di layar.
      state = AsyncValue.data(
        sebelumnya == null
            ? null
            : RekapMapel(
                rekapId: sebelumnya.rekapId,
                subjectId: sebelumnya.subjectId,
                status: RekapStatus.dikirim,
                subjectName: sebelumnya.subjectName,
                classId: sebelumnya.classId,
                className: sebelumnya.className,
                tahunAjaran: sebelumnya.tahunAjaran,
                semester: sebelumnya.semester,
                dikirimPada: DateTime.now(),
                kolom: sebelumnya.kolom,
                siswa: sebelumnya.siswa,
                barisJumlah: sebelumnya.barisJumlah,
                barisRataRata: sebelumnya.barisRataRata,
                quizDihitung: sebelumnya.quizDihitung,
                quizTanpaJenis: sebelumnya.quizTanpaJenis,
              ),
      );
      _ref.invalidate(rekapMapelProvider(subjectId));
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  void reset() => state = const AsyncValue.data(null);
}

final rekapMapelControllerProvider = StateNotifierProvider.autoDispose<
    RekapMapelController, AsyncValue<RekapMapel?>>((ref) {
  return RekapMapelController(ref.watch(rekapRemoteDataSourceProvider), ref);
});

// ── Wali kelas ────────────────────────────────────────────────

/// Kelas yang guru ini menjadi wali kelasnya.
///
/// [teacherClassesProvider] juga memuat kelas tempat guru hanya mengajar
/// satu mapel; yang boleh menyusun rekap kelas hanya pemiliknya.
final kelasWaliProvider =
    FutureProvider.autoDispose<List<ClassRoom>>((ref) async {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) return [];
  final semua = await ref.watch(teacherClassesProvider.future);
  return semua.where((k) => k.teacherId == user.id).toList();
});

/// Rekap kelas yang sudah tersimpan (tanpa menyusun ulang).
final rekapKelasProvider =
    FutureProvider.autoDispose.family<RekapKelas?, String>((ref, classId) {
  final source = ref.watch(rekapRemoteDataSourceProvider);
  return source.getRekapKelas(classId);
});

/// Aksi wali kelas: susun rekap kelas dari rekap mapel yang sudah masuk.
class RekapKelasController extends StateNotifier<AsyncValue<RekapKelas?>> {
  RekapKelasController(this._source, this._ref)
      : super(const AsyncValue.data(null));

  final RekapRemoteDataSource _source;
  final Ref _ref;

  Future<void> generate(String classId) async {
    state = const AsyncValue.loading();
    try {
      final hasil = await _source.generateRekapKelas(classId);
      state = AsyncValue.data(hasil);
      _ref.invalidate(rekapKelasProvider(classId));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  void reset() => state = const AsyncValue.data(null);
}

final rekapKelasControllerProvider = StateNotifierProvider.autoDispose<
    RekapKelasController, AsyncValue<RekapKelas?>>((ref) {
  return RekapKelasController(ref.watch(rekapRemoteDataSourceProvider), ref);
});

/// Banyak pemberitahuan "rekap mapel masuk" yang belum dibaca wali kelas.
final notifRekapBelumDibacaProvider =
    FutureProvider.autoDispose<int>((ref) async {
  final client = Supabase.instance.client;
  final user = client.auth.currentUser;
  if (user == null) return 0;

  final rows = await client
      .from('notifikasi')
      .select('id')
      .eq('user_id', user.id)
      .eq('dibaca', false);

  return (rows as List).length;
});

/// Menandai semua pemberitahuan sebagai sudah dibaca.
final tandaiNotifDibacaProvider =
    Provider.autoDispose<Future<void> Function()>((ref) {
  return () async {
    // Tabel notifikasi sengaja tanpa policy UPDATE; perubahan lewat RPC.
    await Supabase.instance.client.rpc('tandai_notifikasi_dibaca');
  };
});

// ── Data siswa ────────────────────────────────────────────────

/// Mengisi kolom JK siswa. Mengembalikan pesan galat, atau null bila sukses.
final setGenderProvider =
    Provider.autoDispose<Future<String?> Function(String, Gender?)>((ref) {
  final source = ref.watch(rekapRemoteDataSourceProvider);
  return (studentId, gender) async {
    try {
      await source.setGenderSiswa(studentId, gender);
      return null;
    } catch (e) {
      return '$e'.replaceFirst('Exception: ', '');
    }
  };
});
