import 'package:flutter/material.dart';

/// Palet warna resmi Kuisin sesuai Brand Guide:
/// - Oranye hangat (Main Accent)
/// - Krem lembut (Warm Cream Background)
/// - Cokelat tua (Poppins Rounded Text)
class AppColors {
  AppColors._();

  // Primary — Oranye Hangat (#FF6B00)
  static const Color primary = Color(0xFFFF6B00);
  static const Color primaryLight = Color(0xFFFF914D);
  static const Color primaryDark = Color(0xFFD95200);
  static const Color primaryContainer = Color(0xFFFFEBDC);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onPrimaryContainer = Color(0xFF4A1C00);

  // Secondary — Gold / Level Badge (#FFB800)
  static const Color secondary = Color(0xFFFFB800);
  static const Color secondaryLight = Color(0xFFFFD54F);
  static const Color secondaryDark = Color(0xFFE5A100);
  static const Color secondaryContainer = Color(0xFFFFF3CD);
  static const Color onSecondary = Color(0xFF1A1200);
  static const Color onSecondaryContainer = Color(0xFF4A3200);

  // Tertiary — Soft Peach Accent
  static const Color tertiary = Color(0xFFFF8A65);
  static const Color tertiaryContainer = Color(0xFFFFEBE5);

  // Neutral — Warm Cream & Dark Brown Text
  static const Color background = Color(0xFFFDF8EE); // Krem lembut
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFFFF5EA); // Krem container
  static const Color outline = Color(0xFFEADACD);
  static const Color outlineVariant = Color(0xFFF3E8DD);

  // On Surface & Typography (Cokelat Tua hangat)
  static const Color onSurface = Color(0xFF2E1E17);
  static const Color onSurfaceVariant = Color(0xFF756055);
  static const Color onBackground = Color(0xFF2E1E17);

  // Error — Soft Coral Red
  static const Color error = Color(0xFFEF4444);
  static const Color errorContainer = Color(0xFFFEE2E2);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color onErrorContainer = Color(0xFF7F1D1D);

  // Status
  static const Color success = Color(0xFF10B981);
  static const Color successContainer = Color(0xFFD1FAE5);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningContainer = Color(0xFFFEF3C7);
  static const Color info = Color(0xFF3B82F6);
  static const Color infoContainer = Color(0xFFDBEAFE);

  // Attempt Status Colors
  static const Color statusInProgress = Color(0xFF2563EB);
  static const Color statusInProgressBg = Color(0xFFEFF6FF);
  static const Color statusSubmitted = Color(0xFF9333EA);
  static const Color statusSubmittedBg = Color(0xFFF3E8FF);
  static const Color statusPendingGrading = Color(0xFFD97706);
  static const Color statusPendingGradingBg = Color(0xFFFEF3C7);
  static const Color statusGraded = Color(0xFF10B981);
  static const Color statusGradedBg = Color(0xFFD1FAE5);
  static const Color statusExpired = Color(0xFF6B7280);
  static const Color statusExpiredBg = Color(0xFFF3F4F6);

  // Shadow & Overlay
  static const Color shadow = Color(0x142E1E17);
  static const Color shadowMedium = Color(0x282E1E17);

  // White / Black
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
}
