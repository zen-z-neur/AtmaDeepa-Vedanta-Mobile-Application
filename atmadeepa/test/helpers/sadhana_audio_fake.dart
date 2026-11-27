import 'package:atmadeepa/services/sadhana_audio.dart';
import 'package:atmadeepa/services/sadhana_music.dart';

class MemorySadhanaSoundStore extends SadhanaSoundStore {
  SadhanaSoundSettings value = const SadhanaSoundSettings();
  @override
  Future<SadhanaSoundSettings> load() async => value;
  @override
  Future<void> save(SadhanaSoundSettings settings) async {
    value = settings;
  }
}

class RecordingSadhanaAudio extends SadhanaAudio {
  final events = <String>[];
  int preloadCount = 0;
  bool lastSlowFade = false;
  bool closed = false;
  bool failed = false;
  @override
  bool get unavailable => failed;

  @override
  Future<void> preload(SadhanaMusicTrack track) async {
    preloadCount++;
  }

  @override
  Future<void> selectTrack(SadhanaMusicTrack track) async {
    events.add('track:${track.id}');
  }

  @override
  Future<void> setVolume(double volume) async {
    events.add('volume:$volume');
  }

  void fail() {
    failed = true;
    notifyListeners();
  }

  @override
  Future<void> ambience(bool enabled, {bool slowFade = false}) async {
    lastSlowFade = slowFade;
    events.add('music:$enabled');
  }

  @override
  Future<void> bell() async {
    events.add('bell');
  }

  @override
  Future<void> pause() async {
    events.add('pause');
  }

  @override
  Future<void> close() async {
    closed = true;
    dispose();
  }
}
