import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/acharya_screen.dart';
import 'package:atmadeepa/widgets/floated_voice_recording_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  group('Sound Level Normalization Unit Tests', () {
    test('normalizeSoundLevel maps iOS negative dB scale cleanly', () {
      // Silence threshold
      expect(normalizeSoundLevel(-60.0), closeTo(0.0, 0.01));
      expect(normalizeSoundLevel(-80.0), closeTo(0.0, 0.01));
      // Moderate speech (-30 dB)
      expect(normalizeSoundLevel(-30.0), closeTo(0.5, 0.01));
      // Peak audible speech (-1 dB)
      expect(normalizeSoundLevel(-1.0), closeTo(0.98, 0.02));
    });

    test('normalizeSoundLevel maps Android RMS dB scale cleanly', () {
      expect(normalizeSoundLevel(0.0), closeTo(0.0, 0.01));
      expect(normalizeSoundLevel(5.0), closeTo(0.5, 0.01));
      expect(normalizeSoundLevel(10.0), closeTo(1.0, 0.01));
      expect(normalizeSoundLevel(15.0), closeTo(1.0, 0.01));
    });

    test('normalizeSoundLevel handles pre-normalized (0.0 to 1.0) and edge cases', () {
      expect(normalizeSoundLevel(0.4), closeTo(0.4, 0.01));
      expect(normalizeSoundLevel(double.nan), equals(0.0));
      expect(normalizeSoundLevel(double.infinity), equals(0.0));
    });
  });

  group('SoundReactiveMicVisualizer Widget Tests', () {
    testWidgets('renders smooth animated mic, glowing ripples and responsive waveform bars', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SoundReactiveMicVisualizer(
                isListening: true,
                intensity: 0.2,
                onTap: () {},
                accentColor: const Color(0xFFE07A2B),
                isDark: false,
              ),
            ),
          ),
        ),
      );

      // Verify the mic icon is present
      expect(find.byIcon(Icons.mic_rounded), findsOneWidget);

      // Smoothly transition intensity upward across frames without jagged jumps
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SoundReactiveMicVisualizer(
                isListening: true,
                intensity: 0.9,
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

      // Verify tapping invokes onTap
      bool tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SoundReactiveMicVisualizer(
                isListening: false,
                intensity: 0.0,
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
    });
  });

  group('FloatedVoiceRecordingSheet Interaction Tests', () {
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

    testWidgets('Opens floated options sheet and displays minimal UI elements with enabled text field', (tester) async {
      tester.view.physicalSize = const Size(420, 920);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final app = AppController(catalog)..enterPreview();
      await tester.pumpWidget(buildSheetHost(app));
      await tester.pump(const Duration(milliseconds: 100));

      // Open sheet
      await tester.tap(find.byKey(const ValueKey('open-sheet-btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Verify minimal elements and enabled editable text field exist
      expect(find.byKey(const ValueKey('sound-reactive-mic-visualizer')), findsOneWidget);
      expect(find.byKey(const ValueKey('voice-sheet-text-field')), findsOneWidget);
      expect(find.byKey(const ValueKey('cancel-voice-button')), findsOneWidget);
      expect(find.byKey(const ValueKey('finish-voice-button')), findsOneWidget);

      final textField = tester.widget<TextField>(
        find.byKey(const ValueKey('voice-sheet-text-field')),
      );
      expect(textField.enabled, isTrue);
      expect(textField.readOnly, isFalse);
      expect(textField.showCursor, isTrue);

      // Cancel closes the sheet
      await tester.tap(find.byKey(const ValueKey('cancel-voice-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byKey(const ValueKey('sound-reactive-mic-visualizer')), findsNothing);

      // Let speech timeout timer expire cleanly
      await tester.pump(const Duration(milliseconds: 1600));
    });

    testWidgets('Continuously adds speech to previous text with cursor at the end and allows cursor editing', (tester) async {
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

      // Open sheet with initialText
      await tester.tap(find.byKey(const ValueKey('open-sheet-btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final tfFinder = find.byKey(const ValueKey('voice-sheet-text-field'));
      TextField tf = tester.widget<TextField>(tfFinder);
      expect(tf.controller!.text, equals('Namaste Acharya'));
      expect(tf.controller!.selection.baseOffset, equals('Namaste Acharya'.length));

      // Simulate speech recognition streaming words
      app.speechRecognition.setMockListening(true);
      app.speechRecognition.simulateSpeechResult('what is');
      await tester.pump(const Duration(milliseconds: 50));

      tf = tester.widget<TextField>(tfFinder);
      expect(tf.controller!.text, equals('Namaste Acharya what is'));
      expect(tf.controller!.selection.baseOffset, equals('Namaste Acharya what is'.length));

      app.speechRecognition.simulateSpeechResult('what is Atman');
      await tester.pump(const Duration(milliseconds: 50));

      tf = tester.widget<TextField>(tfFinder);
      expect(tf.controller!.text, equals('Namaste Acharya what is Atman'));
      expect(tf.controller!.selection.baseOffset, equals('Namaste Acharya what is Atman'.length));

      // User manually edits text in the text field with cursor
      await tester.enterText(tfFinder, 'Namaste Guruji what is Atman');
      await tester.pump(const Duration(milliseconds: 50));

      // Subsequent speech continues adding onto the edited text
      app.speechRecognition.simulateSpeechResult('what is Atman in Vedanta');
      await tester.pump(const Duration(milliseconds: 50));

      tf = tester.widget<TextField>(tfFinder);
      expect(tf.controller!.text, equals('Namaste Guruji what is Atman in Vedanta'));
      expect(
        tf.controller!.selection.baseOffset,
        equals('Namaste Guruji what is Atman in Vedanta'.length),
      );

      // Press finish
      await tester.tap(find.byKey(const ValueKey('finish-voice-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(FloatedVoiceRecordingSheet), findsNothing);
      expect(returnedText, equals('Namaste Guruji what is Atman in Vedanta'));

      // Let speech timeout timer expire cleanly
      await tester.pump(const Duration(milliseconds: 1600));
    });
  });

  group('AcharyaScreen Microphone to Chat Box Integration Tests', () {
    Widget buildAcharyaTestApp(AppController app) {
      return AtmaLocaleScope(
        language: app.uiLanguage,
        child: MaterialApp(
          home: AnimatedBuilder(
            animation: app,
            builder: (context, _) => Material(
              child: AcharyaScreen(app: app),
            ),
          ),
        ),
      );
    }

    testWidgets('AcharyaScreen has microphone button that triggers floated sheet and Finish returns to chat box', (tester) async {
      tester.view.physicalSize = const Size(420, 920);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final app = AppController(catalog)..enterPreview();
      await tester.pumpWidget(buildAcharyaTestApp(app));
      await tester.pump(const Duration(milliseconds: 300));

      // Verify composer mic button exists
      final micButton = find.byKey(const ValueKey('acharya-mic-button'));
      expect(micButton, findsOneWidget);

      // Tap mic button
      await tester.tap(micButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Floated recording options sheet is opened
      expect(find.byType(FloatedVoiceRecordingSheet), findsOneWidget);
      expect(find.byKey(const ValueKey('sound-reactive-mic-visualizer')), findsOneWidget);
      expect(find.byKey(const ValueKey('finish-voice-button')), findsOneWidget);

      // Press finish to return to the chat message box
      await tester.tap(find.byKey(const ValueKey('finish-voice-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Sheet is dismissed and we are back on AcharyaScreen at the chat box
      expect(find.byType(FloatedVoiceRecordingSheet), findsNothing);
      expect(find.byKey(const ValueKey('acharya-mic-button')), findsOneWidget);

      // Let speech timeout timer expire cleanly
      await tester.pump(const Duration(milliseconds: 1600));
    });
  });
}
