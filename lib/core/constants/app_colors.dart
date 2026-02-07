import 'package:flutter/material.dart';

/// Application-wide color constants.
///
/// Provides semantic color values for consistent theming.
class AppColors {
  AppColors._();

  // Primary Brand Colors
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryLight = Color(0xFF3B82F6);
  static const Color primaryDark = Color(0xFF1D4ED8);

  // Secondary Colors
  static const Color secondary = Color(0xFF7C3AED);
  static const Color secondaryLight = Color(0xFF8B5CF6);
  static const Color secondaryDark = Color(0xFF6D28D9);

  // Accent Colors
  static const Color accent = Color(0xFF06B6D4);
  static const Color accentLight = Color(0xFF22D3EE);
  static const Color accentDark = Color(0xFF0891B2);

  // Semantic Colors
  static const Color success = Color(0xFF10B981);
  static const Color successLight = Color(0xFF34D399);
  static const Color successDark = Color(0xFF059669);

  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFBBF24);
  static const Color warningDark = Color(0xFFD97706);

  static const Color error = Color(0xFFEF4444);
  static const Color errorLight = Color(0xFFF87171);
  static const Color errorDark = Color(0xFFDC2626);

  // SOS Colors
  static const Color sos = Color(0xFFDC2626);
  static const Color sosLight = Color(0xFFEF4444);
  static const Color sosDark = Color(0xFFB91C1C);

  // Feature Colors (for feature cards on home screen)
  static const Color ocrReader = Color(0xFF3B82F6);
  static const Color liveCaptions = Color(0xFF10B981);
  static const Color detection = Color(0xFF8B5CF6);
  static const Color soundAlerts = Color(0xFFF59E0B);

  // Neutral Colors
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);

  // Light Theme Neutrals
  static const Color backgroundLight = Color(0xFFF8FAFC);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color textPrimaryLight = Color(0xFF1E293B);
  static const Color textSecondaryLight = Color(0xFF64748B);
  static const Color borderLight = Color(0xFFE2E8F0);

  // Dark Theme Neutrals
  static const Color backgroundDark = Color(0xFF0F172A);
  static const Color surfaceDark = Color(0xFF1E293B);
  static const Color textPrimaryDark = Color(0xFFF8FAFC);
  static const Color textSecondaryDark = Color(0xFF94A3B8);
  static const Color borderDark = Color(0xFF334155);

  // High Contrast Colors
  static const Color highContrastPrimary = Color(0xFF0000FF);
  static const Color highContrastBackground = Color(0xFFFFFFFF);
  static const Color highContrastText = Color(0xFF000000);
  static const Color highContrastDarkBackground = Color(0xFF000000);
  static const Color highContrastDarkText = Color(0xFFFFFFFF);

  // Overlay Colors
  static const Color overlayLight = Color(0x80FFFFFF);
  static const Color overlayDark = Color(0x80000000);
  static const Color scrim = Color(0x52000000);

  // Detection Overlay Colors
  static const Color boundingBoxPerson = Color(0xFF10B981);
  static const Color boundingBoxObject = Color(0xFF3B82F6);
  static const Color boundingBoxDefault = Color(0xFFF59E0B);
}
