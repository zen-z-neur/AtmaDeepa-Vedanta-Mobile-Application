import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

/// Acoustic earcon cues matching Google's Speech-to-Text feedback tones.
enum SpeechEarcon { start, stop, done, cancel }

/// Normalizes decibel readings from various platform microphones to 0.0 - 1.0.
double normalizeSpeechSoundLevel(double level) {
  if (level.isNaN || level.isInfinite) return 0.0;
  if (level < 0) {
    // iOS / macOS decibel range: roughly -60.0 dB (silence) to 0.0 dB (loud).
    final clamped = level.clamp(-60.0, 0.0);
    return (clamped + 60.0) / 60.0;
  } else if (level <= 1.0) {
    return level.clamp(0.0, 1.0);
  } else {
    // Android RMS decibel range: roughly 0.0 to 12.0.
    return (level / 10.0).clamp(0.0, 1.0);
  }
}

/// Normalizes Android SpeechRecognizer RMS dB (-2.0 silence floor to ~10.0 loud speech)
/// while gating out small background sounds (<= 1.2 dB).
double normalizeAndroidRmsDb(double rmsdB) {
  if (rmsdB.isNaN || rmsdB.isInfinite) return 0.0;
  const double noiseFloorDb = 1.2;
  const double maxSpeechDb = 9.5;
  if (rmsdB <= noiseFloorDb) return 0.0;
  final linear = ((rmsdB - noiseFloorDb) / (maxSpeechDb - noiseFloorDb)).clamp(
    0.0,
    1.0,
  );
  return math.sqrt(linear).clamp(0.08, 1.0);
}

/// Filters out small background ambient noise and boosts near-field speech
/// volume smoothly so only clear near sounds drive the microphone UI.
double applyNearFieldNoiseGate(double normalizedLevel) {
  if (normalizedLevel.isNaN || normalizedLevel.isInfinite) return 0.0;
  const double noiseFloor = 0.25;
  if (normalizedLevel <= noiseFloor) return 0.0;
  final gated = ((normalizedLevel - noiseFloor) / (1.0 - noiseFloor)).clamp(
    0.0,
    1.0,
  );
  return math.sqrt(gated).clamp(0.0, 1.0);
}

/// Estimates vocal fundamental & first-formant frequency (in Hz) from normalized
/// sound intensity and envelope delta when hardware PCM frequency is unavailable.
double estimateVocalFrequencyHz(
  double normalizedVolume, {
  double previousLevel = 0.0,
}) {
  if (normalizedVolume.isNaN ||
      normalizedVolume.isInfinite ||
      normalizedVolume <= 0.02) {
    return 0.0;
  }
  final clamped = normalizedVolume.clamp(0.0, 1.0);
  final flux = (clamped - previousLevel.clamp(0.0, 1.0)).abs();
  final hz = 120.0 + (clamped * 255.0) + (flux * 110.0);
  return hz.clamp(85.0, 680.0);
}

/// Wrapper over device Google Speech-to-Text (via native Android SpeechRecognizer
/// channel and [stt.SpeechToText] fallback) keeping voice typing state reactive
/// for AI Acharya inquiries across English (`en-US`), Hindi (`hi-IN`), and Nepali (`ne-NP`).
class SpeechRecognitionService with ChangeNotifier {
  SpeechRecognitionService({stt.SpeechToText? speechToText})
    : _speech = speechToText ?? stt.SpeechToText(),
      _hasInjectedSpeech = speechToText != null {
    _setupNativeChannelCallbacks();
  }

  static const MethodChannel _nativeChannel = MethodChannel(
    'com.atmadeep.atmadeep/speech_recognizer',
  );

  final stt.SpeechToText _speech;
  final bool _hasInjectedSpeech;

  bool _useNativeAndroidBridge = false;
  bool _isMockMode = false;
  bool _isInitialized = false;
  bool _isListening = false;
  bool _disposed = false;
  String _lastWords = '';
  String? _errorMessage;
  double _soundLevel = 0.0;
  double _normalizedVolume = 0.0;
  double _soundFrequency = 0.0;
  double _previousNormalizedLevel = 0.0;

  void Function(String text)? _activeOnResult;
  void Function(double soundLevel)? _activeOnSoundLevel;
  void Function(double soundLevel, double frequencyHz)? _activeOnSoundMetrics;

  bool get isListening => _isListening;
  bool get isInitialized => _isInitialized;
  String get lastWords => _lastWords;
  String? get errorMessage => _errorMessage;
  double get soundLevel => _soundLevel;
  double get normalizedVolume => _normalizedVolume;
  double get soundFrequency => _soundFrequency;

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  bool get _canTryNativeAndroid =>
      !_hasInjectedSpeech &&
      !kIsWeb &&
      Platform.isAndroid &&
      !Platform.environment.containsKey('FLUTTER_TEST');

