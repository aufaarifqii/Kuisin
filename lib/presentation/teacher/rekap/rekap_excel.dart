import 'dart:io';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../domain/entities/rekap_kelas.dart';
import '../../../domain/entities/rekap_mapel.dart';

const _mimeXlsx =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

final _garis = Border(borderStyle: BorderStyle.Thin);
final _hijau = ExcelColor.fromHexString('FF92D050');

CellStyle _gaya({
  bool tebal = false,
  bool garis = true,
  HorizontalAlign rata = HorizontalAlign.Center,
  ExcelColor latar = ExcelColor.none,
  int? ukuran,
}) {
  return CellStyle(
    bold: tebal,
    fontSize: ukuran,
    horizontalAlign: rata,
    verticalAlign: VerticalAlign.Center,
    backgroundColorHex: latar,
    leftBorder: garis ? _garis : null,
    rightBorder: garis ? _garis : null,
    topBorder: garis ? _garis : null,
    bottomBorder: garis ? _garis : null,
  );
}

/// Pembungkus [Sheet] agar penulisan sel & penggabungan tidak berulang.
class _Lembar {
  _Lembar(this.sheet);

  final Sheet sheet;
  final _gabungan = <(int, int, int, int, CellStyle)>[];

  void tulis(int baris, int kolom, Object? isi, CellStyle gaya) {
    sheet.updateCell(
      CellIndex.indexByColumnRow(columnIndex: kolom, rowIndex: baris),
      _nilai(isi),
      cellStyle: gaya,
    );
  }

  void gabung(int baris1, int kolom1, int baris2, int kolom2, CellStyle gaya) {
    if (baris1 == baris2 && kolom1 == kolom2) return;
    _gabungan.add((baris1, kolom1, baris2, kolom2, gaya));
  }

  /// Menulis ke sel yang sudah tergabung justru menimpa sel pojok
  /// kiri-atasnya, jadi semua penggabungan dilakukan setelah isi ditulis.
  void selesai() {
    for (final (b1, k1, b2, k2, gaya) in _gabungan) {
      final awal = CellIndex.indexByColumnRow(columnIndex: k1, rowIndex: b1);
      sheet.merge(
        awal,
        CellIndex.indexByColumnRow(columnIndex: k2, rowIndex: b2),
      );
      sheet.setMergedCellStyle(awal, gaya);
    }
  }

  void lebar(List<double> perKolom) {
    for (var i = 0; i < perKolom.length; i++) {
      sheet.setColumnWidth(i, perKolom[i]);
    }
  }
}

/// Angka ditulis sebagai angka asli (bisa dihitung di Excel), dibulatkan
/// dua desimal seperti buku rekap sekolah: 70, 85.5, 87.33.
CellValue? _nilai(Object? isi) {
  return switch (isi) {
    null => null,
    String s => TextCellValue(s),
    int n => IntCellValue(n),
    double n when (n * 100).round() % 100 == 0 => IntCellValue(n.round()),
    double n => DoubleCellValue((n * 100).round() / 100),
    _ => TextCellValue('$isi'),
  };
}

String? _semester(String? s) {
  if (s == null || s.isEmpty) return null;
  return s[0].toUpperCase() + s.substring(1).toLowerCase();
}

String? _bersih(String? s) {
  final t = s?.trim();
  return t == null || t.isEmpty ? null : t;
}

int _abjad(String a, String b) => a.toLowerCase().compareTo(b.toLowerCase());

Excel _buku(String namaSheet) {
  final excel = Excel.createExcel();
  excel.rename(excel.getDefaultSheet()!, namaSheet);
  excel.setDefaultSheet(namaSheet);
  return excel;
}

List<int> _simpan(Excel excel) {
  final bytes = excel.encode();
  if (bytes == null) throw Exception('File Excel gagal dibuat.');
  return bytes;
}

String _namaFile(List<String?> bagian) {
  final bersih = bagian
      .whereType<String>()
      .join(' ')
      .replaceAll('/', '-')
      .replaceAll(RegExp(r'[^A-Za-z0-9\-]+'), '_')
      .replaceAll(RegExp(r'_+'), '_')
      .replaceAll(RegExp(r'^_|_$'), '');
  return '$bersih.xlsx';
}

