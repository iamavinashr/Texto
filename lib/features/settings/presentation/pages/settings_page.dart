import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../shared/services/logging_service.dart';
import '../../../../shared/services/storage_service.dart';
import '../providers/settings_provider.dart';

/// Settings page for accessibility, privacy, and app preferences.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.settings)),
      body: Consumer<SettingsProvider>(
        builder: (context, settings, child) {
          return ListView(
            padding: AppDimensions.pagePadding,
            children: [
              // Accessibility section
              _SectionHeader(title: AppStrings.accessibility),
              _SettingsTile(
                title: AppStrings.highContrastMode,
                subtitle: 'Increase contrast for better visibility',
                trailing: Switch(
                  value: settings.highContrastMode,
                  onChanged: settings.setHighContrastMode,
                ),
              ),
              _SettingsTile(
                title: AppStrings.largeTextMode,
                subtitle: 'Increase text size throughout the app',
                trailing: Switch(
                  value: settings.largeTextMode,
                  onChanged: settings.setLargeTextMode,
                ),
              ),
              _SettingsTile(
                title: AppStrings.simplifiedMode,
                subtitle: 'Reduce visual complexity',
                trailing: Switch(
                  value: settings.simplifiedMode,
                  onChanged: settings.setSimplifiedMode,
                ),
              ),
              _SettingsTile(
                title: AppStrings.darkMode,
                trailing: DropdownButton<ThemeMode>(
                  value: settings.themeMode,
                  items: const [
                    DropdownMenuItem(
                      value: ThemeMode.system,
                      child: Text('System'),
                    ),
                    DropdownMenuItem(
                      value: ThemeMode.light,
                      child: Text('Light'),
                    ),
                    DropdownMenuItem(
                      value: ThemeMode.dark,
                      child: Text('Dark'),
                    ),
                  ],
                  onChanged: (mode) {
                    if (mode != null) {
                      settings.setThemeMode(mode);
                    }
                  },
                  underline: const SizedBox(),
                ),
              ),

              const SizedBox(height: AppDimensions.spacingLg),

              // Privacy section
              _SectionHeader(title: AppStrings.privacy),
              _SettingsTile(
                title: AppStrings.autoDeleteHistory,
                subtitle: 'Automatically delete old transcripts and images',
                trailing: Switch(
                  value: settings.autoDeleteHistory,
                  onChanged: settings.setAutoDeleteHistory,
                ),
              ),
              if (settings.autoDeleteHistory)
                _SettingsTile(
                  title: AppStrings.deleteAfterDays,
                  trailing: DropdownButton<int>(
                    value: settings.autoDeleteDays,
                    items: [7, 14, 30, 60, 90]
                        .map(
                          (days) => DropdownMenuItem(
                            value: days,
                            child: Text('$days days'),
                          ),
                        )
                        .toList(),
                    onChanged: (days) {
                      if (days != null) {
                        settings.setAutoDeleteDays(days);
                      }
                    },
                    underline: const SizedBox(),
                  ),
                ),
              _SettingsTile(
                title: AppStrings.cloudProcessing,
                subtitle: AppStrings.cloudProcessingDesc,
                trailing: Switch(
                  value: settings.cloudProcessingEnabled,
                  onChanged: settings.setCloudProcessingEnabled,
                ),
              ),
              _SettingsTile(
                title: AppStrings.privacyPolicy,
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () => _showPrivacyPolicy(context),
              ),

              const SizedBox(height: AppDimensions.spacingLg),

              // Advanced section
              _SectionHeader(title: AppStrings.advanced),
              _SettingsTile(
                title: AppStrings.wakeWord,
                subtitle: AppStrings.wakeWordDesc,
                trailing: Switch(
                  value: settings.wakeWordEnabled,
                  onChanged: settings.setWakeWordEnabled,
                ),
              ),
              _SettingsTile(
                title: 'Debug Logging',
                subtitle: 'Enable logging for troubleshooting',
                trailing: Switch(
                  value: settings.loggingEnabled,
                  onChanged: settings.setLoggingEnabled,
                ),
              ),
              _SettingsTile(
                title: AppStrings.exportLogs,
                subtitle: 'Export debug logs for troubleshooting',
                trailing: const Icon(Icons.download, size: 20),
                onTap: () => _exportLogs(context),
              ),
              _SettingsTile(
                title: AppStrings.clearData,
                subtitle: 'Delete all saved data',
                trailing: const Icon(
                  Icons.delete_forever,
                  size: 20,
                  color: Colors.red,
                ),
                onTap: () => _confirmClearData(context, settings),
              ),

              const SizedBox(height: AppDimensions.spacingLg),

              // About section
              _SectionHeader(title: AppStrings.about),
              _SettingsTile(
                title: AppStrings.appName,
                subtitle: AppStrings.appTagline,
              ),
              _SettingsTile(
                title: AppStrings.version,
                trailing: Text(
                  AppStrings.appVersion,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ),
              _SettingsTile(
                title: AppStrings.licenses,
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {
                  showLicensePage(
                    context: context,
                    applicationName: AppStrings.appName,
                    applicationVersion: AppStrings.appVersion,
                  );
                },
              ),

              const SizedBox(height: AppDimensions.spacingXl),
            ],
          );
        },
      ),
    );
  }

  void _showPrivacyPolicy(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppStrings.privacyPolicy),
        content: const SingleChildScrollView(
          child: Text('''
TEXTO Privacy Policy

Last updated: February 2026

1. DATA COLLECTION
TEXTO processes all data locally on your device by default. We do not collect, transmit, or store any personal data on external servers unless you explicitly opt-in to cloud processing.

2. ON-DEVICE PROCESSING
- OCR text recognition happens entirely on your device
- Speech recognition uses on-device processing
- Object detection runs locally using TensorFlow Lite
- Sound classification is performed on-device

3. STORED DATA
TEXTO stores the following data locally on your device:
- Transcripts from live captions (if you choose to save)
- Emergency contacts (encrypted)
- App settings and preferences
- Debug logs (if enabled)

4. PERMISSIONS
TEXTO requires the following permissions:
- Camera: For OCR and object detection
- Microphone: For live captions and sound alerts
- Location: Only for SOS feature (optional)

5. DATA SHARING
TEXTO only shares data when you:
- Use the Share button to share text
- Send an SOS message (your choice)

6. DATA DELETION
You can delete all stored data at any time from Settings > Clear Data.

7. CONTACT
For privacy questions, contact: privacy@teamrangers.com
'''),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(AppStrings.ok),
          ),
        ],
      ),
    );
  }

  Future<void> _exportLogs(BuildContext context) async {
    try {
      final loggingService = sl<LoggingService>();
      final path = await loggingService.exportLogs();

      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Logs exported to: $path')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to export logs: $e')));
      }
    }
  }

  Future<void> _confirmClearData(
    BuildContext context,
    SettingsProvider settings,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppStrings.clearData),
        content: const Text(AppStrings.clearDataConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(AppStrings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              AppStrings.delete,
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await sl<StorageService>().clearAllData();
      await settings.resetToDefaults();

      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('All data cleared')));
      }
    }
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.bold,
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(title),
      subtitle: subtitle != null ? Text(subtitle!) : null,
      trailing: trailing,
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
    );
  }
}
