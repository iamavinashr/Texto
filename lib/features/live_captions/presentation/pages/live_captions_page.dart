import 'dart:async';

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../shared/services/speech_service.dart';
import '../../../../shared/services/permission_service.dart';
import '../../../../shared/services/storage_service.dart';
import '../../../../shared/services/logging_service.dart';
import '../../../settings/presentation/providers/settings_provider.dart';

/// Live Captions page for real-time speech-to-text.
class LiveCaptionsPage extends StatefulWidget {
  const LiveCaptionsPage({super.key});

  @override
  State<LiveCaptionsPage> createState() => _LiveCaptionsPageState();
}

class _LiveCaptionsPageState extends State<LiveCaptionsPage> {
  SpeechService? _speechService;
  StorageService? _storageService;

  bool _isInitialized = false;
  bool _isListening = false;
  String _currentTranscript = '';
  final List<String> _transcriptLines = [];
  String? _errorMessage;

  StreamSubscription<String>? _transcriptionSubscription;
  StreamSubscription<String>? _finalTranscriptionSubscription;

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  @override
  void dispose() {
    _transcriptionSubscription?.cancel();
    _finalTranscriptionSubscription?.cancel();

    // Check if Wake Word is enabled. If so, keep listening in background.
    final settingsForWakeWord = sl<SettingsProvider>();
    if (!settingsForWakeWord.wakeWordEnabled) {
      _speechService?.stopListening();
    }

    super.dispose();
  }

  Future<void> _initializeServices() async {
    final permissionService = sl<PermissionService>();
    final settings = sl<SettingsProvider>();

    // Check microphone permission
    final hasPermission = await permissionService.isMicrophoneGranted();
    if (!hasPermission) {
      final status = await permissionService.requestMicrophone();
      if (!status.isGranted) {
        setState(() {
          _errorMessage = 'Microphone permission is required for Live Captions';
        });
        return;
      }
    }

    _speechService = sl<SpeechService>();
    _storageService = sl<StorageService>();

    await _speechService!.init();

    // Subscribe to transcription streams
    _transcriptionSubscription = _speechService!.transcriptionStream.listen((
      text,
    ) {
      setState(() {
        _currentTranscript = text;
      });
    });

    _finalTranscriptionSubscription = _speechService!.finalTranscriptionStream
        .listen((text) {
          setState(() {
            _transcriptLines.add(text);
            _currentTranscript = '';

            // Keep only last N lines for display
            while (_transcriptLines.length > AppDimensions.captionMaxLines) {
              _transcriptLines.removeAt(0);
            }
          });
        });

    setState(() {
      _isInitialized = true;
    });
  }

  Future<void> _toggleListening() async {
    if (_speechService == null) return;

    if (_isListening) {
      await _speechService!.stopListening();
      setState(() {
        _isListening = false;
      });
    } else {
      final success = await _speechService!.startListening();
      if (success) {
        setState(() {
          _isListening = true;
          _errorMessage = null;
        });
      } else {
        setState(() {
          _errorMessage = 'Speech recognition not available on this device';
        });
      }
    }
  }

  Future<void> _saveTranscript() async {
    if (_transcriptLines.isEmpty && _currentTranscript.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text(AppStrings.noTranscript)));
      return;
    }

    final fullTranscript = [
      ..._transcriptLines,
      if (_currentTranscript.isNotEmpty) _currentTranscript,
    ].join('\n');

    await _storageService?.saveTranscript({
      'content': fullTranscript,
      'type': 'speech',
    });

    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text(AppStrings.transcriptSaved)));
    }
  }

  void _clearTranscript() {
    setState(() {
      _transcriptLines.clear();
      _currentTranscript = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.liveCaptions),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveTranscript,
            tooltip: AppStrings.saveTranscript,
          ),
          IconButton(
            icon: const Icon(Icons.clear_all),
            onPressed: _clearTranscript,
            tooltip: AppStrings.clearTranscript,
          ),
        ],
      ),
      body: Column(
        children: [
          // Caption display
          Expanded(child: _buildCaptionDisplay(theme)),

          // Controls
          _buildControls(theme),
        ],
      ),
    );
  }

  Widget _buildCaptionDisplay(ThemeData theme) {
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

    if (!_isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }

    final hasContent =
        _transcriptLines.isNotEmpty || _currentTranscript.isNotEmpty;

    return Container(
      width: double.infinity,
      padding: AppDimensions.pagePadding,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (!hasContent && !_isListening)
            Column(
              children: [
                Icon(
                  Icons.mic_off,
                  size: 64,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                ),
                const SizedBox(height: AppDimensions.spacingMd),
                Text(
                  'Tap the microphone button to start',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            )
          else
            Expanded(
              child: SingleChildScrollView(
                reverse: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Previous lines (slightly faded)
                    ..._transcriptLines.asMap().entries.map((entry) {
                      final opacity =
                          0.5 + (entry.key / _transcriptLines.length) * 0.5;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          entry.value,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: opacity,
                            ),
                            height: AppDimensions.captionLineHeight,
                          ),
                        ),
                      );
                    }),

                    // Current transcription (highlighted)
                    if (_currentTranscript.isNotEmpty)
                      Text(
                        _currentTranscript,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: AppColors.liveCaptions,
                          height: AppDimensions.captionLineHeight,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ),
            ),

          // Listening indicator
          if (_isListening)
            Padding(
              padding: const EdgeInsets.only(top: AppDimensions.spacingLg),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _PulsingDot(color: AppColors.liveCaptions),
                  const SizedBox(width: 8),
                  Text(
                    AppStrings.listening,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.liveCaptions,
                    ),
                  ),
                ],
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
            // Main listening button
            GestureDetector(
              onTap: _isInitialized ? _toggleListening : null,
              child: Semantics(
                button: true,
                label:
                    _isListening
                        ? AppStrings.stopListening
                        : AppStrings.startListening,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color:
                        _isListening ? AppColors.error : AppColors.liveCaptions,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: (_isListening
                                ? AppColors.error
                                : AppColors.liveCaptions)
                            .withValues(alpha: 0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Icon(
                    _isListening ? Icons.stop : Icons.mic,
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

/// Animated pulsing dot for listening indicator.
class _PulsingDot extends StatefulWidget {
  final Color color;

  const _PulsingDot({required this.color});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..repeat(reverse: true);

    _animation = Tween<double>(begin: 0.5, end: 1.0).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: widget.color.withValues(alpha: _animation.value),
            shape: BoxShape.circle,
          ),
        );
      },
    );
  }
}
