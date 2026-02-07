import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../shared/services/detection_service.dart';
import '../../../../shared/services/speech_service.dart';
import '../../../../shared/services/permission_service.dart';
import '../../../../shared/services/logging_service.dart';

/// Detection page for real-time object detection.
class DetectionPage extends StatefulWidget {
  const DetectionPage({super.key});

  @override
  State<DetectionPage> createState() => _DetectionPageState();
}

class _DetectionPageState extends State<DetectionPage>
    with WidgetsBindingObserver {
  CameraController? _cameraController;
  DetectionService? _detectionService;
  SpeechService? _speechService;

  bool _isInitialized = false;
  bool _isDetecting = false;
  bool _showOverlay = true;
  bool _audioEnabled = true;
  String? _errorMessage;

  List<DetectedObject> _detectedObjects = [];
  Size? _imageSize;

  StreamSubscription<DetectionResult>? _detectionSubscription;
  DateTime? _lastAnnouncement;
  Set<String> _announcedObjects = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeServices();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _detectionSubscription?.cancel();
    _detectionService?.stopDetection();
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }

    if (state == AppLifecycleState.inactive) {
      _stopDetection();
      _cameraController?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initializeCamera();
    }
  }

  Future<void> _initializeServices() async {
    debugPrint('DETECTION_PAGE: _initializeServices');
    // Web platform doesn't support TFLite or camera for detection
    if (kIsWeb) {
      debugPrint('DETECTION_PAGE: Web platform detected, skipping init');
      setState(() {
        _errorMessage =
            'Object Detection requires the mobile app. '
            'This feature uses AI to identify objects around you and announce them. '
            'Please run the app on Android or iOS to use this feature.';
      });
      return;
    }

    final permissionService = sl<PermissionService>();

    debugPrint('DETECTION_PAGE: Checking camera permission');
    final hasPermission = await permissionService.isCameraGranted();
    debugPrint('DETECTION_PAGE: Camera permission granted: $hasPermission');

    if (!hasPermission) {
      debugPrint('DETECTION_PAGE: Requesting camera permission');
      final status = await permissionService.requestCamera();
      debugPrint('DETECTION_PAGE: Camera permission request status: $status');
      if (!status.isGranted) {
        setState(() {
          _errorMessage = 'Camera permission is required for Detection';
        });
        return;
      }
    }

    debugPrint('DETECTION_PAGE: Getting services from SL');
    _detectionService = sl<DetectionService>();
    _speechService = sl<SpeechService>();

    // Stop any active speech recognition (e.g., from Wake Word) to avoid microphone conflicts
    debugPrint('DETECTION_PAGE: Stopping any active speech recognition');
    await _speechService!.stopListening();

    debugPrint('DETECTION_PAGE: Initializing DetectionService');
    await _detectionService!.init();
    debugPrint('DETECTION_PAGE: DetectionService initialized');

    debugPrint('DETECTION_PAGE: Initializing SpeechService for TTS');
    await _speechService!.init();
    debugPrint('DETECTION_PAGE: SpeechService initialized');

    await _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    debugPrint('DETECTION_PAGE: _initializeCamera');
    try {
      final cameras = await availableCameras();
      debugPrint('DETECTION_PAGE: Available cameras: ${cameras.length}');

      if (cameras.isEmpty) {
        setState(() {
          _errorMessage = 'No cameras available';
        });
        return;
      }

      final camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      debugPrint(
        'DETECTION_PAGE: Selected camera: ${camera.name} ${camera.lensDirection}',
      );

      _cameraController = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      debugPrint('DETECTION_PAGE: Initializing controller');
      await _cameraController!.initialize();
      debugPrint('DETECTION_PAGE: Controller initialized');

      if (mounted) {
        setState(() {
          _isInitialized = true;
          _errorMessage = null;
        });
      }
    } catch (e) {
      debugPrint('DETECTION_PAGE: Camera init error: $e');
      sl<LoggingService>().error('Camera init error: $e', tag: 'DetectionPage');
      setState(() {
        _errorMessage = 'Failed to initialize camera';
      });
    }
  }

  // Track detection stability
  final Map<String, int> _detectionStability = {};
  static const int _stabilityThreshold = 3;

  Future<void> _startDetection() async {
    debugPrint('DETECTION_PAGE: _startDetection');
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      debugPrint('DETECTION_PAGE: Camera not ready');
      return;
    }

    setState(() {
      _isDetecting = true;
      _announcedObjects.clear();
      _detectionStability.clear();
    });

    try {
      debugPrint('DETECTION_PAGE: Starting image stream');
      await _cameraController!.startImageStream((image) async {
        if (!_isDetecting) return;

        // Perform detection (potentially slow, so don't block stream too much)
        // Since detectObjects handles frame skipping, we can clear calls
        // But debug print every frame might be too much, let's print occasionally in service

        try {
          final result = await _detectionService?.detectObjects(
            image,
            _cameraController!.description.sensorOrientation,
          );

          if (result != null) {
            // debugPrint('DETECTION_PAGE: Got result with ${result.objects.length} objects');
            if (mounted) {
              // Update stability counts
              final currentLabels = result.objects.map((e) => e.label).toSet();

              // Increment for present objects
              for (final label in currentLabels) {
                _detectionStability[label] =
                    (_detectionStability[label] ?? 0) + 1;
              }

              // Decrement for absent objects safely
              final unstableLabels = <String>[];
              for (final key in _detectionStability.keys.toList()) {
                if (!currentLabels.contains(key)) {
                  _detectionStability[key] =
                      (_detectionStability[key] ?? 0) - 1;
                  if (_detectionStability[key]! <= 0) {
                    unstableLabels.add(key);
                  }
                }
              }
              // Remove zero/negative counts
              _detectionStability.removeWhere(
                (key, value) => unstableLabels.contains(key),
              );

              // Filter stable objects for display and announcement
              final stableObjects =
                  result.objects.where((obj) {
                    return (_detectionStability[obj.label] ?? 0) >=
                        _stabilityThreshold;
                  }).toList();

              setState(() {
                _detectedObjects = stableObjects;
                _imageSize = result.imageSize;
              });

              // Announce new stable objects
              if (_audioEnabled && stableObjects.isNotEmpty) {
                _announceObjects(stableObjects);
              }
            }
          }
        } catch (e) {
          debugPrint('DETECTION_PAGE: Error in detection loop: $e');
        }
      });
      debugPrint('DETECTION_PAGE: Image stream started');
    } catch (e) {
      debugPrint('DETECTION_PAGE: Error starting image stream: $e');
    }
  }

  void _announceObjects(List<DetectedObject> objects) {
    final now = DateTime.now();

    // Rate limit announcements
    if (_lastAnnouncement != null &&
        now.difference(_lastAnnouncement!) < const Duration(seconds: 2)) {
      return;
    }

    for (final object in objects) {
      if (!_announcedObjects.contains(object.label)) {
        _speechService?.speak(object.label);
        _announcedObjects.add(object.label);
        _lastAnnouncement = now;
        // Clear old history to allow re-announcement after long time?
        // Implementation for clearing is below
        break;
      }
    }

    // Clear announced objects periodically to re-announce
    if (_announcedObjects.length > 5) {
      _announcedObjects.clear();
    }
  }

  Future<void> _stopDetection() async {
    setState(() {
      _isDetecting = false;
      _detectedObjects = [];
    });

    await _cameraController?.stopImageStream();
    _detectionSubscription?.cancel();
  }

  void _toggleDetection() {
    if (_isDetecting) {
      _stopDetection();
    } else {
      _startDetection();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.detection),
        actions: [
          IconButton(
            icon: Icon(_showOverlay ? Icons.visibility : Icons.visibility_off),
            onPressed: () {
              setState(() {
                _showOverlay = !_showOverlay;
              });
            },
            tooltip:
                _showOverlay ? AppStrings.hideOverlay : AppStrings.showOverlay,
          ),
          IconButton(
            icon: Icon(_audioEnabled ? Icons.volume_up : Icons.volume_off),
            onPressed: () {
              setState(() {
                _audioEnabled = !_audioEnabled;
              });
            },
            tooltip: AppStrings.enableAudioCues,
          ),
        ],
      ),
      body: Column(
        children: [
          // Camera preview with overlays
          Expanded(child: _buildCameraView(theme)),

          // Detection info
          _buildDetectionInfo(theme),

          // Controls
          _buildControls(theme),
        ],
      ),
    );
  }

  Widget _buildCameraView(ThemeData theme) {
    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: AppDimensions.pagePadding,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: AppDimensions.spacingMd),
              Text(
                _errorMessage!,
                style: theme.textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    if (!_isInitialized || _cameraController == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        // Camera preview
        CameraPreview(_cameraController!),

        // Detection overlays
        if (_showOverlay && _detectedObjects.isNotEmpty && _imageSize != null)
          CustomPaint(
            painter: _DetectionOverlayPainter(
              objects: _detectedObjects,
              imageSize: _imageSize!,
            ),
            size: Size.infinite,
          ),
      ],
    );
  }

  Widget _buildDetectionInfo(ThemeData theme) {
    if (!_isDetecting || _detectedObjects.isEmpty) {
      return const SizedBox(height: 60);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: theme.colorScheme.surface,
      child: Row(
        children: [
          Icon(Icons.center_focus_strong, color: AppColors.detection),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Detected: ${_detectedObjects.map((o) => o.label).join(", ")}',
              style: theme.textTheme.bodyMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControls(ThemeData theme) {
    return Container(
      padding: AppDimensions.pagePadding,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.outline.withValues(alpha: 0.2),
          ),
        ),
      ),
      child: SafeArea(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GestureDetector(
              onTap: _isInitialized ? _toggleDetection : null,
              child: Semantics(
                button: true,
                label:
                    _isDetecting
                        ? AppStrings.stopDetection
                        : AppStrings.startDetection,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: _isDetecting ? AppColors.error : AppColors.detection,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: (_isDetecting
                                ? AppColors.error
                                : AppColors.detection)
                            .withValues(alpha: 0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Icon(
                    _isDetecting ? Icons.stop : Icons.play_arrow,
                    size: 36,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom painter for drawing detection bounding boxes.
class _DetectionOverlayPainter extends CustomPainter {
  final List<DetectedObject> objects;
  final Size imageSize;

  _DetectionOverlayPainter({required this.objects, required this.imageSize});

  @override
  void paint(Canvas canvas, Size size) {
    for (final object in objects) {
      // Scale bounding box to screen size
      final scaleX = size.width / imageSize.width;
      final scaleY = size.height / imageSize.height;

      final rect = ui.Rect.fromLTWH(
        object.boundingBox.left * scaleX,
        object.boundingBox.top * scaleY,
        object.boundingBox.width * scaleX,
        object.boundingBox.height * scaleY,
      );

      // Choose color based on object type
      final color =
          object.isPerson
              ? AppColors.boundingBoxPerson
              : AppColors.boundingBoxObject;

      // Draw bounding box
      final paint =
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = AppDimensions.boundingBoxWidth;

      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        paint,
      );

      // Draw label background
      final labelPaint =
          Paint()
            ..color = color.withValues(alpha: 0.8)
            ..style = PaintingStyle.fill;

      final labelText = '${object.label} ${(object.confidence * 100).toInt()}%';
      final textPainter = TextPainter(
        text: TextSpan(
          text: labelText,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final labelRect = ui.Rect.fromLTWH(
        rect.left,
        rect.top - textPainter.height - 8,
        textPainter.width + 16,
        textPainter.height + 8,
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(labelRect, const Radius.circular(4)),
        labelPaint,
      );

      textPainter.paint(canvas, Offset(labelRect.left + 8, labelRect.top + 4));
    }
  }

  @override
  bool shouldRepaint(covariant _DetectionOverlayPainter oldDelegate) {
    return objects != oldDelegate.objects;
  }
}
