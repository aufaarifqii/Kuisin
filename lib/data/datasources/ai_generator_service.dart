import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants/app_enums.dart';
import '../models/question_model.dart' show rapikanTopik;

class GeneratedQuestion {
  final QuestionType type;
  final String text;
  final double points;
  final List<String> options;
  final int? correctOptionIndex;
  final String? explanation;
  final String? topik;
  final LevelKognitif? level;

  GeneratedQuestion({
    required this.type,
    required this.text,
    required this.points,
    this.options = const [],
    this.correctOptionIndex,
    this.explanation,
    this.topik,
    this.level,
  });

  bool get isMultipleChoice => type == QuestionType.multipleChoice;
  bool get isEssay => type == QuestionType.essay;
}

/// Kegagalan membuat soal dengan pesan yang sudah ramah untuk guru.
///
/// [sebagian] berisi soal yang sempat jadi sebelum gagal, supaya
/// pembuatan 50 soal yang gagal di tahap terakhir tidak membuang 40 soal
/// yang sudah berhasil.
class AiGeneratorException implements Exception {
  AiGeneratorException(
    this.message, {
    this.bisaDiulang = false,
    this.sebagian = const [],
  });

  final String message;
  final bool bisaDiulang;
  final List<GeneratedQuestion> sebagian;

  @override
  String toString() => message;
}

class AiGeneratorService {
  AiGeneratorService._();

  /// Batas jumlah soal sekali buat di aplikasi.
  static const int maksSoal = 100;

  /// Soal per panggilan Edge Function — harus sama dengan UKURAN_TAHAP di
  /// supabase/functions/generate-quiz/index.ts. Panggilan yang lebih besar
  /// berisiko melewati batas waktu server dan JSON-nya terpotong.
  static const int ukuranTahap = 20;

  /// Membuat [questionCount] soal lewat Edge Function (API key Gemini aman
  /// di server). Jumlah besar dibuat bertahap; [onProgress] dipanggil
  /// setiap tahap selesai dengan jumlah soal yang sudah jadi.
  static Future<List<GeneratedQuestion>> generateQuestions({
    required String topic,
    required int questionCount,
    required String difficulty,
    required bool includeMultipleChoice,
    required bool includeEssay,
    List<Map<String, String>>? attachments,
    void Function(int selesai, int target)? onProgress,
  }) {
    return kumpulkanBertahap(
      target: questionCount,
      onProgress: onProgress,
      panggil: (total, hindari) => _panggilDenganUlang(
        topic: topic,
        total: total,
        difficulty: difficulty,
        includeMultipleChoice: includeMultipleChoice,
        includeEssay: includeEssay,
        attachments: attachments,
        hindari: hindari,
      ),
    );
  }

  /// Inti pembuatan bertahap, dipisah dari jaringan agar bisa diuji.
  /// [panggil] menerima jumlah soal untuk satu tahap dan teks soal yang
  /// sudah ada (untuk dihindari).
  @visibleForTesting
  static Future<List<GeneratedQuestion>> kumpulkanBertahap({
    required int target,
    required Future<List<GeneratedQuestion>> Function(
            int total, List<String> hindari)
        panggil,
    void Function(int selesai, int target)? onProgress,
  }) async {
    target = target.clamp(1, maksSoal);
    final hasil = <GeneratedQuestion>[];
    final sudahAda = <String>{};
    var tahapTanpaSoalBaru = 0;

    onProgress?.call(0, target);

    while (hasil.length < target) {
      final sisa = target - hasil.length;
      final List<GeneratedQuestion> tahap;
      try {
        tahap = await panggil(
          sisa < ukuranTahap ? sisa : ukuranTahap,
          hasil.map((q) => q.text).toList(),
        );
      } on AiGeneratorException catch (e) {
        if (hasil.isEmpty) rethrow;
        throw AiGeneratorException(
          e.message,
          bisaDiulang: e.bisaDiulang,
          sebagian: List.unmodifiable(hasil),
        );
      }

      var baru = 0;
      for (final q in tahap) {
        if (hasil.length >= target) break;
        // AI kadang tetap mengulang soal walau sudah diminta tidak.
        if (sudahAda.add(_kunci(q.text))) {
          hasil.add(q);
          baru++;
        }
      }
      onProgress?.call(hasil.length, target);

      // Dua tahap berturut-turut tanpa soal baru: materinya sudah habis
      // dieksplorasi. Kembalikan yang ada daripada berputar terus.
      if (baru == 0) {
        tahapTanpaSoalBaru++;
        if (tahapTanpaSoalBaru >= 2) break;
      } else {
        tahapTanpaSoalBaru = 0;
      }
    }

    return hasil;
  }

  static String _kunci(String teks) =>
      teks.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

  /// Server sudah mencoba ulang beberapa kali; aplikasi menambah satu
  /// percobaan lagi setelah jeda, karena lonjakan beban Gemini biasanya
  /// mereda dalam hitungan detik.
  static Future<List<GeneratedQuestion>> _panggilDenganUlang({
    required String topic,
    required int total,
    required String difficulty,
    required bool includeMultipleChoice,
    required bool includeEssay,
    required List<String> hindari,
    List<Map<String, String>>? attachments,
  }) async {
    Future<List<GeneratedQuestion>> panggil() => _panggil(
          topic: topic,
          total: total,
          difficulty: difficulty,
          includeMultipleChoice: includeMultipleChoice,
          includeEssay: includeEssay,
          attachments: attachments,
          hindari: hindari,
        );

    try {
      return await panggil();
    } on AiGeneratorException catch (e) {
      if (!e.bisaDiulang) rethrow;
      await Future<void>.delayed(const Duration(seconds: 4));
      return panggil();
    }
  }

