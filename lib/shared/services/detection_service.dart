import 'dart:async';
import 'dart:io';

import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import 'logging_service.dart';

/// Detection result containing detected objects.
class DetectionResult {
  final List<DetectedObject> objects;
  final DateTime timestamp;
  final Size imageSize;

  DetectionResult({
    required this.objects,
    required this.imageSize,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

/// A detected object with label, confidence, and bounding box.
class DetectedObject {
  final String label;
  final double confidence;
  final Rect boundingBox;
  final int classId;

  const DetectedObject({
    required this.label,
    required this.confidence,
    required this.boundingBox,
    required this.classId,
  });

  bool get isPerson => label.toLowerCase() == 'person';
}

/// Service for object detection using TFLite.
abstract class DetectionService {
  Future<void> init();
  Future<DetectionResult?> detectObjects(
    CameraImage image,
    int sensorOrientation,
  );
  Stream<DetectionResult> startDetectionStream(
    Stream<CameraImage> imageStream,
    int sensorOrientation,
  );
  void stopDetection();
  void setFrameSkipRate(int rate);
  int get frameSkipRate;
  Future<void> dispose();
}

/// Implementation of [DetectionService] using YOLOv8.
class DetectionServiceImpl implements DetectionService {
  final LoggingService _loggingService;

  Interpreter? _interpreter;
  List<String> _labels = [];
  bool _isInitialized = false;
  int _frameSkipRate = 3;
  int _frameCount = 0;
  bool _isProcessing = false;
  bool _isRunning = false;

  // Model configuration
  // YOLOv8n standard size is 640x640
  int _inputSize = 640;
  static const double _confidenceThreshold =
      0.45; // Slightly lower for YOLO to catch more
  static const double _iouThreshold = 0.5;

  // Tensor info
  TensorType _inputType = TensorType.float32;
  List<int> _inputShape = [];
  List<int> _outputShape = [];

  StreamController<DetectionResult>? _resultController;

  DetectionServiceImpl({required LoggingService loggingService})
    : _loggingService = loggingService;

  @override
  Future<void> init() async {
    if (_isInitialized) return;

    try {
      final options = InterpreterOptions();
      if (Platform.isAndroid) {
        options.addDelegate(XNNPackDelegate());
      }

      // Load YOLOv8 Model
      try {
        _interpreter = await Interpreter.fromAsset(
          'assets/models/yolov8n.tflite',
          options: options,
        );
        _loggingService.info('Loaded YOLOv8n model', tag: 'DetectionService');
      } catch (e) {
        // Fallback to SSD if YOLO missing (though we should have it)
        _loggingService.warning(
          'YOLOv8n not found, trying fallback: $e',
          tag: 'DetectionService',
        );
        _interpreter = await Interpreter.fromAsset(
          'assets/models/ssd_mobilenet.tflite',
          options: options,
        );
        _inputSize = 300;
      }

      // Inspect tensors
      final inputTensor = _interpreter!.getInputTensor(0);
      _inputShape = inputTensor.shape;
      _inputType = inputTensor.type;

      // Update input size from model shape if possible
      if (_inputShape.length >= 3) {
        _inputSize = _inputShape[1]; // [1, size, size, 3]
      }

      final outputTensor = _interpreter!.getOutputTensor(0);
      _outputShape = outputTensor.shape;

      _loggingService.info(
        'Model Input: $_inputShape ($_inputType), Output: $_outputShape',
        tag: 'DetectionService',
      );

      // Load COCO labels
      final labelsData = await rootBundle.loadString(
        'assets/models/coco_labels.txt',
      );
      _labels = labelsData.split('\n').where((l) => l.isNotEmpty).toList();

      _isInitialized = true;
    } catch (e, stackTrace) {
      _loggingService.error(
        'Failed to initialize DetectionService: $e',
        tag: 'DetectionService',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<DetectionResult?> detectObjects(
    CameraImage image,
    int sensorOrientation,
  ) async {
    if (!_isInitialized || _interpreter == null) return null;
    if (_isProcessing) return null;

    _frameCount++;
    if (_frameCount % _frameSkipRate != 0) return null;

    _isProcessing = true;

    try {
      // 1. Preprocess
      final inputBuffer = await _preprocessImage(image, sensorOrientation);
      if (inputBuffer == null) {
        _isProcessing = false;
        return null;
      }

      // 2. Inference
      final objects = await _runInference(
        inputBuffer,
        image.width,
        image.height,
        sensorOrientation,
      );

      // 3. Result
      // Handle dimensions logic (swap if rotated)
      int detectionWidth = image.width;
      int detectionHeight = image.height;
      if (sensorOrientation == 90 || sensorOrientation == 270) {
        detectionWidth = image.height;
        detectionHeight = image.width;
      }

      return DetectionResult(
        objects: objects,
        imageSize: Size(detectionWidth.toDouble(), detectionHeight.toDouble()),
      );
    } catch (e, st) {
      _loggingService.error(
        'Error during detection: $e',
        tag: 'DetectionService',
        stackTrace: st,
      );
      return null;
    } finally {
      _isProcessing = false;
    }
  }

  Future<List<DetectedObject>> _runInference(
    Object inputBuffer,
    int originalW,
    int originalH,
    int orientation,
  ) async {
    // Determine input tensor
    // Reshape input 1D list to tensor shape [1, size, size, 3]
    Object input;
    if (_inputType == TensorType.float32) {
      input = (inputBuffer as Float32List).reshape([
        1,
        _inputSize,
        _inputSize,
        3,
      ]);
    } else {
      input = (inputBuffer as Uint8List).reshape([
        1,
        _inputSize,
        _inputSize,
        3,
      ]);
    }

    // Prepare output
    // YOLO output: [1, 84, 8400] usually
    // SSD output: Map of tensors
    // We handle dynamics
    final outputTensors = _interpreter!.getOutputTensors();

    if (outputTensors.length == 1) {
      // YOLO style single output
      final shape = outputTensors[0].shape; // [1, 84, 8400]
      // Allocate buffer
      // Use reshape-able flat list or nested lists
      // Easy way: use TensorBuffer or just basic lists
      // Output is likely float32
      final numElements = shape.reduce((a, b) => a * b);
      final outputBuffer = List<double>.filled(numElements, 0.0).reshape(shape);

      _interpreter!.run(input, outputBuffer);

      return _parseYoloOutput(outputBuffer, originalW, originalH, orientation);
    } else {
      // SSD MobileNet style (4 outputs)
      // Fallback implementation if we loaded SSD
      final boxShape = _interpreter!.getOutputTensor(0).shape;
      final numDetections = boxShape[1];
      final outputBoxes = List.generate(
        1,
        (_) => List.generate(numDetections, (_) => List.filled(4, 0.0)),
      );
      final outputClasses = List.filled(
        numDetections,
        0.0,
      ).reshape([1, numDetections]);
      final outputScores = List.filled(
        numDetections,
        0.0,
      ).reshape([1, numDetections]);
      final outputCount = List.filled(1, 0.0);

      final outputs = {
        0: outputBoxes,
        1: outputClasses,
        2: outputScores,
        3: outputCount,
      };

      _interpreter!.runForMultipleInputs([input], outputs);
      return _parseSSDOutput(
        outputBoxes,
        outputClasses,
        outputScores,
        outputCount,
        originalW,
        originalH,
        orientation,
      );
    }
  }

  List<DetectedObject> _parseYoloOutput(
    List<dynamic> output,
    int imgW,
    int imgH,
    int orientation,
  ) {
    // output is [1, 84, 8400] (batch, features, anchors)
    // We need to transpose to [8400, 84] to iterate anchors easily
    // Or just access indices directly.
    // Row 0: cx, Row 1: cy, Row 2: w, Row 3: h
    // Row 4..83: Class scores

    final batch = output[0] as List<dynamic>; // [84, 8400]
    final rows = batch.length; // 84
    final cols = (batch[0] as List<dynamic>).length; // 8400

    final objects = <DetectedObject>[];

    // Check orientation dimensions
    int targetW = imgW;
    int targetH = imgH;
    if (orientation == 90 || orientation == 270) {
      targetW = imgH;
      targetH = imgW;
    }

    for (int i = 0; i < cols; i++) {
      // Find max class score
      double maxScore = 0.0;
      int classId = -1;

      // Classes start at index 4
      for (int c = 4; c < rows; c++) {
        final score = batch[c][i] as double;
        if (score > maxScore) {
          maxScore = score;
          classId = c - 4;
        }
      }

      if (maxScore > _confidenceThreshold) {
        final cx = batch[0][i] as double;
        final cy = batch[1][i] as double;
        final w = batch[2][i] as double;
        final h = batch[3][i] as double;

        // YOLO coordinates are normalized to input size (640) usually, or pixel values
        // YOLOv8 exports are usually pixel values 0-640
        final x = (cx - w / 2) / _inputSize * targetW;
        final y = (cy - h / 2) / _inputSize * targetH;
        final width = (w / _inputSize) * targetW;
        final height = (h / _inputSize) * targetH;

        objects.add(
          DetectedObject(
            label: classId < _labels.length ? _labels[classId] : 'unknown',
            confidence: maxScore,
            boundingBox: Rect.fromLTWH(x, y, width, height),
            classId: classId,
          ),
        );
      }
    }

    return _nonMaxSuppression(objects);
  }

  List<DetectedObject> _nonMaxSuppression(List<DetectedObject> objects) {
    objects.sort((a, b) => b.confidence.compareTo(a.confidence));
    final selected = <DetectedObject>[];

    for (var obj in objects) {
      bool overlap = false;
      for (var existing in selected) {
        if (_calculateIoU(obj.boundingBox, existing.boundingBox) >
            _iouThreshold) {
          overlap = true;
          break;
        }
      }
      if (!overlap) {
        selected.add(obj);
      }
    }
    return selected;
  }

  double _calculateIoU(Rect box1, Rect box2) {
    final intersection = box1.intersect(box2);
    if (intersection.width < 0 || intersection.height < 0) return 0.0;

    final intersectArea = intersection.width * intersection.height;
    final box1Area = box1.width * box1.height;
    final box2Area = box2.width * box2.height;

    final unionArea = box1Area + box2Area - intersectArea;
    if (unionArea <= 0) return 0.0;

    return intersectArea / unionArea;
  }

  List<DetectedObject> _parseSSDOutput(
    List<dynamic> boxes,
    List<dynamic> classes,
    List<dynamic> scores,
    List<dynamic> count,
    int w,
    int h,
    int orientation,
  ) {
    final numDetections = (count[0] as double).toInt();
    final List<DetectedObject> results = [];

    int targetW = w;
    int targetH = h;
    if (orientation == 90 || orientation == 270) {
      targetW = h;
      targetH = w;
    }

    for (int i = 0; i < numDetections; i++) {
      final score = scores[0][i] as double;
      if (score < _confidenceThreshold) continue;

      final classId = (classes[0][i] as double).toInt();
      final box = boxes[0][i] as List<dynamic>;
      // ymin, xmin, ymax, xmax (normalized)
      final ymin = box[0] * targetH;
      final xmin = box[1] * targetW;
      final ymax = box[2] * targetH;
      final xmax = box[3] * targetW;

      results.add(
        DetectedObject(
          label: classId < _labels.length ? _labels[classId] : 'unknown',
          confidence: score,
          boundingBox: Rect.fromLTRB(xmin, ymin, xmax, ymax),
          classId: classId,
        ),
      );
    }
    return results;
  }

  /// Optimized Image Preprocessing
  Future<Object?> _preprocessImage(
    CameraImage cameraImage,
    int rotation,
  ) async {
    // 1. Convert YUV to RGB (Optimized with subsampling)
    final width = cameraImage.width;
    final height = cameraImage.height;

    // We assume 300 or 640 input size
    // Calculate skip to roughly match input size
    // e.g. 1280 / 640 = 2. Skip every 2nd pixel to be faster
    int skip = 1;
    if (width > _inputSize * 1.5) {
      if (width > _inputSize * 2) skip = 2; // Simple subsampling
    }

    // Allocate conversion buffer
    // Doing true resize is hard in pure Dart.
    // We will do "Nearest Neighbor" subsampling + YUV conversion in one pass for speed.
    // NOTE: This produces a smaller image than full size, which we then resize to _inputSize.

    img.Image converted;

    try {
      final yPlane = cameraImage.planes[0].bytes;
      final uPlane = cameraImage.planes[1].bytes;
      final vPlane = cameraImage.planes[2].bytes;
      final uvRowStride = cameraImage.planes[1].bytesPerRow;
      final uvPixelStride = cameraImage.planes[1].bytesPerPixel ?? 1;

      final outW = width ~/ skip;
      final outH = height ~/ skip;
      converted = img.Image(width: outW, height: outH);

      for (int y = 0; y < outH; y++) {
        final srcY = y * skip;
        final rowOffset = srcY * width;
        final uvRowIndex = (srcY >> 1) * uvRowStride;

        for (int x = 0; x < outW; x++) {
          final srcX = x * skip;
          final uvIndex = uvRowIndex + (srcX >> 1) * uvPixelStride;

          final yVal = yPlane[rowOffset + srcX];
          final uVal = uPlane[uvIndex];
          final vVal = vPlane[uvIndex];

          // YUV to RGB
          int r = (yVal + 1.402 * (vVal - 128)).toInt().clamp(0, 255);
          int g = (yVal - 0.344136 * (uVal - 128) - 0.714136 * (vVal - 128))
              .toInt()
              .clamp(0, 255);
          int b = (yVal + 1.772 * (uVal - 128)).toInt().clamp(0, 255);

          converted.setPixelRgba(x, y, r, g, b, 255);
        }
      }

      // Rotate
      if (rotation != 0) {
        converted = img.copyRotate(converted, angle: rotation);
      }

      // Resize to model size
      final resized = img.copyResize(
        converted,
        width: _inputSize,
        height: _inputSize,
      );

      // Format to Tensor
      // Depends on _inputType
      if (_inputType == TensorType.float32) {
        final buffer = Float32List(1 * _inputSize * _inputSize * 3);
        int ptr = 0;
        for (int y = 0; y < _inputSize; y++) {
          for (int x = 0; x < _inputSize; x++) {
            final p = resized.getPixel(x, y);
            // Normalize to 0..1
            buffer[ptr++] = p.r / 255.0;
            buffer[ptr++] = p.g / 255.0;
            buffer[ptr++] = p.b / 255.0;
          }
        }
        return buffer;
      } else {
        final buffer = Uint8List(1 * _inputSize * _inputSize * 3);
        int ptr = 0;
        for (int y = 0; y < _inputSize; y++) {
          for (int x = 0; x < _inputSize; x++) {
            final p = resized.getPixel(x, y);
            buffer[ptr++] = p.r.toInt();
            buffer[ptr++] = p.g.toInt();
            buffer[ptr++] = p.b.toInt();
          }
        }
        return buffer;
      }
    } catch (e) {
      print('Preprocess error: $e');
      return null;
    }
  }

  @override
  Stream<DetectionResult> startDetectionStream(
    Stream<CameraImage> imageStream,
    int orientation,
  ) {
    stopDetection();
    _resultController = StreamController<DetectionResult>.broadcast();
    _isRunning = true;

    imageStream.listen((image) async {
      if (!_isRunning || _isProcessing) return;
      // We only process if not already processing to handle backpressure
      final result = await detectObjects(image, orientation);
      if (result != null && result.objects.isNotEmpty) {
        _resultController?.add(result);
      }
    });
    return _resultController!.stream;
  }

  @override
  void stopDetection() {
    _isRunning = false;
    _resultController?.close();
    _resultController = null;
  }

  @override
  void setFrameSkipRate(int rate) => _frameSkipRate = rate;

  @override
  int get frameSkipRate => _frameSkipRate;

  @override
  Future<void> dispose() async {
    stopDetection();
    _interpreter?.close();
    _interpreter = null;
    _isInitialized = false;
  }
}