// ── Guru mapel: "FORM REKAP NILAI" ─────────────────────────────────

/// Mis. "Rekap_Nilai_Matematika_7A_2025-2026_Ganjil.xlsx".
String namaFileRekapMapel(RekapMapel rekap) => _namaFile([
      'Rekap Nilai',
      rekap.subjectName,
      rekap.className,
      rekap.tahunAjaran,
      _semester(rekap.semester),
    ]);

/// Buku rekap satu mapel dengan bentuk "FORM REKAP NILAI" sekolah:
/// No, Nama Siswa, Jenis Kelamin, satu grup kolom per jenis kuis bernomor
/// 1, 2, 3, ..., lalu Jumlah dan Rata-rata.
List<int> buatExcelRekapMapel(RekapMapel rekap, {String? namaSekolah}) {
  const sheetRekap = 'Rekap Nilai';
  final excel = _buku(sheetRekap);
  final l = _Lembar(excel[sheetRekap]);

  final grup = rekap.kolomPerJenis;
  final kuisTerurut = [for (final g in grup) ...g.value];
  final banyakKuis = kuisTerurut.length;
  const kNilai = 3;
  final kJumlah = kNilai + banyakKuis;
  final kRata = kJumlah + 1;

  final judul = _gaya(tebal: true, garis: false, ukuran: 16);
  final subJudul = _gaya(tebal: true, garis: false, ukuran: 14);
  final info = _gaya(tebal: true, garis: false, rata: HorizontalAlign.Left);

  var b = 0;
  l.tulis(b, 0, 'FORM REKAP NILAI', judul);
  l.gabung(b, 0, b, kRata, judul);
  b++;
  final sekolah = _bersih(namaSekolah);
  if (sekolah != null) {
    l.tulis(b, 0, sekolah.toUpperCase(), subJudul);
    l.gabung(b, 0, b, kRata, subJudul);
    b++;
  }
  b += 2;

  final kelasSemester = [
    rekap.className ?? '…………',
    _semester(rekap.semester) ?? '…………',
  ].join(' / ');
  for (final (label, isi) in [
    ('MATA PELAJARAN', rekap.subjectName ?? '…………'),
    ('KELAS/SEMESTER', kelasSemester),
    ('TAHUN PELAJARAN', rekap.tahunAjaran ?? '…………'),
  ]) {
    l.tulis(b, 0, label, info);
    l.tulis(b, 2, ':', info);
    l.tulis(b, 3, isi, info);
    b++;
  }
  b++;

  final kepala = _gaya();
  final kepalaTebal = _gaya(tebal: true);
  final kepalaJenis = _gaya(tebal: true, latar: _hijau, ukuran: 9);
  final h1 = b, h2 = b + 1;

  l.tulis(h1, 0, 'No', kepala);
  l.tulis(h1, 1, 'Nama Siswa', kepala);
  final kepalaBungkus = kepala.copyWith(textWrappingVal: TextWrapping.WrapText);
  l.tulis(h1, 2, 'Jenis Kelamin', kepalaBungkus);
  l.tulis(h2, 2, null, kepalaBungkus);
  l.gabung(h1, 2, h2, 2, kepalaBungkus);
  var k = kNilai;
  for (final MapEntry(key: jenis, value: kolom) in grup) {
    l.tulis(h1, k, jenis.toUpperCase(), kepalaJenis);
    for (var i = 1; i < kolom.length; i++) {
      l.tulis(h1, k + i, null, kepalaJenis);
    }
    l.gabung(h1, k, h1, k + kolom.length - 1, kepalaJenis);
    for (final kuis in kolom) {
      l.tulis(h2, k++, kuis.urutan, kepalaTebal);
    }
  }
  l.tulis(h1, kJumlah, 'Jumlah', kepala);
  l.tulis(h1, kRata, 'Rata-rata', kepala);
  for (final kol in [0, 1, kJumlah, kRata]) {
    l.tulis(h2, kol, null, kepala);
    l.gabung(h1, kol, h2, kol, kepala);
  }

  final sel = _gaya();
  final selNama = _gaya(rata: HorizontalAlign.Left);
  final siswa = rekap.siswa.toList()
    ..sort((a, b) => _abjad(a.fullName, b.fullName));

  b = h2 + 1;
  for (var i = 0; i < siswa.length; i++, b++) {
    final s = siswa[i];
    l.tulis(b, 0, i + 1, sel);
    l.tulis(b, 1, s.fullName, selNama);
    l.tulis(b, 2, s.gender?.label, sel);
    for (var q = 0; q < banyakKuis; q++) {
      l.tulis(b, kNilai + q, s.nilai(kuisTerurut[q].quizId), sel);
    }
    l.tulis(b, kJumlah, s.jumlah, sel);
    l.tulis(b, kRata, s.rataRata, sel);
  }

  l.selesai();
  l.lebar([
    4.3,
    30,
    11,
    for (var q = 0; q < banyakKuis; q++) 7.9,
    8.3,
    9.5,
  ]);

  _isiKeteranganKuis(_Lembar(excel['Keterangan Kuis']), rekap);
  return _simpan(excel);
}

