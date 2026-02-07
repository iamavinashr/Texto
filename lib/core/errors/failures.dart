/// Base class for application failures.
///
/// Provides a consistent way to handle errors across the app.
abstract class Failure {
  const Failure({required this.message, this.code, this.stackTrace});

  final String message;
  final String? code;
  final StackTrace? stackTrace;

  @override
  String toString() => 'Failure(message: $message, code: $code)';
}

/// Failure for camera-related errors.
class CameraFailure extends Failure {
  const CameraFailure({required super.message, super.code, super.stackTrace});
}

/// Failure for OCR processing errors.
class OcrFailure extends Failure {
  const OcrFailure({required super.message, super.code, super.stackTrace});
}

/// Failure for speech recognition errors.
class SpeechRecognitionFailure extends Failure {
  const SpeechRecognitionFailure({
    required super.message,
    super.code,
    super.stackTrace,
  });
}

/// Failure for text-to-speech errors.
class TextToSpeechFailure extends Failure {
  const TextToSpeechFailure({
    required super.message,
    super.code,
    super.stackTrace,
  });
}

/// Failure for object detection errors.
class DetectionFailure extends Failure {
  const DetectionFailure({
    required super.message,
    super.code,
    super.stackTrace,
  });
}

/// Failure for sound classification errors.
class SoundClassificationFailure extends Failure {
  const SoundClassificationFailure({
    required super.message,
    super.code,
    super.stackTrace,
  });
}

/// Failure for storage/database errors.
class StorageFailure extends Failure {
  const StorageFailure({required super.message, super.code, super.stackTrace});
}

/// Failure for location service errors.
class LocationFailure extends Failure {
  const LocationFailure({required super.message, super.code, super.stackTrace});
}

/// Failure for network/API errors.
class NetworkFailure extends Failure {
  const NetworkFailure({required super.message, super.code, super.stackTrace});
}

/// Failure for permission-related errors.
class PermissionFailure extends Failure {
  const PermissionFailure({
    required super.message,
    super.code,
    super.stackTrace,
  });
}

/// Failure for model loading errors.
class ModelFailure extends Failure {
  const ModelFailure({required super.message, super.code, super.stackTrace});
}

/// Failure for SOS functionality errors.
class SosFailure extends Failure {
  const SosFailure({required super.message, super.code, super.stackTrace});
}
