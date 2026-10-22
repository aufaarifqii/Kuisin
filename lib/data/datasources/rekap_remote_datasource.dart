import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/app_enums.dart';
import '../../domain/entities/rekap_kelas.dart';
import '../../domain/entities/rekap_mapel.dart';

/// Akses data rekap nilai. Semua perhitungan dilakukan di server
/// (Edge Function + fungsi SQL); kelas ini hanya mengirim perintah
/// dan membaca hasilnya.
abstract class RekapRemoteDataSource {
  // ── Guru mapel ────────────────────────────────────────────────

  /// Hitung ulang rekap mapel dan simpan sebagai draft.
  Future<RekapMapel> generateRekapMapel(String subjectId);

  /// Kirim rekap ke wali kelas. Idempoten di sisi server.
  Future<void> kirimRekapMapel(String rekapId);

  /// Baca rekap yang sudah tersimpan tanpa menghitung ulang.
  /// Null berarti guru belum pernah membuat rekap untuk mapel ini.
  Future<RekapMapel?> getRekapMapel(String subjectId);

  // ── Wali kelas ────────────────────────────────────────────────

  /// Susun ulang rekap kelas dari seluruh rekap mapel yang sudah dikirim.
  Future<RekapKelas> generateRekapKelas(String classId);

  /// Baca rekap kelas yang sudah tersimpan tanpa menghitung ulang.
  /// Null berarti wali kelas belum pernah menyusunnya.
  Future<RekapKelas?> getRekapKelas(String classId);

  // ── Data siswa ────────────────────────────────────────────────

  /// Isi jenis kelamin siswa (kolom JK). Null menghapus isiannya.
  Future<void> setGenderSiswa(String studentId, Gender? gender);
}

class RekapRemoteDataSourceImpl implements RekapRemoteDataSource {
  RekapRemoteDataSourceImpl(this._supabase);

  final SupabaseClient _supabase;

  // ── Guru mapel ────────────────────────────────────────────────

  @override
  Future<RekapMapel> generateRekapMapel(String subjectId) async {
    final data = await _invoke(
      'generate-rekap-mapel',
      {'subject_id': subjectId},
      'Gagal membuat rekap nilai.',
    );

    final subject = data['subject'] as Map<String, dynamic>?;
    final identitas = await _identitasMapel(subjectId);

    return RekapMapel(
      rekapId: data['rekap_id'] as String,
      subjectId: subjectId,
      status: RekapStatus.fromString(data['status'] as String?),
      subjectName: subject?['name'] as String? ?? identitas.nama,
      classId: subject?['class_id'] as String? ?? identitas.classId,
      className: identitas.kelas?['name'] as String?,
      tahunAjaran: identitas.kelas?['tahun_ajaran'] as String?,
      semester: identitas.kelas?['semester'] as String?,
      kolom: _kolomQuiz(data['kolom']),
      siswa: (data['siswa'] as List<dynamic>? ?? [])
          .map((row) => _siswaFromJson(Map<String, dynamic>.from(row as Map)))
          .toList(),
      barisJumlah: _angkaMap(data['baris_jumlah']),
      barisRataRata: _angkaMap(data['baris_rata_rata']),
      quizDihitung: _quizList(data['quiz_dihitung']),
      quizTanpaJenis: _quizList(data['quiz_tanpa_jenis']),
    );
  }

  @override
  Future<void> kirimRekapMapel(String rekapId) async {
    await _invoke(
      'kirim-rekap-mapel',
      {'rekap_id': rekapId},
      'Gagal mengirim rekap ke wali kelas.',
    );
  }

  @override
  Future<RekapMapel?> getRekapMapel(String subjectId) async {
    final response = await _supabase
        .from('rekap_mapel')
        .select(
          'id, status, dikirim_pada, kolom_quiz, '
          'rekap_mapel_detail(student_id, rata_rata, jumlah, jumlah_quiz, '
          'nilai_per_quiz, profiles(full_name, gender))',
        )
        .eq('subject_id', subjectId)
        .maybeSingle();

    if (response == null) return null;

    final detail = response['rekap_mapel_detail'] as List<dynamic>? ?? [];

    final siswa = detail.map((row) {
      final map = Map<String, dynamic>.from(row as Map);
      final profil = map['profiles'];
      return RekapMapelSiswa(
        studentId: map['student_id'] as String,
        fullName: (profil is Map ? profil['full_name'] as String? : null) ??
            '(tanpa nama)',
        gender: Gender.fromString(
          profil is Map ? profil['gender'] as String? : null,
        ),
        rataRata: (map['rata_rata'] as num?)?.toDouble(),
        jumlah: (map['jumlah'] as num?)?.toDouble(),
        jumlahQuiz: (map['jumlah_quiz'] as num?)?.toInt() ?? 0,
        nilaiPerQuiz: _angkaMap(map['nilai_per_quiz']),
        // belum_dinilai tidak disimpan di tabel; hanya terisi saat generate.
      );
    }).toList()
      ..sort((a, b) => a.fullName.compareTo(b.fullName));

    final kolom = _kolomQuiz(response['kolom_quiz']);
    final identitas = await _identitasMapel(subjectId);

    return RekapMapel(
      rekapId: response['id'] as String,
      subjectId: subjectId,
      status: RekapStatus.fromString(response['status'] as String?),
      subjectName: identitas.nama,
      classId: identitas.classId,
      className: identitas.kelas?['name'] as String?,
      tahunAjaran: identitas.kelas?['tahun_ajaran'] as String?,
      semester: identitas.kelas?['semester'] as String?,
      dikirimPada: response['dikirim_pada'] != null
          ? DateTime.parse(response['dikirim_pada'] as String)
          : null,
      kolom: kolom,
      siswa: siswa,
      // Baris kaki tidak ikut disimpan — dihitung ulang dari isi tabel.
      barisJumlah: _totalKolom(
        kolom.map((k) => k.quizId),
        siswa.map((s) => s.nilaiPerQuiz),
      ),
      barisRataRata: _rataKolom(
        kolom.map((k) => k.quizId),
        siswa.map((s) => s.nilaiPerQuiz),
      ),
    );
  }

