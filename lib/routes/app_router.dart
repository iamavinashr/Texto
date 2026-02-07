import 'package:flutter/material.dart';

import '../features/onboarding/presentation/pages/onboarding_page.dart';
import '../features/onboarding/presentation/pages/splash_page.dart';
import '../features/home/presentation/pages/home_page.dart';
import '../features/ocr_reader/presentation/pages/ocr_reader_page.dart';
import '../features/live_captions/presentation/pages/live_captions_page.dart';
import '../features/detection/presentation/pages/detection_page.dart';
import '../features/sound_alerts/presentation/pages/sound_alerts_page.dart';
import '../features/sos/presentation/pages/sos_page.dart';
import '../features/settings/presentation/pages/settings_page.dart';

/// Application router configuration.
///
/// Manages all navigation routes with semantic names for accessibility.
class AppRouter {
  AppRouter._();

  // Route names
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String home = '/home';
  static const String ocrReader = '/ocr-reader';
  static const String liveCaptions = '/live-captions';
  static const String detection = '/detection';
  static const String soundAlerts = '/sound-alerts';
  static const String sos = '/sos';
  static const String settings = '/settings';

  /// Generates routes based on route settings.
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splash:
        return _buildRoute(
          const SplashPage(),
          settings,
          semanticLabel: 'Splash Screen',
        );

      case onboarding:
        return _buildRoute(
          const OnboardingPage(),
          settings,
          semanticLabel: 'Onboarding',
        );

      case home:
        return _buildRoute(
          const HomePage(),
          settings,
          semanticLabel: 'Home Screen',
        );

      case ocrReader:
        return _buildRoute(
          const OcrReaderPage(),
          settings,
          semanticLabel: 'OCR Reader',
        );

      case liveCaptions:
        return _buildRoute(
          const LiveCaptionsPage(),
          settings,
          semanticLabel: 'Live Captions',
        );

      case detection:
        return _buildRoute(
          const DetectionPage(),
          settings,
          semanticLabel: 'Object Detection',
        );

      case soundAlerts:
        return _buildRoute(
          const SoundAlertsPage(),
          settings,
          semanticLabel: 'Sound Alerts',
        );

      case AppRouter.sos:
        return _buildRoute(
          const SosPage(),
          settings,
          semanticLabel: 'SOS Emergency',
        );

      case AppRouter.settings:
        return _buildRoute(
          const SettingsPage(),
          settings,
          semanticLabel: 'Settings',
        );

      default:
        return _buildRoute(
          const HomePage(),
          settings,
          semanticLabel: 'Home Screen',
        );
    }
  }

  /// Builds a route with semantic labeling for accessibility.
  static MaterialPageRoute<T> _buildRoute<T>(
    Widget page,
    RouteSettings settings, {
    required String semanticLabel,
  }) {
    return MaterialPageRoute<T>(
      builder: (context) => Semantics(label: semanticLabel, child: page),
      settings: settings,
    );
  }

  /// Navigates to a named route.
  static Future<T?> navigateTo<T>(
    BuildContext context,
    String routeName, {
    Object? arguments,
  }) {
    return Navigator.of(context).pushNamed<T>(routeName, arguments: arguments);
  }

  /// Replaces the current route with a named route.
  static Future<T?> replaceTo<T>(
    BuildContext context,
    String routeName, {
    Object? arguments,
  }) {
    return Navigator.of(
      context,
    ).pushReplacementNamed<T, dynamic>(routeName, arguments: arguments);
  }

  /// Navigates to a route and removes all previous routes.
  static Future<T?> navigateAndClear<T>(
    BuildContext context,
    String routeName, {
    Object? arguments,
  }) {
    return Navigator.of(context).pushNamedAndRemoveUntil<T>(
      routeName,
      (route) => false,
      arguments: arguments,
    );
  }

  /// Pops the current route.
  static void pop<T>(BuildContext context, [T? result]) {
    Navigator.of(context).pop(result);
  }

  /// Checks if we can pop the current route.
  static bool canPop(BuildContext context) {
    return Navigator.of(context).canPop();
  }
}