  void _setupNativeChannelCallbacks() {
    if (!_canTryNativeAndroid) return;
    _nativeChannel.setMethodCallHandler(_handleNativeMethodCall);
  }

  Future<dynamic> _handleNativeMethodCall(MethodCall call) async {
    switch (call.method) {
      case 'onStatus':
        final status = call.arguments?.toString() ?? '';
        final active = status == 'listening';
        if (_isListening != active) {
          _isListening = active;
          if (!active) {
            _soundLevel = 0.0;
            _normalizedVolume = 0.0;
            _soundFrequency = 0.0;
            _previousNormalizedLevel = 0.0;
          }
          notifyListeners();
        }
        break;
      case 'onResult':
        final map = call.arguments;
        if (map is Map) {
          final text = (map['text'] ?? '').toString();
          if (text.trim().isNotEmpty) {
            _lastWords = text;
            _activeOnResult?.call(text);
            notifyListeners();
          }
        }
        break;
      case 'onSoundLevel':
        final map = call.arguments;
        if (map is Map) {
          final rawLevel = (map['level'] as num?)?.toDouble() ?? 0.0;
          final nativeNormalized = (map['normalized'] as num?)?.toDouble();
          final rawFreq = (map['frequency'] as num?)?.toDouble() ?? 0.0;
          final norm = nativeNormalized != null
              ? nativeNormalized.clamp(0.0, 1.0)
              : normalizeAndroidRmsDb(rawLevel);
          final freq = norm <= 0.0
              ? 0.0
              : (rawFreq > 0.0
                    ? rawFreq
                    : estimateVocalFrequencyHz(
                        norm,
                        previousLevel: _previousNormalizedLevel,
                      ));
          _previousNormalizedLevel = norm;
          _soundLevel = rawLevel;
          _normalizedVolume = norm;
          _soundFrequency = freq;
          _activeOnSoundLevel?.call(norm);
          _activeOnSoundMetrics?.call(norm, freq);
          notifyListeners();
        }
        break;
      case 'onError':
        final map = call.arguments;
        if (map is Map) {
          final msg = (map['errorMsg'] ?? '').toString();
          final lower = msg.toLowerCase();
          final isPermissionOrNetwork =
              lower.contains('permission') || lower.contains('network');
          if (isPermissionOrNetwork && msg.isNotEmpty) {
            _errorMessage = msg;
          }
          _isListening = false;
          _soundLevel = 0.0;
          _normalizedVolume = 0.0;
          _soundFrequency = 0.0;
          _previousNormalizedLevel = 0.0;
          notifyListeners();
        }
        break;
    }
  }

  @visibleForTesting
  void setMockSoundLevel(double level, {double? frequencyHz}) {
    final norm = applyNearFieldNoiseGate(normalizeSpeechSoundLevel(level));
    final computedFreq =
        frequencyHz ??
        estimateVocalFrequencyHz(norm, previousLevel: _previousNormalizedLevel);
    _previousNormalizedLevel = norm;
    _soundLevel = level;
    _normalizedVolume = norm;
    _soundFrequency = norm <= 0.0 ? 0.0 : computedFreq;
    _activeOnSoundLevel?.call(norm);
    _activeOnSoundMetrics?.call(norm, _soundFrequency);
    notifyListeners();
  }

  @visibleForTesting
  void setMockSoundFrequency(double frequencyHz) {
    _soundFrequency = math.max(0.0, frequencyHz);
    _activeOnSoundMetrics?.call(_normalizedVolume, _soundFrequency);
    notifyListeners();
  }

  @visibleForTesting
  void setMockListening(bool listening) {
    _isMockMode = true;
    _isInitialized = true;
    _isListening = listening;
    if (!listening) {
      _soundLevel = 0.0;
      _normalizedVolume = 0.0;
      _soundFrequency = 0.0;
      _previousNormalizedLevel = 0.0;
    }
    notifyListeners();
  }

  @visibleForTesting
  void simulateSpeechResult(String recognizedWords) {
    _lastWords = recognizedWords;
    _activeOnResult?.call(recognizedWords);
    notifyListeners();
  }

  /// Plays Google Speech-to-Text style audio earcon + tactile haptic cue.
  Future<void> playEarcon(SpeechEarcon earcon) async {
    try {
      switch (earcon) {
        case SpeechEarcon.start:
          HapticFeedback.mediumImpact();
          break;
        case SpeechEarcon.stop:
          HapticFeedback.lightImpact();
          break;
        case SpeechEarcon.done:
          HapticFeedback.mediumImpact();
          break;
        case SpeechEarcon.cancel:
          HapticFeedback.selectionClick();
          break;
      }
      if (_canTryNativeAndroid) {
        await _nativeChannel
            .invokeMethod<bool>('playEarcon', {'type': earcon.name})
            .timeout(const Duration(milliseconds: 250), onTimeout: () => false);
        return;
      }
      await SystemSound.play(SystemSoundType.click);
    } catch (_) {}
  }

