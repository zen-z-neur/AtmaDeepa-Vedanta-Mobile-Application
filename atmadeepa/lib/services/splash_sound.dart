import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';

/// Preloads and plays the bundled twinkle asset while the ĀtmaDīpa splash
/// wordmark animates in.
///
/// Uses the standard Android media usage stream (`AndroidUsageType.media`) with
/// `AndroidAudioFocus.none` so it is reliably audible on mobile devices
/// without interrupting external audio, and safely no-ops in widget tests.
class SplashSoundPlayer {
  SplashSoundPlayer({
    this.volume = 0.90,
    this.asset = 'audio/splash_twinkle.mp3',
  });

  final double volume;
  final String asset;

  AudioPlayer? _player;
  Future<void>? _prepareFuture;
  bool _prepared = false;
  bool _started = false;
  bool _disposed = false;
  Timer? _fadeTimer;

  static bool get _isTestBinding =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  /// Preloads the bundled MP3 during initial splash frames so `playOnce` fires
  /// without decode latency when the wordmark reveals.
  Future<void> preload() {
    if (_disposed || _isTestBinding) return Future.value();
    return _prepareFuture ??= _prepare();
  }

  Future<void> _prepare() async {
    try {
      final player = AudioPlayer();
      _player = player;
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
      if (_disposed) {
        await _stopAndDispose(player);
        _player = null;
        return;
      }
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setVolume(volume.clamp(0.0, 1.0));
      await player.setSource(AssetSource(asset));
      if (_disposed) {
        await _stopAndDispose(player);
        _player = null;
        return;
      }
      _prepared = true;
    } catch (e) {
      debugPrint('SplashSoundPlayer preload skipped: $e');
      _prepared = false;
      final player = _player;
      _player = null;
      if (player != null) {
        unawaited(_stopAndDispose(player));
      }
    }
  }

  /// Plays the preloaded asset once. Subsequent calls are ignored.
  Future<void> playOnce() async {
    if (_started || _disposed) return;
    _started = true;
    await _playPrepared(seekToStart: false);
  }

  /// Plays the preloaded asset from the beginning, safe to call multiple times
  /// across repeated rewards or purchases.
  Future<void> replay() async {
    if (_disposed) return;
    _started = true;
    await _playPrepared(seekToStart: true);
  }

  Future<void> _playPrepared({required bool seekToStart}) async {
    try {
      await preload();
      if (_disposed) return;
      final player = _player;
      if (player == null || !_prepared) return;
      if (seekToStart) {
        await player.stop();
        await player.seek(Duration.zero);
      }
      await player.setVolume(volume.clamp(0.0, 1.0));
      await player.resume();
    } catch (e) {
      debugPrint('SplashSoundPlayer play skipped: $e');
      final player = _player;
      _player = null;
      _prepared = false;
      if (player != null) {
        unawaited(_stopAndDispose(player));
      }
    }
  }

  /// Gently fades out any remaining tail before releasing the player.
  void fadeOutAndDispose() {
    if (_disposed) return;
    final player = _player;
    if (!_started || player == null) {
      disposeNow();
      return;
    }
    _disposed = true;
    _player = null;
    _prepared = false;

    const steps = 8;
    var step = 0;
    _fadeTimer?.cancel();
    _fadeTimer = Timer.periodic(const Duration(milliseconds: 60), (timer) {
      step++;
      if (step >= steps) {
        timer.cancel();
        unawaited(_stopAndDispose(player));
        return;
      }
      final nextVolume = volume * (1.0 - (step / steps));
      unawaited(
        player.setVolume(nextVolume.clamp(0.0, 1.0)).catchError((_) {}),
      );
    });
  }

  void disposeNow() {
    _disposed = true;
    _fadeTimer?.cancel();
    _fadeTimer = null;
    final player = _player;
    _player = null;
    _prepared = false;
    if (player != null) {
      unawaited(_stopAndDispose(player));
    }
  }

  static Future<void> _stopAndDispose(AudioPlayer player) async {
    try {
      await player.stop();
    } catch (_) {}
    try {
      await player.dispose();
    } catch (_) {}
  }
}
