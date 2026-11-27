import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'cloud_asset_manager.dart';
import 'sadhana_music.dart';

abstract class SadhanaAudio extends ChangeNotifier {
  bool get unavailable;
  Future<void> preload(SadhanaMusicTrack track) async {}
  Future<void> selectTrack(SadhanaMusicTrack track);
  Future<void> setVolume(double volume);
  Future<void> ambience(bool enabled, {bool slowFade = false});
  Future<void> prepareBell() async {}
  Future<void> bell();
  Future<void> pause();
  Future<void> close();
}

/// A narrow native-audio boundary also used to verify overlap and cancellation.
abstract class SadhanaAudioVoice {
  Stream<Duration> get positions;
  Future<void> load(String asset);
  Future<void> volume(double value);
  Future<void> resume();
  Future<void> pause();
  Future<void> rewind();
  Future<void> dispose();
}

class _NativeVoice implements SadhanaAudioVoice {
  final _player = AudioPlayer();
  bool _configured = false;
  @override
  Stream<Duration> get positions => _player.onPositionChanged;
  @override
  Future<void> load(String asset) async {
    if (!_configured) {
      // All three voices belong to one foreground experience. A bell or the
      // incoming deck must not steal audio focus from the outgoing deck.
      await _player.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            audioFocus: AndroidAudioFocus.none,
          ),
        ),
      );
      await _player.setReleaseMode(ReleaseMode.stop);
      _player.positionUpdater = TimerPositionUpdater(
        interval: const Duration(milliseconds: 150),
        getPosition: _player.getCurrentPosition,
      );
      _configured = true;
    }
    await _player.setVolume(0);
    if (asset == SadhanaBellRecording.asset) {
      await _player.setSource(AssetSource(asset));
      return;
    }
    final cachedFile = await CloudAssetManager.instance.ensureAudioFile(asset);
    if (cachedFile != null) {
      await _player.setSource(DeviceFileSource(cachedFile.path));
    } else {
      await _player.setSource(
        UrlSource(CloudAssetManager.instance.getCloudUrl(asset)),
      );
    }
  }

  @override
  Future<void> volume(double value) => _player.setVolume(value);
  @override
  Future<void> resume() => _player.resume();
  @override
  Future<void> pause() => _player.pause();
  @override
  Future<void> rewind() => _player.seek(Duration.zero);
  @override
  Future<void> dispose() => _player.dispose();
}

/// Two preloaded decks overlap at every loop boundary; no stop/restart gap.
/// Selection and teardown invalidate pending fades before another native play.
class AssetSadhanaAudio extends SadhanaAudio {
  AssetSadhanaAudio({
    SadhanaAudioVoice Function()? voiceFactory,
    Future<void> Function(Duration)? delay,
  }) : _voiceFactory = voiceFactory ?? _NativeVoice.new,
       _delay = delay ?? Future<void>.delayed;
  final SadhanaAudioVoice Function() _voiceFactory;
  final Future<void> Function(Duration) _delay;
  final _decks = <SadhanaAudioVoice>[];
  final _loaded = <SadhanaMusicTrack?>[null, null];
  final _gain = <double>[0, 0];
  final _subscriptions = <StreamSubscription<Duration>>[];
  SadhanaAudioVoice? _bell;
  Future<void> _pending = Future.value();
  Future<void> _bellPending = Future.value();
  SadhanaMusicTrack _track = SadhanaMusicTrack.defaultTrack;
  int _active = 0;
  int _revision = 0;
  int _bellRevision = 0;
  bool _closed = false;
  bool _unavailable = false;
  bool _enabled = false;
  bool _playing = false;
  bool _transitioning = false;
  double _volume = .65;
  static const _loopFade = Duration(seconds: 4);

  @override
  bool get unavailable => _unavailable;

  Future<void> _enqueue(Future<void> Function() action) {
    if (_closed) return Future.value();
    _pending = _pending.then((_) async {
      if (_closed) return;
      try {
        await action();
      } catch (error) {
        _playing = false;
        for (final voice in _decks) {
          try {
            await voice.pause();
          } catch (_) {
            /* Continue cleanup. */
          }
        }
        _fail(error);
      }
    });
    return _pending;
  }

  void _fail(Object error) {
    debugPrint('Sadhana audio unavailable: $error');
    if (!_closed) {
      _unavailable = true;
      notifyListeners();
    }
  }

  bool _valid(int revision) => !_closed && revision == _revision;

  void _createDecks() {
    if (_decks.isNotEmpty) return;
    for (var i = 0; i < 2; i++) {
      final voice = _voiceFactory();
      _decks.add(voice);
      _subscriptions.add(
        voice.positions.listen((position) {
          if (_closed ||
              !_enabled ||
              !_playing ||
              _transitioning ||
              i != _active ||
              _loaded[i] != _track) {
            return;
          }
          final end = Duration(seconds: _track.seconds);
          if (position >= end - _loopFade) {
            _transitioning = true;
            final revision = _revision;
            unawaited(
              _enqueue(() async {
                try {
                  if (_valid(revision) && _enabled) {
                    await _crossfade(revision, _loopFade);
                  }
                } finally {
                  _transitioning = false;
                }
              }),
            );
          }
        }),
      );
    }
  }

  Future<void> _load(int deck, SadhanaMusicTrack track) async {
    if (_loaded[deck] == track) return;
    await _decks[deck].pause();
    await _decks[deck].load(track.asset);
    _loaded[deck] = track;
    _gain[deck] = 0;
  }

  Future<void> _setGain(int deck, double gain) async {
    _gain[deck] = gain;
    await _decks[deck].volume((gain * _volume).clamp(0, 1));
  }

