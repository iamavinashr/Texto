import 'package:flutter/material.dart';

import '../../../../shared/services/storage_service.dart';

/// Provider for application settings and accessibility preferences.
///
/// Manages theme mode, high contrast, large text, and other settings.
class SettingsProvider extends ChangeNotifier {
  final StorageService _storageService;

  // Accessibility settings
  bool _highContrastMode = false;
  bool _largeTextMode = false;
  bool _simplifiedMode = false;
  ThemeMode _themeMode = ThemeMode.system;

  // Privacy settings
  bool _autoDeleteHistory = false;
  int _autoDeleteDays = 30;
  bool _cloudProcessingEnabled = false;

  // Advanced settings
  bool _wakeWordEnabled = false;
  bool _loggingEnabled = true;

  // Voice settings
  double _speechRate = 0.5;
  double _speechPitch = 1.0;

  SettingsProvider({required StorageService storageService})
    : _storageService = storageService {
    _loadSettings();
  }

  // Getters
  bool get highContrastMode => _highContrastMode;
  bool get largeTextMode => _largeTextMode;
  bool get simplifiedMode => _simplifiedMode;
  ThemeMode get themeMode => _themeMode;
  bool get autoDeleteHistory => _autoDeleteHistory;
  int get autoDeleteDays => _autoDeleteDays;
  bool get cloudProcessingEnabled => _cloudProcessingEnabled;
  bool get wakeWordEnabled => _wakeWordEnabled;
  bool get loggingEnabled => _loggingEnabled;
  double get speechRate => _speechRate;
  double get speechPitch => _speechPitch;

  Future<void> _loadSettings() async {
    try {
      final settings = await _storageService.getSettings();

      if (settings != null) {
        _highContrastMode = settings['highContrastMode'] as bool? ?? false;
        _largeTextMode = settings['largeTextMode'] as bool? ?? false;
        _simplifiedMode = settings['simplifiedMode'] as bool? ?? false;
        _themeMode = ThemeMode.values[settings['themeMode'] as int? ?? 0];
        _autoDeleteHistory = settings['autoDeleteHistory'] as bool? ?? false;
        _autoDeleteDays = settings['autoDeleteDays'] as int? ?? 30;
        _cloudProcessingEnabled =
            settings['cloudProcessingEnabled'] as bool? ?? false;
        _wakeWordEnabled = settings['wakeWordEnabled'] as bool? ?? false;
        _loggingEnabled = settings['loggingEnabled'] as bool? ?? true;
        _speechRate = (settings['speechRate'] as num?)?.toDouble() ?? 0.5;
        _speechPitch = (settings['speechPitch'] as num?)?.toDouble() ?? 1.0;

        notifyListeners();
      }
    } catch (e) {
      // Use defaults on error
    }
  }

  Future<void> _saveSettings() async {
    await _storageService.saveSettings({
      'highContrastMode': _highContrastMode,
      'largeTextMode': _largeTextMode,
      'simplifiedMode': _simplifiedMode,
      'themeMode': _themeMode.index,
      'autoDeleteHistory': _autoDeleteHistory,
      'autoDeleteDays': _autoDeleteDays,
      'cloudProcessingEnabled': _cloudProcessingEnabled,
      'wakeWordEnabled': _wakeWordEnabled,
      'loggingEnabled': _loggingEnabled,
      'speechRate': _speechRate,
      'speechPitch': _speechPitch,
    });
  }

  // Setters with persistence

  Future<void> setHighContrastMode(bool value) async {
    _highContrastMode = value;
    notifyListeners();
    await _saveSettings();
  }

  Future<void> setLargeTextMode(bool value) async {
    _largeTextMode = value;
    notifyListeners();
    await _saveSettings();
  }

  Future<void> setSimplifiedMode(bool value) async {
    _simplifiedMode = value;
    notifyListeners();
    await _saveSettings();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _saveSettings();
  }

  Future<void> setAutoDeleteHistory(bool value) async {
    _autoDeleteHistory = value;
    notifyListeners();
    await _saveSettings();
  }

  Future<void> setAutoDeleteDays(int days) async {
    _autoDeleteDays = days;
    notifyListeners();
    await _saveSettings();
  }

  Future<void> setCloudProcessingEnabled(bool value) async {
    _cloudProcessingEnabled = value;
    notifyListeners();
    await _saveSettings();
  }

  Future<void> setWakeWordEnabled(bool value) async {
    _wakeWordEnabled = value;
    notifyListeners();
    await _saveSettings();
  }

  Future<void> setLoggingEnabled(bool value) async {
    _loggingEnabled = value;
    notifyListeners();
    await _saveSettings();
  }

  Future<void> setSpeechRate(double rate) async {
    _speechRate = rate.clamp(0.0, 1.0);
    notifyListeners();
    await _saveSettings();
  }

  Future<void> setSpeechPitch(double pitch) async {
    _speechPitch = pitch.clamp(0.5, 2.0);
    notifyListeners();
    await _saveSettings();
  }

  /// Resets all settings to defaults.
  Future<void> resetToDefaults() async {
    _highContrastMode = false;
    _largeTextMode = false;
    _simplifiedMode = false;
    _themeMode = ThemeMode.system;
    _autoDeleteHistory = false;
    _autoDeleteDays = 30;
    _cloudProcessingEnabled = false;
    _wakeWordEnabled = false;
    _loggingEnabled = true;
    _speechRate = 0.5;
    _speechPitch = 1.0;

    notifyListeners();
    await _saveSettings();
  }
}
