import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:atmadeepa/services/cloud_asset_manager.dart';
import 'package:atmadeepa/services/sadhana_audio.dart';
import 'package:atmadeepa/services/sadhana_music.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class TestVoice implements SadhanaAudioVoice {
  final position = StreamController<Duration>.broadcast(sync: true);
  bool playing = false;
  bool disposed = false;
  String? asset;
  double gain = 0;
  final gains = <double>[];
  int starts = 0;
  Completer<void>? loadGate;
  void Function()? onResume;
  @override
  Stream<Duration> get positions => position.stream;
  @override
  Future<void> load(String value) async {
    asset = value;
    if (loadGate != null) await loadGate!.future;
  }

  @override
  Future<void> volume(double value) async {
    gain = value;
    gains.add(value);
  }

  @override
  Future<void> resume() async {
    playing = true;
    starts++;
    onResume?.call();
  }

  @override
  Future<void> pause() async {
    playing = false;
  }

  @override
  Future<void> rewind() async {}
  @override
  Future<void> dispose() async {
    disposed = true;
    playing = false;
    await position.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<TestVoice> voices;
  late AssetSadhanaAudio audio;
  setUp(() {
    voices = [];
    audio = AssetSadhanaAudio(
      voiceFactory: () {
        final voice = TestVoice();
        voices.add(voice);
        return voice;
      },
      delay: (_) async {},
    );
  });
  tearDown(() => audio.close());

  test('all offline cloud tracks have traceable licenses, durations and distinct audio, while bell stays bundled', () async {
    final sourcesText = await CloudAssetManager.instance.loadTextAsset(
      'assets/audio/sadhana/music/sources.json',
    );
    expect(sourcesText, isNotNull);
    final sources = jsonDecode(sourcesText!) as List;
    expect(SadhanaMusicTrack.values.length, 12);
    expect(sources.map((s) => s['assetSha256']).toSet().length, 12);
    for (final track in SadhanaMusicTrack.values) {
      final source = sources.singleWhere((source) => source['id'] == track.id);
      expect(source['categoryFolder'], track.category.folder);
      expect(source['asset'], '${track.category.folder}/${track.id}.mp3');
      expect(source['seconds'], track.seconds);
      expect(source['license'], track.license);
      expect(source['licenseUrl'], track.licenseUrl);
      expect(source['source'], track.source);
      expect(source['artist'], track.artist);
      final cachedFile = CloudAssetManager.instance.getCachedFile(track.asset);
      expect(cachedFile, isA<File>());
      expect(cachedFile!.lengthSync(), greaterThan(500000));
    }
    expect(
      (await rootBundle.load('assets/${SadhanaBellRecording.asset}'))
          .lengthInBytes,
      greaterThan(10000),
    );
  });

  test(
    'loop overlaps a preloaded deck before the outgoing one is paused',
    () async {
      await audio.selectTrack(SadhanaMusicTrack.tanpuraDrone);
      await audio.ambience(true);
      expect(voices.length, 2);
      expect(voices[1].asset, voices[0].asset);
      var overlapped = false;
      voices[1].onResume = () =>
          overlapped = voices[0].playing && voices[0].gain > 0;
      voices[0].position.add(
        Duration(seconds: SadhanaMusicTrack.tanpuraDrone.seconds - 4),
      );
      // This queued operation waits for the entire loop crossfade to complete.
      await audio.setVolume(.4);
      expect(overlapped, isTrue);
      expect(voices[0].playing, isFalse);
      expect(voices[1].playing, isTrue);
      expect(voices[1].gain, closeTo(.4, .001));
      var secondOverlap = false;
      voices[0].onResume = () => secondOverlap = voices[1].playing;
      voices[1].position.add(
        Duration(seconds: SadhanaMusicTrack.tanpuraDrone.seconds - 4),
      );
      await audio.setVolume(.4);
      expect(secondOverlap, isTrue);
      expect(voices[0].playing, isTrue);
    },
  );

  test('selection crossfades, silence persists through selection, bell is independent', () async {
    await audio.ambience(true);
    var overlapped = false;
    voices[1].onResume = () => overlapped = voices[0].playing;
    await audio.selectTrack(SadhanaMusicTrack.moonlight);
    expect(overlapped, isTrue);
    expect(voices[1].asset, SadhanaMusicTrack.moonlight.asset);
    await audio.ambience(false);
    await audio.selectTrack(SadhanaMusicTrack.bansuriPeace);
    expect(voices.every((v) => !v.playing), isTrue);
    await audio.bell();
    expect(voices.last.asset, SadhanaBellRecording.asset);
    expect(voices.last.playing, isTrue);
    expect(voices.take(2).every((v) => !v.playing), isTrue);
    await audio.pause();
    expect(voices.every((v) => !v.playing), isTrue);
  });

  test('pause and close invalidate an in-flight native load', () async {
    await audio.close();
    final gate = Completer<void>();
    voices.clear();
    audio = AssetSadhanaAudio(
      voiceFactory: () {
        final voice = TestVoice()..loadGate = gate;
        voices.add(voice);
        return voice;
      },
      delay: (_) async {},
    );
    final play = audio.ambience(true);
    await Future<void>.delayed(Duration.zero);
    final pause = audio.pause();
    final close = audio.close();
    gate.complete();
    await Future.wait([play, pause, close]);
    expect(
      voices.every((v) => v.starts == 0 && v.disposed && !v.playing),
      isTrue,
    );
  });

  test('rapid selections only start the last requested track', () async {
    await audio.ambience(true);
    final first = audio.selectTrack(SadhanaMusicTrack.bansuriPeace);
    final last = audio.selectTrack(SadhanaMusicTrack.solace);
    await Future.wait([first, last]);
    expect(
      voices.where((v) => v.playing).single.asset,
      SadhanaMusicTrack.solace.asset,
    );
    expect(
      voices.any((v) => v.asset == SadhanaMusicTrack.bansuriPeace.asset),
      isFalse,
    );
  });

  test(
    'bell can preload silently during preparation and reuses its voice',
    () async {
      await audio.prepareBell();
      expect(voices.length, 1);
      expect(voices.single.starts, 0);
      expect(voices.single.asset, SadhanaBellRecording.asset);
      await audio.prepareBell();
      await audio.bell();
      expect(voices.length, 1);
      expect(voices.single.starts, 1);
    },
  );

  test('sound preferences tolerate unknown tracks and clamp saved volume', () {
    final settings = SadhanaSoundSettings.fromJson({
      'track': 'removed_drone',
      'volume': 99,
    });
    expect(settings.track, SadhanaMusicTrack.defaultTrack);
    expect(settings.volume, 1);
    expect(SadhanaMusicTrack.fromId('veena'), SadhanaMusicTrack.raagBhairav);
    expect(SadhanaMusicTrack.fromId('tanpura'), SadhanaMusicTrack.tanpuraDrone);
    expect(
      SadhanaMusicTrack.fromId('calmant'),
      SadhanaMusicTrack.tranquilReflections,
    );
    final roundTrip = SadhanaSoundSettings.fromJson(
      const SadhanaSoundSettings(
        track: SadhanaMusicTrack.bansuriPeace,
        music: false,
        bells: false,
        volume: .3,
      ).toJson(),
    );
    expect(roundTrip.track, SadhanaMusicTrack.bansuriPeace);
    expect(roundTrip.music, isFalse);
    expect(roundTrip.bells, isFalse);
    expect(roundTrip.volume, .3);
  });

  test(
    'preload stays silent until slowFade ambience starts and tapers out gently',
    () async {
      await audio.close();
      voices.clear();
      final recordedDelays = <Duration>[];
      audio = AssetSadhanaAudio(
        voiceFactory: () {
          final voice = TestVoice();
          voices.add(voice);
          return voice;
        },
        delay: (duration) async => recordedDelays.add(duration),
      );
      await audio.preload(SadhanaMusicTrack.raagBhairav);
      expect(voices.length, 2);
      expect(voices.every((v) => !v.playing && v.starts == 0), isTrue);
      expect(voices.first.asset, SadhanaMusicTrack.raagBhairav.asset);
      expect(voices.first.gain, 0);

      recordedDelays.clear();
      voices.first.gains.clear();
      await audio.ambience(true, slowFade: true);
      expect(voices.first.playing, isTrue);
      expect(
        recordedDelays
            .where((d) => d == const Duration(milliseconds: 100))
            .length,
        42,
      );
      expect(voices.first.gains.last, closeTo(.65, .001));
      // Smooth S-curve: midpoint is well below final level
      expect(voices.first.gains[voices.first.gains.length ~/ 2], lessThan(.4));

      recordedDelays.clear();
      await audio.ambience(false, slowFade: true);
      expect(
        recordedDelays
            .where((d) => d == const Duration(milliseconds: 95))
            .length,
        24,
      );
      expect(voices.every((v) => !v.playing && v.gain == 0), isTrue);
    },
  );
}