void _isiKeteranganKuis(_Lembar l, RekapMapel rekap) {
  final kepala = _gaya(tebal: true);
  final sel = _gaya();
  final selKiri = _gaya(rata: HorizontalAlign.Left);

  const judul = ['Jenis', 'No', 'Judul Kuis', 'Bobot'];
  for (var k = 0; k < judul.length; k++) {
    l.tulis(0, k, judul[k], kepala);
  }
  var b = 1;
  for (final kuis in [for (final g in rekap.kolomPerJenis) ...g.value]) {
    l.tulis(b, 0, kuis.jenisLabel, selKiri);
    l.tulis(b, 1, kuis.urutan, sel);
    l.tulis(b, 2, kuis.title, selKiri);
    l.tulis(b, 3, kuis.bobot, sel);
    b++;
  }
  l.lebar([18, 5, 40, 8]);
}

// ── Wali kelas: "REKAP NILAI SEMESTER" ─────────────────────────────

/// Mis. "Rekap_Kelas_7A_2025-2026_Ganjil.xlsx".
String namaFileRekapKelas(RekapKelas rekap) => _namaFile([
      'Rekap Kelas',
      rekap.className ?? 'Tanpa Nama',
      rekap.tahunAjaran,
      _semester(rekap.semester),
    ]);

/// Lebar kolom mapel (satuan karakter Excel) agar nama lengkapnya muat
/// dalam paling banyak dua-tiga baris tanpa memotong kata.
double _lebarMapel(String nama) {
  final kata = nama.split(RegExp(r'\s+'));
  final terpanjang = kata.fold<int>(0, (n, k) => k.length > n ? k.length : n);
  final separuh = (nama.length / 2).ceil();
  return ((terpanjang > separuh ? terpanjang : separuh) + 2)
      .clamp(8, 16)
      .toDouble();
}

/// Banyak baris yang dipakai [nama] bila dibungkus pada kolom selebar [lebar].
int _barisTerbungkus(String nama, double lebar) {
  final muat = lebar.floor() - 1;
  var baris = 1, isi = 0;
  for (final k in nama.split(RegExp(r'\s+'))) {
    final tambah = isi == 0 ? k.length : isi + 1 + k.length;
    if (tambah > muat && isi > 0) {
      baris++;
      isi = k.length;
    } else {
      isi = tambah;
    }
  }
  return baris;
}

