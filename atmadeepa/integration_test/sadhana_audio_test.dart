import 'package:atmadeepa/services/sadhana_audio.dart';
import 'package:atmadeepa/services/sadhana_music.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'six recordings, crossfaded loop, resonant bell and cleanup play natively',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Text('Sadhana audio verification')),
        ),
      );
      final audio = AssetSadhanaAudio();
      addTearDown(audio.close);
      await audio.prepareBell();
      await audio.ambience(true);
      expect(audio.unavailable, isFalse);
      for (final track in SadhanaMusicTrack.values) {
        await audio.selectTrack(track);
        await tester.pump(const Duration(seconds: 1));
        expect(audio.unavailable, isFalse, reason: track.id);
      }
      await audio.selectTrack(SadhanaMusicTrack.tanpuraDrone);
      // This crosses the overlap point and completes a full deck swap.
      await tester.pump(
        Duration(seconds: SadhanaMusicTrack.tanpuraDrone.seconds + 4),
      );
      expect(audio.unavailable, isFalse);
      await audio.bell();
      await tester.pump(const Duration(seconds: 2));
      expect(audio.unavailable, isFalse);
      await audio.pause();
      await audio.ambience(true);
      await tester.pump(const Duration(seconds: 1));
      expect(audio.unavailable, isFalse);
      await audio.ambience(false);
      await Future.wait([
        audio.selectTrack(SadhanaMusicTrack.defaultTrack),
        audio.selectTrack(SadhanaMusicTrack.solace),
        audio.pause(),
      ]);
      await audio.close();
      expect(tester.takeException(), isNull);
    },
  );
}
