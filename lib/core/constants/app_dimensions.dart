import 'package:flutter/material.dart';

/// Application-wide dimension constants.
///
/// Provides consistent spacing, sizing, and layout values across the app.
class AppDimensions {
  AppDimensions._();

  // Spacing
  static const double spacingXxs = 4.0;
  static const double spacingXs = 8.0;
  static const double spacingSm = 12.0;
  static const double spacingMd = 16.0;
  static const double spacingLg = 24.0;
  static const double spacingXl = 32.0;
  static const double spacingXxl = 48.0;

  // Border Radius
  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusLg = 16.0;
  static const double radiusXl = 24.0;
  static const double radiusRound = 100.0;

  // Button Sizes
  static const double buttonHeightSm = 40.0;
  static const double buttonHeightMd = 52.0;
  static const double buttonHeightLg = 64.0;
  static const double buttonHeightXl = 80.0;

  // Icon Sizes
  static const double iconSizeSm = 20.0;
  static const double iconSizeMd = 24.0;
  static const double iconSizeLg = 32.0;
  static const double iconSizeXl = 48.0;
  static const double iconSizeXxl = 64.0;

  // Feature Card Sizes
  static const double featureCardHeight = 160.0;
  static const double featureCardMinWidth = 150.0;

  // SOS Button
  static const double sosButtonSize = 120.0;

  // Camera Preview
  static const double overlayOpacity = 0.7;
  static const double boundingBoxWidth = 3.0;

  // Caption Display
  static const double captionFontSize = 24.0;
  static const double captionLineHeight = 1.4;
  static const int captionMaxLines = 5;

  // Breakpoints for responsive design
  static const double breakpointMobile = 600.0;
  static const double breakpointTablet = 900.0;
  static const double breakpointDesktop = 1200.0;

  // Page Padding
  static const EdgeInsets pagePadding = EdgeInsets.all(spacingMd);
  static const EdgeInsets pagePaddingHorizontal = EdgeInsets.symmetric(
    horizontal: spacingMd,
  );
  static const EdgeInsets pagePaddingVertical = EdgeInsets.symmetric(
    vertical: spacingMd,
  );

  // Card Padding
  static const EdgeInsets cardPadding = EdgeInsets.all(spacingMd);
  static const EdgeInsets cardPaddingLg = EdgeInsets.all(spacingLg);

  // Safe Area
  static const EdgeInsets safeAreaPadding = EdgeInsets.only(bottom: spacingXl);
}
