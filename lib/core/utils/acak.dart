/// Pengacakan urutan soal dan opsi per percobaan siswa.
///
/// Urutan ditentukan oleh [benih] (ID percobaan) dan ID tiap butir, bukan
/// oleh urutan data dari server. Jadi:
///   - siswa A dan B (ID percobaan berbeda) mendapat urutan berbeda,
///   - siswa yang menutup lalu membuka lagi kuisnya mendapat urutan sama,
///   - layar pembahasan bisa menyusun ulang urutan yang persis sama.
/// Kunci jawaban tidak terpengaruh karena jawaban disimpan sebagai ID opsi.
library;

/// Opsi penutup seperti "Semua jawaban benar" atau "A dan B benar" tidak
/// masuk akal di depan, jadi selalu ditaruh di belakang.
final opsiPenutup = RegExp(
  r'^(semua|tidak ada|bukan salah satu)|di atas|^[A-E] dan [A-E]\b',
  caseSensitive: false,
);

/// FNV-1a 32-bit. Dipakai sebagai pengganti String.hashCode, yang tidak
/// dijamin sama antarversi Dart.
int _fnv(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xffffffff;
  }
  return h;
}

/// Urutkan [butir] secara acak tapi tetap untuk [benih] yang sama.
/// Butir yang [teks]-nya opsi penutup tetap di belakang (urutan aslinya).
List<T> acakStabil<T>(
  List<T> butir,
  String benih, {
  required String Function(T) id,
  String Function(T)? teks,
}) {
  final bebas = <T>[];
  final penutup = <T>[];
  for (final b in butir) {
    final t = teks?.call(b).trim();
    (t != null && opsiPenutup.hasMatch(t) ? penutup : bebas).add(b);
  }
  final kunci = {for (final b in bebas) id(b): _fnv('$benih:${id(b)}')};
  bebas.sort((a, b) {
    final c = kunci[id(a)]!.compareTo(kunci[id(b)]!);
    return c != 0 ? c : id(a).compareTo(id(b));
  });
  return [...bebas, ...penutup];
}
