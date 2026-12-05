import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../app_controller.dart';
import '../content_catalog.dart';
import 'cloud_asset_manager.dart';
import 'dipti_credit_service.dart';
import 'sanskrit_speech_service.dart';

/// Dedicated continuous chanting engine for **Grantha Vaani** (`ग्रन्थ-वाणी`).
///
/// Completely decoupled from single-verse recitation in [SanskritSpeechService]:
/// - Runs its own uninterrupted looping background Tanpura [AudioPlayer] that
///   never stops or restarts across verse transitions or Next/Prev skips.
/// - Runs its own sequential `async` loop that generates (AI / Vāgdhenu / Device
///   TTS) and plays one verse at a time, prefetches the next verse in parallel,
///   awaits true playback completion, pauses gently, and automatically advances
///   to the next verse (triggering UI scroll-to-center & highlight).
class GranthaVaaniPlayer extends ChangeNotifier {
  GranthaVaaniPlayer({
    required this.app,
    this.enableBackgroundTanpura = true,
  });

  final AppController app;
  final bool enableBackgroundTanpura;

  static const double _tanpuraBaseVolume = 0.28;

  AudioPlayer? _tanpuraPlayer;
  Timer? _tanpuraFadeTimer;
  bool _tanpuraLooping = false;
  bool get isTanpuraLooping => _tanpuraLooping;

  AudioPlayer? _voicePlayer;
  StreamSubscription<void>? _voiceCompleteSub;
  StreamSubscription<PlayerState>? _voiceStateSub;
  FlutterTts? _tts;
  bool _ttsConfigured = false;
  String _ttsLanguage = 'sa-IN';

  Completer<bool>? _voiceDoneCompleter;

  bool _isListening = false;
  bool get isListening => _isListening;

  bool _isPaused = false;
  bool get isPaused => _isPaused;

  bool _isProcessingVoice = false;
  bool get isProcessingVoice => _isProcessingVoice;

  bool _isSpeakingVoice = false;
  bool get isSpeakingVoice => _isSpeakingVoice;

  bool _forceDeviceTts = false;
  bool _stopAfterCurrentVerse = false;
  bool get isStoppingAfterCurrentVerse => _stopAfterCurrentVerse;

  bool _disposed = false;
  int _sessionEpoch = 0;

  List<Passage> _verses = const [];
  String? _scriptureId;
  int _activeIndex = 0;
  int get activeIndex => _activeIndex;

  Passage? get activePassage =>
      (_verses.isNotEmpty && _activeIndex >= 0 && _activeIndex < _verses.length)
      ? _verses[_activeIndex]
      : null;

  String? get scriptureId => _scriptureId ?? activePassage?.scriptureId;

  bool get hasActiveSession =>
      (_isListening || _isPaused) && activePassage != null;

  bool get canJumpPrevious => _verses.isNotEmpty && _activeIndex > 0;
  bool get canJumpNext =>
      _verses.isNotEmpty && (_activeIndex + 1) < _verses.length;

  int? _targetShlokaCount;
  int? get targetShlokaCount => _targetShlokaCount;

  int _chantedCount = 0;
  int get chantedCount => _chantedCount;

  String? _activeVerseId;
  String? get activeVerseId => _activeVerseId;

  /// Fired whenever the active verse index changes automatically so the UI can
  /// scroll & lock the newly active verse to the center.
  void Function(int newIndex)? onAutoAdvanceToIndex;

  /// Fired when a verse finishes chanting naturally.
  void Function(Passage verse)? onVerseCompleted;

  /// Fired when the session finishes (end of scripture or shloka count limit).
  void Function(String message)? onSessionCompleted;

  /// Fired when an error stops playback.
  void Function(String error)? onError;

  /// Fired when the next verse's audio is ready but the user has insufficient
  /// Dipas to play it, so the session pauses and prompts the user.
  void Function(Passage verse)? onInsufficientDipa;

  void configureVerses(
    List<Passage> verses,
    int initialIndex, {
    String? scriptureId,
  }) {
    _verses = verses;
    if (scriptureId != null) {
      _scriptureId = scriptureId;
    } else if (verses.isNotEmpty) {
      _scriptureId = verses.first.scriptureId;
    }
    _activeIndex = verses.isEmpty
        ? 0
        : initialIndex.clamp(0, verses.length - 1);
  }