/// Buku rekap kelas dengan bentuk "REKAP NILAI SEMESTER" sekolah:
/// siswa urut abjad, satu kolom per mapel dengan nama lengkapnya, lalu
/// Jumlah, Rata-rata, Rank, dan Kehadiran (Sakit/Izin/Alpa) yang diisi
/// wali kelas sendiri.
List<int> buatExcelRekapKelas(RekapKelas rekap, {String? namaSekolah}) {
  const sheetRekap = 'Rekap Kelas';
  final excel = _buku(sheetRekap);
  final l = _Lembar(excel[sheetRekap]);

  final mapel = rekap.mapelUrutBaku;
  final lebarMapel = [for (final m in mapel) _lebarMapel(m.nama)];
  const kMapel = 2;
  final kJumlah = kMapel + mapel.length;
  final kRata = kJumlah + 1;
  final kRank = kJumlah + 2;
  final kHadir = kJumlah + 3;
  final kAkhir = kHadir + 2;

  final judul = _gaya(tebal: true, garis: false, ukuran: 12);
  final kelasGaya =
      _gaya(tebal: true, garis: false, ukuran: 12, rata: HorizontalAlign.Left);

  final semester = _semester(rekap.semester)?.toUpperCase();
  final sekolah = _bersih(namaSekolah)?.toUpperCase();
  final baris1 = [
    'REKAP NILAI SEMESTER',
    if (semester != null) semester,
    if (sekolah != null) sekolah,
  ].join(' ');

  var b = 0;
  l.tulis(b, 0, baris1, judul);
  l.gabung(b, 0, b, kAkhir, judul);
  b++;
  if (rekap.tahunAjaran != null) {
    l.tulis(b, 0, 'TAHUN AJARAN ${rekap.tahunAjaran}', judul);
    l.gabung(b, 0, b, kAkhir, judul);
    b++;
  }
  b++;
  l.tulis(b, 1, 'KELAS  : ${rekap.className ?? ''}'.trim(), kelasGaya);
  b++;

  final kepala = _gaya(tebal: true);
  final kepalaMapel = kepala.copyWith(textWrappingVal: TextWrapping.WrapText);
  final h1 = b, h2 = b + 1;

  l.tulis(h1, 0, 'No', kepala);
  l.tulis(h1, 1, 'Nama', kepala);
  l.tulis(h1, kJumlah, 'Jumlah', kepala);
  l.tulis(h1, kRata, 'Rata-rata', kepala);
  l.tulis(h1, kRank, 'Rank', kepala);
  for (final kol in [0, 1, kJumlah, kRata, kRank]) {
    l.tulis(h2, kol, null, kepala);
    l.gabung(h1, kol, h2, kol, kepala);
  }

  if (mapel.isNotEmpty) {
    l.tulis(h1, kMapel, 'Mata Pelajaran', kepala);
    for (var m = 0; m < mapel.length; m++) {
      if (m > 0) l.tulis(h1, kMapel + m, null, kepala);
      l.tulis(h2, kMapel + m, mapel[m].nama, kepalaMapel);
    }
    l.gabung(h1, kMapel, h1, kJumlah - 1, kepala);
    var barisKepala = 1;
    for (var m = 0; m < mapel.length; m++) {
      final n = _barisTerbungkus(mapel[m].nama, lebarMapel[m]);
      if (n > barisKepala) barisKepala = n;
    }
    l.sheet.setRowHeight(h2, 15.0 * barisKepala);
  }

  l.tulis(h1, kHadir, 'Kehadiran', kepala);
  l.tulis(h1, kHadir + 1, null, kepala);
  l.tulis(h1, kHadir + 2, null, kepala);
  l.gabung(h1, kHadir, h1, kHadir + 2, kepala);
  for (final (i, label) in [(0, 'Sakit'), (1, 'Izin'), (2, 'Alpa')]) {
    l.tulis(h2, kHadir + i, label, kepala);
  }

  final sel = _gaya();
  final selNama = _gaya(rata: HorizontalAlign.Left);
  final siswa = rekap.siswa.toList()
    ..sort((a, b) => _abjad(a.fullName, b.fullName));

  b = h2 + 1;
  for (var i = 0; i < siswa.length; i++, b++) {
    final s = siswa[i];
    l.tulis(b, 0, i + 1, sel);
    l.tulis(b, 1, s.fullName.toUpperCase(), selNama);
    for (var m = 0; m < mapel.length; m++) {
      l.tulis(b, kMapel + m, s.nilai(mapel[m].subjectId), sel);
    }
    l.tulis(b, kJumlah, s.jumlah, sel);
    l.tulis(b, kRata, s.rataRata, sel);
    l.tulis(b, kRank, s.rank, sel);
    for (var h = 0; h < 3; h++) {
      l.tulis(b, kHadir + h, null, sel);
    }
  }

  final kaki = [
    ('JUMLAH', rekap.barisJumlah, null),
    ('RATA-RATA', rekap.barisRataRata, _rataKelas(rekap)),
  ];
  for (final (label, perMapel, rata) in kaki) {
    for (var kol = 0; kol <= kAkhir; kol++) {
      l.tulis(b, kol, null, sel);
    }
    l.tulis(b, 1, label, sel);
    for (var m = 0; m < mapel.length; m++) {
      l.tulis(b, kMapel + m, perMapel[mapel[m].subjectId], sel);
    }
    l.tulis(b, kRata, rata, sel);
    b++;
  }

  l.selesai();
  l.lebar([
    4.3,
    28,
    ...lebarMapel,
    8,
    9.5,
    6,
    6,
    6,
    6,
  ]);

  _isiKeteranganMapel(_Lembar(excel['Keterangan Mapel']), rekap, mapel);
  return _simpan(excel);
}

