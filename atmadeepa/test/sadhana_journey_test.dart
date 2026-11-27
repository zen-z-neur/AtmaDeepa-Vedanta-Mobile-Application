import 'dart:io';
import 'dart:ui' as ui;

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/sadhana_screen.dart';
import 'package:atmadeepa/screens/guided_sadhana_screen.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/cloud_sync_service.dart';
import 'package:atmadeepa/services/sadhana_journey.dart';
import 'package:atmadeepa/services/sadhana_practices_data.dart';
import 'package:atmadeepa/widgets/home_sadhana_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/backend_fakes.dart';
import 'helpers/sadhana_fake.dart';
import 'helpers/sadhana_audio_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;
  setUpAll(() async {
    catalog = await LocalCatalog.load();
    for (final name in ['Mulish', 'GoogleSans', 'NotoSerifDevanagari']) {
      await (FontLoader(
        name,
      )..addFont(rootBundle.load('assets/fonts/$name-Variable.ttf'))).load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  AppController createApp({bool guest = false}) {
    final repository = TestSadhanaExperienceRepository();
    final app = AppController(
      catalog,
      auth: guest ? AuthService(identity: TestIdentity()) : signedInTestAuth(),
      syncService: CloudSyncService(store: TestStore()),
      sadhanaExperienceRepository: repository,
    )..enterPreview();
    addTearDown(() async {
      app.dispose();
      await repository.close();
    });
    return app;
  }

  void viewport(WidgetTester tester, {Size size = const Size(390, 844)}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Widget host(AppController app, {double scale = 1}) => ListenableBuilder(
    listenable: app,
    builder: (_, _) => AtmaLocaleScope(
      language: app.uiLanguage,
      child: MaterialApp(
        theme: atmaTheme(Brightness.light, app.uiLanguage),
        darkTheme: atmaTheme(Brightness.dark, app.uiLanguage),
        themeMode: app.themeMode,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: true,
            textScaler: TextScaler.linear(scale),
          ),
          child: RepaintBoundary(
            key: const ValueKey('journey-capture'),
            child: ColoredBox(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AtmaColors.canvasDark
                  : AtmaColors.canvasLight,
              child: child!,
            ),
          ),
        ),
        home: switch (app.route.destination) {
          Destination.home => Scaffold(
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: HomeSadhanaSection(
                  app: app,
                  practice: SadhanaJourney.todayPractice(app),
                  isRandom: false,
                  onShuffle: () {},
                  onResetToToday: () {},
                ),
              ),
            ),
          ),
          Destination.sadhanaGuided => GuidedSadhanaScreen(
            app: app,
            practiceId: app.route.id!,
            audio: RecordingSadhanaAudio(),
            soundStore: MemorySadhanaSoundStore(),
          ),
          _ => SadhanaScreen(app: app, initialPracticeId: app.route.id),
        },
      ),
    ),
  );
  Future<void> tap(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey(key));
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  test('familiar invitation uses valid local history and does not expose guest history', () {
    final app = createApp();
    expect(SadhanaJourney.familiarPractice(app), isNull);
    app.sadhanaPracticeCounts.addAll({
      'missing_practice': 100,
      'one_quiet_interval': 2,
      'ordinary_offering': 1,
    });
    app.sadhanaLastPracticedDay.addAll({
      'missing_practice': '2999-01-01',
      'one_quiet_interval': '2026-01-01',
      'ordinary_offering': '2026-02-01',
    });
    expect(SadhanaJourney.familiarPractice(app)!.id, 'ordinary_offering');
    expect(SadhanaJourney.familiarPractice(app, todayOnly: true), isNull);
    app.recordSadhanaCompleted('one_quiet_interval');
    expect(SadhanaJourney.todayPractice(app).id, 'one_quiet_interval');
    final guest = createApp(guest: true);
    guest.sadhanaPracticeCounts['one_quiet_interval'] = 2;
    expect(SadhanaJourney.familiarPractice(guest), isNull);
  });

  testWidgets(
    'plain-language paths open the intended introduction with a visible Start action',
    (tester) async {
      viewport(tester);
      final app = createApp();
      for (final id in [
        'one_quiet_interval',
        'drik_drishya',
        'ordinary_offering',
      ]) {
        app.go(Destination.sadhana);
        await tester.pumpWidget(host(app));
        await tester.pumpAndSettle();
        await tap(tester, 'sadhana-help-choose');
        await tap(tester, 'sadhana-path-$id');
        expect(app.route.id, id);
        expect(
          find.byKey(const ValueKey('sadhana-start-guided-btn')).hitTestable(),
          findsOneWidget,
        );
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -700));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('sadhana-start-guided-btn')).hitTestable(),
          findsOneWidget,
        );
      }
      await close(tester);
    },
  );

  testWidgets(
    'time and search filters combine, and empty results can reset both',
    (tester) async {
      viewport(tester);
      final app = createApp()..go(Destination.sadhana);
      await tester.pumpWidget(host(app));
      await tester.pumpAndSettle();
      await tap(tester, 'sadhana-time-filter');
      await tap(tester, 'sadhana-time-short');
      final count = SadhanaPracticesData.all
          .where(SadhanaTimeFilter.short.includes)
          .length;
      expect(find.text('$count practices'), findsOneWidget);
      await tap(tester, 'sadhana-search-toggle');
      await tester.enterText(
        find.byKey(const ValueKey('sadhana-search-input')),
        'no-such-practice',
      );
      await tester.pumpAndSettle();
      await tap(tester, 'sadhana-clear-filters');
      expect(find.text('35 practices'), findsOneWidget);
      expect(find.text('Any length'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await close(tester);
    },
  );

  testWidgets(
    'returning from completion carries the action into Home without losing history',
    (tester) async {
      viewport(tester);
      final app = createApp()
        ..go(Destination.sadhanaGuided, id: 'ordinary_offering');
      await tester.pumpWidget(host(app));
      await tester.pumpAndSettle();
      await tap(tester, 'sadhana-preparation-ready');
      for (var i = 0; i < 5; i++) {
        await tap(tester, 'sadhana-guided-next-btn');
      }
      expect(find.text(SadhanaCategory.karma.carryIntoDay), findsOneWidget);
      await tap(tester, 'sadhana-complete-btn');
      expect(app.sadhanaCountFor('ordinary_offering'), 1);
      expect(
        find.byKey(const ValueKey('sadhana-return-day-btn')),
        findsNothing,
      );
      final submitFinder = find.byKey(
        const ValueKey('sadhana-closing-submit-experience-btn'),
      );
      expect(submitFinder, findsOneWidget);
      final submitFilled = find.descendant(
        of: submitFinder,
        matching: find.byType(FilledButton),
      );
      expect(tester.widget<FilledButton>(submitFilled).onPressed, isNull);
      await tester.enterText(
        find.byKey(const ValueKey('sadhana-closing-experience-input')),
        'Carrying quiet mindfulness into simple tasks.',
      );
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(submitFilled).onPressed, isNotNull);
      await tap(tester, 'sadhana-closing-submit-experience-btn');
      expect(find.text('Experience shared.'), findsWidgets);
      await tap(tester, 'sadhana-return-intro-btn');
      expect(app.route.destination, Destination.home);
      expect(app.back(), isFalse);
      expect(find.text(SadhanaCategory.karma.carryIntoDay), findsOneWidget);
      expect(find.text('Revisit this practice'), findsOneWidget);
      await tap(tester, 'home-practice-begin-btn');
      expect(app.route.id, 'ordinary_offering');
      expect(app.sadhanaCountFor('ordinary_offering'), 1);
      await close(tester);
    },
  );

  testWidgets(
    'the library remembers search and duration after reading a practice',
    (tester) async {
      viewport(tester);
      final app = createApp()..go(Destination.sadhana);
      await tester.pumpWidget(host(app));
      await tester.pumpAndSettle();
      await tap(tester, 'sadhana-time-filter');
      await tap(tester, 'sadhana-time-short');
      await tap(tester, 'sadhana-search-toggle');
      await tester.enterText(
        find.byKey(const ValueKey('sadhana-search-input')),
        'ordinary offering',
      );
      await tester.pumpAndSettle();
      await tap(tester, 'sadhana-tile-ordinary_offering');
      expect(app.route.id, 'ordinary_offering');
      app.back();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('sadhana-search-input')),
            )
            .controller!
            .text,
        'ordinary offering',
      );
      expect(find.text('Up to 5 min'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('sadhana-tile-ordinary_offering')),
        findsOneWidget,
      );
      await close(tester);
    },
  );

  testWidgets(
    'new entrances and path picker work at 200% in all locales and themes',
    (tester) async {
      viewport(tester, size: const Size(360, 780));
      final app = createApp();
      for (final language in AppLanguage.values) {
        for (final theme in [ThemeMode.light, ThemeMode.dark]) {
          app.uiLanguage = language;
          app.setTheme(theme);
          app.home();
          await tester.pumpWidget(host(app, scale: 2));
          await tester.pumpAndSettle();
          final homeCard = find.byKey(
            const ValueKey('home-daily-practice-card'),
          );
          expect(
            Theme.of(tester.element(homeCard)).brightness,
            theme == ThemeMode.dark ? Brightness.dark : Brightness.light,
          );
          expect(
            tester.takeException(),
            isNull,
            reason: '$language $theme Home',
          );
          await tap(tester, 'home-practice-explore-btn');
          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('sadhana-time-filter')),
            240,
            scrollable: find
                .descendant(
                  of: find.byKey(
                    const PageStorageKey('sadhana-library-scroll'),
                  ),
                  matching: find.byWidgetPredicate(
                    (widget) =>
                        widget is Scrollable &&
                        widget.axisDirection == AxisDirection.down,
                  ),
                )
                .first,
          );
          await tap(tester, 'sadhana-time-filter');
          expect(
            tester.takeException(),
            isNull,
            reason: '$language $theme duration menu',
          );
          await tap(tester, 'sadhana-time-short');
          await tap(tester, 'sadhana-help-choose');
          expect(
            tester.takeException(),
            isNull,
            reason: '$language $theme chooser',
          );
          await tap(tester, 'sadhana-path-ordinary_offering');
          expect(
            tester.takeException(),
            isNull,
            reason: '$language $theme introduction',
          );
          expect(
            find
                .byKey(const ValueKey('sadhana-start-guided-btn'))
                .hitTestable(),
            findsOneWidget,
          );
          await close(tester);
        }
      }
    },
  );

  if (const bool.fromEnvironment('SADHANA_CAPTURE')) {
    testWidgets('capture the full Sadhana entrance and return journey', (
      tester,
    ) async {
      viewport(tester);
      final app = createApp();
      Future<void> capture(String name) async {
        await tester.pumpAndSettle();
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('journey-capture')),
        );
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          File('artifacts/sadhana_sanctuary/$name.png')
              .writeAsBytesSync(data!.buffer.asUint8List());
          image.dispose();
        });
      }

      for (final theme in [ThemeMode.dark, ThemeMode.light]) {
        app.setTheme(theme);
        app.home();
        app.sadhanaPracticeCounts.clear();
        app.sadhanaLastPracticedDay.clear();
        await tester.pumpWidget(host(app));
        await capture('${theme.name}_home_invitation');
        await tap(tester, 'home-practice-explore-btn');
        await capture('${theme.name}_practice_library');
        await tap(tester, 'sadhana-help-choose');
        await capture('${theme.name}_choose_path');
        await tap(tester, 'sadhana-path-ordinary_offering');
        await capture('${theme.name}_practice_intro');
        app.recordSadhanaCompleted('ordinary_offering');
        app.home();
        await capture('${theme.name}_home_carry');
        await close(tester);
      }
    });
  }
}
