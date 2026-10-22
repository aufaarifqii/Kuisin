import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/ml.dart';

/// Akses fitur prediksi. Pelatihan dan prediksi berjalan di server
/// (Edge Function latih-model-ml dan prediksi-ml); kelas ini hanya
/// mengirim perintah dan membaca hasilnya.
abstract class MlRemoteDataSource {
  /// Latih keempat algoritma dari data siswa sungguhan, masing-masing untuk
  /// kegunaannya. [seed] tetap = pembagian data latih/uji bisa diulang persis.
  Future<PelatihanMl> latih({required double kkm, int seed = 42});

  /// Hasil pelatihan terakhir guru ini, atau null bila belum pernah melatih
  /// (atau pelatihan terakhir dari versi lama yang harus diulang).
  Future<PelatihanMl?> pelatihanTerbaru();

  /// Regresi linear & logistik untuk semua siswa di satu mapel.
  Future<HasilPrediksi> prediksi(String subjectId);

  /// Naive bayes: tingkat kesulitan setiap soal di satu kuis.
  Future<List<PrediksiSoal>> prediksiSoal(String quizId);

  /// SVM: percobaan mana yang mencurigakan di satu kuis.
  Future<List<PrediksiPercobaan>> prediksiPercobaan(String quizId);

  /// Tanda guru untuk percobaan: true curang, false wajar, null hapus tanda.
  Future<void> tandaiPercobaan(String attemptId, bool? curang);
}

class MlRemoteDataSourceImpl implements MlRemoteDataSource {
  MlRemoteDataSourceImpl(this._supabase);

  final SupabaseClient _supabase;

  @override
  Future<PelatihanMl> latih({required double kkm, int seed = 42}) async {
    final data = await _invoke(
      'latih-model-ml',
      {'kkm': kkm, 'seed': seed},
      'Gagal melatih model.',
    );
    if (!PelatihanMl.versiDidukung(data)) {
      // Edge Function di server masih versi lama: hasilnya tidak bisa dipakai.
      throw Exception(
        'Server Kuisin belum diperbarui. Hubungi admin untuk memasang '
        'versi terbaru fitur Prediksi.',
      );
    }
    return PelatihanMl.fromJson(data);
  }

  @override
  Future<PelatihanMl?> pelatihanTerbaru() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;

    final row = await _supabase
        .from('pelatihan_ml')
        .select()
        .eq('guru_id', user.id)
        .order('dilatih_pada', ascending: false)
        .limit(1)
        .maybeSingle();

    if (row == null || !PelatihanMl.versiDidukung(row)) return null;
    return PelatihanMl.fromJson(row);
  }

  @override
  Future<HasilPrediksi> prediksi(String subjectId) async {
    final data = await _invoke(
      'prediksi-ml',
      {'subject_id': subjectId},
      'Gagal membuat prediksi.',
    );
    final info = Map<String, dynamic>.from(data['pelatihan'] as Map);

    return HasilPrediksi(
      kkm: (info['kkm'] as num).toDouble(),
      dilatihPada: DateTime.parse(info['dilatih_pada'] as String).toLocal(),
      alasan: data['alasan'] as String?,
      siswa: (data['siswa'] as List<dynamic>? ?? [])
          .map((r) => PrediksiSiswa.fromJson(Map<String, dynamic>.from(r as Map)))
          .toList(),
    );
  }

  @override
  Future<List<PrediksiSoal>> prediksiSoal(String quizId) async {
    final data = await _invoke(
      'prediksi-ml',
      {'quiz_id': quizId, 'jenis': 'soal'},
      'Gagal menebak kesulitan soal.',
    );
    return (data['soal'] as List<dynamic>? ?? [])
        .map((r) => PrediksiSoal.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  @override
  Future<List<PrediksiPercobaan>> prediksiPercobaan(String quizId) async {
    final data = await _invoke(
      'prediksi-ml',
      {'quiz_id': quizId, 'jenis': 'percobaan'},
      'Gagal memeriksa percobaan.',
    );
    return (data['percobaan'] as List<dynamic>? ?? [])
        .map((r) =>
            PrediksiPercobaan.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  @override
  Future<void> tandaiPercobaan(String attemptId, bool? curang) async {
    try {
      await _supabase.rpc('tandai_percobaan', params: {
        'p_attempt_id': attemptId,
        'p_curang': curang,
      });
    } on PostgrestException catch (e) {
      throw Exception(e.message);
    }
  }

  Future<Map<String, dynamic>> _invoke(
    String name,
    Map<String, dynamic> body,
    String pesanGagal,
  ) async {
    try {
      final response = await _supabase.functions.invoke(name, body: body);
      if (response.status != 200) {
        throw Exception(_pesanError(response.data) ?? pesanGagal);
      }
      return Map<String, dynamic>.from(response.data as Map);
    } on FunctionException catch (err) {
      throw Exception(_pesanError(err.details) ?? pesanGagal);
    }
  }

  String? _pesanError(dynamic data) {
    if (data is Map && data['error'] is String) return data['error'] as String;
    return null;
  }
}
