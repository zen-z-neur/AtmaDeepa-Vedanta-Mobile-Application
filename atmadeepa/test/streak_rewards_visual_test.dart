import 'dart:io';
import 'dart:ui' as ui;

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/dipa_hub_screen.dart';
import 'package:atmadeepa/screens/streak_screen.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/dipti_credit_service.dart';
import 'package:atmadeepa/ui_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/backend_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;
  setUpAll(() async {
    for (final family in ['Mulish', 'GoogleSans']) {
      await (FontLoader(
        family,
      )..addFont(rootBundle.load('assets/fonts/$family-Variable.ttf'))).load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    catalog = await LocalCatalog.load();
  });
  testWidgets(
    'rewards, monthly calendar, saved milestone and accessible layout',
    (tester) async {
      tester.view.physicalSize = const Size(420, 920);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final identity = TestIdentity();
      await identity.signUp('streak@example.test', 'test-password', 'Seeker');
      final auth = AuthService(identity: identity);
      await auth.init();
      final app = AppController(catalog, auth: auth)..enterPreview();
      await app.recordDailyAppOpen();
      var day = DateTime.now();
      day = DateTime(day.year, day.month, day.day - 29);
      final seeded = DiptiCreditService(initialBalance: 0, clock: () => day);
      for (var i = 0; i < 30; i++) {
        seeded.claimDailyGift();
        if (i < 29) day = DateTime(day.year, day.month, day.day + 1);
      }
      app.dipti.loadFromJson(seeded.toJson());
      final boundaryKey = GlobalKey();
      Future<void> open(
        Widget screen, {
        bool dark = true,
        AppLanguage language = AppLanguage.english,
        double scale = 1,
      }) async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          RepaintBoundary(
            key: boundaryKey,
            child: AtmaLocaleScope(
              language: language,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                locale: language.locale,
                supportedLocales: const [
                  Locale('en'),
                  Locale('hi'),
                  Locale('ne'),
                ],
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                theme: atmaTheme(
                  dark ? Brightness.dark : Brightness.light,
                  language,
                ),
                scrollBehavior: const AtmaScrollBehavior(),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(scale)),
                  child: AtmaBackdrop(child: child!),
                ),
                home: screen,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      Future<void> capture(String name) async {
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.runAsync(() async {
          final boundary =
              boundaryKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final picture = await boundary.toImage(pixelRatio: 2);
          final data = await picture.toByteData(format: ui.ImageByteFormat.png);
          final dir = Directory('artifacts/streak_rewards')
            ..createSync(recursive: true);
          await File('${dir.path}/$name.png')
              .writeAsBytes(data!.buffer.asUint8List());
          picture.dispose();
        });
      }

      await open(DipaHubScreen(app: app));
      expect(find.text('3 questions'), findsOneWidget);
      expect(find.textContaining('15 Dipas for'), findsNothing);
      expect(find.byIcon(Icons.event_available_outlined), findsOneWidget);
      expect(find.text('📅'), findsNothing);
      expect(find.byKey(const ValueKey('streak-summary')), findsNothing);
      await capture('01_rewards_dark');
      await open(StreakScreen(app: app));
      expect(find.byType(StreakScreen), findsOneWidget);
      expect(find.text('30'), findsWidgets);
      await tester.pump(const Duration(milliseconds: 100));
      await capture('02_streak_dark');
      await tester.tap(find.byKey(const ValueKey('streak-open-calendar')));
      await tester.pumpAndSettle();
      await capture('03a_calendar_view');
      // Tap the info pill to capture the modal bottom sheet
      await tester.tap(find.byKey(const ValueKey('streak-info-rules-pill')));
      await tester.pumpAndSettle();
      await capture('03b_sadhana_rules_sheet');
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(
          ValueKey('streak-milestone-${seeded.streak.milestones.first.id}'),
        ),
        250,
        scrollable: find
            .descendant(
              of: find.byType(StreakScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await capture('03_milestones_dark');
      await open(StreakScreen(app: app));
      await tester.pumpAndSettle();
      // Scroll horizontal choice chip row to Quizzes to test hexagon badges
      final horizontalScroll = find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.right,
      );
      if (horizontalScroll.evaluate().isNotEmpty) {
        await tester.scrollUntilVisible(
          find.text('Quizzes'),
          100,
          scrollable: horizontalScroll,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Quizzes'));
        await tester.pumpAndSettle();
        await capture('08_quiz_badges_hexagons');

        await tester.scrollUntilVisible(
          find.text('Streaks'),
          100,
          scrollable: horizontalScroll,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Streaks'));
        await tester.pumpAndSettle();
        await capture('09_streak_badges_shields');
      }
      await open(DipaHubScreen(app: app), dark: false);
      await capture('04_rewards_light');
      await open(StreakScreen(app: app), dark: false);
      await capture('05_streak_light');
      await open(StreakScreen(app: app), language: AppLanguage.nepali);
      await capture('06_streak_nepali');
      tester.view.physicalSize = const Size(360, 800);
      await open(DipaHubScreen(app: app), scale: 1.6);
      await capture('07_rewards_large_text');
      await tester.pumpWidget(const SizedBox.shrink());
      seeded.dispose();
      app.dispose();
      auth.dispose();
    },
  );
}
