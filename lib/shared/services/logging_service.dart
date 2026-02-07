import 'dart:developer' as dev;
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';

/// Service for application logging.
///
/// Provides opt-in logging for debugging and crash reporting.
/// Logs are stored locally and can be exported for debugging.
abstract class LoggingService {
  /// Initializes the logging service.
  Future<void> init();

  /// Logs a debug message.
  void debug(String message, {String? tag});

  /// Logs an info message.
  void info(String message, {String? tag});

  /// Logs a warning message.
  void warning(String message, {String? tag});

  /// Logs an error message.
  void error(
    String message, {
    String? tag,
    Object? error,
    StackTrace? stackTrace,
  });

  /// Exports logs to a file and returns the file path.
  Future<String> exportLogs();

  /// Clears all stored logs.
  Future<void> clearLogs();

  /// Enables or disables logging.
  void setEnabled(bool enabled);

  /// Returns whether logging is enabled.
  bool get isEnabled;
}

/// Log level enumeration.
enum LogLevel { debug, info, warning, error }

/// Implementation of [LoggingService].
class LoggingServiceImpl implements LoggingService {
  final List<_LogEntry> _logs = [];
  final int _maxLogEntries = 1000;
  bool _enabled = true;

  @override
  Future<void> init() async {
    // Initialize logging - no persistent state needed
    debug('LoggingService initialized', tag: 'LoggingService');
  }

  @override
  void debug(String message, {String? tag}) {
    _log(LogLevel.debug, message, tag: tag);
  }

  @override
  void info(String message, {String? tag}) {
    _log(LogLevel.info, message, tag: tag);
  }

  @override
  void warning(String message, {String? tag}) {
    _log(LogLevel.warning, message, tag: tag);
  }

  @override
  void error(
    String message, {
    String? tag,
    Object? error,
    StackTrace? stackTrace,
  }) {
    String fullMessage = message;
    if (error != null) {
      fullMessage += '\nError: $error';
    }
    if (stackTrace != null) {
      fullMessage += '\nStackTrace: $stackTrace';
    }
    _log(LogLevel.error, fullMessage, tag: tag);
  }

  void _log(LogLevel level, String message, {String? tag}) {
    if (!_enabled) return;

    final entry = _LogEntry(
      timestamp: DateTime.now(),
      level: level,
      tag: tag ?? 'App',
      message: message,
    );

    _logs.add(entry);

    // Keep log size bounded
    if (_logs.length > _maxLogEntries) {
      _logs.removeAt(0);
    }

    // Print to console in debug mode
    // Print to console in debug mode
    if (kDebugMode) {
      final prefix = '[${entry.levelString}] [${entry.tag}]';
      dev.log('$prefix $message', name: 'TEXTO');
    }
  }

  @override
  Future<String> exportLogs() async {
    final directory = await getApplicationDocumentsDirectory();
    final timestamp = DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now());
    final file = File('${directory.path}/texto_logs_$timestamp.txt');

    final buffer = StringBuffer();
    buffer.writeln('TEXTO Debug Logs');
    buffer.writeln('Exported: ${DateTime.now().toIso8601String()}');
    buffer.writeln('Total entries: ${_logs.length}');
    buffer.writeln('=' * 50);
    buffer.writeln();

    for (final entry in _logs) {
      buffer.writeln(entry.toString());
    }

    await file.writeAsString(buffer.toString());
    return file.path;
  }

  @override
  Future<void> clearLogs() async {
    _logs.clear();
  }

  @override
  void setEnabled(bool enabled) {
    _enabled = enabled;
  }

  @override
  bool get isEnabled => _enabled;
}

/// Internal log entry class.
class _LogEntry {
  final DateTime timestamp;
  final LogLevel level;
  final String tag;
  final String message;

  _LogEntry({
    required this.timestamp,
    required this.level,
    required this.tag,
    required this.message,
  });

  String get levelString {
    switch (level) {
      case LogLevel.debug:
        return 'DEBUG';
      case LogLevel.info:
        return 'INFO';
      case LogLevel.warning:
        return 'WARN';
      case LogLevel.error:
        return 'ERROR';
    }
  }

  @override
  String toString() {
    final formattedTime = DateFormat(
      'yyyy-MM-dd HH:mm:ss.SSS',
    ).format(timestamp);
    return '[$formattedTime] [$levelString] [$tag] $message';
  }
}
