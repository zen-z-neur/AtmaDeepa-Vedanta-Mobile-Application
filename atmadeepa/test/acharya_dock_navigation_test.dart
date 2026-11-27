import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/services/acharya_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'helpers/backend_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async => catalog = await LocalCatalog.load());

  testWidgets(
    'Acharya AI logo is concentric with the smooth cradle and remains independently interactive',
    (tester) async {
      final app = AppController(catalog, auth: signedInTestAuth())
        ..enterPreview();
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      // 1. Verify Acharya transparent logo exists
      final logoFinder = find.byKey(const ValueKey('acharya-transparent-logo'));
      expect(logoFinder, findsOneWidget);

      // 2. Verify logo size is restored to previous 58.0 px diameter container
      final animatedContainer = tester.widget<AnimatedContainer>(
        find.ancestor(of: logoFinder, matching: find.byType(AnimatedContainer)),
      );
      expect(animatedContainer.constraints?.maxWidth ?? 0, closeTo(58.0, 0.5));
      expect(animatedContainer.constraints?.maxHeight ?? 0, closeTo(58.0, 0.5));

      // 3. Verify the medallion and the circular cradle use the same center.
      final medallionFinder = find.byKey(const ValueKey('acharya-medallion'));
      final cradleFinder = find.byKey(
        const ValueKey('navigation-dock-center-cradle'),
      );
      final medallionRect = tester.getRect(medallionFinder);
      final cradleRect = tester.getRect(cradleFinder);
      expect(medallionRect.center.dx, closeTo(cradleRect.center.dx, .5));
      expect(
        medallionRect.center.dy - cradleRect.top,
        closeTo(0, .5),
        reason: 'half of the medallion sits above and half inside the bar',
      );

      // 4. Verify center action InkWell has transparent overlay/splash (no selection indicator on holding touch)
      final centerInkWell = tester.widget<InkWell>(
        find.byKey(const ValueKey('dock-hit-AI Acharya')),
      );
      final overlayStateColor = centerInkWell.overlayColor?.resolve({
        WidgetState.pressed,
      });
      expect(overlayStateColor, equals(Colors.transparent));
      expect(centerInkWell.splashColor, equals(Colors.transparent));
      expect(centerInkWell.highlightColor, equals(Colors.transparent));

      // 5. Holding the circular icon expands its dedicated hit target.
      final centerHit = find.byKey(const ValueKey('dock-hit-AI Acharya'));
      final gesture = await tester.startGesture(
        tester.getCenter(logoFinder) + const Offset(0, 10),
      );
      await tester.pump();

      final scales = tester.widgetList<AnimatedScale>(
        find.ancestor(of: centerHit, matching: find.byType(AnimatedScale)),
      );
      expect(scales.any((scale) => scale.scale > 1.0), isTrue);

      // 6. Releasing activates the destination to Acharya
      await gesture.up();
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.acharya);

      // Return to home
      app.back();
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.home);

      // 7. The raised half of the logo remains inside the center hit target.
      expect(centerHit, findsOneWidget);
      await tester.tap(centerHit);
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.acharya);
      expect(find.text('Acharya-AI'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  testWidgets(
    'Opening Acharya AI from bottom dock always opens to Satsang tab, while back button restores previous state',
    (tester) async {
      final app = AppController(catalog, auth: signedInTestAuth())
        ..enterPreview();
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      // Open Inner Guidance explicitly first so activeInnerStateTopicId is set
      app.openInnerStateGuidance(
        topicId: 'restless',
        topicTitle: 'Restless & Disturbed',
      );
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.acharya);
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('Acharya-AI'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('inner-chat-input')), findsOneWidget);

      // Return home
      app.back();
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.home);

      // Now open Acharya AI from the central dock button
      await tester.tap(find.byKey(const ValueKey('dock-hit-AI Acharya')));
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.acharya);

      // Must open to Scripture Satsang tab even though activeInnerStateTopicId was set
      final satsangInputFinder = find.byKey(
        const ValueKey('satsang-chat-input'),
      );
      expect(satsangInputFinder, findsOneWidget);
      expect(tester.widget<TextField>(satsangInputFinder).minLines, 2);
      expect(
        tester.widget<TextField>(satsangInputFinder).textInputAction,
        TextInputAction.newline,
      );
      tester.view.viewInsets = FakeViewPadding(
        bottom: 170 * tester.view.devicePixelRatio,
      );
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(
        tester.getBottomLeft(satsangInputFinder).dy,
        lessThanOrEqualTo(
          tester.view.physicalSize.height / tester.view.devicePixelRatio - 170,
        ),
      );
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();

      // Type unsent text and scroll down on Satsang tab
      await tester.enterText(satsangInputFinder, 'How to maintain equanimity?');
      await tester.pump();

      final listFinder = find.byType(ListView).first;
      await tester.drag(listFinder, const Offset(0, -120));
      await tester.pumpAndSettle();
      final savedScrollOffset =
          (app.acharyaSessionState as dynamic).satsangScrollOffset as double;
      expect(savedScrollOffset, greaterThan(0));

      // Navigate forward away from Acharya AI (e.g., to buy Dipas in Dipa Hub)
      app.openDipaHub();
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.dipaHub);

      // Press back button to return to Acharya AI -> state must be restored
      app.back();
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.acharya);

      final restoredInput = tester.widget<TextField>(
        find.byKey(const ValueKey('satsang-chat-input')),
      );
      expect(restoredInput.controller?.text, 'How to maintain equanimity?');
      expect(
        (app.acharyaSessionState as dynamic).satsangScrollOffset,
        closeTo(savedScrollOffset, 1.0),
      );

      // Now press back to close Acharya AI and return home -> saved state disposed
      app.back();
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.home);
      expect(app.acharyaSessionState, isNull);

      // Reopen Acharya AI from dock -> fresh state (empty input)
      await tester.tap(find.byKey(const ValueKey('dock-hit-AI Acharya')));
      await tester.pumpAndSettle();
      final freshInput = tester.widget<TextField>(
        find.byKey(const ValueKey('satsang-chat-input')),
      );
      expect(freshInput.controller?.text, isEmpty);

      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  testWidgets(
    'Satsang user bubble has contrasting gradient, Stop button replaces Send while processing and cancels response',
    (tester) async {
      final app = AppController(catalog, auth: signedInTestAuth())
        ..enterPreview();
      app.satsangSending = true;
      app.conversation.add({
        'id': 'satsang_user_test_1',
        'isUser': true,
        'text': 'What is Brahman?',
        'timestamp': DateTime(2026, 11, 5).toIso8601String(),
      });

      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pump();
      app.go(Destination.acharya);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // 1. Verify contrasting user message bubble on Satsang tab
      final userBubbleText = tester.widget<SelectableText>(
        find.widgetWithText(SelectableText, 'What is Brahman?'),
      );
      expect(userBubbleText.style?.color, equals(Colors.white));
      expect(userBubbleText.style?.fontWeight, equals(FontWeight.w500));

      // 2. Verify sacred contemplation card and Stop button are shown while processing
      expect(
        find.byKey(const ValueKey('acharya-contemplation-card')),
        findsOneWidget,
      );
      final stopButtonFinder = find.byKey(
        const ValueKey('acharya-stop-button'),
      );
      expect(stopButtonFinder, findsOneWidget);
      expect(find.byKey(const ValueKey('acharya-send-button')), findsNothing);

      // 3. Tapping Stop button cancels the inquiry, removes pending user bubble, and restores text to input
      await tester.tap(stopButtonFinder);
      await tester.pump();

      expect(app.satsangSending, isFalse);
      expect(app.conversation, isEmpty);
      expect(
        find.byKey(const ValueKey('acharya-contemplation-card')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('acharya-send-button')), findsOneWidget);
      final inputField = tester.widget<TextField>(
        find.byKey(const ValueKey('satsang-chat-input')),
      );
      expect(inputField.controller?.text, 'What is Brahman?');

      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  testWidgets(
    'When AI is unavailable or fails, Inner Guidance and Satsang do not generate offline response, cancel processing, and show proper status',
    (tester) async {
      final failingClient = MockClient((request) async {
        return http.Response('{"error": "Service Unavailable"}', 503);
      });
      final app = AppController(
        catalog,
        auth: signedInTestAuth(),
        acharya: AcharyaService(client: failingClient),
      )..enterPreview();
      app.aiAccessMode = AiAccessMode.customKey;
      app.apiKeyDraft = 'test-key';
      app.provider = 'Groq';
      app.model = 'llama-3.3-70b-versatile';

      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pump();
      app.openInnerStateGuidance(
        topicId: 'restless',
        topicTitle: 'Restless & Disturbed',
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Initially only the greeting bubble is in innerStateConversation
      expect(app.innerStateConversation.length, 1);

      // Send an inner guidance inquiry when AI returns 503
      final success = await app.sendInnerStateInquiry(
        'I feel overwhelmed today',
        topicTitle: 'Restless & Disturbed',
      );
      await tester.pump();

      // Must fail cleanly without generating a synthetic offline response
      expect(success, isFalse);
      expect(app.innerSending, isFalse);
      expect(app.innerStateConversation.length, 1);
      expect(app.innerChatError, isNotNull);
      expect(
        find.byKey(const ValueKey('acharya-error-status-banner')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('acharya-contemplation-card')),
        findsNothing,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );
}
