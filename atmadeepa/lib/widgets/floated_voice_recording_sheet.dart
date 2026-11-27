import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/speech_recognition_service.dart';
import '../ui_components.dart';

/// Normalizes decibel readings from various platform microphones to 0.0 - 1.0.
double normalizeSoundLevel(double level) => normalizeSpeechSoundLevel(level);

/// Sound-reactive microphone visualizer that smoothly scales and radiates glowing
/// volume rings and a multi-band frequency spectrum according to real-time speech
/// audio volume (amplitude) and vocal frequency (Hz).
class SoundReactiveMicVisualizer extends StatefulWidget {
  const SoundReactiveMicVisualizer({
    super.key,
    required this.isListening,
    required this.intensity,
    this.frequencyHz = 0.0,
    required this.onTap,
    required this.accentColor,
    required this.isDark,
  });

  final bool isListening;
  final double intensity;
  final double frequencyHz;
  final VoidCallback onTap;
  final Color accentColor;
  final bool isDark;

  @override
  State<SoundReactiveMicVisualizer> createState() =>
      _SoundReactiveMicVisualizerState();
}

class _SoundReactiveMicVisualizerState extends State<SoundReactiveMicVisualizer>
    with SingleTickerProviderStateMixin {
  static const int _barCount = 13;

  late AnimationController _animController;
  Duration _lastElapsed = Duration.zero;
  double _phase = 0.0;
  double _smoothedLevel = 0.0;
  double _smoothedFreqHz = 0.0;
  late List<double> _barLevels;

  @override
  void initState() {
    super.initState();
    _smoothedLevel = widget.isListening
        ? widget.intensity.clamp(0.0, 1.0)
        : 0.0;
    _smoothedFreqHz = widget.isListening
        ? (widget.frequencyHz > 0
              ? widget.frequencyHz.clamp(85.0, 680.0)
              : estimateVocalFrequencyHz(_smoothedLevel))
        : 0.0;
    _barLevels = List<double>.generate(_barCount, (i) {
      final centerDist =
          (i - (_barCount - 1) / 2.0).abs() / ((_barCount - 1) / 2.0);
      final bell = math.cos(centerDist * math.pi * 0.44);
      return (_smoothedLevel * bell).clamp(0.0, 1.0);
    });

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..addListener(_onFrameTick);

    if (widget.isListening) {
      _animController.repeat();
    }
  }

  void _onFrameTick() {
    final now = _animController.lastElapsedDuration ?? Duration.zero;
    var dt = (now - _lastElapsed).inMicroseconds / 1000000.0;
    if (dt <= 0.0 || dt > 0.1) {
      dt = 1.0 / 60.0;
    }
    _lastElapsed = now;

    final targetLevel = widget.isListening
        ? widget.intensity.clamp(0.0, 1.0)
        : 0.0;
    final rawFreq = widget.frequencyHz > 0.0
        ? widget.frequencyHz
        : estimateVocalFrequencyHz(targetLevel, previousLevel: _smoothedLevel);
    final targetFreq = widget.isListening && targetLevel > 0.02
        ? rawFreq.clamp(85.0, 680.0)
        : 0.0;

    // Frame-rate independent exponential smoothing for volume & frequency
    final levelRate = targetLevel > _smoothedLevel ? 15.0 : 7.5;
    final levelAlpha = (1.0 - math.exp(-levelRate * dt)).clamp(0.0, 1.0);
    _smoothedLevel =
        ui.lerpDouble(_smoothedLevel, targetLevel, levelAlpha) ?? targetLevel;

    final freqRate = targetFreq > _smoothedFreqHz ? 13.0 : 6.0;
    final freqAlpha = (1.0 - math.exp(-freqRate * dt)).clamp(0.0, 1.0);
    _smoothedFreqHz =
        ui.lerpDouble(_smoothedFreqHz, targetFreq, freqAlpha) ?? targetFreq;

    // Normalized frequency factor (0.0 at 85 Hz bass -> 1.0 at 550+ Hz treble)
    final normFreq = _smoothedFreqHz > 20.0
        ? ((_smoothedFreqHz - 85.0) / 465.0).clamp(0.0, 1.0)
        : 0.35;

    // Phase speed accelerates naturally with higher vocal frequency
    final phaseSpeed = 3.4 + (normFreq * 3.8);
    _phase = (_phase + dt * phaseSpeed) % (2000 * math.pi);

    for (var i = 0; i < _barCount; i++) {
      final centerDist =
          (i - (_barCount - 1) / 2.0).abs() / ((_barCount - 1) / 2.0);
      final bell = math.cos(centerDist * math.pi * 0.44);

      final bandMatch =
          1.0 - (centerDist - normFreq * 0.65).abs().clamp(0.0, 0.85);
      final wavePrimary =
          math.sin(_phase * 1.4 - centerDist * (2.0 + normFreq * 1.6)) * 0.5 +
          0.5;
      final waveSecondary =
          math.sin(_phase * (2.1 + normFreq) + i * 0.82) * 0.5 + 0.5;
      final harmonic = wavePrimary * 0.62 + waveSecondary * 0.38;

      final idleBreathing = widget.isListening
          ? (0.03 + 0.03 * wavePrimary) * bell
          : 0.0;
      final voiceDriven =
          _smoothedLevel *
          (bell * 0.65 + bandMatch * 0.35) *
          (0.55 + 0.45 * harmonic);
      final barTarget = (idleBreathing + voiceDriven).clamp(0.0, 1.0);

      final barRate = barTarget > _barLevels[i] ? 16.0 : 7.5;
      final barAlpha = (1.0 - math.exp(-barRate * dt)).clamp(0.0, 1.0);
      _barLevels[i] =
          ui.lerpDouble(_barLevels[i], barTarget, barAlpha) ?? barTarget;
    }
  }

  @override
  void didUpdateWidget(SoundReactiveMicVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isListening != oldWidget.isListening) {
      if (widget.isListening) {
        _lastElapsed = Duration.zero;
        if (!_animController.isAnimating) {
          _animController.repeat();
        }
      } else {
        _animController.stop();
        _animController.value = 0.0;
        _lastElapsed = Duration.zero;
        _smoothedLevel = 0.0;
        _smoothedFreqHz = 0.0;
        for (var i = 0; i < _barCount; i++) {
          _barLevels[i] = 0.0;
        }
      }
    }
  }

  @override
  void dispose() {
    _animController.removeListener(_onFrameTick);
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _animController,
        builder: (context, child) {
          final isListening = widget.isListening;
          final level = _smoothedLevel.clamp(0.0, 1.0);
          final freqHz = _smoothedFreqHz.round();
          final volPercent = (level * 100).round().clamp(0, 100);

          final ambient = isListening ? math.sin(_phase) : 0.0;
          final ambientSecondary = isListening ? math.cos(_phase * 0.78) : 0.0;

          final outerRadius = 44.0 + (level * 26.0) + (ambient * 2.2);
          final innerRadius = 35.0 + (level * 16.0) + (ambientSecondary * 1.4);

          final outerAlpha = isListening
              ? (0.08 + (level * 0.22) + (ambient * 0.015)).clamp(0.03, 0.36)
              : 0.02;
          final innerAlpha = isListening
              ? (0.14 + (level * 0.28) + (ambientSecondary * 0.02)).clamp(
                  0.05,
                  0.46,
                )
              : 0.04;

          final micScale =
              1.0 + (level * 0.15) + (isListening ? (ambient * 0.015) : 0.0);

          final subtleTextColor = widget.isDark
              ? const Color(0xFFA5988E)
              : const Color(0xFF6B6560);

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: widget.onTap,
                behavior: HitTestBehavior.opaque,
                child: SizedBox(
                  width: 132,
                  height: 104,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (isListening || outerAlpha > 0.02)
                        Container(
                          width: outerRadius * 2,
                          height: outerRadius * 2,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: widget.accentColor.withValues(
                              alpha: outerAlpha,
                            ),
                          ),
                        ),
                      if (isListening || innerAlpha > 0.03)
                        Container(
                          width: innerRadius * 2,
                          height: innerRadius * 2,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: widget.accentColor.withValues(
                              alpha: innerAlpha,
                            ),
                          ),
                        ),
                      Transform.scale(
                        scale: micScale,
                        child: Container(
                          width: 62,
                          height: 62,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: isListening
                                  ? [
                                      widget.accentColor,
                                      Color.lerp(
                                        widget.accentColor,
                                        const Color(0xFFC85A17),
                                        0.38,
                                      )!,
                                    ]
                                  : [
                                      widget.isDark
                                          ? const Color(0xFF38261D)
                                          : const Color(0xFFD6C8BC),
                                      widget.isDark
                                          ? const Color(0xFF281C16)
                                          : const Color(0xFFB8A698),
                                    ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: isListening
                                    ? widget.accentColor.withValues(
                                        alpha: (0.30 + level * 0.36).clamp(
                                          0.0,
                                          0.75,
                                        ),
                                      )
                                    : Colors.black.withValues(alpha: 0.10),
                                blurRadius: isListening
                                    ? (14.0 + level * 16.0)
                                    : 8.0,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Icon(
                            isListening
                                ? Icons.mic_rounded
                                : Icons.mic_none_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 2),
              // Multi-band frequency & volume spectrum bars
              SizedBox(
                height: 28,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: List.generate(_barCount, (i) {
                    final barVal = _barLevels[i].clamp(0.0, 1.0);
                    final barHeight = 4.0 + (barVal * 22.0);
                    final barAlpha = isListening
                        ? (0.28 + barVal * 0.72).clamp(0.25, 1.0)
                        : 0.18;

                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2.0),
                      width: 3.4,
                      height: barHeight.clamp(4.0, 26.0),
                      decoration: BoxDecoration(
                        color: widget.accentColor.withValues(alpha: barAlpha),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 4),
              // Minimal Volume & Frequency indicator for UI feedback
              Container(
                key: const ValueKey('voice-volume-frequency-indicator'),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                decoration: BoxDecoration(
                  color: widget.isDark
                      ? Colors.white.withValues(alpha: 0.04)
                      : Colors.black.withValues(alpha: 0.035),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.graphic_eq_rounded,
                      size: 11,
                      color: isListening && level > 0.03
                          ? widget.accentColor
                          : subtleTextColor.withValues(alpha: 0.7),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isListening && level > 0.03
                          ? 'Vol $volPercent% · ${freqHz > 25 ? '$freqHz Hz' : '-- Hz'}'
                          : 'Vol 0% · -- Hz',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                        color: subtleTextColor.withValues(alpha: 0.82),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Minimal Google Speech-to-Text style popup for AI Acharya voice input.
///
/// Workflow:
/// 1. Default language is sensitive to the application settings (`uiLanguage` / `readingLanguage`).
/// 2. Opens and smoothly starts recording, generating recognized speech text live.
/// 3. Stops recording immediately when the mic icon is clicked OR automatically after 3 seconds of silence.
/// 4. When language (`EN` / `HI` / `NE`) is changed, recording stops cleanly and waits for the user to click the mic icon to start speaking.
class FloatedVoiceRecordingSheet extends StatefulWidget {
  const FloatedVoiceRecordingSheet({
    super.key,
    required this.app,
    this.initialText,
    this.initialLanguage,
  });

  final AppController app;
  final String? initialText;
  final AppLanguage? initialLanguage;

  /// Shows the minimal Google-style speech-to-text sheet and returns the
  /// generated text, or null if cancelled.
  static Future<String?> show({
    required BuildContext context,
    required AppController app,
    String? initialText,
    AppLanguage? initialLanguage,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.38),
      builder: (sheetContext) => FloatedVoiceRecordingSheet(
        app: app,
        initialText: initialText,
        initialLanguage: initialLanguage,
      ),
    );
  }

  @override
  State<FloatedVoiceRecordingSheet> createState() =>
      _FloatedVoiceRecordingSheetState();
}

class _FloatedVoiceRecordingSheetState
    extends State<FloatedVoiceRecordingSheet> {
  AppController get app => widget.app;

  final ScrollController _transcriptScrollController = ScrollController();

  /// Text committed prior to the current active speech session.
  String _committedText = '';

  /// Full generated text combining [_committedText] and the active session utterance.
  String _generatedText = '';

  /// Last raw recognition string emitted by the current speech session.
  String _lastRawSpeech = '';

  bool _isListening = false;
  bool _isClosing = false;
  bool _hasPlayedStopSound = false;
  int _listenEpoch = 0;
  double _targetIntensity = 0.0;
  double _targetFrequencyHz = 0.0;
  String? _errorMessage;
  late String _currentLocale;

  Timer? _soundDecayTimer;
  Timer? _silenceAutoStopTimer;
  Timer? _holdRestartTimer;

  static const Duration _silenceAutoStopDuration = Duration(seconds: 3);

  static const List<Map<String, String>> _supportedLanguages = [
    {'code': 'en-US', 'key': 'en', 'name': 'English', 'short': 'EN'},
    {'code': 'hi-IN', 'key': 'hi', 'name': 'हिन्दी', 'short': 'HI'},
    {'code': 'ne-NP', 'key': 'ne', 'name': 'नेपाली', 'short': 'NE'},
  ];

  /// Resolves the default language from the application settings:
  /// explicit inquiry language -> app UI language -> verse study/reading language -> English.
  AppLanguage get _effectiveAppLanguage {
    if (widget.initialLanguage != null) return widget.initialLanguage!;
    if (app.uiLanguage != AppLanguage.english) return app.uiLanguage;
    if (app.readingLanguage != AppLanguage.english) return app.readingLanguage;
    return AppLanguage.english;
  }

  String _tr(
    BuildContext context, {
    required String en,
    required String hi,
    required String ne,
  }) {
    return switch (app.uiLanguage) {
      AppLanguage.nepali => ne,
      AppLanguage.hindi => hi,
      AppLanguage.english => en,
    };
  }

  @override
  void initState() {
    super.initState();
    _currentLocale = switch (_effectiveAppLanguage) {
      AppLanguage.nepali => 'ne-NP',
      AppLanguage.hindi => 'hi-IN',
      AppLanguage.english => 'en-US',
    };

    // Always start the popup empty so only new speech from this session is shown
    _committedText = '';
    _generatedText = '';

    app.speechRecognition.addListener(_onSpeechRecognitionChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _startListening(playStartCue: true);
    });
  }

  void _resetSilenceTimer() {
    _silenceAutoStopTimer?.cancel();
    if (!_isListening || _isClosing) return;
    _silenceAutoStopTimer = Timer(_silenceAutoStopDuration, () {
      if (mounted && !_isClosing && _isListening) {
        _stopRecordingSmoothly();
      }
    });
  }

  void _scrollToEndOfTranscript() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_transcriptScrollController.hasClients) return;
      final maxExtent = _transcriptScrollController.position.maxScrollExtent;
      if (maxExtent > 0) {
        _transcriptScrollController.animateTo(
          maxExtent,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _applySpeechSegment(String rawRecognized) {
    if (!mounted || _isClosing) return;
    final trimmed = rawRecognized.trim();
    if (trimmed.isEmpty) return;
    if (trimmed == _lastRawSpeech) return;
    _lastRawSpeech = trimmed;

    final base = _committedText.trimRight();
    final updated = base.isEmpty ? trimmed : '$base $trimmed';

    setState(() {
      _generatedText = updated;
    });
    _resetSilenceTimer();
    _scrollToEndOfTranscript();
  }

  void _onSpeechRecognitionChanged() {
    if (!mounted || _isClosing) return;
    final listening = app.speechRecognition.isListening;
    final lastWords = app.speechRecognition.lastWords;
    final err = app.speechRecognition.errorMessage;

    if (_isListening &&
        lastWords.trim().isNotEmpty &&
        lastWords.trim() != _lastRawSpeech) {
      _applySpeechSegment(lastWords);
    }

    final norm = app.speechRecognition.normalizedVolume;
    final freq = app.speechRecognition.soundFrequency;
    if (norm != _targetIntensity || freq != _targetFrequencyHz) {
      setState(() {
        _targetIntensity = norm;
        _targetFrequencyHz = freq;
      });
      if (norm > 0.05) {
        _resetSilenceTimer();
      }
    }

    if (!listening && _isListening) {
      if (err != null && err.isNotEmpty) {
        final friendly = _friendlyErrorMessage(err);
        if (friendly != null) {
          _silenceAutoStopTimer?.cancel();
          _silenceAutoStopTimer = null;
          _holdRestartTimer?.cancel();
          _holdRestartTimer = null;
          setState(() {
            _isListening = false;
            _targetIntensity = 0.0;
            _targetFrequencyHz = 0.0;
            _committedText = _generatedText.trim();
            _lastRawSpeech = '';
            _errorMessage = friendly;
          });
          unawaited(app.speechRecognition.playEarcon(SpeechEarcon.stop));
          return;
        }
      }

      // If the platform recognizer ended an utterance early after a brief pause,
      // hold on and keep listening until the 2-3 second silence timer completes.
      if (_silenceAutoStopTimer != null && _silenceAutoStopTimer!.isActive) {
        setState(() {
          _targetIntensity = 0.0;
          _targetFrequencyHz = 0.0;
          _committedText = _generatedText.trim();
          _lastRawSpeech = '';
        });
        _holdRestartTimer?.cancel();
        final holdEpoch = _listenEpoch;
        _holdRestartTimer = Timer(const Duration(milliseconds: 120), () {
          if (mounted &&
              !_isClosing &&
              _isListening &&
              holdEpoch == _listenEpoch &&
              (_silenceAutoStopTimer?.isActive ?? false)) {
            _continueListeningDuringHold();
          }
        });
        return;
      }

      setState(() {
        _isListening = false;
        _targetIntensity = 0.0;
        _targetFrequencyHz = 0.0;
        _committedText = _generatedText.trim();
        _lastRawSpeech = '';
      });
      if (!_isClosing && !_hasPlayedStopSound) {
        _hasPlayedStopSound = true;
        unawaited(app.speechRecognition.playEarcon(SpeechEarcon.stop));
      }
    } else if (listening && !_isListening) {
      setState(() {
        _isListening = true;
      });
      _resetSilenceTimer();
    }
  }

  String? _friendlyErrorMessage(String rawError) {
    final lower = rawError.toLowerCase();
    if (lower.contains('permission')) {
      return _tr(
        context,
        en: 'Microphone permission is required for voice input.',
        hi: 'ध्वनि इनपुट के लिए माइक्रोफोन अनुमति आवश्यक है।',
        ne: 'ध्वनि इनपुटका लागि माइक्रोफोन अनुमति आवश्यक छ।',
      );
    }
    if (lower.contains('network')) {
      return _tr(
        context,
        en: 'Network connection required for speech recognition.',
        hi: 'वाक पहचान के लिए इंटरनेट कनेक्शन आवश्यक है।',
        ne: 'वाक पहिचानका लागि इन्टरनेट जडान आवश्यक छ।',
      );
    }
    return null;
  }

  Future<void> _startListening({bool playStartCue = true}) async {
    final epoch = ++_listenEpoch;
    _silenceAutoStopTimer?.cancel();
    _holdRestartTimer?.cancel();
    _soundDecayTimer?.cancel();
    app.speechRecognition.clearError();

    // Commit any text generated up to this point before starting a new session
    _committedText = _generatedText.trim();
    _lastRawSpeech = '';

    setState(() {
      _isListening = true;
      _hasPlayedStopSound = false;
      _errorMessage = null;
      _targetIntensity = 0.0;
      _targetFrequencyHz = 0.0;
    });
    _resetSilenceTimer();

    if (playStartCue) {
      unawaited(app.speechRecognition.playEarcon(SpeechEarcon.start));
    }

    await _bindRecognizerSession(epoch);
  }

  /// Seamlessly continues listening during the 2-3 second hold window after the
  /// user pauses speaking, without resetting the silence countdown or playing a start beep.
  Future<void> _continueListeningDuringHold() async {
    if (!mounted || _isClosing || !_isListening) return;
    final epoch = _listenEpoch;
    _committedText = _generatedText.trim();
    _lastRawSpeech = '';
    await _bindRecognizerSession(epoch, resetSilenceOnStart: false);
  }

  Future<void> _bindRecognizerSession(
    int epoch, {
    bool resetSilenceOnStart = true,
  }) async {
    final targetLocale = _currentLocale;
    final started = await app.speechRecognition.startListening(
      localeId: targetLocale,
      onResult: (text) {
        if (!mounted || _isClosing || epoch != _listenEpoch) return;
        _applySpeechSegment(text);
      },
      onSoundMetrics: (normalizedVol, freqHz) {
        if (!mounted || _isClosing || epoch != _listenEpoch) return;
        final clamped = normalizedVol.clamp(0.0, 1.0);
        _soundDecayTimer?.cancel();
        if (clamped > 0.05) {
          _resetSilenceTimer();
        }
        setState(() {
          _targetIntensity = clamped;
          _targetFrequencyHz = clamped <= 0.0 ? 0.0 : freqHz;
        });
        _soundDecayTimer = Timer(const Duration(milliseconds: 180), () {
          if (mounted && !_isClosing && epoch == _listenEpoch) {
            setState(() {
              _targetIntensity = 0.0;
              _targetFrequencyHz = 0.0;
            });
          }
        });
      },
    );

    if (!mounted || _isClosing || epoch != _listenEpoch) return;
    if (started || app.speechRecognition.isListening) {
      setState(() {
        _isListening = true;
      });
      if (resetSilenceOnStart) {
        _resetSilenceTimer();
      }
    } else {
      _silenceAutoStopTimer?.cancel();
      _silenceAutoStopTimer = null;
      _holdRestartTimer?.cancel();
      _holdRestartTimer = null;
      final err = app.speechRecognition.errorMessage;
      setState(() {
        _isListening = false;
        _errorMessage = err != null ? _friendlyErrorMessage(err) : null;
      });
    }
  }

  Future<void> _stopRecordingSmoothly() async {
    _listenEpoch++;
    _silenceAutoStopTimer?.cancel();
    _silenceAutoStopTimer = null;
    _holdRestartTimer?.cancel();
    _holdRestartTimer = null;
    _soundDecayTimer?.cancel();
    _soundDecayTimer = null;
    if (!mounted || _isClosing) return;
    final wasListening = _isListening || app.speechRecognition.isListening;
    setState(() {
      _isListening = false;
      _targetIntensity = 0.0;
      _targetFrequencyHz = 0.0;
      _committedText = _generatedText.trim();
      _lastRawSpeech = '';
    });
    if (wasListening) {
      if (!_hasPlayedStopSound) {
        _hasPlayedStopSound = true;
        unawaited(app.speechRecognition.playEarcon(SpeechEarcon.stop));
      }
      await app.speechRecognition.stopListening();
    }
  }

  Future<void> _pauseOrResume() async {
    if (_isListening || app.speechRecognition.isListening) {
      await _stopRecordingSmoothly();
    } else {
      await _startListening(playStartCue: true);
    }
  }

  /// When language is changed, stop the active recording cleanly and wait
  /// for the user to click the mic icon to start speaking in the new language.
  Future<void> _switchLanguage(String newLocale) async {
    final normalizedNew = SpeechRecognitionService.normalizeBcp47Locale(
      newLocale,
    );
    if (_currentLocale == normalizedNew) return;
    HapticFeedback.selectionClick();
    _listenEpoch++;
    _silenceAutoStopTimer?.cancel();
    _silenceAutoStopTimer = null;
    _holdRestartTimer?.cancel();
    _holdRestartTimer = null;
    _soundDecayTimer?.cancel();
    _soundDecayTimer = null;
    app.speechRecognition.clearError();

    final wasListening = _isListening || app.speechRecognition.isListening;
    setState(() {
      _currentLocale = normalizedNew;
      _isListening = false;
      _targetIntensity = 0.0;
      _targetFrequencyHz = 0.0;
      _committedText = _generatedText.trim();
      _lastRawSpeech = '';
      _errorMessage = null;
    });
    if (wasListening) {
      if (!_hasPlayedStopSound) {
        _hasPlayedStopSound = true;
        unawaited(app.speechRecognition.playEarcon(SpeechEarcon.stop));
      }
      await app.speechRecognition.stopListening();
    }
  }

  void _clearGeneratedText() {
    HapticFeedback.selectionClick();
    setState(() {
      _committedText = '';
      _generatedText = '';
      _lastRawSpeech = '';
    });
  }

  Future<void> _onFinish() async {
    _isClosing = true;
    _listenEpoch++;
    _silenceAutoStopTimer?.cancel();
    _holdRestartTimer?.cancel();
    _soundDecayTimer?.cancel();
    if (!_hasPlayedStopSound) {
      _hasPlayedStopSound = true;
      unawaited(app.speechRecognition.playEarcon(SpeechEarcon.stop));
    }
    if (app.speechRecognition.isListening) {
      await app.speechRecognition.stopListening();
    }
    if (!mounted) return;
    Navigator.of(context).pop(_generatedText.trim());
  }

  Future<void> _onCancel() async {
    _isClosing = true;
    _listenEpoch++;
    _silenceAutoStopTimer?.cancel();
    _holdRestartTimer?.cancel();
    _soundDecayTimer?.cancel();
    if (!_hasPlayedStopSound) {
      _hasPlayedStopSound = true;
      unawaited(app.speechRecognition.playEarcon(SpeechEarcon.cancel));
    }
    if (app.speechRecognition.isListening) {
      await app.speechRecognition.cancel();
    }
    if (!mounted) return;
    Navigator.of(context).pop(null);
  }

  @override
  void dispose() {
    _isClosing = true;
    _listenEpoch++;
    _silenceAutoStopTimer?.cancel();
    _holdRestartTimer?.cancel();
    _soundDecayTimer?.cancel();
    app.speechRecognition.removeListener(_onSpeechRecognitionChanged);
    if (app.speechRecognition.isListening) {
      app.speechRecognition.stopListening();
    }
    _transcriptScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = AtmaColors.accent(context);
    final titleColor = isDark
        ? const Color(0xFFF0E6DF)
        : const Color(0xFF2C221E);
    final subtitleColor = isDark
        ? const Color(0xFFA5988E)
        : const Color(0xFF6B6560);

    final hasText = _generatedText.trim().isNotEmpty;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1713) : Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.14),
                blurRadius: 28,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top drag handle indicator
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : Colors.black12,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Top header: Minimal status badge + EN / HI / NE language pills + Close
                Row(
                  children: [
                    // Status pill
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _isListening
                              ? accentColor.withValues(alpha: 0.12)
                              : (isDark
                                    ? Colors.white10
                                    : Colors.black.withValues(alpha: 0.05)),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _isListening
                                    ? const Color(0xFFE53935)
                                    : subtitleColor,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                _isListening
                                    ? _tr(
                                        context,
                                        en: 'Listening…',
                                        hi: 'सुन रहे हैं…',
                                        ne: 'सुन्दै छ…',
                                      )
                                    : _tr(
                                        context,
                                        en: 'Stopped',
                                        hi: 'रुका हुआ',
                                        ne: 'रोकिएको',
                                      ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: _isListening
                                      ? titleColor
                                      : subtitleColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Direct 3-language pill switcher (EN / HI / NE)
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF2A1F19)
                            : const Color(0xFFF2ECE4),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: _supportedLanguages.map((lang) {
                          final code = lang['code']!;
                          final keySuffix = lang['key']!;
                          final isSelected = _currentLocale == code;
                          return GestureDetector(
                            key: ValueKey('voice-lang-$keySuffix'),
                            onTap: () => _switchLanguage(code),
                            behavior: HitTestBehavior.opaque,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3.5,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? accentColor
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                lang['short']!,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: isSelected
                                      ? Colors.white
                                      : subtitleColor,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(width: 4),

                    // Close button
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 19),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 28,
                        minHeight: 28,
                      ),
                      color: subtitleColor,
                      tooltip: _tr(
                        context,
                        en: 'Close',
                        hi: 'बंद करें',
                        ne: 'बन्द गर्नुहोस्',
                      ),
                      onPressed: _onCancel,
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Center Google-style sound-reactive mic, spectrum & volume/frequency indicator
                Center(
                  child: SoundReactiveMicVisualizer(
                    key: const ValueKey('sound-reactive-mic-visualizer'),
                    isListening: _isListening,
                    intensity: _targetIntensity,
                    frequencyHz: _targetFrequencyHz,
                    onTap: _pauseOrResume,
                    accentColor: accentColor,
                    isDark: isDark,
                  ),
                ),
                const SizedBox(height: 12),

                // Generated speech text display (minimal, borderless, NO text box!)
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: 44,
                    maxHeight: 116,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          controller: _transcriptScrollController,
                          physics: const ClampingScrollPhysics(),
                          child: Text(
                            key: const ValueKey('voice-sheet-generated-text'),
                            hasText
                                ? _generatedText
                                : (_isListening
                                      ? _tr(
                                          context,
                                          en: 'Speak now…',
                                          hi: 'अब बोलें…',
                                          ne: 'अहिले बोल्नुहोस्…',
                                        )
                                      : _tr(
                                          context,
                                          en: 'Tap the microphone to speak',
                                          hi: 'बोलने के लिए माइक टैप करें',
                                          ne: 'बोल्न माइक थिच्नुहोस्',
                                        )),
                            textAlign: TextAlign.center,
                            style: hasText
                                ? AtmaType.forText(
                                    _generatedText,
                                    TextStyle(
                                      fontSize: 17,
                                      height: 1.42,
                                      fontWeight: FontWeight.w500,
                                      color: titleColor,
                                    ),
                                  )
                                : TextStyle(
                                    fontSize: 15,
                                    height: 1.4,
                                    fontWeight: FontWeight.w400,
                                    color: subtitleColor.withValues(
                                      alpha: 0.72,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                      if (hasText)
                        IconButton(
                          key: const ValueKey('clear-voice-text-button'),
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          tooltip: _tr(
                            context,
                            en: 'Clear speech text',
                            hi: 'मिटाएं',
                            ne: 'हटाउनुहोस्',
                          ),
                          color: subtitleColor.withValues(alpha: 0.75),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 28,
                            minHeight: 28,
                          ),
                          onPressed: _clearGeneratedText,
                        ),
                    ],
                  ),
                ),

                // Error banner only when permission/network error occurs
                if (_errorMessage != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.error
                          .withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 15,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context).colorScheme.error,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => _startListening(playStartCue: true),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: const Size(40, 26),
                          ),
                          child: Text(
                            _tr(
                              context,
                              en: 'Retry',
                              hi: 'पुनः प्रयास',
                              ne: 'पुनः प्रयास',
                            ),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),

                // Bottom actions: Cancel and Done
                Row(
                  children: [
                    TextButton(
                      key: const ValueKey('cancel-voice-button'),
                      onPressed: _onCancel,
                      child: Text(
                        _tr(context, en: 'Cancel', hi: 'रद्द', ne: 'रद्द'),
                        style: TextStyle(
                          color: subtitleColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Spacer(),
                    AtmaFilledButton(
                      key: const ValueKey('finish-voice-button'),
                      onPressed: _onFinish,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.check_rounded, size: 18),
                          const SizedBox(width: 6),
                          Text(
                            _tr(
                              context,
                              en: 'Done',
                              hi: 'पूर्ण',
                              ne: 'सम्पन्न',
                            ),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