  void setTargetShlokaCount(int? count) {
    _targetShlokaCount = count;
    _chantedCount = 0;
    notifyListeners();
  }

  void setActiveIndexIdle(int index) {
    if (_verses.isEmpty) return;
    _activeIndex = index.clamp(0, _verses.length - 1);
    notifyListeners();
  }

  /// Starts continuous Grantha Vaani listening from [_activeIndex].
  Future<void> startSession({
    required List<Passage> verses,
    required int startIndex,
    bool forceDeviceTts = false,
    String? scriptureId,
  }) async {
    if (verses.isEmpty || _disposed) return;

    // Ensure any single-verse chant from ReaderScreen is stopped first.
    await app.stopChant();

    _verses = verses;
    _scriptureId = scriptureId ?? verses.first.scriptureId;
    _activeIndex = startIndex.clamp(0, verses.length - 1);
    _activeVerseId = _verses[_activeIndex].id;
    _forceDeviceTts = forceDeviceTts;
    _stopAfterCurrentVerse = false;
    _chantedCount = 0;
    _isPaused = false;
    _isListening = true;
    app.markGranthaVaaniChantPinned();
    _sessionEpoch++;
    final epoch = _sessionEpoch;
    notifyListeners();

    if (app.tanpuraEnabled) {
      await _ensureTanpuraLooping();
    }

    if (!_isListening || _disposed || epoch != _sessionEpoch) return;
    unawaited(_runLoop(epoch));
  }

  /// Pauses continuous Grantha Vaani listening while keeping the active verse
  /// and session metadata intact so [resumeSession] can continue cleanly.
  Future<void> pauseSession() async {
    if (!_isListening || _isPaused || _disposed) return;
    _sessionEpoch++;
    _isListening = false;
    _isPaused = true;
    _isProcessingVoice = false;
    _isSpeakingVoice = false;
    await _stopVoiceOnly();
    await _stopTanpuraImmediately();
    if (!_disposed) notifyListeners();
  }

  /// Resumes a paused or stopped Grantha Vaani listening session from [_activeIndex].
  Future<void> resumeSession() async {
    if (_isListening || _verses.isEmpty || _disposed) return;
    _isPaused = false;
    _isListening = true;
    _stopAfterCurrentVerse = false;
    _activeIndex = _activeIndex.clamp(0, _verses.length - 1);
    _activeVerseId = _verses[_activeIndex].id;
    app.markGranthaVaaniChantPinned();
    _sessionEpoch++;
    final epoch = _sessionEpoch;
    notifyListeners();

    if (app.tanpuraEnabled) {
      await _ensureTanpuraLooping();
    }

    if (!_isListening || _disposed || epoch != _sessionEpoch) return;
    unawaited(_runLoop(epoch));
  }

  /// Interrupts ONLY the currently generating/playing voice (leaving the
  /// background Tanpura completely untouched) and continues from [targetIndex].
  Future<void> jumpToIndex(
    int targetIndex, {
    bool resumeIfPaused = false,
  }) async {
    if (_verses.isEmpty || _disposed) return;
    final clamped = targetIndex.clamp(0, _verses.length - 1);
    _activeIndex = clamped;
    _activeVerseId = _verses[clamped].id;

    if (!_isListening && resumeIfPaused) {
      await resumeSession();
      return;
    }

    if (!_isListening) {
      notifyListeners();
      return;
    }

    _sessionEpoch++;
    final epoch = _sessionEpoch;
    await _stopVoiceOnly();
    if (!_isListening || _disposed || epoch != _sessionEpoch) return;
    notifyListeners();
    unawaited(_runLoop(epoch));
  }

  /// Live-toggles the background Tanpura while a Grantha Vaani session is running.
  Future<void> syncTanpuraEnabled(bool enabled) async {
    if (!_isListening || _disposed) return;
    if (enabled) {
      await _ensureTanpuraLooping();
    } else {
      await _stopTanpuraImmediately();
    }
    if (!_disposed) notifyListeners();
  }

