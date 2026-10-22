import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/datasources/ml_remote_datasource.dart';
import '../../../domain/entities/ml.dart';
import '../question_management/question_providers.dart';

final mlRemoteDataSourceProvider = Provider<MlRemoteDataSource>((ref) {
  return MlRemoteDataSourceImpl(Supabase.instance.client);
});

/// Admin/owner melihat detail teknis ML (metrik, bobot, nama algoritma);
/// guru biasa hanya melihat hasilnya.
/// Gagal membaca (mis. migration 025 belum dijalankan) = bukan admin.
final isAdminProvider = FutureProvider.autoDispose<bool>((ref) async {
  final client = Supabase.instance.client;
  final user = client.auth.currentUser;
  if (user == null) return false;
  try {
    final row = await client
        .from('profiles')
        .select('is_admin')
        .eq('id', user.id)
        .maybeSingle();
    return row?['is_admin'] as bool? ?? false;
  } catch (_) {
    return false;
  }
});

/// Hasil pelatihan terakhir — metrik yang ditampilkan di layar Prediksi.
final pelatihanTerbaruProvider =
    FutureProvider.autoDispose<PelatihanMl?>((ref) {
  return ref.watch(mlRemoteDataSourceProvider).pelatihanTerbaru();
});

/// Aksi "Latih Model".
class LatihController extends StateNotifier<AsyncValue<void>> {
  LatihController(this._source, this._ref) : super(const AsyncValue.data(null));

  final MlRemoteDataSource _source;
  final Ref _ref;

  /// Mengembalikan pesan galat, atau null bila berhasil.
  Future<String?> latih({required double kkm}) async {
    state = const AsyncValue.loading();
    try {
      await _source.latih(kkm: kkm);
      state = const AsyncValue.data(null);
      _ref.invalidate(pelatihanTerbaruProvider);
      // Prediksi lama dibuat dengan model lama.
      _ref.invalidate(prediksiProvider);
      _ref.invalidate(prediksiSoalProvider);
      _ref.invalidate(prediksiPercobaanProvider);
      return null;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return '$e'.replaceFirst('Exception: ', '');
    }
  }
}

final latihControllerProvider =
    StateNotifierProvider.autoDispose<LatihController, AsyncValue<void>>((ref) {
  return LatihController(ref.watch(mlRemoteDataSourceProvider), ref);
});

/// Prediksi semua siswa di satu mapel memakai model terbaru.
final prediksiProvider =
    FutureProvider.autoDispose.family<HasilPrediksi, String>((ref, subjectId) {
  return ref.watch(mlRemoteDataSourceProvider).prediksi(subjectId);
});

/// Naive bayes: tingkat kesulitan tiap soal di satu kuis. Dihitung ulang
/// setiap daftar soal berubah (soal ditambah, diedit, dihapus).
final prediksiSoalProvider = FutureProvider.autoDispose
    .family<Map<String, PrediksiSoal>, String>((ref, quizId) async {
  await ref.watch(quizQuestionsProvider(quizId).future);
  final hasil = await ref.watch(mlRemoteDataSourceProvider).prediksiSoal(quizId);
  return {for (final s in hasil) s.questionId: s};
});

/// SVM: penilaian setiap percobaan di satu kuis, paling mencurigakan di atas.
final prediksiPercobaanProvider = FutureProvider.autoDispose
    .family<List<PrediksiPercobaan>, String>((ref, quizId) {
  return ref.watch(mlRemoteDataSourceProvider).prediksiPercobaan(quizId);
});
