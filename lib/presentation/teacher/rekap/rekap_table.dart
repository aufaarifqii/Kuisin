// Tabel buku rekap: kolom identitas (No / Nama / Jenis Kelamin) membeku di kiri,
// kolom nilai digeser mendatar.
//
// Tabel sekolah selalu lebih lebar dari layar HP. Membekukan kolom nama
// membuat guru tetap tahu baris siapa yang sedang dilihat saat menggeser
// ke kolom paling kanan.

import 'package:flutter/material.dart';

import '../../../core/theme/warna_kuisin.dart';


const double _tinggiKepala = 27;
const double _tinggiBaris = 44;
const double _tinggiKaki = 38;

const double _lebarNo = 32;
const double _lebarNama = 108;
const double _lebarJk = 66;

String _jenisKelamin(String kode) => switch (kode) {
      'L' => 'Laki-laki',
      'P' => 'Perempuan',
      _ => kode,
    };

/// Satu kolom nilai.
class RekapKolom {
  const RekapKolom({
    required this.id,
    required this.label,
    this.judul,
    this.lebar = 48,
    this.tebal = false,
  });

  final String id;

  /// Teks di kepala kolom, mis. "1" atau "Matematika".
  final String label;

  /// Nama panjang untuk tooltip, mis. "Ulangan Harian Bab 2".
  final String? judul;

  final double lebar;

  /// Kolom ringkasan (Jumlah / Rata2 / Rank) ditebalkan agar mudah dicari.
  final bool tebal;
}

/// Kelompok kolom dengan satu judul di atasnya, mis. "Ulangan Harian".
class RekapGrup {
  const RekapGrup({required this.label, required this.kolom});

  /// Kosongkan untuk kolom ringkasan yang tidak butuh judul grup.
  final String label;
  final List<RekapKolom> kolom;

  double get lebar =>
      kolom.fold<double>(0, (total, k) => total + k.lebar);
}

/// Satu baris siswa.
class RekapBaris {
  const RekapBaris({
    required this.id,
    required this.no,
    required this.nama,
    this.jk,
    this.sel = const {},
    this.onTap,
  });

  final String id;
  final int no;
  final String nama;

  /// "L" / "P", atau null bila belum diisi.
  final String? jk;

  /// { kolomId: teks }. Kolom yang tidak ada isinya ditampilkan sebagai "–".
  final Map<String, String> sel;

  final VoidCallback? onTap;
}

/// Baris kaki tabel, mis. "JUMLAH" dan "RATA-RATA".
class RekapKaki {
  const RekapKaki({required this.label, this.sel = const {}});

  final String label;
  final Map<String, String> sel;
}

class RekapTable extends StatefulWidget {
  const RekapTable({
    super.key,
    required this.grup,
    required this.baris,
    this.kaki = const [],
    this.pakaiJk = false,
    this.labelDuaBaris = false,
  });

  final List<RekapGrup> grup;
  final List<RekapBaris> baris;
  final List<RekapKaki> kaki;

  /// Tampilkan kolom Jenis Kelamin di antara Nama dan kolom nilai.
  final bool pakaiJk;

  /// Kepala kolom dibuat dua baris, untuk label panjang seperti nama mapel.
  final bool labelDuaBaris;

  @override
  State<RekapTable> createState() => _RekapTableState();
}

class _RekapTableState extends State<RekapTable> {
  final _scroll = ScrollController();

  /// Bayangan pemisah hanya muncul setelah tabel benar-benar digeser,
  /// supaya tabel yang muat seluruhnya tetap terlihat rata.
  bool _tergeser = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final geser = _scroll.hasClients && _scroll.offset > 2;
      if (geser != _tergeser) setState(() => _tergeser = geser);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  double get _lebarBeku =>
      _lebarNo + _lebarNama + (widget.pakaiJk ? _lebarJk : 0);

  List<RekapKolom> get _semuaKolom =>
      [for (final g in widget.grup) ...g.kolom];

  double get _tinggiKepalaKolom =>
      widget.labelDuaBaris ? _tinggiKepala + 13 : _tinggiKepala;

