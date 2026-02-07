/// Base class for application exceptions.
///
/// Provides typed exceptions for different error scenarios.
abstract class AppException implements Exception {
  const AppException({required this.message, this.code});

  final String message;
  final String? code;

  @override
  String toString() => 'AppException(message: $message, code: $code)';
}

/// Exception thrown when camera operations fail.
class CameraException extends AppException {
  const CameraException({required super.message, super.code});
}

/// Exception thrown when OCR processing fails.
class OcrException extends AppException {
  const OcrException({required super.message, super.code});
}

/// Exception thrown when speech recognition fails.
class SpeechRecognitionException extends AppException {
  const SpeechRecognitionException({required super.message, super.code});
}

/// Exception thrown when text-to-speech fails.
class TextToSpeechException extends AppException {
  const TextToSpeechException({required super.message, super.code});
}

/// Exception thrown when object detection fails.
class DetectionException extends AppException {
  const DetectionException({required super.message, super.code});
}

/// Exception thrown when sound classification fails.
class SoundClassificationException extends AppException {
  const SoundClassificationException({required super.message, super.code});
}

/// Exception thrown when storage operations fail.
class StorageException extends AppException {
  const StorageException({required super.message, super.code});
}

/// Exception thrown when location services fail.
class LocationException extends AppException {
  const LocationException({required super.message, super.code});
}

/// Exception thrown when network operations fail.
class NetworkException extends AppException {
  const NetworkException({required super.message, super.code});
}

/// Exception thrown when permissions are denied.
class PermissionException extends AppException {
  const PermissionException({required super.message, super.code});
}

/// Exception thrown when model loading fails.
class ModelException extends AppException {
  const ModelException({required super.message, super.code});
}

/// Exception thrown when SOS operations fail.
class SosException extends AppException {
  const SosException({required super.message, super.code});
}