void _isiKeteranganMapel(
  _Lembar l,
  RekapKelas rekap,
  List<RekapKolomMapel> mapelTerurut,
) {
  final kepala = _gaya(tebal: true);
  final sel = _gaya();
  final selKiri = _gaya(rata: HorizontalAlign.Left);

  const judul = ['No', 'Mata Pelajaran', 'Guru Pengampu', 'Status Rekap'];
  for (var k = 0; k < judul.length; k++) {
    l.tulis(0, k, judul[k], kepala);
  }

  final semua = [
    for (final m in mapelTerurut) (m, 'Sudah dikirim'),
    for (final m in urutkanMapelBaku(rekap.mapelBelumDikirim))
      (m, 'Belum dikirim'),
  ];
  for (var i = 0; i < semua.length; i++) {
    final (m, status) = semua[i];
    final b = i + 1;
    l.tulis(b, 0, b, sel);
    l.tulis(b, 1, m.nama, selKiri);
    l.tulis(b, 2, m.guru, selKiri);
    l.tulis(b, 3, status, selKiri);
  }
  l.lebar([5, 30, 30, 16]);
}

double? _rataKelas(RekapKelas rekap) {
  final nilai =
      rekap.siswa.map((s) => s.rataRata).whereType<double>().toList();
  if (nilai.isEmpty) return null;
  return nilai.reduce((a, b) => a + b) / nilai.length;
}

// ── Menyimpan, membuka, membagikan ─────────────────────────────────

/// File rekap yang sudah ditulis ke penyimpanan perangkat.
class FileRekapExcel {
  const FileRekapExcel({required this.nama, required this.bytes, this.path});

  final String nama;
  final List<int> bytes;

  /// Null di web — di sana file langsung diunduh lewat [bagikan].
  final String? path;

  XFile get _xfile => path != null
      ? XFile(path!, mimeType: _mimeXlsx, name: nama)
      : XFile.fromData(Uint8List.fromList(bytes),
          mimeType: _mimeXlsx, name: nama);

  /// Membuka file di aplikasi spreadsheet (Excel, Google Sheets, WPS).
  /// Mengembalikan pesan galat bila tidak ada aplikasi yang bisa membukanya.
  Future<String?> buka() async {
    if (path == null) return 'Membuka file tidak didukung di sini.';
    final hasil = await OpenFile.open(path!, type: _mimeXlsx);
    if (hasil.type == ResultType.done) return null;
    if (hasil.type == ResultType.noAppToOpen) {
      return 'Belum ada aplikasi untuk membuka Excel. Pasang Microsoft '
          'Excel, Google Sheets, atau WPS Office terlebih dulu.';
    }
    return hasil.message;
  }

  Future<void> bagikan({required String keterangan}) async {
    await SharePlus.instance.share(
      ShareParams(files: [_xfile], subject: keterangan, text: keterangan),
    );
  }
}

/// Menyimpan file Excel sementara di perangkat agar bisa dibuka/dibagikan.
Future<FileRekapExcel> simpanExcel(String nama, List<int> bytes) async {
  if (kIsWeb) return FileRekapExcel(nama: nama, bytes: bytes);

  final folder = await getTemporaryDirectory();
  final file = File('${folder.path}${Platform.pathSeparator}$nama');
  await file.writeAsBytes(bytes, flush: true);
  return FileRekapExcel(nama: nama, bytes: bytes, path: file.path);
}
