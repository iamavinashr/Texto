import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../shared/services/vision_service.dart';
import '../../../../shared/services/speech_service.dart';
import '../../../../shared/services/permission_service.dart';
import '../../../../shared/services/logging_service.dart';
import '../../../settings/presentation/providers/settings_provider.dart';

/// OCR Reader page for capturing and reading text aloud.
class OcrReaderPage extends StatefulWidget {
  const OcrReaderPage({super.key});

  @override
  State<OcrReaderPage> createState() => _OcrReaderPageState();
}

class _OcrReaderPageState extends State<OcrReaderPage>
    with WidgetsBindingObserver {
  CameraController? _cameraController;
  VisionService? _visionService;
  SpeechService? _speechService;

  bool _isInitialized = false;
  bool _isProcessing = false;
  bool _isSpeaking = false;
  String _recognizedText = '';
  List<TextBlock>? _textBlocks;
  String? _errorMessage;

  // Voice settings
  double _speechRate = 0.5;
  double _speechPitch = 1.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeServices();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _disposeCamera();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }

    if (state == AppLifecycleState.inactive) {
      _disposeCamera();
    } else if (state == AppLifecycleState.resumed) {
      _initializeCamera();
    }
  }

  Future<void> _initializeServices() async {
    _visionService = sl<VisionService>();
    _speechService = sl<SpeechService>();

    await _visionService!.init();
    await _speechService!.init();

    // Load speech settings
    if (mounted) {
      final settings = Provider.of<SettingsProvider>(context, listen: false);
      _speechRate = settings.speechRate;
      _speechPitch = settings.speechPitch;
      await _speechService!.setSpeechRate(_speechRate);
      await _speechService!.setPitch(_speechPitch);
    }

    // On web, ML Kit text recognition is not available
    if (kIsWeb) {
      setState(() {
        _errorMessage =
            'OCR (Optical Character Recognition) requires the mobile app. '
            'This feature uses Google ML Kit which runs on-device for Android and iOS. '
            'Please run the app on a mobile device to use this feature.';
      });
      return;
    }

    // On mobile, check camera permission
    final permissionService = sl<PermissionService>();
    final hasPermission = await permissionService.isCameraGranted();
    if (!hasPermission) {
      final status = await permissionService.requestCamera();
      if (!status.isGranted) {
        setState(() {
          _errorMessage = 'Camera permission is required for OCR Reader';
        });
        return;
      }
    }

    await _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _errorMessage = 'No cameras available';
        });
        return;
      }

      // Use back camera
      final camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      _cameraController = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await _cameraController!.initialize();

      if (mounted) {
        setState(() {
          _isInitialized = true;
          _errorMessage = null;
        });
      }
    } catch (e) {
      sl<LoggingService>().error('Camera init error: $e', tag: 'OcrReaderPage');
      setState(() {
        _errorMessage = 'Failed to initialize camera';
      });
    }
  }

  Future<void> _disposeCamera() async {
    await _cameraController?.dispose();
    _cameraController = null;
  }

  Future<void> _captureAndProcess() async {
    // On web, use file picker
    if (kIsWeb) {
      await _pickAndProcessImage();
      return;
    }

    // On mobile, use camera
    if (_cameraController == null ||
        !_cameraController!.value.isInitialized ||
        _isProcessing) {
      return;
    }

    setState(() {
      _isProcessing = true;
      _recognizedText = '';
      _textBlocks = null;
    });

    try {
      // Take picture
      final image = await _cameraController!.takePicture();

      // Process with OCR
      final result = await _visionService!.extractTextFromFile(image.path);

      // Clean up temp image
      try {
        await File(image.path).delete();
      } catch (_) {}

      if (result != null && result.text.isNotEmpty) {
        setState(() {
          _recognizedText = result.text;
          _textBlocks = result.blocks;
        });
      } else {
        setState(() {
          _recognizedText = '';
          _errorMessage = AppStrings.noTextDetected;
        });

        // Clear error after 3 seconds
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) {
            setState(() {
              _errorMessage = null;
            });
          }
        });
      }
    } catch (e) {
      sl<LoggingService>().error('OCR error: $e', tag: 'OcrReaderPage');
      setState(() {
        _errorMessage = 'Failed to process image';
      });
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  /// Pick image from gallery/file system for web platform
  Future<void> _pickAndProcessImage() async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
      _recognizedText = '';
      _textBlocks = null;
    });

    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: ImageSource.gallery);

      if (pickedFile == null) {
        setState(() {
          _isProcessing = false;
        });
        return;
      }

      // Process the picked image
      final result = await _visionService!.extractTextFromFile(pickedFile.path);

      if (result != null && result.text.isNotEmpty) {
        setState(() {
          _recognizedText = result.text;
          _textBlocks = result.blocks;
        });
      } else {
        setState(() {
          _recognizedText = '';
          _errorMessage = AppStrings.noTextDetected;
        });

        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) {
            setState(() {
              _errorMessage = null;
            });
          }
        });
      }
    } catch (e) {
      sl<LoggingService>().error('OCR error: $e', tag: 'OcrReaderPage');
      setState(() {
        _errorMessage = 'Failed to process image';
      });
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  Future<void> _speakText() async {
    if (_recognizedText.isEmpty || _speechService == null) return;

    if (_isSpeaking) {
      await _speechService!.stopSpeaking();
      setState(() {
        _isSpeaking = false;
      });
    } else {
      setState(() {
        _isSpeaking = true;
      });
      await _speechService!.speak(_recognizedText);
      setState(() {
        _isSpeaking = false;
      });
    }
  }

  void _copyText() {
    if (_recognizedText.isEmpty) return;

    Clipboard.setData(ClipboardData(text: _recognizedText));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text(AppStrings.textCopied)));
  }

  void _shareText() {
    if (_recognizedText.isEmpty) return;

    Share.share(_recognizedText, subject: 'Text from TEXTO');
  }

  void _showVoiceSettings() {
    showModalBottomSheet(
      context: context,
      builder:
          (context) => _VoiceSettingsSheet(
            speechRate: _speechRate,
            speechPitch: _speechPitch,
            onRateChanged: (rate) async {
              setState(() {
                _speechRate = rate;
              });
              await _speechService?.setSpeechRate(rate);
              await Provider.of<SettingsProvider>(
                context,
                listen: false,
              ).setSpeechRate(rate);
            },
            onPitchChanged: (pitch) async {
              setState(() {
                _speechPitch = pitch;
              });
              await _speechService?.setPitch(pitch);
              await Provider.of<SettingsProvider>(
                context,
                listen: false,
              ).setSpeechPitch(pitch);
            },
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.ocrReader),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            onPressed: _showVoiceSettings,
            tooltip: AppStrings.voiceSettings,
          ),
        ],
      ),
      body: Column(
        children: [
          // Camera preview or error
          Expanded(flex: 2, child: _buildCameraPreview(theme)),

          // Results area
          Expanded(flex: 1, child: _buildResultsArea(theme)),
        ],
      ),
      floatingActionButton:
          _isInitialized && !kIsWeb
              ? FloatingActionButton.large(
                onPressed: _isProcessing ? null : _captureAndProcess,
                backgroundColor:
                    _isProcessing ? Colors.grey : AppColors.ocrReader,
                child:
                    _isProcessing
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Icon(Icons.camera_alt, color: Colors.white),
              )
              : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildCameraPreview(ThemeData theme) {
    if (_errorMessage != null && !_isInitialized) {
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

    // On web, show file picker interface
    if (kIsWeb) {
      return Center(
        child: Padding(
          padding: AppDimensions.pagePadding,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.image_search, size: 80, color: AppColors.ocrReader),
              const SizedBox(height: AppDimensions.spacingLg),
              Text(
                'Upload an image to extract text',
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppDimensions.spacingMd),
              Text(
                'The app will read any text found in the image and can speak it aloud.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppDimensions.spacingLg),
              ElevatedButton.icon(
                onPressed: _isProcessing ? null : _pickAndProcessImage,
                icon: const Icon(Icons.upload_file),
                label: Text(_isProcessing ? 'Processing...' : 'Select Image'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.ocrReader,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                ),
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
        ClipRRect(
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(AppDimensions.radiusLg),
            bottomRight: Radius.circular(AppDimensions.radiusLg),
          ),
          child: CameraPreview(_cameraController!),
        ),

        // Processing overlay
        if (_isProcessing)
          Container(
            color: Colors.black54,
            child: const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Colors.white),
                  SizedBox(height: AppDimensions.spacingMd),
                  Text(
                    AppStrings.processing,
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ],
              ),
            ),
          ),

        // Error message overlay
        if (_errorMessage != null && _isInitialized)
          Positioned(
            bottom: 80,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.white),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildResultsArea(ThemeData theme) {
    return Container(
      padding: AppDimensions.pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Action buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _ActionButton(
                icon: _isSpeaking ? Icons.stop : Icons.volume_up,
                label:
                    _isSpeaking ? AppStrings.stopReading : AppStrings.readAloud,
                onPressed: _recognizedText.isNotEmpty ? _speakText : null,
                color: AppColors.ocrReader,
              ),
              _ActionButton(
                icon: Icons.copy,
                label: AppStrings.copyText,
                onPressed: _recognizedText.isNotEmpty ? _copyText : null,
                color: AppColors.ocrReader,
              ),
              _ActionButton(
                icon: Icons.share,
                label: AppStrings.shareText,
                onPressed: _recognizedText.isNotEmpty ? _shareText : null,
                color: AppColors.ocrReader,
              ),
            ],
          ),

          const SizedBox(height: AppDimensions.spacingMd),

          // Recognized text
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                border: Border.all(
                  color: theme.colorScheme.outline.withValues(alpha: 0.3),
                ),
              ),
              child:
                  _recognizedText.isEmpty
                      ? Center(
                        child: Text(
                          'Captured text will appear here',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.5,
                            ),
                          ),
                        ),
                      )
                      : SingleChildScrollView(
                        child: SelectableText(
                          _recognizedText,
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final Color color;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isEnabled = onPressed != null;

    return Semantics(
      button: true,
      label: label,
      enabled: isEnabled,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: isEnabled ? color : Colors.grey, size: 28),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: isEnabled ? color : Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VoiceSettingsSheet extends StatefulWidget {
  final double speechRate;
  final double speechPitch;
  final ValueChanged<double> onRateChanged;
  final ValueChanged<double> onPitchChanged;

  const _VoiceSettingsSheet({
    required this.speechRate,
    required this.speechPitch,
    required this.onRateChanged,
    required this.onPitchChanged,
  });

  @override
  State<_VoiceSettingsSheet> createState() => _VoiceSettingsSheetState();
}

class _VoiceSettingsSheetState extends State<_VoiceSettingsSheet> {
  late double _rate;
  late double _pitch;

  @override
  void initState() {
    super.initState();
    _rate = widget.speechRate;
    _pitch = widget.speechPitch;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: AppDimensions.pagePadding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.voiceSettings,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: AppDimensions.spacingLg),

          // Speech Rate
          Text(
            '${AppStrings.speechRate}: ${(_rate * 100).round()}%',
            style: theme.textTheme.bodyLarge,
          ),
          Slider(
            value: _rate,
            min: 0.0,
            max: 1.0,
            divisions: 10,
            onChanged: (value) {
              setState(() {
                _rate = value;
              });
              widget.onRateChanged(value);
            },
          ),

          const SizedBox(height: AppDimensions.spacingMd),

          // Speech Pitch
          Text(
            '${AppStrings.speechPitch}: ${_pitch.toStringAsFixed(1)}',
            style: theme.textTheme.bodyLarge,
          ),
          Slider(
            value: _pitch,
            min: 0.5,
            max: 2.0,
            divisions: 15,
            onChanged: (value) {
              setState(() {
                _pitch = value;
              });
              widget.onPitchChanged(value);
            },
          ),

          const SizedBox(height: AppDimensions.spacingLg),
        ],
      ),
    );
  }
}
