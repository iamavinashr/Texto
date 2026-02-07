import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' show Size;

import 'package:camera/camera.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import 'logging_service.dart';

/// Recognized text result with position information.
class RecognizedText {
  final String text;
  final List<TextBlock> blocks;
  final DateTime timestamp;

  RecognizedText({
    required this.text,
    required this.blocks,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

/// Text block with bounding box for highlighting.
class TextBlock {
  final String text;
  final Rect boundingBox;
  final List<String> lines;

  TextBlock({
    required this.text,
    required this.boundingBox,
    required this.lines,
  });
}

/// Bounding box rectangle.
class Rect {
  final double left;
  final double top;
  final double right;
  final double bottom;

  const Rect({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  double get width => right - left;
  double get height => bottom - top;
}

/// Service for vision-based operations (OCR).
///
/// Provides on-device text recognition using Google ML Kit.
abstract class VisionService {
  /// Initializes the vision service.
  Future<void> init();

  /// Extracts text from a camera image.
  Future<RecognizedText?> extractTextFromImage(
    CameraImage image,
    InputImageRotation rotation,
  );

  /// Extracts text from a file path.
  Future<RecognizedText?> extractTextFromFile(String filePath);

  /// Extracts text from bytes.
  Future<RecognizedText?> extractTextFromBytes(Uint8List bytes);

  /// Disposes resources.
  Future<void> dispose();
}

/// Implementation of [VisionService].
class VisionServiceImpl implements VisionService {
  final LoggingService _loggingService;

  TextRecognizer? _textRecognizer;

  VisionServiceImpl({required LoggingService loggingService})
    : _loggingService = loggingService;

  @override
  Future<void> init() async {
    _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
    _loggingService.info('VisionService initialized', tag: 'VisionService');
  }

  @override
  Future<RecognizedText?> extractTextFromImage(
    CameraImage image,
    InputImageRotation rotation,
  ) async {
    try {
      final inputImage = _convertCameraImage(image, rotation);
      if (inputImage == null) return null;

      return await _processImage(inputImage);
    } catch (e, stackTrace) {
      _loggingService.error(
        'Error extracting text from camera image',
        tag: 'VisionService',
        error: e,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  @override
  Future<RecognizedText?> extractTextFromFile(String filePath) async {
    try {
      final inputImage = InputImage.fromFilePath(filePath);
      return await _processImage(inputImage);
    } catch (e, stackTrace) {
      _loggingService.error(
        'Error extracting text from file',
        tag: 'VisionService',
        error: e,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  @override
  Future<RecognizedText?> extractTextFromBytes(Uint8List bytes) async {
    try {
      // For bytes, we need to decode and save temporarily
      // This is a simplified implementation
      _loggingService.warning(
        'extractTextFromBytes not fully implemented',
        tag: 'VisionService',
      );
      return null;
    } catch (e, stackTrace) {
      _loggingService.error(
        'Error extracting text from bytes',
        tag: 'VisionService',
        error: e,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  InputImage? _convertCameraImage(
    CameraImage image,
    InputImageRotation rotation,
  ) {
    try {
      // Get format
      final format = InputImageFormatValue.fromRawValue(image.format.raw);
      if (format == null) return null;

      // For YUV format, we only need the Y plane
      final bytes = image.planes[0].bytes;

      final metadata = InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes[0].bytesPerRow,
      );

      return InputImage.fromBytes(bytes: bytes, metadata: metadata);
    } catch (e) {
      _loggingService.error(
        'Error converting camera image',
        tag: 'VisionService',
        error: e,
      );
      return null;
    }
  }

  Future<RecognizedText?> _processImage(InputImage inputImage) async {
    if (_textRecognizer == null) {
      await init();
    }

    final recognizedTextRaw = await _textRecognizer!.processImage(inputImage);

    if (recognizedTextRaw.text.isEmpty) {
      return null;
    }

    final blocks =
        recognizedTextRaw.blocks.map((block) {
          return TextBlock(
            text: block.text,
            boundingBox: Rect(
              left: block.boundingBox.left,
              top: block.boundingBox.top,
              right: block.boundingBox.right,
              bottom: block.boundingBox.bottom,
            ),
            lines: block.lines.map((line) => line.text).toList(),
          );
        }).toList();

    _loggingService.debug(
      'Recognized ${blocks.length} text blocks',
      tag: 'VisionService',
    );

    return RecognizedText(text: recognizedTextRaw.text, blocks: blocks);
  }

  @override
  Future<void> dispose() async {
    await _textRecognizer?.close();
    _textRecognizer = null;
  }
}

// Extension to convert raw format value
extension InputImageFormatValue on InputImageFormat {
  static InputImageFormat? fromRawValue(int value) {
    // NV21 format is commonly used on Android
    switch (value) {
      case 17: // ImageFormat.NV21
        return InputImageFormat.nv21;
      case 35: // ImageFormat.YUV_420_888
        return InputImageFormat.yuv_420_888;
      case 256: // ImageFormat.JPEG
        return InputImageFormat.yuv_420_888; // Fallback
      default:
        return null;
    }
  }
}
