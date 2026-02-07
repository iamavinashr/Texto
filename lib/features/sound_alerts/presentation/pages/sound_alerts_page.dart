import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../shared/services/sound_alert_service.dart';
import '../../../../shared/services/speech_service.dart';
import '../../../../shared/services/permission_service.dart';
import '../../../../shared/services/logging_service.dart';

/// Sound Alerts page for detecting important sounds.
class SoundAlertsPage extends StatefulWidget {
  const SoundAlertsPage({super.key});

  @override
  State<SoundAlertsPage> createState() => _SoundAlertsPageState();
}

class _SoundAlertsPageState extends State<SoundAlertsPage> {
  SoundAlertService? _soundAlertService;
  SpeechService? _speechService;

  bool _isInitialized = false;
  bool _isListening = false;
  String? _errorMessage;

  final List<SoundEvent> _eventHistory = [];
  SoundEvent? _currentAlert;

  StreamSubscription<SoundEvent>? _eventSubscription;

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  @override
  void dispose() {
    _eventSubscription?.cancel();
    _soundAlertService?.stopListening();
    super.dispose();
  }

  Future<void> _initializeServices() async {
    // Web platform doesn't support TFLite for sound classification
    if (kIsWeb) {
      setState(() {
        _errorMessage =
            'Sound Alerts requires the mobile app. '
            'This feature uses AI to detect important sounds like alarms, doorbells, and car horns. '
            'Please run the app on Android or iOS to use this feature.';
      });
      return;
    }

    final permissionService = sl<PermissionService>();

    final hasPermission = await permissionService.isMicrophoneGranted();
    if (!hasPermission) {
      final status = await permissionService.requestMicrophone();
      if (!status.isGranted) {
        setState(() {
          _errorMessage = 'Microphone permission is required for Sound Alerts';
        });
        return;
      }
    }

    _soundAlertService = sl<SoundAlertService>();
    _speechService = sl<SpeechService>();

    await _soundAlertService!.init();
    await _speechService!.init();

    // Subscribe to sound events
    _eventSubscription = _soundAlertService!.soundEventStream.listen((
      event,
    ) async {
      setState(() {
        _currentAlert = event;
        _eventHistory.insert(0, event);

        // Keep only last 20 events
        if (_eventHistory.length > 20) {
          _eventHistory.removeLast();
        }
      });

      // Vibrate and announce
      await _soundAlertService!.vibrate();
      await _speechService!.speak(event.description);

      // Clear current alert after 5 seconds
      Future.delayed(const Duration(seconds: 5), () {
        if (mounted && _currentAlert == event) {
          setState(() {
            _currentAlert = null;
          });
        }
      });
    });

    setState(() {
      _isInitialized = true;
    });
  }

  Future<void> _toggleListening() async {
    if (_soundAlertService == null) return;

    if (_isListening) {
      await _soundAlertService!.stopListening();
      setState(() {
        _isListening = false;
      });
    } else {
      await _soundAlertService!.startListening();
      setState(() {
        _isListening = true;
        _errorMessage = null;
      });
    }
  }

  Color _getColorForEventType(SoundEventType type) {
    switch (type) {
      case SoundEventType.alarm:
        return AppColors.error;
      case SoundEventType.doorbell:
        return AppColors.primary;
      case SoundEventType.babyCry:
        return AppColors.warning;
      case SoundEventType.horn:
        return AppColors.secondary;
      case SoundEventType.unknown:
        return Colors.grey;
    }
  }

  IconData _getIconForEventType(SoundEventType type) {
    switch (type) {
      case SoundEventType.alarm:
        return Icons.warning_amber;
      case SoundEventType.doorbell:
        return Icons.doorbell;
      case SoundEventType.babyCry:
        return Icons.child_care;
      case SoundEventType.horn:
        return Icons.directions_car;
      case SoundEventType.unknown:
        return Icons.help_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.soundAlerts)),
      body: Column(
        children: [
          // Current alert banner
          if (_currentAlert != null) _buildAlertBanner(theme),

          // Main content
          Expanded(child: _buildContent(theme)),

          // Controls
          _buildControls(theme),
        ],
      ),
    );
  }

  Widget _buildAlertBanner(ThemeData theme) {
    final alert = _currentAlert!;
    final color = _getColorForEventType(alert.type);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      color: color,
      child: Row(
        children: [
          Icon(_getIconForEventType(alert.type), color: Colors.white, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  alert.label.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  alert.description,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(ThemeData theme) {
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

    return Column(
      children: [
        // Status card
        Padding(
          padding: AppDimensions.pagePadding,
          child: Card(
            child: Padding(
              padding: AppDimensions.cardPadding,
              child: Column(
                children: [
                  Icon(
                    _isListening ? Icons.hearing : Icons.hearing_disabled,
                    size: 48,
                    color: _isListening ? AppColors.soundAlerts : Colors.grey,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _isListening
                        ? 'Listening for sounds...'
                        : 'Sound detection is off',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isListening
                        ? 'You will be alerted when important sounds are detected'
                        : 'Tap the button below to start',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),

        // Detectable sounds info
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'Detects: Alarms, Doorbells, Baby Cries, Traffic Horns',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
            textAlign: TextAlign.center,
          ),
        ),

        const SizedBox(height: 16),

        // Event history
        if (_eventHistory.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text(
                  'Recent Alerts',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _eventHistory.length,
              itemBuilder: (context, index) {
                final event = _eventHistory[index];
                final color = _getColorForEventType(event.type);

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _getIconForEventType(event.type),
                        color: color,
                      ),
                    ),
                    title: Text(event.label),
                    subtitle: Text(
                      _formatTime(event.timestamp),
                      style: theme.textTheme.bodySmall,
                    ),
                    trailing: Text(
                      '${(event.confidence * 100).toInt()}%',
                      style: TextStyle(color: color),
                    ),
                  ),
                );
              },
            ),
          ),
        ] else
          Expanded(
            child: Center(
              child: Text(
                'No alerts yet',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ),
          ),
      ],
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
              onTap: _isInitialized ? _toggleListening : null,
              child: Semantics(
                button: true,
                label:
                    _isListening
                        ? AppStrings.disableSoundAlerts
                        : AppStrings.enableSoundAlerts,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color:
                        _isListening ? AppColors.error : AppColors.soundAlerts,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: (_isListening
                                ? AppColors.error
                                : AppColors.soundAlerts)
                            .withValues(alpha: 0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Icon(
                    _isListening ? Icons.stop : Icons.hearing,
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

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inSeconds < 60) {
      return 'Just now';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else {
      return '${diff.inDays}d ago';
    }
  }
}