  // ── Wali kelas ────────────────────────────────────────────────

  @override
  Future<RekapKelas> generateRekapKelas(String classId) async {
    final data = await _invoke(
      'generate-rekap-kelas',
      {'class_id': classId},
      'Gagal menyusun rekap kelas.',
    );

    final kelas = data['kelas'] as Map<String, dynamic>?;

    return RekapKelas(
      rekapId: data['rekap_id'] as String,
      classId: classId,
      className: kelas?['name'] as String?,
      tahunAjaran: kelas?['tahun_ajaran'] as String?,
      semester: kelas?['semester'] as String?,
      mapel: _kolomMapel(data['mapel']),
      mapelBelumDikirim: _kolomMapel(data['mapel_belum_dikirim']),
      siswa: (data['siswa'] as List<dynamic>? ?? [])
          .map((row) =>
              _kelasSiswaFromJson(Map<String, dynamic>.from(row as Map)))
          .toList(),
      barisJumlah: _angkaMap(data['baris_jumlah']),
      barisRataRata: _angkaMap(data['baris_rata_rata']),
      dibuatPada: DateTime.now(),
    );
  }

  @override
  Future<RekapKelas?> getRekapKelas(String classId) async {
    final response = await _supabase
        .from('rekap_kelas')
        .select(
          'id, dibuat_pada, '
          'rekap_kelas_detail(student_id, nilai_per_mapel, jumlah, '
          'rata_rata, rank, profiles(full_name, gender))',
        )
        .eq('class_id', classId)
        .maybeSingle();

    if (response == null) return null;

    final kelas = await _supabase
        .from('classes')
        .select('name, tahun_ajaran, semester')
        .eq('id', classId)
        .maybeSingle();

    // Kolom mapel tidak ikut tersimpan di rekap_kelas, jadi disusun ulang
    // dari daftar mapel kelas ini beserta status rekap tiap guru.
    final mapelRows = await _supabase
        .from('subjects')
        .select('id, name, profiles(full_name), rekap_mapel(status)')
        .eq('class_id', classId)
        .order('name');

    final terkirim = <RekapKolomMapel>[];
    final belum = <RekapKolomMapel>[];

    for (final row in mapelRows as List<dynamic>) {
      final map = Map<String, dynamic>.from(row as Map);
      final guru = map['profiles'];
      final kolom = RekapKolomMapel(
        subjectId: map['id'] as String,
        nama: map['name'] as String? ?? '(tanpa nama)',
        guru: (guru is Map ? guru['full_name'] as String? : null) ??
            '(tanpa nama)',
      );
      // rekap_mapel dibatasi UNIQUE(subject_id), jadi paling banyak satu baris.
      final rekap = map['rekap_mapel'];
      final status = rekap is List
          ? (rekap.isEmpty
              ? null
              : (rekap.first as Map)['status'] as String?)
          : (rekap is Map ? rekap['status'] as String? : null);

      (status == 'dikirim' ? terkirim : belum).add(kolom);
    }

    final detail = response['rekap_kelas_detail'] as List<dynamic>? ?? [];

    final siswa = detail.map((row) {
      final map = Map<String, dynamic>.from(row as Map);
      final profil = map['profiles'];
      return RekapKelasSiswa(
        studentId: map['student_id'] as String,
        fullName: (profil is Map ? profil['full_name'] as String? : null) ??
            '(tanpa nama)',
        gender: Gender.fromString(
          profil is Map ? profil['gender'] as String? : null,
        ),
        nilaiPerMapel: _angkaMap(map['nilai_per_mapel']),
        jumlah: (map['jumlah'] as num?)?.toDouble(),
        rataRata: (map['rata_rata'] as num?)?.toDouble(),
        rank: (map['rank'] as num?)?.toInt(),
      );
    }).toList()
      ..sort((a, b) => a.fullName.compareTo(b.fullName));

    return RekapKelas(
      rekapId: response['id'] as String,
      classId: classId,
      className: kelas?['name'] as String?,
      tahunAjaran: kelas?['tahun_ajaran'] as String?,
      semester: kelas?['semester'] as String?,
      mapel: terkirim,
      mapelBelumDikirim: belum,
      siswa: siswa,
      barisJumlah: _totalKolom(
        terkirim.map((m) => m.subjectId),
        siswa.map((s) => s.nilaiPerMapel),
      ),
      barisRataRata: _rataKolom(
        terkirim.map((m) => m.subjectId),
        siswa.map((s) => s.nilaiPerMapel),
      ),
      dibuatPada: response['dibuat_pada'] != null
          ? DateTime.parse(response['dibuat_pada'] as String)
          : null,
    );
  }

