import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/ui_components.dart';
import 'package:atmadeepa/screens/streak_screen.dart';
import 'package:atmadeepa/screens/explore_screen.dart';
import 'package:atmadeepa/screens/inner_state_guidance_screen.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/cloud_sync_service.dart';
import 'package:atmadeepa/services/connectivity_service.dart';

import 'helpers/backend_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;
  setUpAll(() async {
    catalog = await LocalCatalog.load();
    for (final name in ['Inter', 'Mulish', 'GoogleSans', 'NotoSansDevanagari']) {
      await (FontLoader(
        name,
      )..addFont(rootBundle.load('assets/fonts/$name-Variable.ttf'))).load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  AppController create({bool guest = false, bool online = true}) =>
      AppController(
        catalog,
        auth: guest
            ? AuthService(identity: TestIdentity())
            : signedInTestAuth(),
        syncService: CloudSyncService(store: TestStore()),
        connectivity: ConnectivityService(initialOnline: online),
      )..enterPreview();
  void viewport(WidgetTester tester, [double width = 390]) {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Widget host(
    AppController app, {
    Brightness brightness = Brightness.dark,
    AppLanguage language = AppLanguage.english,
    double scale = 1,
  }) => AtmaLocaleScope(
    language: language,
    child: MaterialApp(
      theme: atmaTheme(brightness, language),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: RepaintBoundary(
          key: const ValueKey('capture'),
          child: ColoredBox(
            color: brightness == Brightness.dark
                ? AtmaColors.canvasDark
                : AtmaColors.canvasLight,
            child: child!,
          ),
        ),
      ),
      home: ExploreScreen(app: app),
    ),
  );
  Future<void> reveal(WidgetTester tester, String id) async {
    final vertical = find
        .byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        )
        .first;
    tester.state<ScrollableState>(vertical).position.jumpTo(0);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(ValueKey('explore-$id')),
      300,
      scrollable: vertical,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Home streak button stays in the shell and Back returns Home', (
    tester,
  ) async {
    viewport(tester);
    final app = create();
    addTearDown(app.dispose);
    await tester.pumpWidget(AtmadipaApp(controller: app));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('streak-balance-pill')));
    await tester.pumpAndSettle();
    expect(app.route.destination, Destination.streak);
    final shellContext = tester.element(find.byType(ApplicationShell));
    expect(Navigator.of(shellContext).canPop(), isFalse);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('streak-open-calendar')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final calendar = find.byWidgetPredicate(
      (widget) => widget is StreakScreen && widget.calendar,
    );
    final calendarContext = tester.element(calendar);
    expect(ModalRoute.of(calendarContext), isA<AtmaPageRoute<void>>());
    // The pushed page paints its own background even before its fade finishes.
    expect(
      find.ancestor(of: calendar, matching: find.byType(AtmaBackdrop)),
      findsNWidgets(2),
    );
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    Navigator.of(calendarContext).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(app.route.destination, Destination.streak);

    await tester.tap(find.byType(BackButton).first);
    await tester.pumpAndSettle();
    expect(app.route.destination, Destination.home);
    expect(find.byKey(const PageStorageKey('home-scroll')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Home entry opens directory and Back restores Home position', (
    tester,
  ) async {
    viewport(tester);
    final app = create();
    addTearDown(app.dispose);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('home-preview'),
        child: AtmadipaApp(controller: app),
      ),
    );
    await tester.pumpAndSettle();
    final scroll = find
        .descendant(
          of: find.byKey(const PageStorageKey('home-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('home-open-explore')),
      350,
      scrollable: scroll,
    );
    await tester.pumpAndSettle();
    final offset = tester.state<ScrollableState>(scroll).position.pixels;
    if (const bool.fromEnvironment('CAPTURE_EXPLORE')) {
      await tester.runAsync(() async {
        final image = await tester
            .renderObject<RenderRepaintBoundary>(
              find.byKey(const ValueKey('home-preview')),
            )
            .toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        await File('artifacts/explore_review/home_directory_entry.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
      });
    }
    await tester.tap(find.byKey(const ValueKey('home-open-explore')));
    await tester.pumpAndSettle();
    expect(app.route.destination, Destination.explore);
    expect(find.byType(ExploreScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(app.route.destination, Destination.home);
    expect(
      tester.state<ScrollableState>(scroll).position.pixels,
      closeTo(offset, 1),
    );
    await tester.pump(const Duration(seconds: 1));
  });
  testWidgets('all 18 directory entries open the intended feature', (
    tester,
  ) async {
    viewport(tester);
    final app = create();
    addTearDown(app.dispose);
    await tester.pumpWidget(host(app));
    await tester.pumpAndSettle();
    final routes = {
      'library': Destination.darshanam,
      'reader': Destination.reader,
      'search': Destination.search,
      'vocabulary': Destination.dictionary,
      'concepts': Destination.concepts,
      'sadhana': Destination.sadhana,
      'quiz': Destination.dailyQuiz,
      'sankalpa': Destination.sankalpa,
      'acharya': Destination.acharya,
      'sangha': Destination.sangha,
      'experiences': Destination.sadhanaExperiences,
      'saved': Destination.saved,
      'milestones': Destination.streak,
      'dipa': Destination.dipaHub,
      'profile': Destination.profile,
      'notifications': Destination.profile,
      'settings': Destination.profile,
    };
    for (final entry in routes.entries) {
      await reveal(tester, entry.key);
      await tester.tap(find.byKey(ValueKey('explore-${entry.key}')));
      await tester.pumpAndSettle();
      expect(app.route.destination, entry.value, reason: entry.key);
      if (entry.key == 'notifications') expect(app.route.id, 'notifications');
      if (entry.key == 'settings') expect(app.route.id, 'all_settings');
    }
    await reveal(tester, 'inner-state');
    await tester.tap(find.byKey(const ValueKey('explore-inner-state')));
    await tester.pumpAndSettle();
    expect(find.byType(InnerStateGuidanceScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 1));
  });
  testWidgets('search filters and recovers from an empty result', (
    tester,
  ) async {
    viewport(tester);
    final app = create();
    addTearDown(app.dispose);
    await tester.pumpWidget(host(app));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('explore-feature-search')),
      'quiz',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('explore-quiz')), findsOneWidget);
    expect(find.byKey(const ValueKey('explore-library')), findsNothing);
    await tester.enterText(
      find.byKey(const ValueKey('explore-feature-search')),
      'zzzz',
    );
    await tester.pumpAndSettle();
    expect(find.text('No features found'), findsOneWidget);
    await tester.tap(find.text('Show all features'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('explore-library')), findsOneWidget);
  });
  testWidgets('guest feature stays visible and explains access', (
    tester,
  ) async {
    viewport(tester);
    final app = create(guest: true);
    addTearDown(app.dispose);
    await tester.pumpWidget(host(app));
    await tester.pumpAndSettle();
    await reveal(tester, 'quiz');
    await tester.tap(find.byKey(const ValueKey('explore-quiz')));
    await tester.pumpAndSettle();
    expect(app.route.destination, Destination.home);
    expect(find.text('Stay Here'), findsOneWidget);
  });
  for (final language in AppLanguage.values) {
    for (final brightness in Brightness.values) {
      testWidgets(
        'directory ${language.name} ${brightness.name} with large text',
        (tester) async {
          viewport(tester);
          final app = create();
          addTearDown(app.dispose);
          await tester.pumpWidget(
            host(app, language: language, brightness: brightness),
          );
          await tester.pumpAndSettle();
          if (const bool.fromEnvironment('CAPTURE_EXPLORE')) {
            await tester.runAsync(() async {
              final image = await tester
                  .renderObject<RenderRepaintBoundary>(
                    find.byKey(const ValueKey('capture')),
                  )
                  .toImage(pixelRatio: 2);
              final bytes = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              image.dispose();
              await File(
                'artifacts/explore_review/directory_${language.code}_${brightness.name}.png',
              ).writeAsBytes(bytes!.buffer.asUint8List());
            });
          }
          tester.view.physicalSize = const Size(320, 844);
          await tester.pumpWidget(
            host(app, language: language, brightness: brightness, scale: 2),
          );
          await tester.pumpAndSettle();
          for (final id in [
            'concepts',
            'sankalpa',
            'experiences',
            'settings',
          ]) {
            await reveal(tester, id);
            expect(tester.takeException(), isNull);
          }
        },
      );
    }
  }
}