  /// Normalizes a locale identifier (`en_US`, `hi_IN`, `ne_NP`, etc.) into a
  /// canonical BCP-47 language tag (`en-US`, `hi-IN`, `ne-NP`) expected by
  /// Google's device SpeechRecognizer without blocking on `locales()`.
  static String normalizeBcp47Locale(String? localeId) {
    final cleaned = (localeId ?? '').trim().replaceAll('_', '-');
    if (cleaned.isEmpty) return 'en-US';
    final lower = cleaned.toLowerCase();
    if (lower.startsWith('ne')) return 'ne-NP';
    if (lower.startsWith('hi')) return 'hi-IN';
    if (lower == 'en-in') return 'en-IN';
    if (lower.startsWith('en')) return 'en-US';
    return cleaned;
  }

  /// Ensures the platform speech engine is initialized and available.
  Future<bool> initialize() async {
    _setupNativeChannelCallbacks();
    if (_isInitialized) return true;

    if (_canTryNativeAndroid) {
      try {
        final nativeReady = await _nativeChannel
            .invokeMethod<bool>('initialize')
            .timeout(const Duration(seconds: 15), onTimeout: () => null);
        if (nativeReady != null) {
          _useNativeAndroidBridge = true;
          _isInitialized = nativeReady;
          if (!nativeReady) {
            _errorMessage = 'error_permission';
          }
          notifyListeners();
          return _isInitialized;
        }
      } on MissingPluginException {
        _useNativeAndroidBridge = false;
      } catch (e) {
        debugPrint('Native speech channel initialize fallback: $e');
        _useNativeAndroidBridge = false;
      }
    }

    try {
      _isInitialized = await _speech
          .initialize(
            options: [
              stt.SpeechToText.androidNoBluetooth,
              stt.SpeechToText.androidIntentLookup,
            ],
            onError: (val) {
              debugPrint(
                'SpeechToText error: ${val.errorMsg} (permanent: ${val.permanent})',
              );
              final msg = val.errorMsg.toLowerCase();
              final isPermissionOrNetwork =
                  msg.contains('permission') || msg.contains('network');
              if (isPermissionOrNetwork) {
                _errorMessage = val.errorMsg;
              }
              _isListening = false;
              _soundLevel = 0.0;
              _normalizedVolume = 0.0;
              _soundFrequency = 0.0;
              _previousNormalizedLevel = 0.0;
              notifyListeners();
            },
            onStatus: (status) {
              debugPrint('SpeechToText status: $status');
              final active = status == 'listening';
              if (_isListening != active) {
                _isListening = active;
                if (!active) {
                  _soundLevel = 0.0;
                  _normalizedVolume = 0.0;
                  _soundFrequency = 0.0;
                  _previousNormalizedLevel = 0.0;
                }
                notifyListeners();
              }
            },
          )
          .timeout(const Duration(milliseconds: 1500), onTimeout: () => false);
      notifyListeners();
      return _isInitialized;
    } catch (e) {
      debugPrint(
        'SpeechToText initialization failed or unavailable on this device: $e',
      );
      _errorMessage = e.toString();
      _isInitialized = false;
      _soundLevel = 0.0;
      _normalizedVolume = 0.0;
      _soundFrequency = 0.0;
      _previousNormalizedLevel = 0.0;
      notifyListeners();
      return false;
    }
  }

  /// Resolves the requested locale into a canonical BCP-47 tag supported by
  /// Google Speech Services (`en-US`, `hi-IN`, `ne-NP`).
  Future<String?> resolveLocale(String? localeId) async {
    if (localeId == null) return null;
    return normalizeBcp47Locale(localeId);
  }

