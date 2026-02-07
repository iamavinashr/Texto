import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../routes/app_router.dart';
import '../../../../shared/services/speech_service.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../widgets/feature_card.dart';
import '../widgets/sos_button.dart';

/// Home page with navigation to all features.
///
/// Displays feature cards for OCR, Live Captions, Detection, Sound Alerts,
/// and a prominent SOS button.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  StreamSubscription<String>? _keywordSubscription;
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    _initWakeWord();
  }

  @override
  void dispose() {
    try {
      final settings = sl<SettingsProvider>();
      settings.removeListener(_onSettingsChanged);
    } catch (_) {}
    _keywordSubscription?.cancel();
    super.dispose();
  }

  void _initWakeWord() {
    final settings = sl<SettingsProvider>();
    if (settings.wakeWordEnabled) {
      _startKeywords();
    }
    settings.addListener(_onSettingsChanged);
  }

  void _onSettingsChanged() {
    final settings = sl<SettingsProvider>();
    if (settings.wakeWordEnabled) {
      _startKeywords();
    } else {
      _stopKeywords();
    }
  }

  Future<void> _startKeywords() async {
    final speech = sl<SpeechService>();
    // Ensure we are listening (in continuous mode)
    final started = await speech.startListening();
    if (!started && mounted) {
      // Optional: Show error
    }

    _keywordSubscription?.cancel();
    _keywordSubscription = speech.transcriptionStream.listen((text) {
      if (!mounted || _isNavigating) return;

      // Check if this page is visible (top of stack)
      if (ModalRoute.of(context)?.isCurrent != true) return;

      final lowerText = text.toLowerCase();
      if (lowerText.contains('start caption') ||
          lowerText.contains('open caption') ||
          lowerText.contains('texto')) {
        // Simple keyword

        _isNavigating = true;
        // Provide feedback ideally
        AppRouter.navigateTo(context, AppRouter.liveCaptions).then((_) {
          if (mounted) _isNavigating = false;
        });
      }
    });
  }

  void _stopKeywords() {
    _keywordSubscription?.cancel();
    // We don't necessarily stop SpeechService because other features might use it,
    // but if we are the only one, we could.
    // For now, let's leave it running or stop it?
    // If settings disabled, we should stop it to save battery.
    sl<SpeechService>().stopListening();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.appName, semanticsLabel: 'TEXTO Home'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => AppRouter.navigateTo(context, AppRouter.settings),
            tooltip: 'Settings',
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppDimensions.pagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome message
              Text(
                'Welcome to TEXTO',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ).animate().fadeIn(duration: 400.ms).slideX(begin: -0.1, end: 0),

              const SizedBox(height: AppDimensions.spacingXs),

              Text(
                'Choose a feature to get started',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ).animate(delay: 100.ms).fadeIn(duration: 400.ms),

              const SizedBox(height: AppDimensions.spacingLg),

              // Feature grid
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: AppDimensions.spacingMd,
                crossAxisSpacing: AppDimensions.spacingMd,
                childAspectRatio: 1.1,
                children: [
                  FeatureCard(
                        title: AppStrings.ocrReader,
                        description: 'Read text from images',
                        icon: Icons.document_scanner,
                        color: AppColors.ocrReader,
                        onTap:
                            () => AppRouter.navigateTo(
                              context,
                              AppRouter.ocrReader,
                            ),
                      )
                      .animate(delay: 200.ms)
                      .fadeIn(duration: 400.ms)
                      .scale(
                        begin: const Offset(0.9, 0.9),
                        end: const Offset(1, 1),
                      ),

                  FeatureCard(
                        title: AppStrings.liveCaptions,
                        description: 'Real-time speech to text',
                        icon: Icons.closed_caption,
                        color: AppColors.liveCaptions,
                        onTap:
                            () => AppRouter.navigateTo(
                              context,
                              AppRouter.liveCaptions,
                            ),
                      )
                      .animate(delay: 300.ms)
                      .fadeIn(duration: 400.ms)
                      .scale(
                        begin: const Offset(0.9, 0.9),
                        end: const Offset(1, 1),
                      ),

                  FeatureCard(
                        title: AppStrings.detection,
                        description: 'Detect objects around you',
                        icon: Icons.center_focus_strong,
                        color: AppColors.detection,
                        onTap:
                            () => AppRouter.navigateTo(
                              context,
                              AppRouter.detection,
                            ),
                      )
                      .animate(delay: 400.ms)
                      .fadeIn(duration: 400.ms)
                      .scale(
                        begin: const Offset(0.9, 0.9),
                        end: const Offset(1, 1),
                      ),

                  FeatureCard(
                        title: AppStrings.soundAlerts,
                        description: 'Get alerts for sounds',
                        icon: Icons.notifications_active,
                        color: AppColors.soundAlerts,
                        onTap:
                            () => AppRouter.navigateTo(
                              context,
                              AppRouter.soundAlerts,
                            ),
                      )
                      .animate(delay: 500.ms)
                      .fadeIn(duration: 400.ms)
                      .scale(
                        begin: const Offset(0.9, 0.9),
                        end: const Offset(1, 1),
                      ),
                ],
              ),

              const SizedBox(height: AppDimensions.spacingXl),

              // SOS Section
              Text(
                'Emergency',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ).animate(delay: 600.ms).fadeIn(duration: 400.ms),

              const SizedBox(height: AppDimensions.spacingMd),

              Center(
                child: SosButton(
                      onTap: () => AppRouter.navigateTo(context, AppRouter.sos),
                    )
                    .animate(delay: 700.ms)
                    .fadeIn(duration: 400.ms)
                    .scale(
                      begin: const Offset(0.8, 0.8),
                      end: const Offset(1, 1),
                    ),
              ),

              const SizedBox(height: AppDimensions.spacingMd),

              Center(
                child: Text(
                  'Tap to configure emergency contacts and send SOS',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                  textAlign: TextAlign.center,
                ),
              ).animate(delay: 800.ms).fadeIn(duration: 400.ms),
            ],
          ),
        ),
      ),
    );
  }
}
