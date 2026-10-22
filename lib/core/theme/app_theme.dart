import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/app_colors.dart';
import 'warna_kuisin.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme => _bangun(WarnaKuisin.terang, Brightness.light);

  /// Mode gelap (PRD §3.2). Hanya layar yang sudah memakai `context.warna`
  /// yang ikut gelap; lihat `temaGelapSiap` di mode_tema.dart.
  static ThemeData get darkTheme => _bangun(WarnaKuisin.gelap, Brightness.dark);

  static ThemeData _bangun(WarnaKuisin w, Brightness kecerahan) {
    final gelap = kecerahan == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: kecerahan,
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      primaryContainer: w.aksenLembut,
      onPrimaryContainer: gelap ? w.teks : AppColors.onPrimaryContainer,
      secondary: AppColors.secondary,
      onSecondary: AppColors.onSecondary,
      secondaryContainer: gelap ? const Color(0xFF3A2F14) : AppColors.secondaryContainer,
      onSecondaryContainer: gelap ? const Color(0xFFF3DFA6) : AppColors.onSecondaryContainer,
      tertiary: AppColors.tertiary,
      onTertiary: AppColors.white,
      tertiaryContainer: gelap ? w.permukaanLembut : AppColors.tertiaryContainer,
      onTertiaryContainer: w.teks,
      error: AppColors.error,
      onError: AppColors.onError,
      errorContainer: w.galatLembut,
      onErrorContainer: gelap ? const Color(0xFFF5B4B4) : AppColors.onErrorContainer,
      surface: w.permukaan,
      onSurface: w.teks,
      surfaceContainerHighest: w.permukaanLembut,
      onSurfaceVariant: w.teksKedua,
      outline: gelap ? w.tepi : AppColors.outline,
      outlineVariant: gelap ? const Color(0xFF3A2C22) : AppColors.outlineVariant,
      shadow: AppColors.shadow,
      scrim: AppColors.shadow,
      inverseSurface: w.teks,
      onInverseSurface: w.permukaan,
      inversePrimary: AppColors.primaryLight,
    );

    final textTheme = _buildTextTheme(w.teks);

    return ThemeData(
      useMaterial3: true,
      brightness: kecerahan,
      colorScheme: colorScheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: w.latar,
      extensions: [w],

      // AppBar
      appBarTheme: AppBarTheme(
        backgroundColor: w.latar,
        foregroundColor: w.teks,
        elevation: 0,
        scrolledUnderElevation: 0,
        shadowColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: w.teks,
          fontWeight: FontWeight.w700,
        ),
        iconTheme: IconThemeData(color: w.teks),
      ),

      // Card
      cardTheme: CardThemeData(
        color: w.permukaan,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: BorderSide(color: w.tepi, width: 2),
        ),
        margin: EdgeInsets.zero,
      ),

      // ElevatedButton
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 17),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ),

      // OutlinedButton
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary, width: 2),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 17),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ),

      // TextButton
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: gelap ? w.aksenTeks : AppColors.primary,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),

      // FilledButton
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 17),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ),

      // InputDecoration
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: w.permukaan,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: w.tepi, width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: w.tepi, width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: AppColors.error, width: 2),
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: w.teksKedua,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: w.teksKedua.withAlpha(140),
        ),
        errorStyle: textTheme.bodySmall?.copyWith(color: AppColors.error),
      ),

      // BottomNav
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: w.permukaan,
        indicatorColor: w.aksenLembut,
        indicatorShape: const StadiumBorder(),
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return textTheme.labelMedium?.copyWith(
              color: gelap ? w.teks : AppColors.onPrimaryContainer,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            );
          }
          return textTheme.labelMedium?.copyWith(
            color: w.teksKedua,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: AppColors.primary, size: 26);
          }
          return IconThemeData(color: w.teksKedua, size: 24);
        }),
        elevation: 0,
        height: 72,
        shadowColor: Colors.transparent,
      ),

      // FAB
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        elevation: 4,
        shape: StadiumBorder(side: BorderSide(color: AppColors.primaryDark, width: 2)),
      ),

      // Divider
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),

      // Dialog
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: w.tepi, width: 2),
        ),
        backgroundColor: w.permukaan,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          color: w.teks,
        ),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: w.teksKedua,
        ),
      ),

      // Chip
      chipTheme: ChipThemeData(
        backgroundColor: w.permukaan,
        selectedColor: AppColors.primary,
        side: BorderSide(color: w.tepi, width: 2),
        shape: const StadiumBorder(),
        labelStyle: textTheme.labelLarge,
      ),

      // Snackbar
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: gelap ? w.permukaanLembut : AppColors.onSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: gelap ? w.teks : AppColors.white,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),

      // Bottom sheet
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: w.latar,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
      ),

      // Progress Indicator
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: w.aksenLembut,
        circularTrackColor: w.aksenLembut,
      ),
    );
  }

  /// TextTheme berbasis Poppins (Sesuai Poppins Rounded pada Brand Guide Kuisin)
  static TextTheme _buildTextTheme(Color warna) {
    TextStyle p(double size, FontWeight weight) =>
        GoogleFonts.poppins(fontSize: size, fontWeight: weight, color: warna);
    return TextTheme(
      displayLarge: p(52, FontWeight.w800),
      displayMedium: p(42, FontWeight.w800),
      displaySmall: p(34, FontWeight.w800),
      headlineLarge: p(30, FontWeight.w800),
      headlineMedium: p(26, FontWeight.w700),
      headlineSmall: p(22, FontWeight.w700),
      titleLarge: p(20, FontWeight.w700),
      titleMedium: p(16, FontWeight.w600),
      titleSmall: p(14, FontWeight.w600),
      bodyLarge: p(16, FontWeight.w400),
      bodyMedium: p(14, FontWeight.w400),
      bodySmall: p(12, FontWeight.w400),
      labelLarge: p(14, FontWeight.w700),
      labelMedium: p(12, FontWeight.w600),
      labelSmall: p(10, FontWeight.w600),
    );
  }
}
