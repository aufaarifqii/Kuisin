import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

/// Warna Kuisin yang berubah mengikuti mode terang/gelap.
///
/// Layar baru dan layar yang sudah dipindahkan ke dark mode mengambil warna
/// lewat `context.warna`, bukan `AppColors` langsung. Warna merek yang sama
/// di kedua mode (oranye `AppColors.primary`, hijau sukses, merah galat)
/// tetap boleh memakai `AppColors`.
///
/// Nilai gelap mengikuti PRD §3.2.
@immutable
class WarnaKuisin extends ThemeExtension<WarnaKuisin> {
  const WarnaKuisin({
    required this.latar,
    required this.permukaan,
    required this.permukaanLembut,
    required this.tepi,
    required this.tepiAksen,
    required this.bayanganKartu,
    required this.teks,
    required this.teksKedua,
    required this.aksenLembut,
    required this.aksenTeks,
    required this.galatLembut,
    required this.suksesLembut,
    required this.infoLembut,
  });

  /// Latar layar (krem / cokelat sangat gelap).
  final Color latar;

  /// Kartu dan kolom isian.
  final Color permukaan;

  /// Kartu sekunder, kotak kode, bagian bawah gradien.
  final Color permukaanLembut;

  /// Garis tepi kartu dan kolom (krem #F6E3CC di mode terang).
  final Color tepi;

  /// Tepi oranye pucat, mis. kotak kode verifikasi (#FFD2AE).
  final Color tepiAksen;

  /// Bayangan solid di bawah kartu "puffy" (#F3DEC4).
  final Color bayanganKartu;

  final Color teks;
  final Color teksKedua;

  /// Latar chip/ikon oranye pucat (#FFEBDC), juga puncak gradien layar.
  final Color aksenLembut;

  /// Teks oranye di atas latar biasa; lebih terang di mode gelap agar
  /// tetap terbaca.
  final Color aksenTeks;

  final Color galatLembut;
  final Color suksesLembut;
  final Color infoLembut;

  static const terang = WarnaKuisin(
    latar: AppColors.background,
    permukaan: AppColors.surface,
    permukaanLembut: AppColors.surfaceVariant,
    tepi: Color(0xFFF6E3CC),
    tepiAksen: Color(0xFFFFD2AE),
    bayanganKartu: Color(0xFFF3DEC4),
    teks: AppColors.onSurface,
    teksKedua: AppColors.onSurfaceVariant,
    aksenLembut: AppColors.primaryContainer,
    aksenTeks: AppColors.primaryDark,
    galatLembut: AppColors.errorContainer,
    suksesLembut: AppColors.successContainer,
    infoLembut: AppColors.infoContainer,
  );

  static const gelap = WarnaKuisin(
    latar: Color(0xFF1B1410),
    permukaan: Color(0xFF261C16),
    permukaanLembut: Color(0xFF2F231B),
    tepi: Color(0xFF4A382C),
    tepiAksen: Color(0xFF7A4A26),
    bayanganKartu: Color(0xFF0F0A07),
    teks: Color(0xFFF6EADF),
    teksKedua: Color(0xFFC4AE9F),
    aksenLembut: Color(0xFF3A2619),
    aksenTeks: Color(0xFFFF9A4D),
    galatLembut: Color(0xFF3B1A1A),
    suksesLembut: Color(0xFF12301F),
    infoLembut: Color(0xFF172840),
  );

  @override
  WarnaKuisin copyWith({
    Color? latar,
    Color? permukaan,
    Color? permukaanLembut,
    Color? tepi,
    Color? tepiAksen,
    Color? bayanganKartu,
    Color? teks,
    Color? teksKedua,
    Color? aksenLembut,
    Color? aksenTeks,
    Color? galatLembut,
    Color? suksesLembut,
    Color? infoLembut,
  }) {
    return WarnaKuisin(
      latar: latar ?? this.latar,
      permukaan: permukaan ?? this.permukaan,
      permukaanLembut: permukaanLembut ?? this.permukaanLembut,
      tepi: tepi ?? this.tepi,
      tepiAksen: tepiAksen ?? this.tepiAksen,
      bayanganKartu: bayanganKartu ?? this.bayanganKartu,
      teks: teks ?? this.teks,
      teksKedua: teksKedua ?? this.teksKedua,
      aksenLembut: aksenLembut ?? this.aksenLembut,
      aksenTeks: aksenTeks ?? this.aksenTeks,
      galatLembut: galatLembut ?? this.galatLembut,
      suksesLembut: suksesLembut ?? this.suksesLembut,
      infoLembut: infoLembut ?? this.infoLembut,
    );
  }

  @override
  WarnaKuisin lerp(WarnaKuisin? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return WarnaKuisin(
      latar: l(latar, other.latar),
      permukaan: l(permukaan, other.permukaan),
      permukaanLembut: l(permukaanLembut, other.permukaanLembut),
      tepi: l(tepi, other.tepi),
      tepiAksen: l(tepiAksen, other.tepiAksen),
      bayanganKartu: l(bayanganKartu, other.bayanganKartu),
      teks: l(teks, other.teks),
      teksKedua: l(teksKedua, other.teksKedua),
      aksenLembut: l(aksenLembut, other.aksenLembut),
      aksenTeks: l(aksenTeks, other.aksenTeks),
      galatLembut: l(galatLembut, other.galatLembut),
      suksesLembut: l(suksesLembut, other.suksesLembut),
      infoLembut: l(infoLembut, other.infoLembut),
    );
  }
}

extension WarnaKuisinContext on BuildContext {
  /// Warna Kuisin untuk mode yang sedang aktif.
  WarnaKuisin get warna =>
      Theme.of(this).extension<WarnaKuisin>() ?? WarnaKuisin.terang;

  bool get modeGelap => Theme.of(this).brightness == Brightness.dark;

  // Palet pastel (kotak kuis/kelas/status hijau, kuning, oranye muda).
  // Di mode terang semuanya mengembalikan warna asli, jadi tampilan terang
  // tidak berubah; di mode gelap warnanya diturunkan dari warna aslinya.

  /// Latar pastel, mis. #D1FAE5 -> rona hijau redup di atas kartu gelap.
  Color latarNada(Color pastel) => modeGelap
      ? Color.alphaBlend(pastel.withAlpha(40), warna.permukaan)
      : pastel;

  /// Tepi atau bayangan berwarna, mis. #A7F0CC.
  Color tepiNada(Color warnaTepi) => modeGelap
      ? Color.alphaBlend(warnaTepi.withAlpha(95), warna.permukaan)
      : warnaTepi;

  /// Teks/ikon gelap yang ditaruh di atas pastel, mis. hijau tua #065F46
  /// -> hijau muda yang terbaca di atas latar gelap.
  Color teksNada(Color warnaTeks) {
    if (!modeGelap) return warnaTeks;
    final hsl = HSLColor.fromColor(warnaTeks);
    return hsl
        .withLightness(0.76)
        .withSaturation((hsl.saturation * 0.85).clamp(0.0, 1.0))
        .toColor();
  }
}