  /// Begins listening and invokes [onResult] with partial and final transcription,
  /// and optional [onSoundLevel] / [onSoundMetrics] with real-time microphone volume & frequency.
  Future<bool> startListening({
    required void Function(String text) onResult,
    void Function(double soundLevel)? onSoundLevel,
    void Function(double soundLevel, double frequencyHz)? onSoundMetrics,
    String? localeId,
  }) async {
    _setupNativeChannelCallbacks();
    _activeOnResult = onResult;
    _activeOnSoundLevel = onSoundLevel;
    _activeOnSoundMetrics = onSoundMetrics;

    if (!_isInitialized) {
      final success = await initialize();
      if (!success) return false;
    }

    final resolvedLocale = normalizeBcp47Locale(localeId);
    _errorMessage = null;
    _lastWords = '';
    _isListening = true;
    _soundLevel = 0.0;
    _normalizedVolume = 0.0;
    _soundFrequency = 0.0;
    _previousNormalizedLevel = 0.0;
    notifyListeners();

    if (_isMockMode) {
      return true;
    }

    if (_useNativeAndroidBridge) {
      try {
        final started = await _nativeChannel
            .invokeMethod<bool>('startListening', {'localeId': resolvedLocale})
            .timeout(const Duration(seconds: 3), onTimeout: () => false);
        if (started == true) {
          return true;
        }
        _isListening = false;
        notifyListeners();
        return false;
      } catch (e) {
        debugPrint('Native speech startListening error: $e');
        _isListening = false;
        _soundLevel = 0.0;
        _normalizedVolume = 0.0;
        _soundFrequency = 0.0;
        notifyListeners();
        return false;
      }
    }

    try {
      await _speech
          .listen(
            onResult: (result) {
              _lastWords = result.recognizedWords;
              onResult(result.recognizedWords);
              notifyListeners();
            },
            onSoundLevelChange: (level) {
              final norm = (!kIsWeb && Platform.isAndroid)
                  ? normalizeAndroidRmsDb(level)
                  : applyNearFieldNoiseGate(normalizeSpeechSoundLevel(level));
              final freq = estimateVocalFrequencyHz(
                norm,
                previousLevel: _previousNormalizedLevel,
              );
              _previousNormalizedLevel = norm;
              _soundLevel = level;
              _normalizedVolume = norm;
              _soundFrequency = freq;
              onSoundLevel?.call(norm);
              onSoundMetrics?.call(norm, freq);
              notifyListeners();
            },
            listenOptions: stt.SpeechListenOptions(
              listenMode: stt.ListenMode.dictation,
              cancelOnError: false,
              partialResults: true,
              localeId: resolvedLocale,
              pauseFor: const Duration(seconds: 3),
              listenFor: const Duration(seconds: 60),
            ),
          )
          .timeout(const Duration(milliseconds: 1500), onTimeout: () {});
      return true;
    } catch (e) {
      debugPrint('SpeechToText listen error: $e');
      _errorMessage = e.toString();
      _isListening = false;
      _soundLevel = 0.0;
      _normalizedVolume = 0.0;
      _soundFrequency = 0.0;
      notifyListeners();
      return false;
    }
  }

  /// Stops an active speech recognition session smoothly.
  Future<void> stopListening() async {
    if (_disposed) return;
    _errorMessage = null;
    final wasListening = _isListening;
    _isListening = false;
    _lastWords = '';
    _soundLevel = 0.0;
    _normalizedVolume = 0.0;
    _soundFrequency = 0.0;
    _previousNormalizedLevel = 0.0;
    notifyListeners();

    if (_isMockMode) {
      return;
    }
    if (!wasListening && !_useNativeAndroidBridge) {
      return;
    }

    if (_useNativeAndroidBridge) {
      try {
        await _nativeChannel
            .invokeMethod<bool>('stopListening')
            .timeout(const Duration(milliseconds: 1000), onTimeout: () => true);
      } catch (e) {
        debugPrint('Native speech stop error: $e');
      }
      return;
    }

    try {
      await _speech.stop().timeout(
        const Duration(milliseconds: 1500),
        onTimeout: () {},
      );
    } catch (e) {
      debugPrint('SpeechToText stop error: $e');
    }
  }

  /// Cancels listening without recording.
  Future<void> cancel() async {
    _errorMessage = null;
    if (_isMockMode) {
      _isListening = false;
      _lastWords = '';
      _soundLevel = 0.0;
      _normalizedVolume = 0.0;
      _soundFrequency = 0.0;
      _previousNormalizedLevel = 0.0;
      notifyListeners();
      return;
    }

    if (_useNativeAndroidBridge) {
      try {
        await _nativeChannel
            .invokeMethod<bool>('cancel')
            .timeout(const Duration(milliseconds: 800), onTimeout: () => true);
      } catch (_) {}
      _isListening = false;
      _lastWords = '';
      _soundLevel = 0.0;
      _normalizedVolume = 0.0;
      _soundFrequency = 0.0;
      _previousNormalizedLevel = 0.0;
      notifyListeners();
      return;
    }

    try {
      await _speech.cancel();
    } catch (_) {}
    _isListening = false;
    _lastWords = '';
    _soundLevel = 0.0;
    _normalizedVolume = 0.0;
    _soundFrequency = 0.0;
    _previousNormalizedLevel = 0.0;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
