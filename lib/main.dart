/// TEXTO - Transforming Environmental eXperiences into Textual Output
///
/// A privacy-first accessibility app for visually impaired and deaf users.
/// Provides OCR reading, live captions, object detection, sound alerts, and SOS features.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/di/injection_container.dart' as di;
import 'features/settings/presentation/providers/settings_provider.dart';
import 'shared/services/permission_service.dart';
import 'shared/services/storage_service.dart';
import 'shared/services/logging_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Initialize dependency injection
  await di.init();

  // Initialize core services
  await di.sl<StorageService>().init();
  await di.sl<LoggingService>().init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => di.sl<SettingsProvider>()),
        Provider<PermissionService>(create: (_) => di.sl<PermissionService>()),
        Provider<StorageService>(create: (_) => di.sl<StorageService>()),
        Provider<LoggingService>(create: (_) => di.sl<LoggingService>()),
      ],
      child: const TextoApp(),
    ),
  );
}
