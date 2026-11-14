import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

/// Thin wrapper over [stt.SpeechToText] to keep voice typing state reactive
/// with AI Acharya and inner state inquiries.
class SpeechRecognitionService with ChangeNotifier {
  SpeechRecognitionService({stt.SpeechToText? speechToText})
      : _speech = speechToText ?? stt.SpeechToText();

  final stt.SpeechToText _speech;
  bool _isInitialized = false;
  bool _isListening = false;
  String _lastWords = '';
  String? _errorMessage;
  double _soundLevel = 0.0;

  void Function(String text)? _activeOnResult;
  void Function(double soundLevel)? _activeOnSoundLevel;

  bool get isListening => _isListening;
  bool get isInitialized => _isInitialized;
  String get lastWords => _lastWords;
  String? get errorMessage => _errorMessage;
  double get soundLevel => _soundLevel;

  @visibleForTesting
  void setMockSoundLevel(double level) {
    _soundLevel = level;
    _activeOnSoundLevel?.call(level);
    notifyListeners();
  }

  @visibleForTesting
  void setMockListening(bool listening) {
    _isListening = listening;
    notifyListeners();
  }

  @visibleForTesting
  void simulateSpeechResult(String recognizedWords) {
    _lastWords = recognizedWords;
    _activeOnResult?.call(recognizedWords);
    notifyListeners();
  }

  /// Ensures the platform speech engine is initialized and available.
  Future<bool> initialize() async {
    if (_isInitialized) return true;
    try {
      _isInitialized = await _speech
          .initialize(
            onError: (val) {
              debugPrint(
                'SpeechToText error: ${val.errorMsg} (permanent: ${val.permanent})',
              );
              // Ignore transient silence/timeout events during dictation so UI does not flash error
              final msg = val.errorMsg.toLowerCase();
              final isTransientSilence = msg.contains('error_speech_timeout') ||
                  msg.contains('error_no_match') ||
                  msg.contains('no_match');
              if (!isTransientSilence) {
                _errorMessage = val.errorMsg;
              }
              _isListening = false;
              _soundLevel = 0.0;
              notifyListeners();
            },
            onStatus: (status) {
              debugPrint('SpeechToText status: $status');
              final active = status == 'listening';
              if (_isListening != active) {
                _isListening = active;
                if (!active) _soundLevel = 0.0;
                notifyListeners();
              }
            },
          )
          .timeout(
            const Duration(milliseconds: 1500),
            onTimeout: () => false,
          );
      notifyListeners();
      return _isInitialized;
    } catch (e) {
      debugPrint(
        'SpeechToText initialization failed or unavailable on this device: $e',
      );
      _errorMessage = e.toString();
      _isInitialized = false;
      _soundLevel = 0.0;
      notifyListeners();
      return false;
    }
  }

  /// Finds the best matching supported locale on the device.
  Future<String?> resolveLocale(String? localeId) async {
    if (localeId == null) return null;
    try {
      final available = await _speech.locales();
      if (available.isEmpty) return localeId;
      final normalized = localeId.toLowerCase().replaceAll('-', '_');
      for (final loc in available) {
        if (loc.localeId.toLowerCase().replaceAll('-', '_') == normalized) {
          return loc.localeId;
        }
      }
      final langCode = normalized.split('_').first;
      for (final loc in available) {
        final locNorm = loc.localeId.toLowerCase().replaceAll('-', '_');
        if (locNorm.startsWith(langCode)) {
          return loc.localeId;
        }
      }
    } catch (_) {}
    return localeId;
  }

  /// Begins listening and invokes [onResult] with partial and final transcription,
  /// and optional [onSoundLevel] with real-time decibels from the microphone.
  Future<bool> startListening({
    required void Function(String text) onResult,
    void Function(double soundLevel)? onSoundLevel,
    String? localeId,
  }) async {
    _activeOnResult = onResult;
    _activeOnSoundLevel = onSoundLevel;

    if (!_isInitialized) {
      final success = await initialize();
      if (!success) return false;
    }

    _errorMessage = null;
    _lastWords = '';
    _isListening = true;
    _soundLevel = 0.0;
    notifyListeners();

    try {
      final resolvedLocale = await resolveLocale(localeId);
      await _speech
          .listen(
            onResult: (result) {
              _lastWords = result.recognizedWords;
              onResult(result.recognizedWords);
              notifyListeners();
            },
            onSoundLevelChange: (level) {
              _soundLevel = level;
              onSoundLevel?.call(level);
              notifyListeners();
            },
            listenOptions: stt.SpeechListenOptions(
              listenMode: stt.ListenMode.dictation,
              cancelOnError: false,
              partialResults: true,
              localeId: resolvedLocale,
            ),
          )
          .timeout(
            const Duration(milliseconds: 1500),
            onTimeout: () {},
          );
      return true;
    } catch (e) {
      debugPrint('SpeechToText listen error: $e');
      _errorMessage = e.toString();
      _isListening = false;
      _soundLevel = 0.0;
      notifyListeners();
      return false;
    }
  }

  /// Stops an active speech recognition session.
  Future<void> stopListening() async {
    if (!_isListening) return;
    try {
      await _speech.stop().timeout(
            const Duration(milliseconds: 1500),
            onTimeout: () {},
          );
    } catch (e) {
      debugPrint('SpeechToText stop error: $e');
    } finally {
      _isListening = false;
      _soundLevel = 0.0;
      notifyListeners();
    }
  }

  /// Cancels listening without recording.
  Future<void> cancel() async {
    try {
      await _speech.cancel();
    } catch (_) {}
    _isListening = false;
    _soundLevel = 0.0;
    notifyListeners();
  }
}