  // ── Data siswa ────────────────────────────────────────────────

  @override
  Future<void> setGenderSiswa(String studentId, Gender? gender) async {
    try {
      await _supabase.rpc('set_gender_siswa', params: {
        'p_student_id': studentId,
        'p_gender': gender?.value,
      });
    } on PostgrestException catch (err) {
      throw Exception(err.message);
    }
  }

  // ── helper ────────────────────────────────────────────────────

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
      // supabase_flutter melempar ini untuk status non-2xx.
      throw Exception(_pesanError(err.details) ?? pesanGagal);
    }
  }

  /// Nama mapel beserta kelasnya, untuk kepala buku rekap.
  Future<({String? nama, String? classId, Map<String, dynamic>? kelas})>
      _identitasMapel(String subjectId) async {
    final row = await _supabase
        .from('subjects')
        .select('name, class_id, classes(name, tahun_ajaran, semester)')
        .eq('id', subjectId)
        .maybeSingle();
    final kelas = row?['classes'];
    return (
      nama: row?['name'] as String?,
      classId: row?['class_id'] as String?,
      kelas: kelas is Map ? Map<String, dynamic>.from(kelas) : null,
    );
  }

  String? _pesanError(dynamic data) {
    if (data is Map && data['error'] is String) return data['error'] as String;
    return null;
  }

  RekapMapelSiswa _siswaFromJson(Map<String, dynamic> json) {
    return RekapMapelSiswa(
      studentId: json['student_id'] as String,
      fullName: json['full_name'] as String? ?? '(tanpa nama)',
      gender: Gender.fromString(json['gender'] as String?),
      rataRata: (json['rata_rata'] as num?)?.toDouble(),
      jumlah: (json['jumlah'] as num?)?.toDouble(),
      jumlahQuiz: (json['jumlah_quiz'] as num?)?.toInt() ?? 0,
      belumDinilai: (json['belum_dinilai'] as num?)?.toInt() ?? 0,
      nilaiPerQuiz: _angkaMap(json['nilai_per_quiz']),
    );
  }

  RekapKelasSiswa _kelasSiswaFromJson(Map<String, dynamic> json) {
    return RekapKelasSiswa(
      studentId: json['student_id'] as String,
      fullName: json['full_name'] as String? ?? '(tanpa nama)',
      gender: Gender.fromString(json['gender'] as String?),
      nilaiPerMapel: _angkaMap(json['nilai_per_mapel']),
      jumlah: (json['jumlah'] as num?)?.toDouble(),
      rataRata: (json['rata_rata'] as num?)?.toDouble(),
      rank: (json['rank'] as num?)?.toInt(),
    );
  }

  List<RekapKolomQuiz> _kolomQuiz(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .map((row) =>
            RekapKolomQuiz.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  List<RekapKolomMapel> _kolomMapel(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .map((row) =>
            RekapKolomMapel.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  List<RekapQuizInfo> _quizList(dynamic raw) {
    if (raw is! List) return const [];
    return raw.map((row) {
      final map = Map<String, dynamic>.from(row as Map);
      return RekapQuizInfo(
        id: map['id'] as String,
        title: map['title'] as String? ?? '(tanpa judul)',
        jenis: QuizJenis.fromString(map['jenis'] as String?),
      );
    }).toList();
  }

  /// jsonb `{ "<id>": angka }` menjadi `Map<String, double>`,
  /// melewati entri yang nilainya null.
  Map<String, double> _angkaMap(dynamic raw) {
    if (raw is! Map) return const {};
    final hasil = <String, double>{};
    raw.forEach((key, value) {
      final angka = value is num ? value.toDouble() : null;
      if (angka != null) hasil['$key'] = angka;
    });
    return hasil;
  }

  Map<String, double> _totalKolom(
    Iterable<String> ids,
    Iterable<Map<String, double>> baris,
  ) {
    final hasil = <String, double>{};
    for (final id in ids) {
      double total = 0;
      var ada = false;
      for (final b in baris) {
        final v = b[id];
        if (v != null) {
          total += v;
          ada = true;
        }
      }
      if (ada) hasil[id] = total;
    }
    return hasil;
  }

  Map<String, double> _rataKolom(
    Iterable<String> ids,
    Iterable<Map<String, double>> baris,
  ) {
    final hasil = <String, double>{};
    for (final id in ids) {
      double total = 0;
      var n = 0;
      for (final b in baris) {
        final v = b[id];
        if (v != null) {
          total += v;
          n += 1;
        }
      }
      if (n > 0) hasil[id] = total / n;
    }
    return hasil;
  }
}
