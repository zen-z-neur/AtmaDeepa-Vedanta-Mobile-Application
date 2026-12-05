import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/acharya_screen.dart';
import 'package:atmadeepa/ui_components.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/backend_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;
  setUpAll(() async => catalog = await LocalCatalog.load());

  testWidgets(
    'AtmaFilledButton has subtle low-range gradient and changes gradient on hover',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: atmaTheme(Brightness.dark),
          home: Scaffold(
            body: Center(
              child: AtmaFilledButton(
                onPressed: () {},
                child: const Text('Inquire'),
              ),
            ),
          ),
        ),
      );

      // Initial resting state
      final animatedContainer = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byType(AtmaFilledButton),
          matching: find.byType(AnimatedContainer),
        ),
      );
      final decoration = animatedContainer.decoration as ShapeDecoration;
      final gradient = decoration.gradient as LinearGradient;
      expect(
        gradient.colors,
        equals(AtmaColors.actionColors[Brightness.dark]),
      );

      // Hover over button
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      await gesture.moveTo(tester.getCenter(find.byType(AtmaFilledButton)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Hovered state gradient has changed!
      final hoveredContainer = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byType(AtmaFilledButton),
          matching: find.byType(AnimatedContainer),
        ),
      );
      final hoveredDecoration = hoveredContainer.decoration as ShapeDecoration;
      final hoveredGradient = hoveredDecoration.gradient as LinearGradient;
      expect(
        hoveredGradient.colors,
        equals(
          AtmaColors.actionGradientHover(
            tester.element(find.byType(AtmaFilledButton)),
          ),
        ),
      );

      // Unhover
      await gesture.moveTo(const Offset(10, 10));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final unhoveredContainer = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byType(AtmaFilledButton),
          matching: find.byType(AnimatedContainer),
        ),
      );
      final unhoveredDecoration =
          unhoveredContainer.decoration as ShapeDecoration;
      final unhoveredGradient = unhoveredDecoration.gradient as LinearGradient;
      expect(
        unhoveredGradient.colors,
        equals(AtmaColors.actionColors[Brightness.dark]),
      );
    },
  );

  testWidgets(
    'AtmaFilledIconButton has subtle gradient and changes gradient on hover',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: atmaTheme(Brightness.light),
          home: Scaffold(
            body: Center(
              child: AtmaFilledIconButton(
                onPressed: () {},
                icon: const Icon(Icons.send_rounded),
              ),
            ),
          ),
        ),
      );

      // Initial resting state in light theme
      final animatedContainer = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byType(AtmaFilledIconButton),
          matching: find.byType(AnimatedContainer),
        ),
      );
      final decoration = animatedContainer.decoration as ShapeDecoration;
      final gradient = decoration.gradient as LinearGradient;
      expect(
        gradient.colors,
        equals(AtmaColors.actionColors[Brightness.light]),
      );

      // Hover over icon button
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      await gesture.moveTo(tester.getCenter(find.byType(AtmaFilledIconButton)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Hovered state gradient
      final hoveredContainer = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byType(AtmaFilledIconButton),
          matching: find.byType(AnimatedContainer),
        ),
      );
      final hoveredDecoration = hoveredContainer.decoration as ShapeDecoration;
      final hoveredGradient = hoveredDecoration.gradient as LinearGradient;
      expect(
        hoveredGradient.colors,
        equals(
          AtmaColors.actionGradientHover(
            tester.element(find.byType(AtmaFilledIconButton)),
          ),
        ),
      );
    },
  );

  testWidgets(
    'AcharyaScreen features refined action buttons with hover support',
    (tester) async {
      final app = AppController(catalog, auth: signedInTestAuth())
        ..enterPreview();
      addTearDown(app.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: atmaTheme(Brightness.dark),
          home: AcharyaScreen(app: app),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Explore FAQs button is present
      expect(
        find.widgetWithText(AtmaFilledButton, '? Explore FAQs'),
        findsOneWidget,
      );

      // Verify Send button is an AtmaFilledIconButton
      expect(find.byType(AtmaFilledIconButton), findsOneWidget);
    },
  );
}
