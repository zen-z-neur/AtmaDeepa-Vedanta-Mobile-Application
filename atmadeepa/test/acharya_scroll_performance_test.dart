import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/acharya_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalCatalog catalog;
  setUpAll(() async => catalog = await LocalCatalog.load());

  testWidgets(
    'historical Acharya messages render immediately without entrance transitions',
    (tester) async {
      tester.view.physicalSize = const Size(420, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final app = AppController(catalog);
      addTearDown(app.dispose);
      for (var index = 0; index < 12; index++) {
        app.conversation.add({
          'id': 'history-$index',
          'isUser': true,
          'text': 'Historical message $index ${'content ' * 20}',
          'timestamp': DateTime(2026, 1, 1, 0, index).toIso8601String(),
        });
      }

      await tester.pumpWidget(
        MaterialApp(
          home: AtmaLocaleScope(
            language: app.uiLanguage,
            child: AcharyaScreen(app: app),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final firstMessage = find.byKey(
        const ValueKey('satsang_msg_history-0'),
      );
      expect(firstMessage, findsOneWidget);
      expect(
        find.descendant(
          of: firstMessage,
          matching: find.byType(SlideTransition),
        ),
        findsNothing,
      );
      expect(
        find.descendant(of: firstMessage, matching: find.byType(ShaderMask)),
        findsNothing,
      );
      expect(
        find.byWidgetPredicate(
          (widget) => widget is ListView && widget.scrollCacheExtent != null,
        ),
        findsOneWidget,
      );
    },
  );
}
