import 'package:get_it/get_it.dart';

import '../../features/settings/presentation/providers/settings_provider.dart';
import '../../shared/services/logging_service.dart';
import '../../shared/services/permission_service.dart';
import '../../shared/services/speech_service.dart';
import '../../shared/services/storage_service.dart';
import '../../shared/services/vision_service.dart';
import '../../shared/services/detection_service.dart';
import '../../shared/services/sound_alert_service.dart';
import '../../shared/services/sos_service.dart';
import '../../shared/services/location_service.dart';
import '../../shared/services/model_manager.dart';

/// Global service locator instance.
final sl = GetIt.instance;

/// Initializes all dependencies for the application.
///
/// Call this before runApp() to ensure all services are available.
Future<void> init() async {
  // Core Services
  sl.registerLazySingleton<LoggingService>(() => LoggingServiceImpl());
  sl.registerLazySingleton<StorageService>(() => StorageServiceImpl());
  sl.registerLazySingleton<PermissionService>(() => PermissionServiceImpl());

  // ML Services
  sl.registerLazySingleton<ModelManager>(() => ModelManagerImpl());
  sl.registerLazySingleton<VisionService>(
    () => VisionServiceImpl(loggingService: sl<LoggingService>()),
  );
  sl.registerLazySingleton<SpeechService>(
    () => SpeechServiceImpl(loggingService: sl<LoggingService>()),
  );
  sl.registerLazySingleton<DetectionService>(
    () => DetectionServiceImpl(loggingService: sl<LoggingService>()),
  );
  sl.registerLazySingleton<SoundAlertService>(
    () => SoundAlertServiceImpl(loggingService: sl<LoggingService>()),
  );

  // Location & SOS
  sl.registerLazySingleton<LocationService>(() => LocationServiceImpl());
  sl.registerLazySingleton<SosService>(
    () => SosServiceImpl(
      locationService: sl<LocationService>(),
      storageService: sl<StorageService>(),
      loggingService: sl<LoggingService>(),
    ),
  );

  // Providers
  sl.registerLazySingleton<SettingsProvider>(
    () => SettingsProvider(storageService: sl<StorageService>()),
  );
}