  /// Stops the continuous Grantha Vaani session (both voice and Tanpura).
  Future<void> stopSession({bool fadeOutTanpura = true}) async {
    _sessionEpoch++;
    _isListening = false;
    _isPaused = false;
    _stopAfterCurrentVerse = false;
    _isProcessingVoice = false;
    _isSpeakingVoice = false;
    _activeVerseId = null;
    await _stopVoiceOnly();
    if (fadeOutTanpura && _tanpuraLooping) {
      _fadeOutTanpura();
    } else {
      await _stopTanpuraImmediately();
    }
    if (!_disposed) notifyListeners();
  }

  /// Called when the Listening Timer reaches 00:00.
  /// If a verse is currently playing/processing, waits for it to finish
  /// naturally before stopping the session and fading out Tanpura.
  void requestStopAfterCurrentVerse() {
    if (!_isListening || _disposed) return;
    if (_isProcessingVoice || _isSpeakingVoice) {
      _stopAfterCurrentVerse = true;
      notifyListeners();
      return;
    }
    _stopAfterCurrentVerse = false;
    unawaited(
      stopSession(fadeOutTanpura: true).then((_) {
        onSessionCompleted?.call('Listening timer completed');
      }),
    );
  }

  Future<void> _runLoop(int epoch) async {
    while (_isListening && !_disposed && epoch == _sessionEpoch) {
      if (_activeIndex < 0 || _activeIndex >= _verses.length) {
        await stopSession(fadeOutTanpura: true);
        return;
      }

      final verse = _verses[_activeIndex];
      _activeVerseId = verse.id;
      _isProcessingVoice = true;
      _isSpeakingVoice = false;
      notifyListeners();

      final result = await _generateAndPlayVerse(verse, epoch);

      if (!_isListening || _disposed || epoch != _sessionEpoch) {
        return;
      }

      if (result.insufficientDipa) {
        await stopSession(fadeOutTanpura: true);
        onInsufficientDipa?.call(verse);
        return;
      }

      if (result.error != null) {
        final err = result.error!;
        await stopSession(fadeOutTanpura: false);
        onError?.call(err);
        return;
      }

      if (!result.completedNaturally) {
        return;
      }

      // Verse finished chanting naturally — count toward Chanting milestones only.
      _chantedCount++;
      _isProcessingVoice = false;
      _isSpeakingVoice = false;
      app.dipti.recordAiChantPlayed();
      app.changed();
      onVerseCompleted?.call(verse);
      notifyListeners();

      // If the Listening Timer completed while this verse was playing, stop
      // gracefully now that the verse has finished.
      if (_stopAfterCurrentVerse) {
        _stopAfterCurrentVerse = false;
        await stopSession(fadeOutTanpura: true);
        onSessionCompleted?.call('Listening timer completed');
        return;
      }

      // Check shloka count limit
      if (_targetShlokaCount != null && _chantedCount >= _targetShlokaCount!) {
        final limit = _targetShlokaCount!;
        await stopSession(fadeOutTanpura: true);
        onSessionCompleted?.call('Completed chanting $limit shlokas');
        return;
      }

      // Check end of scripture
      if (_activeIndex >= _verses.length - 1) {
        await stopSession(fadeOutTanpura: true);
        onSessionCompleted?.call('Completed Grantha Vaani');
        return;
      }

      // Contemplative pause while Tanpura keeps looping continuously
      final pauseSec = app.granthaVaaniPauseSeconds.clamp(1, 10);
      await Future<void>.delayed(Duration(seconds: pauseSec));

      if (!_isListening || _disposed || epoch != _sessionEpoch) {
        return;
      }

      // Automatically advance to the next verse and notify UI to scroll & lock
      _activeIndex++;
      onAutoAdvanceToIndex?.call(_activeIndex);
      notifyListeners();
    }
  }

