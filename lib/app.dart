import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'features/settings/presentation/providers/settings_provider.dart';
import 'routes/app_router.dart';

/// Main application widget for TEXTO.
///
/// Configures theming with accessibility support, routing, and global settings.
class TextoApp extends StatelessWidget {
  const TextoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<SettingsProvider>(
      builder: (context, settings, child) {
        return MaterialApp(
          title: 'TEXTO',
          debugShowCheckedModeBanner: false,

          // Theme configuration with accessibility support
          theme: AppTheme.lightTheme(
            highContrast: settings.highContrastMode,
            largeText: settings.largeTextMode,
          ),
          darkTheme: AppTheme.darkTheme(
            highContrast: settings.highContrastMode,
            largeText: settings.largeTextMode,
          ),
          themeMode: settings.themeMode,

          // Accessibility settings
          builder: (context, child) {
            // Apply text scaling based on accessibility settings
            final mediaQueryData = MediaQuery.of(context);
            final textScaleFactor = settings.largeTextMode
                ? mediaQueryData.textScaler.scale(1.3)
                : mediaQueryData.textScaler.scale(1.0);

            return MediaQuery(
              data: mediaQueryData.copyWith(
                textScaler: TextScaler.linear(textScaleFactor),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },

          // Routing
          initialRoute: AppRouter.splash,
          onGenerateRoute: AppRouter.onGenerateRoute,
        );
      },
    );
  }
}
