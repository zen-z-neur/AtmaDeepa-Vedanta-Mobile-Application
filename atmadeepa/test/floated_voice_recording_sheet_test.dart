import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/acharya_screen.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/connectivity_service.dart';
import 'package:atmadeepa/services/speech_recognition_service.dart';
import 'package:atmadeepa/widgets/floated_voice_recording_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/backend_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  group('Sound Volume & Frequency Normalization Unit Tests', () {
    test('normalizeSoundLevel maps iOS negative dB scale cleanly', () {
      expect(normalizeSoundLevel(-60.0), closeTo(0.0, 0.01));
      expect(normalizeSoundLevel(-80.0), closeTo(0.0, 0.01));
      expect(normalizeSoundLevel(-30.0), closeTo(0.5, 0.01));
      expect(normalizeSoundLevel(-1.0), closeTo(0.98, 0.02));
    });

    test('normalizeSoundLevel maps Android RMS dB scale cleanly', () {
      expect(normalizeSoundLevel(0.0), closeTo(0.0, 0.01));
      expect(normalizeSoundLevel(5.0), closeTo(0.5, 0.01));
      expect(normalizeSoundLevel(10.0), closeTo(1.0, 0.01));
      expect(normalizeSoundLevel(15.0), closeTo(1.0, 0.01));
    });

    test(
      'normalizeSoundLevel handles pre-normalized (0.0 to 1.0) and edge cases',
      () {
        expect(normalizeSoundLevel(0.4), closeTo(0.4, 0.01));
        expect(normalizeSoundLevel(double.nan), equals(0.0));
        expect(normalizeSoundLevel(double.infinity), equals(0.0));
      },
    );

    test('normalizeAndroidRmsDb and applyNearFieldNoiseGate ignore background noise and scale near speech', () {
      // Android silence (-2.0 dB) and small background noise (<= 1.2 dB) must be 0.0
      expect(normalizeAndroidRmsDb(-2.0), equals(0.0));
      expect(normalizeAndroidRmsDb(-0.5), equals(0.0));
      expect(normalizeAndroidRmsDb(0.8), equals(0.0));
      expect(normalizeAndroidRmsDb(1.2), equals(0.0));
      // Near speech (2.5 dB to 9.5 dB) scales smoothly
      expect(normalizeAndroidRmsDb(3.5), greaterThan(0.4));
      expect(normalizeAndroidRmsDb(9.5), closeTo(1.0, 0.01));

      expect(applyNearFieldNoiseGate(0.0), equals(0.0));
      expect(applyNearFieldNoiseGate(0.15), equals(0.0));
      expect(applyNearFieldNoiseGate(0.25), equals(0.0));
      expect(applyNearFieldNoiseGate(0.6), greaterThan(0.5));
      expect(applyNearFieldNoiseGate(1.0), equals(1.0));
    });

    test('estimateVocalFrequencyHz and normalizeBcp47Locale handle en, hi, ne cleanly', () {
      expect(estimateVocalFrequencyHz(0.0), equals(0.0));
      expect(estimateVocalFrequencyHz(0.5), greaterThanOrEqualTo(120.0));
      expect(estimateVocalFrequencyHz(0.9), lessThanOrEqualTo(680.0));

      expect(
        SpeechRecognitionService.normalizeBcp47Locale('en_US'),
        equals('en-US'),
      );
      expect(
        SpeechRecognitionService.normalizeBcp47Locale('hi_IN'),
        equals('hi-IN'),
      );
      expect(
        SpeechRecognitionService.normalizeBcp47Locale('ne_NP'),
        equals('ne-NP'),
      );
    });
  });

  group('SoundReactiveMicVisualizer Widget Tests', () {
    testWidgets(
      'renders smooth animated mic, glowing ripples, frequency spectrum and volume/Hz indicator',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SoundReactiveMicVisualizer(
                  isListening: true,
                  intensity: 0.25,
                  frequencyHz: 210.0,
                  onTap: () {},
                  accentColor: const Color(0xFFE07A2B),
                  isDark: false,
                ),
              ),
            ),
          ),
        );

        expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
        expect(
          find.byKey(const ValueKey('voice-volume-frequency-indicator')),
          findsOneWidget,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SoundReactiveMicVisualizer(
                  isListening: true,
                  intensity: 0.85,
                  frequencyHz: 340.0,
                  onTap: () {},
                  accentColor: const Color(0xFFE07A2B),
                  isDark: false,
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 16));
        await tester.pump(const Duration(milliseconds: 16));
        await tester.pump(const Duration(milliseconds: 100));

        bool tapped = false;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SoundReactiveMicVisualizer(
                  isListening: false,
                  intensity: 0.0,
                  frequencyHz: 0.0,
                  onTap: () => tapped = true,
                  accentColor: const Color(0xFFE07A2B),
                  isDark: false,
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.byType(GestureDetector).first);
        expect(tapped, isTrue);
      },
    );
  });

  group(
    'FloatedVoiceRecordingSheet Minimal Google Speech-to-Text UI Tests',
    () {
      Widget buildSheetHost(
        AppController app, {
        String? initialText,
        void Function(String?)? onFinished,
      }) {
        return AtmaLocaleScope(
          language: app.uiLanguage,
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  key: const ValueKey('open-sheet-btn'),
                  onPressed: () async {
                    final text = await FloatedVoiceRecordingSheet.show(
                      context: context,
                      app: app,
                      initialText: initialText,
                    );
                    onFinished?.call(text);
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );
      }

      testWidgets(
        'Opens minimal Google-style speech popup without TextField and with EN/HI/NE options',
        (tester) async {
          tester.view.physicalSize = const Size(420, 920);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final app = AppController(catalog)..enterPreview();
          await tester.pumpWidget(buildSheetHost(app));
          await tester.pump(const Duration(milliseconds: 100));

          await tester.tap(find.byKey(const ValueKey('open-sheet-btn')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));

          expect(
            find.byKey(const ValueKey('sound-reactive-mic-visualizer')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('voice-volume-frequency-indicator')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('voice-sheet-generated-text')),
            findsOneWidget,
          );
          expect(find.byKey(const ValueKey('voice-lang-en')), findsOneWidget);
          expect(find.byKey(const ValueKey('voice-lang-hi')), findsOneWidget);
          expect(find.byKey(const ValueKey('voice-lang-ne')), findsOneWidget);
          expect(
            find.byKey(const ValueKey('cancel-voice-button')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('finish-voice-button')),
            findsOneWidget,
          );
          expect(find.byType(TextField), findsNothing);

          await tester.tap(find.byKey(const ValueKey('cancel-voice-button')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));

          expect(
            find.byKey(const ValueKey('sound-reactive-mic-visualizer')),
            findsNothing,
          );
          await tester.pump(const Duration(milliseconds: 1600));
        },
      );

      testWidgets(
        'When language is changed, recording stops and user clicks mic to start speaking in new language',
        (tester) async {
          tester.view.physicalSize = const Size(420, 920);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final app = AppController(catalog)..enterPreview();
          String? returnedText;

          await tester.pumpWidget(
            buildSheetHost(
              app,
              initialText: 'Namaste Acharya',
              onFinished: (txt) => returnedText = txt,
            ),
          );
          await tester.pump(const Duration(milliseconds: 100));

          await tester.tap(find.byKey(const ValueKey('open-sheet-btn')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));

          // Popup opens empty (shows Speak now… prompt, not old initialText)
          final textFinder = find.byKey(
            const ValueKey('voice-sheet-generated-text'),
          );
          Text genText = tester.widget<Text>(textFinder);
          expect(genText.data, equals('Speak now…'));

          // Simulate speech recognition streaming words with volume & frequency
          app.speechRecognition.setMockListening(true);
          app.speechRecognition.setMockSoundLevel(6.5, frequencyHz: 245.0);
          app.speechRecognition.simulateSpeechResult('what is Atman');
          await tester.pump(const Duration(milliseconds: 50));

          genText = tester.widget<Text>(textFinder);
          expect(genText.data, equals('what is Atman'));

          // Switch language to Hindi (hi-IN): recording must stop and wait for mic click
          await tester.tap(find.byKey(const ValueKey('voice-lang-hi')));
          await tester.pump(const Duration(milliseconds: 100));

          expect(find.text('Stopped'), findsOneWidget);
          expect(app.speechRecognition.isListening, isFalse);

          // User clicks mic icon to start speaking in Hindi
          await tester.tap(
            find.byKey(const ValueKey('sound-reactive-mic-visualizer')),
          );
          await tester.pump(const Duration(milliseconds: 100));

          app.speechRecognition.setMockListening(true);
          app.speechRecognition.simulateSpeechResult('इन वेदान्त');
          await tester.pump(const Duration(milliseconds: 50));

          genText = tester.widget<Text>(textFinder);
          expect(genText.data, equals('what is Atman इन वेदान्त'));

          // Press Done
          await tester.tap(find.byKey(const ValueKey('finish-voice-button')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));

          expect(find.byType(FloatedVoiceRecordingSheet), findsNothing);
          expect(returnedText, equals('what is Atman इन वेदान्त'));

          await tester.pump(const Duration(milliseconds: 1600));
        },
      );

      testWidgets(
        'Stops immediately when mic icon is clicked or automatically after 3 seconds of silence',
        (tester) async {
          tester.view.physicalSize = const Size(420, 920);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final app = AppController(catalog)..enterPreview();
          await tester.pumpWidget(buildSheetHost(app));
          await tester.pump(const Duration(milliseconds: 100));

          await tester.tap(find.byKey(const ValueKey('open-sheet-btn')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));

          app.speechRecognition.setMockListening(true);
          await tester.pump(const Duration(milliseconds: 50));

          // Clicking mic icon stops recording immediately
          await tester.tap(
            find.byKey(const ValueKey('sound-reactive-mic-visualizer')),
          );
          await tester.pump(const Duration(milliseconds: 50));
          expect(find.text('Stopped'), findsOneWidget);
          expect(app.speechRecognition.isListening, isFalse);

          // Click mic icon to start recording again, then wait 3 seconds of silence -> auto-stops
          await tester.tap(
            find.byKey(const ValueKey('sound-reactive-mic-visualizer')),
          );
          await tester.pump(const Duration(milliseconds: 50));
          app.speechRecognition.setMockListening(true);
          app.speechRecognition.simulateSpeechResult('Tat Tvam Asi');
          await tester.pump(const Duration(milliseconds: 50));
          expect(find.text('Listening…'), findsOneWidget);

          await tester.pump(const Duration(seconds: 3, milliseconds: 100));
          expect(find.text('Stopped'), findsOneWidget);
          expect(app.speechRecognition.isListening, isFalse);

          await tester.tap(find.byKey(const ValueKey('cancel-voice-button')));
          await tester.pump(const Duration(milliseconds: 500));
          await tester.pump(const Duration(milliseconds: 1600));
        },
      );
    },
  );

  group('AcharyaScreen Microphone to Chat Box Integration Tests', () {
    Widget buildAcharyaTestApp(AppController app) {
      return AtmaLocaleScope(
        language: app.uiLanguage,
        child: MaterialApp(
          home: AnimatedBuilder(
            animation: app,
            builder: (context, _) => Material(child: AcharyaScreen(app: app)),
          ),
        ),
      );
    }

    testWidgets(
      'AcharyaScreen microphone button opens minimal speech popup and returns generated speech to chat box',
      (tester) async {
        tester.view.physicalSize = const Size(420, 920);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final auth = AuthService(identity: TestIdentity());
        await auth.init();
        await auth.signUp(
          email: 'seeker@vedanta.org',
          password: 'password123',
          displayName: 'Atma Seeker',
        );
        final connectivity = ConnectivityService(
          initialOnline: true,
          autoStart: false,
        );
        final app = AppController(
          catalog,
          auth: auth,
          connectivity: connectivity,
        )..enterPreview();
        addTearDown(app.dispose);
        await tester.pumpWidget(buildAcharyaTestApp(app));
        await tester.pump(const Duration(milliseconds: 300));

        final micButton = find.byKey(const ValueKey('acharya-mic-button'));
        expect(micButton, findsOneWidget);

        await tester.tap(micButton);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(FloatedVoiceRecordingSheet), findsOneWidget);
        expect(
          find.byKey(const ValueKey('sound-reactive-mic-visualizer')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('voice-sheet-generated-text')),
          findsOneWidget,
        );

        app.speechRecognition.setMockListening(true);
        app.speechRecognition.simulateSpeechResult('Who is the Witness');
        await tester.pump(const Duration(milliseconds: 50));

        await tester.tap(find.byKey(const ValueKey('finish-voice-button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(FloatedVoiceRecordingSheet), findsNothing);
        TextField chatInput = tester.widget<TextField>(
          find.byKey(const ValueKey('satsang-chat-input')),
        );
        expect(chatInput.controller!.text, equals('Who is the Witness'));

        // Click mic again: popup must open empty (not showing 'Who is the Witness')
        // and on Done concatenate the new speech with existing chat box text
        await tester.tap(micButton);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        final popupText = tester.widget<Text>(
          find.byKey(const ValueKey('voice-sheet-generated-text')),
        );
        expect(popupText.data, isNot(contains('Who is the Witness')));

        app.speechRecognition.setMockListening(true);
        app.speechRecognition.simulateSpeechResult('of all thoughts');
        await tester.pump(const Duration(milliseconds: 50));

        await tester.tap(find.byKey(const ValueKey('finish-voice-button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        chatInput = tester.widget<TextField>(
          find.byKey(const ValueKey('satsang-chat-input')),
        );
        expect(
          chatInput.controller!.text,
          equals('Who is the Witness of all thoughts'),
        );

        await tester.pump(const Duration(milliseconds: 1600));
      },
    );
  });
}