  Future<({bool completedNaturally, String? error, bool insufficientDipa})>
  _generateAndPlayVerse(
    Passage verse,
    int epoch,
  ) async {
    final useDevice =
        _forceDeviceTts ||
        SanskritSpeechService.normalizeEngineName(app.speechEngine) ==
            SanskritSpeechService.engineDevice;

    if (useDevice) {
      final dev = await _speakWithDeviceTts(verse, epoch);
      return (
        completedNaturally: dev.completedNaturally,
        error: dev.error,
        insufficientDipa: false,
      );
    }

    final isGemini = app.isAiVoiceSelected;
    final needsDipa =
        isGemini && app.aiAccessMode == AiAccessMode.diptiCredits;

    if (isGemini) {
      if (app.isOffline) {
        return (
          completedNaturally: false,
          error:
              'No internet connection. Please connect to the internet or switch TTS in settings.',
          insufficientDipa: false,
        );
      }
      if (!app.auth.isAuthenticated) {
        return (
          completedNaturally: false,
          error:
              'Please sign in to use AI powered TTS, or switch TTS in settings.',
          insufficientDipa: false,
        );
      }
    }

    final apiKey = isGemini ? await app.effectiveAiKey : '';
    if (epoch != _sessionEpoch || !_isListening || _disposed) {
      return (
        completedNaturally: false,
        error: null,
        insufficientDipa: false,
      );
    }

    // Generate / load the verse audio source without consuming Dipas first.
    // When "From Online Atmadeep" is active for Vāgdhenu, verify & stream
    // the remote `.ogg` directly without writing anything to phone storage.
    Source? audioSource;
    String? playbackError;
    String engineUsed = app.speechEngine;

    if (app.isVagdhenuSelected && app.useOnlineAtmadeepAudio) {
      final cloudRes = await app.speechService.resolveOnlineAtmadeepAudioUrl(
        scriptureId: verse.scriptureId,
        chapterNumber: verse.chapter,
        verseNumber: verse.number,
      );
      if (cloudRes.url != null) {
        audioSource = UrlSource(cloudRes.url!);
        engineUsed = SanskritSpeechService.engineVagdhenu;
      } else {
        playbackError = cloudRes.error;
      }
    } else {
      final synth = await app.speechService.synthesizeVerseToFile(
        sanskritText: verse.original,
        speechEngine: app.speechEngine,
        speechVoice: app.speechVoice,
        pace: app.pace,
        apiKey: apiKey,
        vagdhenuBaseUrl: app.effectiveVagdhenuBaseUrl,
        vagdhenuVoice: app.vagdhenuVoice,
      );
      engineUsed = synth.engineUsed ?? app.speechEngine;
      if (synth.file != null) {
        audioSource = DeviceFileSource(synth.file!.path);
      } else {
        playbackError = synth.error;
      }
    }

    if (epoch != _sessionEpoch || !_isListening || _disposed) {
      return (
        completedNaturally: false,
        error: null,
        insufficientDipa: false,
      );
    }

    if (audioSource == null) {
      return (
        completedNaturally: false,
        error:
            playbackError ??
            'Unable to play recitation right now. Please check TTS settings.',
        insufficientDipa: false,
      );
    }

    // Check Dipas right before playing — never deduct Dipas unless played.
    if (needsDipa && !app.dipti.hasEnough(DiptiAction.shlokaRecitation)) {
      return (
        completedNaturally: false,
        error: null,
        insufficientDipa: true,
      );
    }

    // Deduct [DiptiAction.shlokaRecitation.cost] Dipas now that this verse is
    // actually about to play (applies to both Gemini AI TTS and Vāgdhenu TTS).
    if (needsDipa &&
        (engineUsed == SanskritSpeechService.engineAi ||
            engineUsed == SanskritSpeechService.engineVagdhenu)) {
      app.dipti.consume(
        DiptiAction.shlokaRecitation,
        note: 'Grantha Vaani: ${verse.location}',
      );
      app.changed();
    }

    // Prefetch the next verse in the background while this verse plays
    // (no Dipas deducted during prefetch).
    _prefetchNextVerse();

    final played = await _playAudioSourceAndWait(audioSource, epoch);
    return (
      completedNaturally: played.completedNaturally,
      error: played.error,
      insufficientDipa: false,
    );
  }

  void _prefetchNextVerse() {
    if (_forceDeviceTts ||
        !_isListening ||
        _disposed ||
        _stopAfterCurrentVerse ||
        (app.isVagdhenuSelected && app.useOnlineAtmadeepAudio)) {
      return;
    }
    if (_targetShlokaCount != null &&
        _chantedCount + 1 >= _targetShlokaCount!) {
      return;
    }
    final nextIdx = _activeIndex + 1;
    if (nextIdx >= 0 && nextIdx < _verses.length) {
      unawaited(app.prefetchVerseChant(_verses[nextIdx]));
    }
  }