  Future<void> _crossfade(int revision, Duration duration) async {
    final outgoing = _active;
    final incoming = 1 - outgoing;
    await _load(incoming, _track);
    if (!_valid(revision) || !_enabled) return;
    await _decks[incoming].rewind();
    await _setGain(incoming, 0);
    if (!_valid(revision) || !_enabled) return;
    await _decks[incoming].resume();
    _active = incoming;
    final from = _gain[outgoing];
    const steps = 40;
    for (var i = 1; i <= steps; i++) {
      if (!_valid(revision)) return;
      final t = i / steps;
      await _setGain(outgoing, from * math.cos(t * math.pi / 2));
      await _setGain(incoming, math.sin(t * math.pi / 2));
      await _delay(duration ~/ steps);
    }
    await _decks[outgoing].pause();
    await _decks[outgoing].rewind();
    if (_valid(revision)) await _load(outgoing, _track);
  }

  Future<void> _sync(int revision, {bool slowFade = false}) async {
    if (!_valid(revision)) return;
    if (!_enabled) {
      if (_decks.isEmpty) return;
      final fadeSteps = slowFade ? 24 : 8;
      final stepDelay = slowFade
          ? const Duration(milliseconds: 95)
          : const Duration(milliseconds: 25);
      final startGains = List<double>.of(_gain);
      for (var step = 1; step <= fadeSteps && _valid(revision); step++) {
        final t = step / fadeSteps;
        final curve = slowFade ? 0.5 * (1 + math.cos(t * math.pi)) : (1 - t);
        for (var i = 0; i < _decks.length; i++) {
          await _setGain(i, startGains[i] * curve);
        }
        await _delay(stepDelay);
      }
      if (!_valid(revision)) return;
      for (final voice in _decks) {
        await voice.pause();
      }
      _playing = false;
      return;
    }
    _createDecks();
    _transitioning = true;
    try {
      if (_playing && _loaded[_active] != _track) {
        await _crossfade(revision, const Duration(milliseconds: 1400));
      } else {
        final other = 1 - _active;
        await _decks[other].pause();
        await _setGain(other, 0);
        await _load(_active, _track);
        if (!_valid(revision) || !_enabled) return;
        if (!_playing) await _setGain(_active, 0);
        await _decks[_active].resume();
        _playing = true;
        final from = _gain[_active];
        final fadeSteps = slowFade ? 42 : 12;
        final stepDelay = slowFade
            ? const Duration(milliseconds: 100)
            : const Duration(milliseconds: 40);
        for (var i = 1; i <= fadeSteps && _valid(revision); i++) {
          final t = i / fadeSteps;
          final eased = slowFade ? (0.5 - 0.5 * math.cos(t * math.pi)) : t;
          await _setGain(_active, from + (1 - from) * eased);
          await _delay(stepDelay);
        }
        if (_valid(revision)) {
          await _load(other, _track);
          await _decks[other].rewind();
        }
      }
      if (_valid(revision) && _unavailable) {
        _unavailable = false;
        notifyListeners();
      }
    } finally {
      _transitioning = false;
    }
  }

  @override
  Future<void> preload(SadhanaMusicTrack track) {
    _track = track;
    final revision = ++_revision;
    return _enqueue(() async {
      if (!_valid(revision) || _playing || _enabled) return;
      _createDecks();
      await _load(_active, _track);
      if (!_valid(revision)) return;
      await _setGain(_active, 0);
    });
  }

  @override
  Future<void> selectTrack(SadhanaMusicTrack track) {
    _track = track;
    final revision = ++_revision;
    return _enqueue(() => _sync(revision));
  }

  @override
  Future<void> setVolume(double volume) {
    _volume = volume.clamp(0, 1);
    return _enqueue(() async {
      for (var i = 0; i < _decks.length; i++) {
        await _setGain(i, _gain[i]);
      }
    });
  }

  @override
  Future<void> ambience(bool enabled, {bool slowFade = false}) {
    _enabled = enabled;
    final revision = ++_revision;
    return _enqueue(() => _sync(revision, slowFade: slowFade));
  }

  @override
  Future<void> prepareBell() {
    _bellPending = _bellPending.then((_) async {
      if (_closed) return;
      try {
        await _loadBell();
      } catch (error) {
        _fail(error);
      }
    });
    return _bellPending;
  }

  Future<void> _loadBell() async {
    if (_bell != null) return;
    final voice = _voiceFactory();
    try {
      await voice.load(SadhanaBellRecording.asset);
      _bell = voice;
    } catch (_) {
      await voice.dispose();
      rethrow;
    }
  }

  @override
  Future<void> bell() {
    final revision = ++_bellRevision;
    _bellPending = _bellPending.then((_) async {
      if (_closed || revision != _bellRevision) return;
      try {
        await _loadBell();
        await _bell!.pause();
        await _bell!.rewind();
        if (_closed || revision != _bellRevision) return;
        await _bell!.volume(.48);
        if (_closed || revision != _bellRevision) return;
        await _bell!.resume();
      } catch (error) {
        _fail(error);
      }
    });
    return _bellPending;
  }

  @override
  Future<void> pause() async {
    _enabled = false;
    _revision++;
    _bellRevision++;
    final music = _enqueue(() async {
      for (final voice in _decks) {
        await voice.pause();
      }
      _playing = false;
    });
    await _bellPending;
    if (_closed) return;
    try {
      await _bell?.pause();
    } catch (error) {
      _fail(error);
    }
    await music;
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _revision++;
    _bellRevision++;
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await Future.wait([_pending, _bellPending]);
    for (final voice in [..._decks, ?_bell]) {
      try {
        await voice.dispose();
      } catch (error) {
        debugPrint('Sadhana audio cleanup: $error');
      }
    }
    dispose();
  }
}
