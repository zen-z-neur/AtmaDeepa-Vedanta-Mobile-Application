import 'dart:io';
import 'dart:ui' as ui;

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/sadhana_localizations.dart';
import 'package:atmadeepa/screens/guided_sadhana_screen.dart';
import 'package:atmadeepa/screens/sadhana_screen.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/cloud_sync_service.dart';
import 'package:atmadeepa/services/sadhana_practices_data.dart';
import 'package:atmadeepa/services/sadhana_music.dart';
import 'package:atmadeepa/widgets/access_notice.dart';
import 'package:atmadeepa/widgets/sadhana_atmosphere.dart';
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
  late RecordingSadhanaAudio sound;
  late DateTime now;
  late MemorySadhanaSoundStore soundStore;
  setUpAll(() async {
    catalog = await LocalCatalog.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    for (final name in [
      'Inter',
      'Mulish',
      'GoogleSans',
      'NotoSansDevanagari',
      'NotoSerifDevanagari',
    ]) {
      await (FontLoader(
        name,
      )..addFont(rootBundle.load('assets/fonts/$name-Variable.ttf'))).load();
    }
  });
  setUp(() {
    sound = RecordingSadhanaAudio();
    now = DateTime(2026);
    soundStore = MemorySadhanaSoundStore();
  });

  Future<AppController> createApp({bool guest = false}) async {
    final auth = AuthService(identity: TestIdentity());
    if (!guest) {
      await auth.signUp(
        email: 'seeker@vedanta.org',
        password: 'password123',
        displayName: 'Ananya',
      );
    }
    final repo = TestSadhanaExperienceRepository();
    final app = AppController(
      catalog,
      auth: auth,
      syncService: CloudSyncService(store: TestStore()),
      sadhanaExperienceRepository: repo,
    )..enterPreview();
    if (!guest) app.completeAuth(auth.currentUser!);
    addTearDown(() async {
      app.dispose();
      await repo.close();
    });
    return app;
  }

  Widget host(AppController app, {double scale = 1, bool motion = false}) =>
      ListenableBuilder(
        listenable: app,
        builder: (context, _) => AtmaLocaleScope(
          language: app.uiLanguage,
          child: MaterialApp(
            theme: atmaTheme(Brightness.light, app.uiLanguage),
            darkTheme: atmaTheme(Brightness.dark, app.uiLanguage),
            themeMode: app.themeMode,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(scale),
                disableAnimations: !motion,
              ),
              child: RepaintBoundary(
                key: const ValueKey('capture'),
                child: child!,
              ),
            ),
            home: app.route.destination == Destination.sadhanaGuided
                ? GuidedSadhanaScreen(
                    app: app,
                    practiceId: app.route.id!,
                    audio: sound,
                    soundStore: soundStore,
                    now: () => now,
                  )
                : SadhanaScreen(app: app, initialPracticeId: app.route.id),
          ),
        ),
      );

  void viewport(WidgetTester tester, [Size size = const Size(412, 915)]) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> next(WidgetTester tester) async {
    if (find
        .byKey(const ValueKey('sadhana-preparation-ready'))
        .evaluate()
        .isNotEmpty) {
      await tester.tap(find.byKey(const ValueKey('sadhana-preparation-ready')));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const ValueKey('sadhana-guided-next-btn')));
    await tester.pumpAndSettle();
  }

  Future<void> disposeScreen(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  test('35 distinct practices, seven per category, complete localizations and catalog anchors', () {
    const pool = SadhanaPracticesData.all;
    expect(pool.length, 35);
    expect(pool.map((p) => p.id).toSet().length, pool.length);
    for (final category in SadhanaCategory.values) {
      expect(pool.where((p) => p.category == category).length, 7);
    }
    for (final p in pool) {
      expect(catalog.findPassage(p.sourceVerseId), isNotNull, reason: p.id);
      expect(p.steps.length, 4);
      for (final lang in AppLanguage.values) {
        for (final copy in [
          p.titleFor(lang),
          p.essenceFor(lang),
          p.sourceInsightFor(lang),
          p.inquiryQuestionFor(lang),
          p.experiencePromptFor(lang),
          for (final step in p.steps) ...[
            step.titleFor(lang),
            step.instructionFor(lang),
            step.inquiryFor(lang),
          ],
        ]) {
          expect(copy.trim(), isNotEmpty);
          if (lang == AppLanguage.english) {
            expect(RegExp(r'[\u0900-\u097F]').hasMatch(copy), isFalse);
          }
        }
      }
    }
    for (final key in sadhanaCopy.keys) {
      for (final lang in [AppLanguage.hindi, AppLanguage.nepali]) {
        expect(UiCopy.translate(key, lang), isNot(key), reason: key);
      }
    }
  });

  testWidgets(
    'directory, search, introduction, meaningful guidance, completion once, return',
    (tester) async {
      viewport(tester);
      final app = await createApp();
      app.go(Destination.sadhana);
      await tester.pumpWidget(host(app));
      await tester.pumpAndSettle();
      expect(find.text('35 practices'), findsOneWidget);
      await tester.tap(find.text('Self-Inquiry'));
      await tester.pumpAndSettle();
      expect(find.text('7 practices'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sadhana-search-toggle')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('sadhana-search-input')),
        'Adhyāropa',
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('sadhana-tile-adhyaropa_apavada')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SelectableText), findsNothing);
      await tester.ensureVisible(
        find.byKey(const ValueKey('sadhana-start-guided-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('sadhana-start-guided-btn')));
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.sadhanaGuided);
      expect(find.byKey(const ValueKey('sadhana-preparation')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('sadhana-posture-illustration')),
        findsOneWidget,
      );
      expect(find.byType(SadhanaSphere), findsNothing);
      expect(sound.events, isNot(contains('music:true')));
      expect(sound.preloadCount, greaterThan(0));
      await tester.tap(find.byKey(const ValueKey('sadhana-preparation-ready')));
      await tester.pumpAndSettle();
      final practice = SadhanaPracticesData.findById('adhyaropa_apavada')!;
      expect(find.text(practice.steps.first.inquiryEn), findsOneWidget);
      expect(find.byType(PageView), findsNothing);
      expect(find.byType(Slider), findsNothing);
      expect(sound.events, contains('music:true'));
      expect(sound.lastSlowFade, isTrue);
      for (var i = 0; i < 5; i++) {
        await next(tester);
      }
      await tester.tap(find.byKey(const ValueKey('sadhana-complete-btn')));
      await tester.pumpAndSettle();
      expect(app.sadhanaCountFor(practice.id), 1);
      expect(find.byKey(const ValueKey('sadhana-complete-btn')), findsNothing);
      expect(
        find.byKey(const ValueKey('sadhana-return-day-btn')),
        findsNothing,
      );
      final submitBtn = find.byKey(
        const ValueKey('sadhana-closing-submit-experience-btn'),
      );
      final submitFilled = find.descendant(
        of: submitBtn,
        matching: find.byType(FilledButton),
      );
      expect(tester.widget<FilledButton>(submitFilled).onPressed, isNull);
      await tester.enterText(
        find.byKey(const ValueKey('sadhana-closing-experience-input')),
        'A quiet awareness remained steady after sitting.',
      );
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(submitFilled).onPressed, isNotNull);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();
      expect(find.text('Experience shared.'), findsWidgets);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sadhana-return-intro-btn')));
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.sadhana);
      expect(app.route.id, practice.id);
      expect(sound.closed, isTrue);
      await disposeScreen(tester);
    },
  );

  testWidgets(
    'bell, timer, pause/resume, background interruption, finish, reset and exit',
    (tester) async {
      viewport(tester);
      final app = await createApp();
      app.go(Destination.sadhanaGuided, id: 'ordinary_offering');
      await tester.pumpWidget(host(app));
      await tester.pumpAndSettle();
      for (var i = 0; i < 4; i++) {
        await next(tester);
      }
      final toggle = find.byKey(const ValueKey('sadhana-timer-toggle'));
      await tester.tap(toggle);
      await tester.pump();
      expect(sound.events.where((e) => e == 'bell'), isEmpty);
      expect(find.text('05'), findsOneWidget);
      now = now.add(const Duration(seconds: 4));
      await tester.pump(const Duration(seconds: 1));
      expect(sound.events.where((e) => e == 'bell'), isEmpty);
      expect(find.text('01'), findsOneWidget);
      now = now.add(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 100));
      expect(sound.events.where((e) => e == 'bell').length, 1);
      expect(find.text('03:00'), findsOneWidget);
      now = now.add(const Duration(seconds: 17));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('02:43'), findsOneWidget);
      await tester.tap(toggle);
      await tester.pump();
      now = now.add(const Duration(minutes: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('02:43'), findsOneWidget);
      await tester.tap(toggle);
      await tester.pump();
      expect(sound.events.where((e) => e == 'bell').length, 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(sound.events.last, 'pause');
      now = now.add(const Duration(minutes: 5));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('02:43'), findsOneWidget);
      await tester.tap(toggle);
      await tester.pump();
      now = now.add(const Duration(minutes: 3));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('00:00'), findsOneWidget);
      expect(sound.events.where((e) => e == 'bell').length, 2);
      expect(app.sadhanaCountFor('ordinary_offering'), 0);
      await tester.pump(const Duration(seconds: 5));
      expect(sound.events.where((e) => e == 'bell').length, 2);
      await tester.tap(find.byKey(const ValueKey('sadhana-timer-reset')));
      await tester.pump();
      expect(find.text('03:00'), findsOneWidget);
      await disposeScreen(tester);
      expect(sound.closed, isTrue);
    },
  );

  testWidgets(
    'music and bells can be disabled independently; audio failure stays usable',
    (tester) async {
      viewport(tester);
      final app = await createApp();
      app.go(Destination.sadhanaGuided, id: 'ordinary_offering');
      await tester.pumpWidget(host(app));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sadhana-sound-settings')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('sadhana-music-silence')),
      );
      await tester.tap(find.byKey(const ValueKey('sadhana-music-silence')));
      await tester.pumpAndSettle();
      expect(sound.events.last, 'music:false');
      await tester.ensureVisible(
        find.byKey(const ValueKey('sadhana-bell-switch')),
      );
      await tester.tap(find.byKey(const ValueKey('sadhana-bell-switch')));
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(SwitchListTile).first)).pop();
      await tester.pumpAndSettle();
      for (var i = 0; i < 4; i++) {
        await next(tester);
      }
      await tester.tap(find.byKey(const ValueKey('sadhana-timer-toggle')));
      await tester.pump();
      now = now.add(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 1));
      expect(sound.events, isNot(contains('bell')));
      expect(sound.events.last, 'music:false');
      sound.fail();
      await tester.pump();
      expect(
        find.text('Sound is unavailable. You can continue in silence.'),
        findsOneWidget,
      );
      await disposeScreen(tester);
    },
  );

  testWidgets('guest cannot start audio or a sitting', (tester) async {
    final app = await createApp(guest: true);
    app.go(Destination.sadhanaGuided, id: 'drik_drishya');
    await tester.pumpWidget(host(app));
    await tester.pumpAndSettle();
    expect(find.byType(FeatureUnavailableScaffold), findsOneWidget);
    expect(sound.events, isEmpty);
    await disposeScreen(tester);
  });

  testWidgets(
    'music choices, silence and bell preference persist between sittings',
    (tester) async {
      viewport(tester);
      final app = await createApp();
      app.go(Destination.sadhanaGuided, id: 'ordinary_offering');
      await tester.pumpWidget(host(app));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sadhana-sound-settings')));
      await tester.pumpAndSettle();
      for (final track in SadhanaMusicTrack.values) {
        final row = find.byKey(ValueKey('sadhana-music-${track.id}'));
        await tester.ensureVisible(row);
        await tester.tap(row);
        await tester.pumpAndSettle();
        expect(soundStore.value.track, track);
        expect(soundStore.value.music, isTrue);
      }
      await tester.ensureVisible(
        find.byKey(const ValueKey('sadhana-music-silence')),
      );
      await tester.tap(find.byKey(const ValueKey('sadhana-music-silence')));
      await tester.ensureVisible(
        find.byKey(const ValueKey('sadhana-bell-switch')),
      );
      await tester.tap(find.byKey(const ValueKey('sadhana-bell-switch')));
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(SwitchListTile).first)).pop();
      await tester.pumpAndSettle();
      await disposeScreen(tester);
      sound = RecordingSadhanaAudio();
      await tester.pumpWidget(host(app));
      await tester.pumpAndSettle();
      expect(
        sound.events,
        contains('track:${SadhanaMusicTrack.values.last.id}'),
      );
      expect(sound.events, contains('music:false'));
      expect(soundStore.value.bells, isFalse);
      await disposeScreen(tester);
    },
  );

  testWidgets(
    'preparation can be cancelled or interrupted without a late bell',
    (tester) async {
      viewport(tester);
      final app = await createApp();
      app.go(Destination.sadhanaGuided, id: 'ordinary_offering');
      await tester.pumpWidget(host(app));
      await tester.pumpAndSettle();
      for (var i = 0; i < 4; i++) {
        await next(tester);
      }
      final toggle = find.byKey(const ValueKey('sadhana-timer-toggle'));
      await tester.tap(toggle);
      await tester.pump();
      now = now.add(const Duration(seconds: 3));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(toggle);
      await tester.pump();
      now = now.add(const Duration(seconds: 10));
      await tester.pump(const Duration(seconds: 1));
      expect(sound.events, isNot(contains('bell')));
      expect(find.text('03:00'), findsOneWidget);
      await tester.tap(toggle);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = now.add(const Duration(seconds: 10));
      await tester.pump(const Duration(seconds: 1));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(sound.events, isNot(contains('bell')));
      expect(find.text('03:00'), findsOneWidget);
      await tester.tap(toggle);
      await tester.pump();
      now = now.add(const Duration(seconds: 5));
      await tester.pump(const Duration(milliseconds: 100));
      expect(sound.events.where((e) => e == 'bell').length, 1);
      await disposeScreen(tester);
    },
  );

  testWidgets('sphere visibly changes color across the animation', (
    tester,
  ) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: RepaintBoundary(key: key, child: const SadhanaSphere()),
        ),
      ),
    );
    await tester.pump();
    Future<List<int>> pixels() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      return (await tester.runAsync(() async {
        final image = await boundary.toImage();
        final bytes = await image.toByteData();
        final copy = List<int>.of(bytes!.buffer.asUint8List());
        image.dispose();
        return copy;
      }))!;
    }

    final before = await pixels();
    await tester.pump(const Duration(seconds: 7));
    final after = await pixels();
    var changed = 0;
    for (var i = 0; i < before.length; i++) {
      if ((before[i] - after[i]).abs() > 15) changed++;
    }
    expect(changed, greaterThan(before.length * .05));
    await disposeScreen(tester);
  });

  testWidgets(
    'all Sadhana surfaces share the unified dark sanctuary across Light & Dark themes and sitting controls stay centered',
    (tester) async {
      viewport(tester);
      final app = await createApp();
      app.setTheme(ThemeMode.light);
      app.go(Destination.sadhana, id: 'ordinary_offering');
      await tester.pumpWidget(host(app));
      final intro = find.byKey(const ValueKey('sadhana-start-guided-btn'));
      expect(Theme.of(tester.element(intro)).brightness, Brightness.dark);
      await tester.tap(intro);
      await tester.pumpAndSettle();
      expect(
        Theme.of(
          tester.element(
            find.byKey(const ValueKey('sadhana-preparation-ready')),
          ),
        ).brightness,
        Brightness.dark,
      );
      expect(sound.events, isNot(contains('music:true')));
      for (var i = 0; i < 4; i++) {
        await next(tester);
      }
      final toggle = find.byKey(const ValueKey('sadhana-timer-toggle'));
      final reset = find.byKey(const ValueKey('sadhana-timer-reset'));
      final previous = find.byTooltip('Previous step');
      final finish = find.byKey(const ValueKey('sadhana-guided-next-btn'));
      expect(Theme.of(tester.element(toggle)).brightness, Brightness.dark);
      await tester.tap(toggle);
      await tester.pump();
      expect(Theme.of(tester.element(toggle)).brightness, Brightness.dark);
      expect(
        Theme.of(tester.element(find.byType(SadhanaSphere))).brightness,
        Brightness.dark,
      );
      final center = tester.getCenter(toggle).dx;
      expect(tester.getCenter(finish).dx, closeTo(center, .1));
      expect(
        tester.getCenter(find.byKey(const ValueKey('sadhana-clock'))).dx,
        closeTo(center, .1),
      );
      expect(
        tester.getCenter(previous).dx + tester.getCenter(reset).dx,
        closeTo(2 * center, .1),
      );
      expect(find.text('05'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sadhana-sound-settings')));
      await tester.pumpAndSettle();
      expect(
        Theme.of(
          tester.element(
            find.byKey(
              ValueKey('sadhana-music-${SadhanaMusicTrack.defaultTrack.id}'),
            ),
          ),
        ).brightness,
        Brightness.dark,
      );
      await disposeScreen(tester);
    },
  );

  testWidgets('reading steps animate in only when motion is enabled', (
    tester,
  ) async {
    viewport(tester);
    final app = await createApp();
    app.go(Destination.sadhanaGuided, id: 'ordinary_offering');
    await tester.pumpWidget(host(app, motion: true));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sadhana-preparation-ready')));
    await tester.pump();
    final entrance = find.ancestor(
      of: find.byKey(const ValueKey('sadhana-guided-step-0')),
      matching: find.byType(Opacity),
    );
    await tester.pump(const Duration(milliseconds: 90));
    expect(
      tester.widget<Opacity>(entrance.first).opacity,
      inExclusiveRange(0, 1),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<Opacity>(entrance.first).opacity, 1);
    await tester.pumpWidget(host(app));
    await tester.pumpAndSettle();
    expect(entrance, findsNothing);
    await disposeScreen(tester);
  });

  testWidgets('sphere motion stops for reduced motion and inactive sessions', (
    tester,
  ) async {
    Widget sphere({bool reduced = false, bool active = true}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: SadhanaSphere(active: active),
      ),
    );
    await tester.pumpWidget(sphere());
    await tester.pump(const Duration(seconds: 9));
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await tester.pumpWidget(sphere(reduced: true));
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pumpWidget(sphere());
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await tester.pumpWidget(sphere(active: false));
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
    await disposeScreen(tester);
  });

  testWidgets('all stages in EN/HI/NE, both themes, 200% text at 360x780', (
    tester,
  ) async {
    viewport(tester, const Size(360, 780));
    final app = await createApp();
    for (final lang in AppLanguage.values) {
      for (final theme in [ThemeMode.light, ThemeMode.dark]) {
        app.uiLanguage = lang;
        app.setTheme(theme);
        for (final route in [
          const AppRoute(Destination.sadhana),
          const AppRoute(Destination.sadhana, id: 'sadhana_chatushtaya'),
          const AppRoute(Destination.sadhanaGuided, id: 'sadhana_chatushtaya'),
        ]) {
          sound = RecordingSadhanaAudio();
          app.go(route.destination, id: route.id);
          await tester.pumpWidget(host(app, scale: 2));
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: '$lang $theme ${route.destination}',
          );
          if (route.destination == Destination.sadhanaGuided) {
            expect(find.byType(SadhanaSphere), findsNothing);
            await tester.tap(
              find.byKey(const ValueKey('sadhana-sound-settings')),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: '$lang $theme music picker',
            );
            await tester.ensureVisible(
              find.byKey(const ValueKey('sadhana-bell-switch')),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            Navigator.of(tester.element(find.byType(SwitchListTile).first))
                .pop();
            await tester.pumpAndSettle();
            for (var i = 0; i < 5; i++) {
              await next(tester);
              expect(
                find.byType(SadhanaSphere),
                i == 3 ? findsOneWidget : findsNothing,
              );
              expect(
                tester.takeException(),
                isNull,
                reason: '$lang $theme stage ${i + 1}',
              );
              if (i == 3) {
                await tester.tap(
                  find.byKey(const ValueKey('sadhana-timer-toggle')),
                );
                await tester.pump();
                expect(
                  tester.takeException(),
                  isNull,
                  reason: '$lang $theme settling',
                );
                now = now.add(const Duration(seconds: 5));
                await tester.pump(const Duration(milliseconds: 100));
                expect(
                  tester.takeException(),
                  isNull,
                  reason: '$lang $theme active sitting',
                );
              }
              if (i == 4) {
                await tester.tap(
                  find.byKey(const ValueKey('sadhana-complete-btn')),
                );
                await tester.pumpAndSettle();
                expect(
                  tester.takeException(),
                  isNull,
                  reason: '$lang $theme closing recorded',
                );
              }
            }
          }
          await disposeScreen(tester);
        }
      }
    }
  });

  testWidgets(
    'ceremonial portals appear across major sections and settle cleanly with morphing geometry',
    (tester) async {
      viewport(tester);
      final app = await createApp();
      app.go(Destination.sadhanaGuided, id: 'ordinary_offering');
      await tester.pumpWidget(host(app, motion: true));
      await tester.pumpAndSettle();

      // Music remains preloaded/silent during Before You Begin
      expect(sound.preloadCount, greaterThan(0));
      expect(sound.events, isNot(contains('music:true')));

      // Entering Śravaṇa & Vicāra from Prep triggers the ceremonial portal & slowFade music
      await tester.tap(find.byKey(const ValueKey('sadhana-preparation-ready')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(SadhanaSectionPortal), findsOneWidget);
      expect(sound.events.last, 'music:true');
      expect(sound.lastSlowFade, isTrue);

      await tester.pumpAndSettle();
      expect(find.byType(SadhanaSectionPortal), findsNothing);
      expect(find.byType(SadhanaInquiryGeometry), findsOneWidget);

      // Walk through Inquiry steps 0 -> 1 -> 2 -> 3 (no full portal inside Vicāra)
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byKey(const ValueKey('sadhana-guided-next-btn')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(SadhanaSectionPortal), findsNothing);
        await tester.pumpAndSettle();
      }

      // Entering Nididhyāsana triggers portal II; advance 2.25s manually because
      // SadhanaSphere breathes continuously while motion is enabled.
      await tester.tap(find.byKey(const ValueKey('sadhana-guided-next-btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(SadhanaSectionPortal), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 2200));
      await tester.pump();
      expect(find.byType(SadhanaSectionPortal), findsNothing);
      expect(find.byType(SadhanaSphere), findsOneWidget);

      // Entering Samarpaṇa triggers portal III & gently tapers ambience
      await tester.tap(find.byKey(const ValueKey('sadhana-guided-next-btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(SadhanaSectionPortal), findsOneWidget);
      expect(sound.events.last, 'music:false');
      expect(sound.lastSlowFade, isTrue);
      await tester.pumpAndSettle();
      expect(find.byType(SadhanaSectionPortal), findsNothing);
      expect(
        find.byKey(const ValueKey('sadhana-guided-closing')),
        findsOneWidget,
      );
      await disposeScreen(tester);
    },
  );

  if (const bool.fromEnvironment('SADHANA_CAPTURE')) {
    testWidgets('capture sanctuary for visual review', (tester) async {
      viewport(tester);
      final app = await createApp();
      Future<void> capture(String name) async {
        await tester.pump();
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('capture')),
        );
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          final dir = Directory('artifacts/sadhana_sanctuary')
            ..createSync(recursive: true);
          File('${dir.path}/$name.png')
              .writeAsBytesSync(data!.buffer.asUint8List());
          image.dispose();
        });
      }

      for (final theme in [ThemeMode.dark, ThemeMode.light]) {
        sound = RecordingSadhanaAudio();
        app.setTheme(theme);
        app.go(Destination.sadhanaGuided, id: 'listening_in_the_city');
        await tester.pumpWidget(host(app));
        await tester.pumpAndSettle();
        await capture('${theme.name}_preparation');
        await tester.tap(
          find.byKey(const ValueKey('sadhana-preparation-ready')),
        );
        await tester.pumpAndSettle();
        await capture('${theme.name}_guidance');
        await tester.tap(find.byKey(const ValueKey('sadhana-sound-settings')));
        await tester.pumpAndSettle();
        await capture('${theme.name}_music');
        Navigator.of(
          tester.element(
            find.byKey(
              ValueKey('sadhana-music-${SadhanaMusicTrack.defaultTrack.id}'),
            ),
          ),
        ).pop();
        await tester.pumpAndSettle();
        for (var i = 0; i < 4; i++) {
          await next(tester);
        }
        await tester.tap(find.byKey(const ValueKey('sadhana-timer-toggle')));
        await tester.pump();
        await capture('${theme.name}_settling');
        now = now.add(const Duration(seconds: 5));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 400));
        await capture('${theme.name}_meditation');
        if (theme == ThemeMode.dark) {
          await tester.pumpWidget(host(app, motion: true));
          await tester.pump();
          await tester.pump(const Duration(seconds: 7));
          await capture('dark_meditation_color_shift');
          await tester.pumpWidget(host(app));
          await tester.pumpAndSettle();
          await next(tester);
          await capture('dark_closing');
          await tester.tap(find.byKey(const ValueKey('sadhana-complete-btn')));
          await tester.pumpAndSettle();
          await capture('dark_closing_share_empty');
          await tester.enterText(
            find.byKey(const ValueKey('sadhana-closing-experience-input')),
            'Listening without judging quieted the whole mind.',
          );
          await tester.pumpAndSettle();
          await capture('dark_closing_share_ready');
          await tester.tap(
            find.byKey(const ValueKey('sadhana-closing-submit-experience-btn')),
          );
          await tester.pumpAndSettle();
          await capture('dark_closing_shared');
        }
        await disposeScreen(tester);
      }
    });
  }
}
