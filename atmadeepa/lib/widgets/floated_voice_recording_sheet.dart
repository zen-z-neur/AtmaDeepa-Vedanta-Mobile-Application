import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../ui_components.dart';

/// Normalizes decibel readings from various platform microphones to 0.0 - 1.0.
double normalizeSoundLevel(double level) {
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

/// Sound-reactive microphone visualizer that smoothly scales and radiates glowing
/// ripple waves and responsive equalizer bars according to speech audio intensity.
class SoundReactiveMicVisualizer extends StatefulWidget {
  const SoundReactiveMicVisualizer({
    super.key,
    required this.isListening,
    required this.intensity,
    required this.onTap,
    required this.accentColor,
    required this.isDark,
  });

  final bool isListening;
  final double intensity;
  final VoidCallback onTap;
  final Color accentColor;
  final bool isDark;

  @override
  State<SoundReactiveMicVisualizer> createState() =>
      _SoundReactiveMicVisualizerState();
}

class _SoundReactiveMicVisualizerState extends State<SoundReactiveMicVisualizer>
    with SingleTickerProviderStateMixin {
  static const int _barCount = 9;

  late AnimationController _animController;
  Duration _lastElapsed = Duration.zero;
  double _phase = 0.0;
  double _smoothedLevel = 0.0;
  late List<double> _barLevels;

  @override
  void initState() {
    super.initState();
    _smoothedLevel = widget.isListening ? widget.intensity.clamp(0.0, 1.0) : 0.0;
    _barLevels = List<double>.generate(_barCount, (i) {
      final centerDist =
          (i - (_barCount - 1) / 2.0).abs() / ((_barCount - 1) / 2.0);
      final bell = math.cos(centerDist * math.pi * 0.42);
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

    // Advance continuous phase (radians) with no wrap-around jumps
    _phase = (_phase + dt * 3.6) % (2000 * math.pi);

    final target = widget.isListening ? widget.intensity.clamp(0.0, 1.0) : 0.0;

    // Frame-rate independent exponential smoothing for buttery-smooth voice fluctuations
    final attackOrReleaseRate = target > _smoothedLevel ? 10.5 : 5.2;
    final levelAlpha =
        (1.0 - math.exp(-attackOrReleaseRate * dt)).clamp(0.0, 1.0);
    _smoothedLevel =
        ui.lerpDouble(_smoothedLevel, target, levelAlpha) ?? target;

    // Update each responsive bar below the mic with smooth harmonic propagation
    for (var i = 0; i < _barCount; i++) {
      final centerDist =
          (i - (_barCount - 1) / 2.0).abs() / ((_barCount - 1) / 2.0);
      final bell = math.cos(centerDist * math.pi * 0.42);

      final wavePrimary =
          math.sin(_phase * 1.35 - centerDist * 2.1) * 0.5 + 0.5;
      final waveSecondary = math.sin(_phase * 2.15 + i * 0.75) * 0.5 + 0.5;
      final harmonic = wavePrimary * 0.65 + waveSecondary * 0.35;

      final idleBreathing =
          widget.isListening ? (0.04 + 0.04 * wavePrimary) * bell : 0.0;
      final voiceDriven = _smoothedLevel * bell * (0.58 + 0.42 * harmonic);
      final barTarget = (idleBreathing + voiceDriven).clamp(0.0, 1.0);

      final barRate = barTarget > _barLevels[i] ? 12.5 : 6.0;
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

          // Gentle continuous ambient breathing wave
          final ambient = isListening ? math.sin(_phase) : 0.0;
          final ambientSecondary =
              isListening ? math.cos(_phase * 0.75) : 0.0;

          final outerRadius = 45.0 + (level * 28.0) + (ambient * 2.8);
          final innerRadius = 37.0 + (level * 17.0) + (ambientSecondary * 1.8);

          final outerAlpha = isListening
              ? (0.08 + (level * 0.22) + (ambient * 0.015)).clamp(0.03, 0.36)
              : 0.03;
          final innerAlpha = isListening
              ? (0.14 + (level * 0.28) + (ambientSecondary * 0.02))
                  .clamp(0.05, 0.46)
              : 0.05;

          final micScale =
              1.0 + (level * 0.16) + (isListening ? (ambient * 0.02) : 0.0);

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: widget.onTap,
                behavior: HitTestBehavior.opaque,
                child: SizedBox(
                  width: 140,
                  height: 114,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Outer smooth aura ring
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
                      // Inner smooth aura ring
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
                      // Central mic button with fluid scale and soft shadow
                      Transform.scale(
                        scale: micScale,
                        child: Container(
                          width: 64,
                          height: 64,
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
                                        alpha: (0.32 + level * 0.34)
                                            .clamp(0.0, 0.75),
                                      )
                                    : Colors.black.withValues(alpha: 0.10),
                                blurRadius:
                                    isListening ? (14.0 + level * 16.0) : 8.0,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Icon(
                            isListening
                                ? Icons.mic_rounded
                                : Icons.mic_none_rounded,
                            color: Colors.white,
                            size: 29,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 4),
              // Smooth, sound-responsive waveform bar below the mic
              SizedBox(
                height: 30,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: List.generate(_barCount, (i) {
                    final barVal = _barLevels[i].clamp(0.0, 1.0);
                    final barHeight = 4.0 + (barVal * 24.0);
                    final barAlpha = isListening
                        ? (0.28 + barVal * 0.72).clamp(0.25, 1.0)
                        : 0.20;

                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2.5),
                      width: 3.8,
                      height: barHeight.clamp(4.0, 28.0),
                      decoration: BoxDecoration(
                        color: widget.accentColor.withValues(alpha: barAlpha),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    );
                  }),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// An elegant, minimal floated options panel for voice recording and live text generation.
///
/// Features a smooth 60fps sound-reactive microphone visualizer and an always-enabled,
/// cursor-editable text box where speech is continuously appended at the end while speaking.
class FloatedVoiceRecordingSheet extends StatefulWidget {
  const FloatedVoiceRecordingSheet({
    super.key,
    required this.app,
    this.initialText,
  });

  final AppController app;
  final String? initialText;

  /// Shows the floated recording options sheet and returns the final text,
  /// or null if cancelled.
  static Future<String?> show({
    required BuildContext context,
    required AppController app,
    String? initialText,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.38),
      builder: (sheetContext) => FloatedVoiceRecordingSheet(
        app: app,
        initialText: initialText,
      ),
    );
  }

  @override
  State<FloatedVoiceRecordingSheet> createState() =>
      _FloatedVoiceRecordingSheetState();
}

class _FloatedVoiceRecordingSheetState extends State<FloatedVoiceRecordingSheet> {
  AppController get app => widget.app;

  late final TextEditingController _textController;
  final FocusNode _textFocusNode = FocusNode();
  final ScrollController _textScrollController = ScrollController();

  /// Text committed prior to the current active speech segment (or via user cursor edits).
  String _committedText = '';

  /// Last raw recognition string emitted by the current speech session.
  String _lastRawSpeech = '';

  /// Prefix of [_lastRawSpeech] already merged into [_committedText] when user edits mid-speech.
  String _consumedSpeechPrefix = '';

  bool _isApplyingSpeech = false;
  bool _isListening = false;
  bool _userPaused = false;
  bool _isClosing = false;
  double _targetIntensity = 0.0;
  String? _errorMessage;
  late String _currentLocale;

  Timer? _soundDecayTimer;
  Timer? _continuousRestartTimer;

  static const List<Map<String, String>> _supportedLanguages = [
    {'code': 'ne_NP', 'name': 'नेपाली', 'short': 'NE'},
    {'code': 'hi_IN', 'name': 'हिन्दी', 'short': 'HI'},
    {'code': 'en_US', 'name': 'English', 'short': 'EN'},
  ];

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
    _currentLocale = switch (app.uiLanguage) {
      AppLanguage.nepali => 'ne_NP',
      AppLanguage.hindi => 'hi_IN',
      AppLanguage.english => 'en_US',
    };

    final initial = (widget.initialText ?? '').trim();
    _committedText = initial;
    _textController = TextEditingController(text: initial);
    _textController.selection = TextSelection.collapsed(offset: initial.length);

    app.speechRecognition.addListener(_onSpeechRecognitionChanged);

    // Auto-commence speech listening and show cursor at the end of the text box
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _focusTextBoxWithCursorAtEnd(showKeyboard: false);
      _startListening(playStartCue: true);
    });
  }

  void _focusTextBoxWithCursorAtEnd({required bool showKeyboard}) {
    if (!mounted) return;
    _isApplyingSpeech = true;
    final len = _textController.text.length;
    _textController.selection = TextSelection.collapsed(offset: len);
    _isApplyingSpeech = false;

    _textFocusNode.requestFocus();
    if (!showKeyboard) {
      SystemChannels.textInput.invokeMethod<void>('TextInput.hide').catchError((_) {});
    }
  }

  void _scrollToEndOfText() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_textScrollController.hasClients) return;
      final maxExtent = _textScrollController.position.maxScrollExtent;
      if (maxExtent > 0) {
        _textScrollController.animateTo(
          maxExtent,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _applySpeechSegment(String rawRecognized) {
    if (!mounted) return;
    if (rawRecognized == _lastRawSpeech) return;
    _lastRawSpeech = rawRecognized;

    var delta = rawRecognized.trim();
    if (_consumedSpeechPrefix.isNotEmpty) {
      if (rawRecognized.startsWith(_consumedSpeechPrefix)) {
        delta = rawRecognized.substring(_consumedSpeechPrefix.length).trim();
      } else {
        _consumedSpeechPrefix = '';
      }
    }

    if (delta.isEmpty && rawRecognized.trim().isEmpty) {
      return;
    }

    final base = _committedText.trimRight();
    final updated = base.isEmpty
        ? delta
        : (delta.isEmpty ? base : '$base $delta');

    _isApplyingSpeech = true;
    _textController.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: updated.length),
    );
    _isApplyingSpeech = false;

    setState(() {});
    _scrollToEndOfText();
  }

  void _onUserEditedText(String newValue) {
    if (_isApplyingSpeech) return;
    // Preserve user's manual edit as the new base so subsequent speech appends cleanly to it
    _committedText = newValue;
    _consumedSpeechPrefix = _lastRawSpeech;
    setState(() {});
  }

  void _onSpeechRecognitionChanged() {
    if (!mounted || _isClosing) return;
    final listening = app.speechRecognition.isListening;
    final lastWords = app.speechRecognition.lastWords;

    if (lastWords.trim().isNotEmpty && lastWords != _lastRawSpeech) {
      _applySpeechSegment(lastWords);
    }

    if (_isListening != listening) {
      setState(() {
        _isListening = listening;
        if (!listening) {
          _targetIntensity = 0.0;
          // Commit the text spoken so far so the next utterance adds onto it
          _committedText = _textController.text;
          _lastRawSpeech = '';
          _consumedSpeechPrefix = '';
        }
      });

      // If the platform recognizer ended a segment naturally during a pause (and user didn't pause),
      // seamlessly resume listening so speech continues to be added.
      if (!listening &&
          !_userPaused &&
          !_isClosing &&
          _errorMessage == null &&
          app.speechRecognition.isInitialized) {
        _continuousRestartTimer?.cancel();
        _continuousRestartTimer = Timer(
          const Duration(milliseconds: 250),
          () {
            if (mounted &&
                !_userPaused &&
                !_isClosing &&
                !app.speechRecognition.isListening) {
              _startListening(playStartCue: false);
            }
          },
        );
      }
    }
  }

  Future<void> _playRecordingStartSound() async {
    try {
      await SystemSound.play(SystemSoundType.click);
      HapticFeedback.mediumImpact();
    } catch (_) {}
  }

  Future<void> _startListening({bool playStartCue = true}) async {
    _continuousRestartTimer?.cancel();
    // Commit current text in the box so new speech is added after it with cursor at the end
    _committedText = _textController.text;
    _lastRawSpeech = '';
    _consumedSpeechPrefix = '';

    _isApplyingSpeech = true;
    _textController.selection = TextSelection.collapsed(
      offset: _textController.text.length,
    );
    _isApplyingSpeech = false;

    setState(() {
      _userPaused = false;
      _errorMessage = null;
      _targetIntensity = 0.0;
    });

    final started = await app.speechRecognition.startListening(
      localeId: _currentLocale,
      onResult: (text) {
        if (!mounted || _isClosing) return;
        _applySpeechSegment(text);
      },
      onSoundLevel: (level) {
        if (!mounted || _isClosing) return;
        final normalized = normalizeSoundLevel(level);
        _soundDecayTimer?.cancel();
        setState(() {
          _targetIntensity = normalized;
        });
        _soundDecayTimer = Timer(const Duration(milliseconds: 180), () {
          if (mounted && !_isClosing) {
            setState(() {
              _targetIntensity = 0.0;
            });
          }
        });
      },
    );

    if (started) {
      if (playStartCue) {
        _playRecordingStartSound();
      }
    } else if (mounted && !_isClosing) {
      setState(() {
        _isListening = false;
        _errorMessage = _tr(
          context,
          en: 'Speech recognition is not available or microphone permission denied.',
          hi: 'वाक पहचान (Mic) उपलब्ध नहीं हुआ। कृपया माइक्रोफोन अनुमति जांचें।',
          ne: 'वाक पहिचान (Mic) उपलब्ध भएन। कृपया माइक्रोफोन अनुमति जाँच गर्नुहोस्।',
        );
      });
    }
  }

  Future<void> _pauseOrResume() async {
    HapticFeedback.lightImpact();
    _continuousRestartTimer?.cancel();
    if (app.speechRecognition.isListening) {
      setState(() {
        _userPaused = true;
        _targetIntensity = 0.0;
        _committedText = _textController.text;
        _lastRawSpeech = '';
        _consumedSpeechPrefix = '';
      });
      await app.speechRecognition.stopListening();
    } else {
      await _startListening(playStartCue: true);
    }
  }

  void _switchLanguage(String newLocale) async {
    if (_currentLocale == newLocale) return;
    HapticFeedback.selectionClick();
    _continuousRestartTimer?.cancel();
    setState(() {
      _currentLocale = newLocale;
      _committedText = _textController.text;
      _lastRawSpeech = '';
      _consumedSpeechPrefix = '';
    });
    if (app.speechRecognition.isListening || !_userPaused) {
      await app.speechRecognition.stopListening();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      if (mounted && !_isClosing) {
        await _startListening(playStartCue: false);
      }
    }
  }

  void _onFinish() async {
    _isClosing = true;
    _continuousRestartTimer?.cancel();
    _soundDecayTimer?.cancel();
    HapticFeedback.mediumImpact();
    if (app.speechRecognition.isListening) {
      await app.speechRecognition.stopListening();
    }
    if (!mounted) return;
    Navigator.of(context).pop(_textController.text.trim());
  }

  void _onCancel() async {
    _isClosing = true;
    _continuousRestartTimer?.cancel();
    _soundDecayTimer?.cancel();
    HapticFeedback.lightImpact();
    if (app.speechRecognition.isListening) {
      await app.speechRecognition.stopListening();
    }
    if (!mounted) return;
    Navigator.of(context).pop(null);
  }

  @override
  void dispose() {
    _isClosing = true;
    _continuousRestartTimer?.cancel();
    _soundDecayTimer?.cancel();
    app.speechRecognition.removeListener(_onSpeechRecognitionChanged);
    if (app.speechRecognition.isListening) {
      app.speechRecognition.stopListening();
    }
    _textController.dispose();
    _textFocusNode.dispose();
    _textScrollController.dispose();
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

    final langItem = _supportedLanguages.firstWhere(
      (l) => l['code'] == _currentLocale,
      orElse: () => _supportedLanguages.first,
    );

    final currentText = _textController.text;
    final hasText = currentText.trim().isNotEmpty;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 14,
          right: 14,
          bottom: MediaQuery.of(context).viewInsets.bottom + 14,
          top: 10,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1713) : Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.12),
                blurRadius: 28,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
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

                  // Top status and language row
                  Row(
                    children: [
                      // Minimal status pill
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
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
                            const SizedBox(width: 6),
                            Text(
                              _isListening
                                  ? _tr(
                                      context,
                                      en: 'Listening…',
                                      hi: 'सुन रहे हैं…',
                                      ne: 'सुन्दै छ…',
                                    )
                                  : _tr(
                                      context,
                                      en: 'Paused',
                                      hi: 'विराम',
                                      ne: 'रोकिएको',
                                    ),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _isListening ? titleColor : subtitleColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),

                      // Language switch menu
                      PopupMenuButton<String>(
                        initialValue: _currentLocale,
                        tooltip: _tr(
                          context,
                          en: 'Input Language',
                          hi: 'इनपुट भाषा',
                          ne: 'इनपुट भाषा',
                        ),
                        onSelected: _switchLanguage,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        color: isDark ? const Color(0xFF261D18) : Colors.white,
                        itemBuilder: (ctx) => _supportedLanguages.map((l) {
                          final isSelected = l['code'] == _currentLocale;
                          return PopupMenuItem<String>(
                            value: l['code'],
                            child: Row(
                              children: [
                                Text(
                                  l['name']!,
                                  style: TextStyle(
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    color: isSelected ? accentColor : titleColor,
                                  ),
                                ),
                                const Spacer(),
                                if (isSelected)
                                  Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                    color: accentColor,
                                  ),
                              ],
                            ),
                          );
                        }).toList(),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF2A1F19)
                                : const Color(0xFFF2ECE4),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.language_rounded,
                                size: 14,
                                color: accentColor,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                langItem['name']!,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: titleColor,
                                ),
                              ),
                              const SizedBox(width: 3),
                              Icon(
                                Icons.arrow_drop_down_rounded,
                                size: 16,
                                color: subtitleColor,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),

                      // Close button
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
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

                  // Center smooth animated sound-reactive microphone & waveform bar
                  Center(
                    child: SoundReactiveMicVisualizer(
                      key: const ValueKey('sound-reactive-mic-visualizer'),
                      isListening: _isListening,
                      intensity: _targetIntensity,
                      onTap: _pauseOrResume,
                      accentColor: accentColor,
                      isDark: isDark,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Error message banner if microphone failed
                  if (_errorMessage != null) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.error.withValues(
                          alpha: 0.1,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            size: 16,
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
                              minimumSize: const Size(40, 28),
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

                  // Always-enabled, cursor-editable text box with live continuous speech addition
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(
                      minHeight: 84,
                      maxHeight: 140,
                    ),
                    padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF140F0D)
                          : const Color(0xFFF7F2EC),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextField(
                            key: const ValueKey('voice-sheet-text-field'),
                            controller: _textController,
                            focusNode: _textFocusNode,
                            scrollController: _textScrollController,
                            enabled: true,
                            readOnly: false,
                            showCursor: true,
                            autofocus: false,
                            minLines: 2,
                            maxLines: 5,
                            keyboardType: TextInputType.multiline,
                            textInputAction: TextInputAction.newline,
                            cursorColor: accentColor,
                            cursorWidth: 2.2,
                            cursorRadius: const Radius.circular(2),
                            onChanged: _onUserEditedText,
                            onTap: () {
                              SystemChannels.textInput
                                  .invokeMethod<void>('TextInput.show')
                                  .catchError((_) {});
                            },
                            style: AtmaType.forText(
                              currentText,
                              TextStyle(
                                fontSize: 15.5,
                                height: 1.45,
                                fontWeight: FontWeight.w500,
                                color: titleColor,
                              ),
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              filled: false,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 2,
                              ),
                              hintText: _isListening
                                  ? _tr(
                                      context,
                                      en: 'Listening… Speak or edit text here',
                                      hi: 'सुन रहे हैं… बोलें या यहाँ संपादित करें',
                                      ne: 'सुन्दै छ… बोल्नुहोस् वा यहाँ सम्पादन गर्नुहोस्',
                                    )
                                  : _tr(
                                      context,
                                      en: 'Tap mic to speak, or type here…',
                                      hi: 'बोलने के लिए माइक टैप करें, या यहाँ लिखें…',
                                      ne: 'बोल्न माइक थिच्नुहोस्, वा यहाँ लेख्नुहोस्…',
                                    ),
                              hintStyle: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                color: subtitleColor.withValues(alpha: 0.65),
                              ),
                            ),
                          ),
                        ),
                        if (hasText)
                          IconButton(
                            key: const ValueKey('clear-voice-text-button'),
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 17,
                            ),
                            tooltip: _tr(
                              context,
                              en: 'Clear text',
                              hi: 'मिटाएं',
                              ne: 'हटाउनुहोस्',
                            ),
                            color: subtitleColor.withValues(alpha: 0.75),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 28,
                              minHeight: 28,
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              _isApplyingSpeech = true;
                              _textController.clear();
                              _textController.selection =
                                  const TextSelection.collapsed(offset: 0);
                              _isApplyingSpeech = false;
                              setState(() {
                                _committedText = '';
                                _consumedSpeechPrefix = _lastRawSpeech;
                              });
                            },
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Bottom actions: Cancel and Finish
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
                                en: 'Finish',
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
      ),
    );
  }
}
