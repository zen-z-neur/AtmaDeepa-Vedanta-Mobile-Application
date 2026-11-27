import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/acharya_screen.dart';
import 'package:atmadeepa/services/speech_recognition_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/backend_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  Widget buildTestApp(AppController app) {
    return AtmaLocaleScope(
      language: app.uiLanguage,
      child: MaterialApp(
        home: Material(
          child: AcharyaScreen(app: app, verseId: app.route.id),
        ),
      ),
    );
  }

  testWidgets(
    'Inner State Guidance mode toggle and topic chips work correctly in English',
    (tester) async {
      final app = AppController(catalog, auth: signedInTestAuth())
        ..enterPreview();
      await tester.pumpWidget(buildTestApp(app));
      await tester.pumpAndSettle();

      // Default mode is scriptural inquiry
      expect(find.text('Scripture Satsang'), findsOneWidget);
      expect(find.text('Inner Guidance'), findsOneWidget);

      // Switch to Inner Guidance mode
      await tester.tap(find.text('Inner Guidance'));
      await tester.pumpAndSettle();

      // Verify topic chips appear
      expect(find.text('Restless & Disturbed'), findsOneWidget);
      expect(find.text('Grief & Sorrow'), findsOneWidget);

      // Initial greeting from Acharya is present
      expect(app.innerStateConversation.isNotEmpty, isTrue);

      // Switch to another topic
      await tester.tap(find.text('Grief & Sorrow'));
      await tester.pumpAndSettle();
      expect(app.activeInnerStateTopicId, 'sorrow');

      // Switch back to Inquiry mode
      await tester.tap(find.text('Scripture Satsang'));
      await tester.pumpAndSettle();
      expect(
        find.text('Namaskaram Sadhak!', skipOffstage: false),
        findsOneWidget,
      );

      app.dispose();
    },
  );

  testWidgets('Inner State Guidance works in Nepali mode', (tester) async {
    final app = AppController(catalog, auth: signedInTestAuth())
      ..enterPreview();
    app.setUiLanguage(AppLanguage.nepali);
    await tester.pumpWidget(buildTestApp(app));
    await tester.pumpAndSettle();

    expect(find.text('शास्त्र चर्चा'), findsOneWidget);
    expect(find.text('मनस्थिति मार्गदर्शन'), findsOneWidget);

    // Switch to Inner Guidance mode
    await tester.tap(find.text('मनस्थिति मार्गदर्शन'));
    await tester.pumpAndSettle();

    // Verify topic chips appear in Nepali
    expect(find.text('अशान्त · विक्षेप'), findsOneWidget);
    expect(find.text('विषाद · शोक'), findsOneWidget);

    app.dispose();
  });

  testWidgets(
    'openInnerStateGuidance switches destination to Acharya and seeds topic',
    (tester) async {
      final app = AppController(catalog, auth: signedInTestAuth())
        ..enterPreview();
      expect(app.route.destination, Destination.home);

      app.openInnerStateGuidance(topicId: 'fear', topicTitle: 'Fear & Anxiety');

      expect(app.route.destination, Destination.acharya);
      expect(app.activeInnerStateTopicId, 'fear');
      expect(app.activeInnerStateTopicTitle, 'Fear & Anxiety');

      // Mount AcharyaScreen and verify greeting is seeded
      await tester.pumpWidget(buildTestApp(app));
      await tester.pumpAndSettle();
      expect(app.innerStateConversation.isNotEmpty, isTrue);

      // Verify "Inner Guidance Sanctuary" intro container is removed
      expect(find.text('Inner Guidance Sanctuary'), findsNothing);

      // Verify the Acharya-AI chat bubble header is styled in bold, bigger black font
      final acharyaTexts = tester
          .widgetList<Text>(find.text('Acharya-AI'))
          .toList();
      expect(acharyaTexts, isNotEmpty);
      final bubbleHeader = acharyaTexts.firstWhere(
        (t) => t.style?.fontWeight == FontWeight.w900,
      );
      expect(bubbleHeader.style?.fontWeight, FontWeight.w900);
      expect(bubbleHeader.style?.fontSize, 16.5);
      expect(bubbleHeader.style?.color, Colors.black);

      app.dispose();
    },
  );

  test('Speech recognition service initial state is clean', () {
    final service = SpeechRecognitionService();
    expect(service.isListening, isFalse);
    expect(service.isInitialized, isFalse);
    expect(service.lastWords, isEmpty);
    expect(service.errorMessage, isNull);
    service.dispose();
  });
}