  @override
  Widget build(BuildContext context) {
    final tinggiKepala = _tinggiKepala + _tinggiKepalaKolom;

    return Container(
      decoration: BoxDecoration(
        color: context.warna.permukaan,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.warna.tepi, width: 2),
        boxShadow: [
          BoxShadow(color: context.warna.bayanganKartu, offset: Offset(0, 4)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Blok beku: No / Nama / Jenis Kelamin ───────────
            SizedBox(
              width: _lebarBeku,
              child: Column(
                children: [
                  _kepalaBeku(tinggiKepala),
                  for (var i = 0; i < widget.baris.length; i++)
                    _barisBeku(widget.baris[i], i.isEven),
                  for (final k in widget.kaki) _kakiBeku(k),
                ],
              ),
            ),
            // Pemisah yang menegaskan kolom kiri sedang dibekukan.
            Container(
              width: _tergeser ? 1 : 0,
              height: tinggiKepala +
                  widget.baris.length * _tinggiBaris +
                  widget.kaki.length * _tinggiKaki,
              decoration: BoxDecoration(
                color: context.warna.tepi,
                boxShadow: _tergeser
                    ? const [
                        BoxShadow(
                          color: Color(0x1A000000),
                          blurRadius: 5,
                          offset: Offset(2, 0),
                        ),
                      ]
                    : null,
              ),
            ),
            // ── Blok geser: kolom nilai ────────────────────────
            Expanded(
              child: LayoutBuilder(builder: (context, c) {
                // Mapel yang baru punya satu-dua kuis lebih sempit dari layar.
                // Melebarkan isi sampai sisa ruang membuat garis selang-seling
                // baris tetap penuh, bukan terpotong di tengah tabel.
                final lebarKolom = _semuaKolom
                    .fold<double>(0, (total, k) => total + k.lebar);
                final lebar =
                    lebarKolom < c.maxWidth ? c.maxWidth : lebarKolom;

                return SingleChildScrollView(
                  controller: _scroll,
                  scrollDirection: Axis.horizontal,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _kepalaGrup(lebar),
                      _kepalaKolom(lebar),
                      for (var i = 0; i < widget.baris.length; i++)
                        _barisNilai(widget.baris[i], i.isEven, lebar),
                      for (final k in widget.kaki) _kakiNilai(k, lebar),
                    ],
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  // ── Kepala ──────────────────────────────────────────────────

  Widget _kepalaBeku(double tinggi) {
    return Container(
      height: tinggi,
      color: context.warna.aksenLembut,
      child: Row(
        children: [
          const _Teks('No', lebar: _lebarNo, kepala: true, rata: TextAlign.center),
          const _Teks('Nama', lebar: _lebarNama, kepala: true),
          if (widget.pakaiJk)
            const _Teks(
              'Jenis Kelamin',
              lebar: _lebarJk,
              kepala: true,
              rata: TextAlign.center,
              maxBaris: 2,
              ukuran: 10.5,
            ),
        ],
      ),
    );
  }

  Widget _kepalaGrup(double lebar) {
    return Container(
      height: _tinggiKepala,
      width: lebar,
      color: context.warna.aksenLembut,
      child: Row(
        children: [
          for (final g in widget.grup)
            Container(
              width: g.lebar,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(color: context.tepiNada(const Color(0xFFFFD9BC)), width: 1),
                ),
              ),
              child: Text(
                g.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .3,
                  color: context.warna.aksenTeks,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _kepalaKolom(double lebar) {
    return Container(
      height: _tinggiKepalaKolom,
      width: lebar,
      color: context.warna.aksenLembut,
      child: Row(
        children: [
          for (final k in _semuaKolom)
            Tooltip(
              message: k.judul ?? k.label,
              waitDuration: const Duration(milliseconds: 400),
              child: _Teks(
                k.label,
                lebar: k.lebar,
                kepala: true,
                rata: TextAlign.center,
                kiriGaris: true,
                maxBaris: widget.labelDuaBaris ? 2 : 1,
                ukuran: widget.labelDuaBaris ? 10.5 : null,
              ),
            ),
        ],
      ),
    );
  }

  // ── Baris siswa ─────────────────────────────────────────────

  BoxDecoration _dekorBaris(bool genap) => BoxDecoration(
        color: genap ? context.warna.permukaan : context.latarNada(const Color(0xFFFFFBF5)),
        border: Border(top: BorderSide(color: context.warna.tepi, width: 1)),
      );

  Widget _barisBeku(RekapBaris b, bool genap) {
    // Warna baris dipasang pada Material, bukan Container, supaya riak
    // sentuhan terlihat saat guru mengetuk baris untuk mengisi jenis kelamin.
    return Container(
      height: _tinggiBaris,
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.warna.tepi, width: 1)),
      ),
      child: Material(
        color: genap ? context.warna.permukaan : context.latarNada(const Color(0xFFFFFBF5)),
        child: InkWell(
          onTap: b.onTap,
          child: Row(
            children: [
              _Teks(
                '${b.no}',
                lebar: _lebarNo,
                rata: TextAlign.center,
                warna: context.warna.teksKedua,
                ukuran: 11.5,
              ),
              _Teks(b.nama, lebar: _lebarNama, tebal: true, ukuran: 12.5),
              if (widget.pakaiJk)
                _Teks(
                  b.jk == null ? '–' : _jenisKelamin(b.jk!),
                  lebar: _lebarJk,
                  rata: TextAlign.center,
                  ukuran: 11,
                  warna: b.jk == null
                      ? context.tepiNada(const Color(0xFFBFAE9E))
                      : context.warna.teksKedua,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _barisNilai(RekapBaris b, bool genap, double lebar) {
    return Container(
      height: _tinggiBaris,
      width: lebar,
      decoration: _dekorBaris(genap),
      child: Row(
        children: [
          for (final k in _semuaKolom)
            _Teks(
              b.sel[k.id] ?? '–',
              lebar: k.lebar,
              rata: TextAlign.center,
              kiriGaris: true,
              tebal: k.tebal,
              ukuran: k.tebal ? 12.5 : 12,
              warna: b.sel[k.id] == null
                  ? context.tepiNada(const Color(0xFFBFAE9E))
                  : (k.tebal ? context.warna.teks : context.warna.teksKedua),
            ),
        ],
      ),
    );
  }

  // ── Baris kaki ──────────────────────────────────────────────

  Widget _kakiBeku(RekapKaki k) {
    return Container(
      height: _tinggiKaki,
      decoration: BoxDecoration(
        color: context.latarNada(const Color(0xFFFFF6E8)),
        border: Border(top: BorderSide(color: context.warna.tepi, width: 1.5)),
      ),
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.only(left: 8),
      child: Text(
        k.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w900,
          letterSpacing: .3,
          color: context.warna.aksenTeks,
        ),
      ),
    );
  }

  Widget _kakiNilai(RekapKaki kaki, double lebar) {
    return Container(
      height: _tinggiKaki,
      width: lebar,
      decoration: BoxDecoration(
        color: context.latarNada(const Color(0xFFFFF6E8)),
        border: Border(top: BorderSide(color: context.warna.tepi, width: 1.5)),
      ),
      child: Row(
        children: [
          for (final k in _semuaKolom)
            _Teks(
              kaki.sel[k.id] ?? '',
              lebar: k.lebar,
              rata: TextAlign.center,
              kiriGaris: true,
              tebal: true,
              ukuran: 11,
              warna: context.warna.aksenTeks,
            ),
        ],
      ),
    );
  }
}

/// Sel teks dengan lebar tetap — lebar tetap inilah yang membuat blok beku
/// dan blok geser tetap sebaris.
class _Teks extends StatelessWidget {
  const _Teks(
    this.teks, {
    required this.lebar,
    this.kepala = false,
    this.tebal = false,
    this.rata = TextAlign.start,
    this.warna,
    this.ukuran,
    this.kiriGaris = false,
    this.maxBaris = 1,
  });

  final String teks;
  final int maxBaris;
  final double lebar;
  final bool kepala;
  final bool tebal;
  final TextAlign rata;
  final Color? warna;
  final double? ukuran;
  final bool kiriGaris;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: lebar,
      alignment: rata == TextAlign.center
          ? Alignment.center
          : Alignment.centerLeft,
      padding: EdgeInsets.symmetric(horizontal: rata == TextAlign.center ? 2 : 6),
      decoration: kiriGaris
          ? BoxDecoration(
              border: Border(
                left: BorderSide(color: context.warna.tepi, width: 1),
              ),
            )
          : null,
      child: Text(
        teks,
        maxLines: maxBaris,
        overflow: TextOverflow.ellipsis,
        textAlign: rata,
        style: TextStyle(
          height: maxBaris > 1 ? 1.15 : null,
          fontSize: ukuran ?? (kepala ? 11 : 12),
          fontWeight: kepala || tebal ? FontWeight.w900 : FontWeight.w600,
          letterSpacing: kepala ? .3 : 0,
          color: warna ?? (kepala ? context.warna.aksenTeks : context.warna.teks),
        ),
      ),
    );
  }
}
