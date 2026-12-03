import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/screens/onboarding_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  Future<AppController> openOnboarding(WidgetTester tester) async {
    final app = AppController(catalog)..finishSplash();
    await tester.pumpWidget(AtmadipaApp(controller: app));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();
    expect(app.stage, StartupStage.onboarding);
    return app;
  }

  testWidgets('walks all 4 onboarding pages and completes', (tester) async {
    final app = await openOnboarding(tester);
    addTearDown(app.dispose);

    expect(onboardingPages.length, 4);

    for (var i = 0; i < onboardingPages.length; i++) {
      expect(find.text(onboardingPages[i].headline), findsOneWidget);
      if (i < onboardingPages.length - 1) {
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
      } else {
        expect(find.text('Begin your journey'), findsOneWidget);
        expect(find.text('Skip').hitTestable(), findsNothing);
        await tester.tap(find.text('Begin your journey'));
        await tester.pumpAndSettle();
      }
    }

    expect(app.stage, StartupStage.auth);
  });

  testWidgets('back button returns to previous onboarding page', (tester) async {
    final app = await openOnboarding(tester);
    addTearDown(app.dispose);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text(onboardingPages[1].headline), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text(onboardingPages[0].headline), findsOneWidget);
  });

  test('every onboarding string has Hindi and Nepali translations', () {
    final strings = <String>[
      for (final page in onboardingPages) ...[
        page.headline,
        page.body,
        for (final point in page.points) ...[
          point.label,
          if (point.detail != null) point.detail!,
        ],
      ],
      'You can replay this tour from Settings.',
    ];

    for (final s in strings) {
      expect(
        UiCopy.translate(s, AppLanguage.hindi),
        isNot(s),
        reason: 'Missing Hindi translation: $s',
      );
      expect(
        UiCopy.translate(s, AppLanguage.nepali),
        isNot(s),
        reason: 'Missing Nepali translation: $s',
      );
    }
  });

  testWidgets('handles 2x text scale on small screens without overflow', (
    tester,
  ) async {
    final app = await openOnboarding(tester);
    addTearDown(app.dispose);

    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();

    for (var i = 0; i < onboardingPages.length; i++) {
      expect(find.text(onboardingPages[i].headline), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Page $i threw');
      if (i < onboardingPages.length - 1) {
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
      } else {
        app.completeOnboarding();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }

    expect(app.stage, StartupStage.auth);
  });

  testWidgets('renders all onboarding pages in dark mode without errors', (
    tester,
  ) async {
    final app = await openOnboarding(tester);
    addTearDown(app.dispose);
    app.setTheme(ThemeMode.dark);
    await tester.pumpAndSettle();

    for (var i = 0; i < onboardingPages.length; i++) {
      expect(find.text(onboardingPages[i].headline), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Dark page $i threw');
      if (i < onboardingPages.length - 1) {
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
      } else {
        await tester.tap(find.text('Begin your journey'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }

    expect(app.stage, StartupStage.auth);
  });
}