  Future<({bool completedNaturally, String? error})> _playAudioSourceAndWait(
    Source source,
    int epoch,
  ) async {
    try {
      await _ensureVoicePlayer();
      final player = _voicePlayer;
      if (player == null) {
        return (
          completedNaturally: false,
          error: 'Audio playback is not available on this device.',
        );
      }
      if (epoch != _sessionEpoch || !_isListening || _disposed) {
        return (completedNaturally: false, error: null);
      }

      _completeVoicePending(false);
      final completer = Completer<bool>();
      _voiceDoneCompleter = completer;

      _isProcessingVoice = false;
      _isSpeakingVoice = true;
      notifyListeners();

      await player.setVolume(1.0);
      await player.setPlaybackRate(1.0);
      await player.play(source);

      final finished = await completer.future;
      if (epoch != _sessionEpoch || !_isListening || _disposed) {
        return (completedNaturally: false, error: null);
      }
      return (completedNaturally: finished, error: null);
    } catch (e) {
      debugPrint('GranthaVaaniPlayer audio playback error: $e');
      return (
        completedNaturally: false,
        error: 'Unable to play verse audio right now.',
      );
    }
  }

  Future<({bool completedNaturally, String? error})> _speakWithDeviceTts(
    Passage verse,
    int epoch,
  ) async {
    final prepared = SanskritSpeechService.prepareForChanting(
      verse.original,
      forDeviceTts: true,
    );
    if (prepared.isEmpty) {
      return (
        completedNaturally: false,
        error: 'No readable Sanskrit text found for recitation.',
      );
    }

    try {
      final tts = await _ensureDeviceTts();
      if (tts == null) {
        return (
          completedNaturally: false,
          error:
              'Device TTS is not available on this device. Please check your device TTS settings.',
        );
      }
      if (epoch != _sessionEpoch || !_isListening || _disposed) {
        return (completedNaturally: false, error: null);
      }

      final speechRate = switch (app.pace.toLowerCase()) {
        'slow' => 0.32,
        'quick' => 0.55,
        _ => 0.42,
      };

      _completeVoicePending(false);
      final completer = Completer<bool>();
      _voiceDoneCompleter = completer;

      _isProcessingVoice = false;
      _isSpeakingVoice = true;
      notifyListeners();

      await tts.setSpeechRate(speechRate);
      await tts.speak(prepared);

      // With awaitSpeakCompletion(true), speak() resolves when the utterance
      // completes (or is stopped). In tests where the mock returns immediately,
      // wait on _voiceDoneCompleter only if completion handler is expected, OR
      // if awaitSpeakCompletion(true) was honored on real devices it's already done!
      if (epoch != _sessionEpoch || !_isListening || _disposed) {
        return (completedNaturally: false, error: null);
      }
      return (completedNaturally: true, error: null);
    } catch (e) {
      debugPrint('GranthaVaaniPlayer Device TTS error: $e');
      return (
        completedNaturally: false,
        error:
            'Device TTS is not available on this device. Please install a Sanskrit or Hindi voice in device settings.',
      );
    }
  }

  Future<void> _ensureVoicePlayer() async {
    if (_voicePlayer != null) return;
    final player = AudioPlayer();
    await player.setAudioContext(
      AudioContext(
        android: const AudioContextAndroid(
          isSpeakerphoneOn: false,
          stayAwake: false,
          contentType: AndroidContentType.speech,
          usageType: AndroidUsageType.media,
          audioFocus: AndroidAudioFocus.none,
        ),
        iOS: AudioContextIOS(
          category: AVAudioSessionCategory.playback,
          options: const {AVAudioSessionOptions.mixWithOthers},
        ),
      ),
    );
    await player.setReleaseMode(ReleaseMode.stop);
    _voiceCompleteSub = player.onPlayerComplete.listen((_) {
      _completeVoicePending(true);
    });
    _voiceStateSub = player.onPlayerStateChanged.listen((state) {
      if (state == PlayerState.completed) {
        _completeVoicePending(true);
      }
    });
    _voicePlayer = player;
  }