  static Future<List<GeneratedQuestion>> _panggil({
    required String topic,
    required int total,
    required String difficulty,
    required bool includeMultipleChoice,
    required bool includeEssay,
    required List<String> hindari,
    List<Map<String, String>>? attachments,
  }) async {
    final FunctionResponse response;
    try {
      response = await Supabase.instance.client.functions.invoke(
        'generate-quiz',
        body: {
          'topic': topic,
          'difficulty': difficulty,
          'total': total,
          'include_multiple_choice': includeMultipleChoice,
          'include_essay': includeEssay,
          if (hindari.isNotEmpty) 'hindari': hindari,
          if (attachments != null && attachments.isNotEmpty)
            'attachments': attachments,
        },
      );
    } on FunctionException catch (e) {
      // supabase_flutter melempar ini untuk status non-2xx.
      throw _dariRespons(e.status, e.details);
    } on SocketException {
      throw AiGeneratorException(
        'Koneksi internet terputus. Periksa jaringan lalu coba lagi.',
        bisaDiulang: true,
      );
    } on TimeoutException {
      throw AiGeneratorException(
        'Server terlalu lama merespons. Silakan coba lagi.',
        bisaDiulang: true,
      );
    }

    if (response.status != 200) {
      throw _dariRespons(response.status, response.data);
    }

    final data = response.data;
    final List<dynamic> questionsJson =
        data is Map ? (data['questions'] as List<dynamic>? ?? []) : [];
    return questionsJson
        .whereType<Map>()
        .map((m) => soalDariJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  static AiGeneratorException _dariRespons(int status, dynamic data) {
    if (data is Map && data['error'] is String) {
      return AiGeneratorException(
        data['error'] as String,
        // Server lama tidak mengirim bisa_diulang; tebak dari status.
        bisaDiulang: data['bisa_diulang'] as bool? ??
            (status == 429 || status >= 500),
      );
    }
    return AiGeneratorException(
      status >= 500
          ? 'Server AI sedang bermasalah. Silakan coba lagi sebentar lagi.'
          : 'Gagal menghubungi layanan AI.',
      bisaDiulang: status == 429 || status >= 500,
    );
  }

  @visibleForTesting
  static GeneratedQuestion soalDariJson(Map<String, dynamic> map,
      {Random? acak}) {
    final text = map['question'] as String? ?? 'Pertanyaan Kuis';
    final rawOptions = map['options'] as List<dynamic>? ?? [];
    final options = rawOptions.map((e) => e.toString()).toList();
    final correctAnswer = map['correct_answer'] as String? ?? '';
    final explanation = map['explanation'] as String?;

    // Cari index jawaban benar dari opsi
    int? correctIdx;
    for (int i = 0; i < options.length; i++) {
      if (options[i].trim().toLowerCase() ==
          correctAnswer.trim().toLowerCase()) {
        correctIdx = i;
        break;
      }
    }

    // Fallback: hapus format seperti "A. " atau "B. "
    if (correctIdx == null && correctAnswer.isNotEmpty) {
      final cleanCorrect =
          correctAnswer.replaceAll(RegExp(r'^[A-D]\.\s*'), '').trim();
      for (int i = 0; i < options.length; i++) {
        final cleanOpt =
            options[i].replaceAll(RegExp(r'^[A-D]\.\s*'), '').trim();
        if (cleanOpt == cleanCorrect) {
          correctIdx = i;
          break;
        }
      }
    }

    // AI hampir selalu menaruh jawaban benar di opsi pertama, sehingga
    // kuncinya selalu A. Acak urutannya; kunci ikut berpindah.
    final urutan = urutanAcak(options, acak ?? Random());
    final opsiAcak = [for (final i in urutan) options[i]];
    final kunciAcak = urutan.indexOf(correctIdx ?? 0);

    final qType = (map['type'] == 'essay')
        ? QuestionType.essay
        : QuestionType.multipleChoice;

    return GeneratedQuestion(
      type: qType,
      text: text,
      points: qType == QuestionType.essay ? 20.0 : 10.0,
      options: opsiAcak,
      correctOptionIndex: kunciAcak < 0 ? 0 : kunciAcak,
      explanation: explanation,
      topik: rapikanTopik(map['topic']?.toString()),
      level: LevelKognitif.dariNilai(map['level']),
    );
  }
}

/// Urutan baru indeks opsi. Opsi penutup seperti "Semua jawaban benar"
/// atau "A dan B benar" tetap di belakang, karena tidak masuk akal di depan.
@visibleForTesting
List<int> urutanAcak(List<String> opsi, Random acak) {
  final penutup = RegExp(
    r'^(semua|tidak ada|bukan salah satu)|di atas|^[A-E] dan [A-E]\b',
    caseSensitive: false,
  );
  final bebas = <int>[];
  final tetap = <int>[];
  for (var i = 0; i < opsi.length; i++) {
    (penutup.hasMatch(opsi[i].trim()) ? tetap : bebas).add(i);
  }
  return [...bebas..shuffle(acak), ...tetap];
}
