import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';

import 'logging_service.dart';

/// Service for text-to-speech and speech-to-text functionality.
///
/// Provides on-device speech recognition and synthesis with
/// adjustable parameters for accessibility.
abstract class SpeechService {
  /// Initializes the speech service.
  Future<void> init();

  /// Speaks the given text using TTS.
  Future<void> speak(String text);

  /// Stops any ongoing TTS playback.
  Future<void> stopSpeaking();

  /// Returns whether TTS is currently speaking.
  bool get isSpeaking;

  /// Sets the TTS speech rate (0.0 - 1.0).
  Future<void> setSpeechRate(double rate);

  /// Sets the TTS pitch (0.5 - 2.0).
  Future<void> setPitch(double pitch);

  /// Gets the current speech rate.
  double get speechRate;

  /// Gets the current pitch.
  double get pitch;

  /// Starts listening for speech.
  Future<bool> startListening();

  /// Stops listening for speech.
  Future<void> stopListening();

  /// Returns whether speech recognition is currently active.
  bool get isListening;

  /// Stream of transcribed text.
  Stream<String> get transcriptionStream;

  /// Stream of final transcribed text (when recognition completes).
  Stream<String> get finalTranscriptionStream;

  /// Returns whether speech recognition is available.
  Future<bool> isSpeechRecognitionAvailable();

  /// Disposes resources.
  Future<void> dispose();
}

/// Implementation of [SpeechService].
class SpeechServiceImpl implements SpeechService {
  final LoggingService _loggingService;

  FlutterTts? _tts;
  SpeechToText? _stt;
  bool _isWeb = false;

  bool _isSpeaking = false;
  bool _isListening = false;
  bool _isRunning = false; // Tracks user intent
  double _speechRate = 0.5;
  double _pitch = 1.0;

  final StreamController<String> _transcriptionController =
      StreamController<String>.broadcast();
  final StreamController<String> _finalTranscriptionController =
      StreamController<String>.broadcast();

  SpeechServiceImpl({required LoggingService loggingService})
    : _loggingService = loggingService;

  @override
  Future<void> init() async {
    _isWeb = kIsWeb;
    _stt = SpeechToText();

    // TTS may not work on all web browsers
    try {
      _tts = FlutterTts();

      // Configure TTS
      await _tts!.setLanguage('en-US');
      await _tts!.setSpeechRate(_speechRate);
      await _tts!.setPitch(_pitch);

      // Set TTS handlers
      _tts!.setStartHandler(() {
        _isSpeaking = true;
      });

      _tts!.setCompletionHandler(() {
        _isSpeaking = false;
      });

      _tts!.setErrorHandler((error) {
        _isSpeaking = false;
        _loggingService.error('TTS error: $error', tag: 'SpeechService');
      });

      _tts!.setCancelHandler(() {
        _isSpeaking = false;
      });
    } catch (e) {
      _loggingService.warning(
        'TTS initialization failed: $e',
        tag: 'SpeechService',
      );
      _tts = null;
    }

    _loggingService.info('SpeechService initialized', tag: 'SpeechService');
  }

  @override
  Future<void> speak(String text) async {
    if (text.isEmpty) return;

    // Stop any ongoing speech
    if (_isSpeaking) {
      await stopSpeaking();
    }

    _loggingService.debug(
      'Speaking: ${text.substring(0, text.length > 50 ? 50 : text.length)}...',
      tag: 'SpeechService',
    );
    await _tts?.speak(text);
  }

  @override
  Future<void> stopSpeaking() async {
    await _tts?.stop();
    _isSpeaking = false;
  }

  @override
  bool get isSpeaking => _isSpeaking;

  @override
  Future<void> setSpeechRate(double rate) async {
    _speechRate = rate.clamp(0.0, 1.0);
    await _tts?.setSpeechRate(_speechRate);
  }

  @override
  Future<void> setPitch(double pitch) async {
    _pitch = pitch.clamp(0.5, 2.0);
    await _tts?.setPitch(_pitch);
  }

  @override
  double get speechRate => _speechRate;

  @override
  double get pitch => _pitch;

  @override
  Future<bool> startListening() async {
    if (_isListening) return true;
    if (_stt == null) return false;

    // Initialize only if not already initialized or not available
    if (!_stt!.isAvailable) {
      final available = await _stt!.initialize(
        onStatus: (status) {
          _loggingService.debug('STT status: $status', tag: 'SpeechService');
          if (status == 'done' || status == 'notListening') {
            _isListening = false;
            // Auto-restart if we want continuous listening
            if (_isRunning && _stt != null) {
              _loggingService.info(
                'Restarting listener...',
                tag: 'SpeechService',
              );
              // Restart listening directly without re-initializing
              _restartListening();
            }
          }
        },
        onError: (error) {
          _loggingService.error(
            'STT error: ${error.errorMsg} - Permanent: ${error.permanent}',
            tag: 'SpeechService',
          );
          _isListening = false;

          // Restart on non-permanent errors
          if (!error.permanent && _isRunning && _stt != null) {
            Future.delayed(
              const Duration(milliseconds: 500),
              () => _restartListening(),
            );
          }
        },
      );

      if (!available) {
        _loggingService.warning(
          'Speech recognition not available',
          tag: 'SpeechService',
        );
        return false;
      }
    }

    _isListening = true;
    _isRunning = true;

    await _stt!.listen(
      onResult: _onSpeechResult,
      listenFor: const Duration(minutes: 30), // Listen for 30 minutes
      pauseFor: const Duration(minutes: 5), // Wait 5 minutes for silence
      partialResults: true,
      onDevice: true, // Force on-device recognition (high quality on Pixel 6)
      listenMode: ListenMode.dictation,
      cancelOnError: false,
    );

    _loggingService.info('Started listening', tag: 'SpeechService');
    return true;
  }

  Future<void> _restartListening() async {
    if (!_isRunning || _stt == null) return;

    // Small delay to prevent tight loops
    await Future.delayed(const Duration(milliseconds: 100));

    try {
      if (!_isListening) {
        _isListening = true;
        await _stt!.listen(
          onResult: _onSpeechResult,
          listenFor: const Duration(minutes: 30),
          pauseFor: const Duration(minutes: 5),
          partialResults: true,
          onDevice: true,
          listenMode: ListenMode.dictation,
          cancelOnError: false,
        );
      }
    } catch (e) {
      _loggingService.error(
        'Failed to restart listening: $e',
        tag: 'SpeechService',
      );
      _isListening = false;
    }
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    final text = result.recognizedWords;

    if (text.isNotEmpty) {
      _transcriptionController.add(text);

      if (result.finalResult) {
        _finalTranscriptionController.add(text);
        _loggingService.debug(
          'Final transcription: $text',
          tag: 'SpeechService',
        );
      }
    }
  }

  @override
  Future<void> stopListening() async {
    _isRunning = false; // Stop auto-restart loop
    if (!_isListening) return;

    await _stt?.stop();
    _isListening = false;
    _loggingService.info('Stopped listening', tag: 'SpeechService');
  }

  @override
  bool get isListening => _isListening;

  @override
  Stream<String> get transcriptionStream => _transcriptionController.stream;

  @override
  Stream<String> get finalTranscriptionStream =>
      _finalTranscriptionController.stream;

  @override
  Future<bool> isSpeechRecognitionAvailable() async {
    if (_stt == null) return false;
    return await _stt!.initialize();
  }

  @override
  Future<void> dispose() async {
    await stopSpeaking();
    await stopListening();
    await _transcriptionController.close();
    await _finalTranscriptionController.close();
  }
}
