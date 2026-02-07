import 'dart:async';

import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:vibration/vibration.dart';

import 'logging_service.dart';

/// Sound event types that can be detected.
enum SoundEventType {
  alarm, // Smoke/CO alarm
  doorbell, // Doorbell ring
  babyCry, // Baby crying
  horn, // Traffic horn
  unknown,
}

/// A detected sound event.
class SoundEvent {
  final SoundEventType type;
  final double confidence;
  final DateTime timestamp;
  final String label;

  SoundEvent({
    required this.type,
    required this.confidence,
    required this.label,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  /// Returns a human-readable description of the event.
  String get description {
    switch (type) {
      case SoundEventType.alarm:
        return 'Alarm detected! Please check for smoke or CO alert.';
      case SoundEventType.doorbell:
        return 'Doorbell detected! Someone is at the door.';
      case SoundEventType.babyCry:
        return 'Baby crying detected! Please check on the baby.';
      case SoundEventType.horn:
        return 'Traffic horn detected! Be aware of vehicles.';
      case SoundEventType.unknown:
        return 'Unknown sound detected.';
    }
  }
}

/// Service for sound event classification.
abstract class SoundAlertService {
  Future<void> init();
  Future<void> startListening();
  Future<void> stopListening();
  bool get isListening;
  Stream<SoundEvent> get soundEventStream;
  void setConfidenceThreshold(double threshold);
  double get confidenceThreshold;
  Future<void> vibrate();
  Future<void> dispose();
}

/// Implementation of [SoundAlertService] using YAMNet.
class SoundAlertServiceImpl implements SoundAlertService {
  final LoggingService _loggingService;

  bool _isInitialized = false;
  bool _isListening = false;
  double _confidenceThreshold = 0.3;

  Interpreter? _interpreter;

  final StreamController<SoundEvent> _eventController =
      StreamController<SoundEvent>.broadcast();

  // YAMNet class indices for our target sounds
  static const Map<int, SoundEventType> _targetClasses = {
    400: SoundEventType.alarm, // Fire alarm
    401: SoundEventType.alarm, // Smoke detector
    316: SoundEventType.doorbell, // Doorbell
    317: SoundEventType.doorbell, // Ding
    25: SoundEventType.babyCry, // Baby cry
    26: SoundEventType.babyCry, // Infant cry
    340: SoundEventType.horn, // Car horn
    341: SoundEventType.horn, // Honking
  };

  SoundAlertServiceImpl({required LoggingService loggingService})
    : _loggingService = loggingService;

  @override
  Future<void> init() async {
    if (_isInitialized) return;

    try {
      // Load YAMNet model
      _interpreter = await Interpreter.fromAsset('models/yamnet.tflite');

      _isInitialized = true;
      _loggingService.info(
        'SoundAlertService initialized',
        tag: 'SoundAlertService',
      );
    } catch (e, stackTrace) {
      _loggingService.error(
        'Failed to initialize SoundAlertService: $e',
        tag: 'SoundAlertService',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> startListening() async {
    if (_isListening) return;

    if (!_isInitialized) {
      await init();
    }

    _isListening = true;
    _loggingService.info(
      'Started listening for sound events (Audio capture unavailable)',
      tag: 'SoundAlertService',
    );

    // Note: Audio stream capture requires 'mic_stream' or 'record' package
    // Both caused build failures. Disabling audio processing for now.
    // Detection and Live Captions will still work.
  }

  @override
  Future<void> stopListening() async {
    if (!_isListening) return;

    _isListening = false;

    _loggingService.info(
      'Stopped listening for sound events',
      tag: 'SoundAlertService',
    );
  }

  @override
  bool get isListening => _isListening;

  @override
  Stream<SoundEvent> get soundEventStream => _eventController.stream;

  @override
  void setConfidenceThreshold(double threshold) {
    _confidenceThreshold = threshold.clamp(0.0, 1.0);
  }

  @override
  double get confidenceThreshold => _confidenceThreshold;

  @override
  Future<void> vibrate() async {
    final hasVibrator = await Vibration.hasVibrator() ?? false;
    if (hasVibrator) {
      await Vibration.vibrate(duration: 500, amplitude: 128);
    }
  }

  @override
  Future<void> dispose() async {
    await stopListening();
    await _eventController.close();
    _interpreter?.close();
    _interpreter = null;
  }
}