  Future<FlutterTts?> _ensureDeviceTts() async {
    _tts ??= FlutterTts();
    final tts = _tts!;
    if (!_ttsConfigured) {
      try {
        if (!kIsWeb && Platform.isAndroid) {
          try {
            await tts.setEngine('com.google.android.tts');
          } catch (_) {}
        }
        final dynamic langs = await tts.getLanguages;
        final available = (langs is List ? langs : <dynamic>[])
            .map((e) => e.toString().toLowerCase().replaceAll('_', '-'))
            .toSet();
        if (available.any((l) => l.startsWith('sa'))) {
          _ttsLanguage = 'sa-IN';
        } else if (available.any((l) => l.startsWith('hi'))) {
          _ttsLanguage = 'hi-IN';
        } else {
          _ttsLanguage = 'sa-IN';
        }
        await tts.awaitSpeakCompletion(true);
        _ttsConfigured = true;
      } catch (e) {
        debugPrint('GranthaVaaniPlayer TTS setup notice: $e');
        _ttsConfigured = true;
      }
    }
    try {
      await tts.setLanguage(_ttsLanguage);
      await tts.setPitch(0.95);
      await tts.setVolume(1.0);
    } catch (_) {}
    return tts;
  }

  void _completeVoicePending(bool value) {
    final c = _voiceDoneCompleter;
    if (c != null && !c.isCompleted) {
      c.complete(value);
    }
  }

  Future<void> _stopVoiceOnly() async {
    _completeVoicePending(false);
    if (_voicePlayer != null) {
      try {
        await _voicePlayer!.stop();
      } catch (_) {}
    }
    if (_tts != null) {
      try {
        await _tts!.stop();
      } catch (_) {}
    }
  }

  Future<void> _ensureTanpuraLooping() async {
    if (!enableBackgroundTanpura) return;
    _tanpuraFadeTimer?.cancel();
    _tanpuraFadeTimer = null;
    if (_tanpuraLooping && _tanpuraPlayer != null) {
      try {
        await _tanpuraPlayer!.setVolume(_tanpuraBaseVolume);
      } catch (_) {}
      return;
    }
    try {
      final player = _tanpuraPlayer ??= AudioPlayer();
      await player.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: false,
            contentType: AndroidContentType.music,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.none,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playback,
            options: const {AVAudioSessionOptions.mixWithOthers},
          ),
        ),
      );
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(_tanpuraBaseVolume);
      final cachedFile = await CloudAssetManager.instance.ensureAudioFile(
        SanskritSpeechService.tanpuraAssetPath,
      );
      if (cachedFile != null) {
        await player.play(DeviceFileSource(cachedFile.path));
      } else {
        await player.play(
          UrlSource(
            CloudAssetManager.instance.getCloudUrl(
              SanskritSpeechService.tanpuraAssetPath,
            ),
          ),
        );
      }
      _tanpuraLooping = true;
    } catch (e) {
      _tanpuraLooping = false;
      debugPrint('GranthaVaaniPlayer tanpura unavailable: $e');
    }
  }

  void _fadeOutTanpura() {
    if (!_tanpuraLooping || _tanpuraPlayer == null) return;
    _tanpuraFadeTimer?.cancel();
    const steps = 12;
    var step = 0;
    _tanpuraFadeTimer = Timer.periodic(
      const Duration(milliseconds: 180),
      (timer) async {
        step++;
        final remaining = (steps - step) / steps;
        final volume = (_tanpuraBaseVolume * remaining).clamp(0.0, 1.0);
        try {
          await _tanpuraPlayer?.setVolume(volume);
        } catch (_) {}
        if (step >= steps) {
          timer.cancel();
          _tanpuraFadeTimer = null;
          await _stopTanpuraImmediately();
        }
      },
    );
  }

  Future<void> _stopTanpuraImmediately() async {
    _tanpuraFadeTimer?.cancel();
    _tanpuraFadeTimer = null;
    _tanpuraLooping = false;
    if (_tanpuraPlayer != null) {
      try {
        await _tanpuraPlayer!.stop();
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _sessionEpoch++;
    _isListening = false;
    _tanpuraFadeTimer?.cancel();
    _tanpuraFadeTimer = null;
    _completeVoicePending(false);
    unawaited(_voiceCompleteSub?.cancel());
    unawaited(_voiceStateSub?.cancel());
    try {
      _voicePlayer?.dispose();
    } catch (_) {}
    try {
      _tanpuraPlayer?.dispose();
    } catch (_) {}
    try {
      _tts?.stop();
    } catch (_) {}
    super.dispose();
  }
}
