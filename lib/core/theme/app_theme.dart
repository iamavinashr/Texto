import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Application theme configuration with accessibility support.
///
/// Provides light and dark themes with options for high contrast
/// and large text modes to enhance accessibility.
class AppTheme {
  AppTheme._();

  // Brand Colors
  static const Color _primaryColor = Color(0xFF2563EB);
  static const Color _primaryDark = Color(0xFF1D4ED8);
  static const Color _secondaryColor = Color(0xFF7C3AED);
  static const Color _accentColor = Color(0xFF06B6D4);

  // Semantic Colors
  static const Color _successColor = Color(0xFF10B981);
  static const Color _warningColor = Color(0xFFF59E0B);
  static const Color _errorColor = Color(0xFFEF4444);
  static const Color _sosColor = Color(0xFFDC2626);

  // High Contrast Colors
  static const Color _highContrastPrimary = Color(0xFF0000FF);
  static const Color _highContrastBackground = Color(0xFFFFFFFF);
  static const Color _highContrastText = Color(0xFF000000);
  static const Color _highContrastDarkBackground = Color(0xFF000000);
  static const Color _highContrastDarkText = Color(0xFFFFFFFF);

  /// Creates the light theme with optional accessibility enhancements.
  static ThemeData lightTheme({
    bool highContrast = false,
    bool largeText = false,
  }) {
    final baseTextTheme = GoogleFonts.interTextTheme();
    final textTheme = _buildTextTheme(
      baseTextTheme,
      largeText,
      highContrast,
      false,
    );

    final primaryColor = highContrast ? _highContrastPrimary : _primaryColor;
    final backgroundColor = highContrast
        ? _highContrastBackground
        : Colors.grey[50]!;
    final surfaceColor = highContrast ? Colors.white : Colors.white;
    final textColor = highContrast ? _highContrastText : Colors.grey[900]!;

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: backgroundColor,

      colorScheme: ColorScheme.light(
        primary: primaryColor,
        secondary: highContrast ? _highContrastPrimary : _secondaryColor,
        tertiary: highContrast ? _highContrastPrimary : _accentColor,
        surface: surfaceColor,
        error: _errorColor,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: textColor,
        onError: Colors.white,
      ),

      textTheme: textTheme,

      appBarTheme: AppBarTheme(
        backgroundColor: surfaceColor,
        foregroundColor: textColor,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryColor,
          minimumSize: const Size(double.infinity, 56),
          side: BorderSide(color: primaryColor, width: highContrast ? 3 : 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),

      cardTheme: CardThemeData(
        color: surfaceColor,
        elevation: highContrast ? 0 : 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: highContrast
              ? BorderSide(color: textColor, width: 2)
              : BorderSide.none,
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.grey[100],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: highContrast
              ? BorderSide(color: textColor, width: 2)
              : BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: highContrast
              ? BorderSide(color: textColor, width: 2)
              : BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primaryColor, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),

      iconTheme: IconThemeData(color: textColor, size: largeText ? 28 : 24),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        extendedTextStyle: textTheme.labelLarge,
      ),

      dividerTheme: DividerThemeData(
        color: highContrast ? textColor : Colors.grey[300],
        thickness: highContrast ? 2 : 1,
      ),
    );
  }

  /// Creates the dark theme with optional accessibility enhancements.
  static ThemeData darkTheme({
    bool highContrast = false,
    bool largeText = false,
  }) {
    final baseTextTheme = GoogleFonts.interTextTheme();
    final textTheme = _buildTextTheme(
      baseTextTheme,
      largeText,
      highContrast,
      true,
    );

    final primaryColor = highContrast ? const Color(0xFF4DA6FF) : _primaryColor;
    final backgroundColor = highContrast
        ? _highContrastDarkBackground
        : const Color(0xFF121212);
    final surfaceColor = highContrast
        ? const Color(0xFF1A1A1A)
        : const Color(0xFF1E1E1E);
    final textColor = highContrast ? _highContrastDarkText : Colors.grey[100]!;

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: backgroundColor,

      colorScheme: ColorScheme.dark(
        primary: primaryColor,
        secondary: highContrast ? const Color(0xFF9D7AFF) : _secondaryColor,
        tertiary: highContrast ? const Color(0xFF4DD4E7) : _accentColor,
        surface: surfaceColor,
        error: _errorColor,
        onPrimary: highContrast ? Colors.black : Colors.white,
        onSecondary: Colors.white,
        onSurface: textColor,
        onError: Colors.white,
      ),

      textTheme: textTheme,

      appBarTheme: AppBarTheme(
        backgroundColor: surfaceColor,
        foregroundColor: textColor,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: highContrast ? Colors.black : Colors.white,
          minimumSize: const Size(double.infinity, 56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryColor,
          minimumSize: const Size(double.infinity, 56),
          side: BorderSide(color: primaryColor, width: highContrast ? 3 : 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),

      cardTheme: CardThemeData(
        color: surfaceColor,
        elevation: highContrast ? 0 : 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: highContrast
              ? BorderSide(color: textColor, width: 2)
              : BorderSide.none,
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF2A2A2A),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: highContrast
              ? BorderSide(color: textColor, width: 2)
              : BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: highContrast
              ? BorderSide(color: textColor, width: 2)
              : BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primaryColor, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),

      iconTheme: IconThemeData(color: textColor, size: largeText ? 28 : 24),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primaryColor,
        foregroundColor: highContrast ? Colors.black : Colors.white,
        extendedTextStyle: textTheme.labelLarge,
      ),

      dividerTheme: DividerThemeData(
        color: highContrast ? textColor : Colors.grey[700],
        thickness: highContrast ? 2 : 1,
      ),
    );
  }

  /// Builds text theme with accessibility adjustments.
  static TextTheme _buildTextTheme(
    TextTheme baseTheme,
    bool largeText,
    bool highContrast,
    bool isDark,
  ) {
    final textColor = isDark
        ? (highContrast ? _highContrastDarkText : Colors.grey[100]!)
        : (highContrast ? _highContrastText : Colors.grey[900]!);

    final scaleFactor = largeText ? 1.2 : 1.0;
    final fontWeight = highContrast ? FontWeight.w600 : FontWeight.normal;

    return baseTheme.copyWith(
      displayLarge: baseTheme.displayLarge?.copyWith(
        fontSize: 57 * scaleFactor,
        fontWeight: FontWeight.bold,
        color: textColor,
      ),
      displayMedium: baseTheme.displayMedium?.copyWith(
        fontSize: 45 * scaleFactor,
        fontWeight: FontWeight.bold,
        color: textColor,
      ),
      displaySmall: baseTheme.displaySmall?.copyWith(
        fontSize: 36 * scaleFactor,
        fontWeight: FontWeight.bold,
        color: textColor,
      ),
      headlineLarge: baseTheme.headlineLarge?.copyWith(
        fontSize: 32 * scaleFactor,
        fontWeight: FontWeight.w600,
        color: textColor,
      ),
      headlineMedium: baseTheme.headlineMedium?.copyWith(
        fontSize: 28 * scaleFactor,
        fontWeight: FontWeight.w600,
        color: textColor,
      ),
      headlineSmall: baseTheme.headlineSmall?.copyWith(
        fontSize: 24 * scaleFactor,
        fontWeight: FontWeight.w600,
        color: textColor,
      ),
      titleLarge: baseTheme.titleLarge?.copyWith(
        fontSize: 22 * scaleFactor,
        fontWeight: FontWeight.w600,
        color: textColor,
      ),
      titleMedium: baseTheme.titleMedium?.copyWith(
        fontSize: 16 * scaleFactor,
        fontWeight: FontWeight.w500,
        color: textColor,
      ),
      titleSmall: baseTheme.titleSmall?.copyWith(
        fontSize: 14 * scaleFactor,
        fontWeight: FontWeight.w500,
        color: textColor,
      ),
      bodyLarge: baseTheme.bodyLarge?.copyWith(
        fontSize: 16 * scaleFactor,
        fontWeight: fontWeight,
        color: textColor,
      ),
      bodyMedium: baseTheme.bodyMedium?.copyWith(
        fontSize: 14 * scaleFactor,
        fontWeight: fontWeight,
        color: textColor,
      ),
      bodySmall: baseTheme.bodySmall?.copyWith(
        fontSize: 12 * scaleFactor,
        fontWeight: fontWeight,
        color: textColor.withValues(alpha: 0.8),
      ),
      labelLarge: baseTheme.labelLarge?.copyWith(
        fontSize: 16 * scaleFactor,
        fontWeight: FontWeight.w600,
        color: textColor,
      ),
      labelMedium: baseTheme.labelMedium?.copyWith(
        fontSize: 14 * scaleFactor,
        fontWeight: FontWeight.w500,
        color: textColor,
      ),
      labelSmall: baseTheme.labelSmall?.copyWith(
        fontSize: 12 * scaleFactor,
        fontWeight: FontWeight.w500,
        color: textColor,
      ),
    );
  }

  /// Gets the SOS button color (always high visibility red).
  static Color get sosColor => _sosColor;

  /// Gets the success color for positive feedback.
  static Color get successColor => _successColor;

  /// Gets the warning color for caution states.
  static Color get warningColor => _warningColor;

  /// Gets the error color for error states.
  static Color get errorColor => _errorColor;
}
