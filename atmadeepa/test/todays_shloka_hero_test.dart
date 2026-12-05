import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/home_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  testWidgets(
    'Hero verse card has exchange button on heading line and reload button in action row',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final app = AppController(catalog)..enterPreview();
      addTearDown(app.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: atmaTheme(Brightness.light),
          home: HomeScreen(app: app),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Initial State: Today's Shloka
      final heroCard = find.byKey(const ValueKey('todays-shloka-hero-card'));
      expect(heroCard, findsOneWidget);
      expect(find.text("TODAY'S SHLOKA"), findsOneWidget);
      final heroExchangeButton = find.descendant(
        of: heroCard,
        matching: find.byIcon(Icons.shuffle_rounded),
      );
      expect(
        heroExchangeButton,
        findsOneWidget,
      ); // Exchange button icon

      // Reload icon is in the action row
      final reloadButtonFinder = find.byWidgetPredicate(
        (widget) =>
            widget is IconButton &&
            widget.icon is Icon &&
            (widget.icon as Icon).icon == Icons.refresh_rounded,
      );
      expect(reloadButtonFinder, findsOneWidget);

      // In Today's Shloka, the reload button is disabled (onPressed == null)
      final IconButton initialReloadButton = tester.widget(reloadButtonFinder);
      expect(initialReloadButton.onPressed, isNull);

      // 2. Tap Exchange button to switch to Random Shloka
      await tester.tap(heroExchangeButton);
      await tester.pumpAndSettle();

      // Heading updates to RANDOM SHLOKA and exchange button offers switch back to Today's
      expect(find.text('RANDOM SHLOKA'), findsOneWidget);
      expect(find.byIcon(Icons.today_rounded), findsOneWidget);

      // In Random Shloka, reload button is enabled (onPressed != null)
      final IconButton enabledReloadButton = tester.widget(reloadButtonFinder);
      expect(enabledReloadButton.onPressed, isNotNull);

      // 3. Tap Reload button to generate another random shloka
      await tester.tap(reloadButtonFinder);
      await tester.pumpAndSettle();

      // Still in Random Shloka mode
      expect(find.text('RANDOM SHLOKA'), findsOneWidget);
      expect(enabledReloadButton.onPressed, isNotNull);

      // 4. Tap Exchange button to interchange back to Today's Shloka
      await tester.tap(find.byIcon(Icons.today_rounded));
      await tester.pumpAndSettle();

      // Heading reverts to TODAY'S SHLOKA
      expect(find.text("TODAY'S SHLOKA"), findsOneWidget);
      expect(heroExchangeButton, findsOneWidget);

      // Reload button is disabled again
      final IconButton revertedReloadButton = tester.widget(reloadButtonFinder);
      expect(revertedReloadButton.onPressed, isNull);
    },
  );
}
