import 'dart:async';
import 'dart:io';

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/screens/grantha_vaani_screen.dart';
import 'package:atmadeepa/services/dipti_credit_service.dart';
import 'package:atmadeepa/services/practice_milestone.dart';
import 'package:atmadeepa/services/sanskrit_speech_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  /// Installs mock handlers for `flutter_tts` (honoring `awaitSpeakCompletion`)
  /// and `wakelock_plus` so tests can trigger exact verse chant completion.
  ({List<String> spokenTexts, void Function() completeCurrentSpeak})
  installTtsMock() {
    final spokenTexts = <String>[];
    Completer<int>? pendingSpeak;

    void finishSpeak() {
      final c = pendingSpeak;
      pendingSpeak = null;
      if (c != null && !c.isCompleted) {
        c.complete(1);
      }
    }

    const ttsChannel = MethodChannel('flutter_tts');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ttsChannel, (call) async {
          switch (call.method) {
            case 'getLanguages':
              return <String>['sa-IN', 'hi-IN', 'en-US'];
            case 'speak':
              spokenTexts.add(call.arguments?.toString() ?? '');
              finishSpeak();
              pendingSpeak = Completer<int>();
              return pendingSpeak!.future;
            case 'stop':
              finishSpeak();
              return 1;
            default:
              return 1;
          }
        });

    const wakelockChannel = MethodChannel('dev.fluttercommunity.plus/wakelock');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(wakelockChannel, (call) async => true);

    addTearDown(() {
      finishSpeak();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(ttsChannel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(wakelockChannel, null);
    });

    return (spokenTexts: spokenTexts, completeCurrentSpeak: finishSpeak);
  }

  testWidgets(
    'Scripture page displays Start Listening button and opens Grantha Vaani',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final app = AppController(catalog)
        ..enterPreview()
        ..go(Destination.scripture, id: 'isha');

      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      final startListeningBtn = find.byKey(
        const ValueKey('scripture_grantha_vaani_action'),
      );
      expect(startListeningBtn, findsOneWidget);
      expect(
        find.descendant(
          of: startListeningBtn,
          matching: find.text('Start Listening'),
        ),
        findsOneWidget,
      );

      await tester.tap(startListeningBtn);
      await tester.pumpAndSettle();

      expect(app.route.destination, Destination.granthaVaani);
      expect(find.byType(GranthaVaaniScreen), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('Grantha Vaani'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('grantha_vaani_scripture_bar')),
        findsOneWidget,
      );
      // Full-scripture virtualized scrolling: all verses are reachable via scroll
      final granthaListKey = const ValueKey('grantha_vaani_list_isha_ch1');
      final granthaListFinder = find.byKey(granthaListKey);
      final listView = tester.widget<ListView>(granthaListFinder);
      final delegate = listView.childrenDelegate as SliverChildBuilderDelegate;
      expect(delegate.estimatedChildCount, catalog.versesFor('isha').length);

      // Scroll down into unloaded verses: dynamically hydrates and renders cards
      await tester.drag(granthaListFinder, const Offset(0, -1800));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(find.byType(GranthaVaaniScreen), findsOneWidget);
      final granthaScroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: granthaListFinder,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      final granthaOffset = granthaScroll.position.pixels;
      expect(granthaOffset, greaterThan(0));

      await tester.tap(find.byKey(const ValueKey('approach_mode_quick_read')));
      await tester.pumpAndSettle();
      final quickReadListFinder = find.byKey(
        const ValueKey('quick_read_scroll_isha_1'),
      );
      await tester.drag(quickReadListFinder, const Offset(0, -800));
      await tester.pumpAndSettle();
      final quickReadScroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: quickReadListFinder,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      final quickReadOffset = quickReadScroll.position.pixels;
      expect(quickReadOffset, greaterThan(0));

      await tester.tap(
        find.byKey(const ValueKey('approach_mode_grantha_vaani')),
      );
      await tester.pumpAndSettle();
      final restoredGranthaScroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: granthaListFinder,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(
        restoredGranthaScroll.position.pixels,
        closeTo(granthaOffset, 1.0),
      );

      await tester.tap(find.byKey(const ValueKey('approach_mode_quick_read')));
      await tester.pumpAndSettle();
      final restoredQuickReadScroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: quickReadListFinder,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(
        restoredQuickReadScroll.position.pixels,
        closeTo(quickReadOffset, 1.0),
      );

      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  testWidgets(
    'Verse page triple-dot menu opens Grantha Vaani starting from active verse',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final app = AppController(catalog)
        ..enterPreview()
        ..openPassage('isha_2');

      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Reader options'));
      await tester.pumpAndSettle();

      final menuItem = find.text('Listen to Grantha Vaani');
      expect(menuItem, findsOneWidget);
      await tester.tap(menuItem);
      await tester.pumpAndSettle();

      expect(app.route.destination, Destination.granthaVaani);
      expect(app.currentId, 'isha_2');
      expect(find.byType(GranthaVaaniScreen), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  testWidgets(
    'Home Continue Reading card and Scriptures tab provide Grantha Vaani entry',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final app = AppController(catalog)..enterPreview();
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      final homeBtn = find.byKey(const ValueKey('home_resume_grantha_vaani'));
      expect(homeBtn, findsOneWidget);
      await tester.tap(homeBtn);
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.granthaVaani);

      app.back();
      await tester.pumpAndSettle();
      app.go(Destination.darshanam);
      await tester.pumpAndSettle();

      final libTile = find.byKey(const ValueKey('library_grantha_vaani_tile'));
      expect(libTile, findsOneWidget);
      await tester.tap(libTile);
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.granthaVaani);

      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  testWidgets(
    'Grantha Vaani highlights active verse, fades others, and interrupts voice-only on Next/Prev',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final tts = installTtsMock();
      final app = AppController(
        catalog,
        speechService: SanskritSpeechService(enableBackgroundTanpura: false),
      )..enterPreview();
      app.speechEngine = SanskritSpeechService.engineDevice;
      final ishaVerses = catalog.versesFor('isha');
      expect(ishaVerses.length, greaterThanOrEqualTo(3));

      app.openGranthaVaani(scriptureId: 'isha', verseId: ishaVerses[0].id);

      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      // Verify Mūla Sanskritam and Meaning As It Is appear together in the active card
      final firstCard = find.byKey(
        ValueKey('grantha_vaani_card_${ishaVerses[0].id}'),
      );
      expect(firstCard, findsOneWidget);
      expect(
        find.descendant(
          of: firstCard,
          matching: find.textContaining(ishaVerses[0].meaningFor('en').trim()),
        ),
        findsOneWidget,
      );

      // Active card has opacity 1.0, second card is faded (< 1.0)
      final firstOpacity = tester.widget<AnimatedOpacity>(
        find.byKey(ValueKey('grantha_vaani_opacity_${ishaVerses[0].id}')),
      );
      final secondOpacity = tester.widget<AnimatedOpacity>(
        find.byKey(ValueKey('grantha_vaani_opacity_${ishaVerses[1].id}')),
      );
      expect(firstOpacity.opacity, 1.0);
      expect(secondOpacity.opacity, lessThan(1.0));

      // Press Start Listening
      await tester.tap(
        find.byKey(const ValueKey('grantha_vaani_start_stop_button')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Pause'), findsOneWidget);
      expect(tts.spokenTexts.length, 1);

      // Tap Next while listening: interrupts voice and continues with verse 2
      await tester.tap(find.byKey(const ValueKey('grantha_vaani_next_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 550));

      expect(app.currentId, ishaVerses[1].id);
      expect(find.text('Pause'), findsOneWidget);
      expect(tts.spokenTexts.length, 2);

      // Second card is now highlighted (1.0) while first card is faded (0.30)
      final firstOpacityAfter = tester.widget<AnimatedOpacity>(
        find.byKey(ValueKey('grantha_vaani_opacity_${ishaVerses[0].id}')),
      );
      final secondOpacityAfter = tester.widget<AnimatedOpacity>(
        find.byKey(ValueKey('grantha_vaani_opacity_${ishaVerses[1].id}')),
      );
      expect(firstOpacityAfter.opacity, closeTo(0.30, 0.01));
      expect(secondOpacityAfter.opacity, 1.0);

      // Tap Prev while listening: interrupts voice and returns to verse 1
      await tester.tap(find.byKey(const ValueKey('grantha_vaani_prev_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 550));

      expect(app.currentId, ishaVerses[0].id);
      expect(tts.spokenTexts.length, 3);

      // Pause listening cleanly ends session
      await tester.tap(
        find.byKey(const ValueKey('grantha_vaani_start_stop_button')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Start Listening'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  testWidgets(
    'Grantha Vaani automatically scrolls, highlights, and chants next verses until shloka count limit',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final tts = installTtsMock();
      final app = AppController(
        catalog,
        speechService: SanskritSpeechService(enableBackgroundTanpura: false),
      )..enterPreview();
      app.speechEngine = SanskritSpeechService.engineDevice;
      app.setGranthaVaaniPauseSeconds(1);
      final ishaVerses = catalog.versesFor('isha');
      app.openGranthaVaani(scriptureId: 'isha', verseId: ishaVerses[0].id);

      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      // Open Number of Shlokas sheet and select "3 Shlokas"
      await tester.tap(find.byKey(const ValueKey('grantha_vaani_count_pill')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('3 Shlokas'));
      await tester.pump();
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(find.text('0/3 Shlokas'), findsOneWidget);

      final scrollableBefore = tester.state<ScrollableState>(
        find.descendant(
          of: find.byKey(const ValueKey('grantha_vaani_list_isha_ch1')),
          matching: find.byType(Scrollable),
        ),
      );
      final initialOffset = scrollableBefore.position.pixels;

      // Start listening
      await tester.tap(
        find.byKey(const ValueKey('grantha_vaani_start_stop_button')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tts.spokenTexts.length, 1);

      // Complete verse 1 -> pause 1s -> auto-scroll & chant verse 2
      tts.completeCurrentSpeak();
      await tester.pump();
      expect(find.text('1/3 Shlokas'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1, milliseconds: 100));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 550));
      expect(app.currentId, ishaVerses[1].id);
      expect(tts.spokenTexts.length, 2);
      expect(scrollableBefore.position.pixels, greaterThan(initialOffset));

      // Complete verse 2 -> pause 1s -> auto-scroll & chant verse 3
      tts.completeCurrentSpeak();
      await tester.pump();
      expect(find.text('2/3 Shlokas'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1, milliseconds: 100));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 550));
      expect(app.currentId, ishaVerses[2].id);
      expect(tts.spokenTexts.length, 3);

      // Complete verse 3 -> stops automatically at 3 shlokas
      tts.completeCurrentSpeak();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Start Listening'), findsOneWidget);

      // Listening in Grantha Vaani counts toward Chanting milestones only,
      // and must NOT update Shlokas reading milestones.
      expect(
        app.dipti.practiceProgress(PracticeMilestone.byId['chanting_1']!),
        3,
      );
      expect(
        app.dipti.practiceProgress(PracticeMilestone.byId['shloka_1']!),
        0,
      );
      expect(app.dipti.sankalpa.distinctVerses, 0);

      // Tap Open in Reader button beside save icon on verse 2
      final openReaderBtn = find.byKey(
        ValueKey('grantha_vaani_open_reader_${ishaVerses[1].id}'),
      );
      expect(openReaderBtn, findsOneWidget);
      await tester.tap(openReaderBtn);
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.reader);
      expect(app.currentId, ishaVerses[1].id);
      // Opening in Reader alone still must not mark verse as read until scrolled to bottom.
      expect(app.dipti.sankalpa.distinctVerses, 0);

      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  testWidgets(
    'Grantha Vaani Listening Timer counts down and stops session cleanly',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final tts = installTtsMock();
      final app = AppController(
        catalog,
        speechService: SanskritSpeechService(enableBackgroundTanpura: false),
      )..enterPreview();
      app.speechEngine = SanskritSpeechService.engineDevice;
      final ishaVerses = catalog.versesFor('isha');
      app.openGranthaVaani(scriptureId: 'isha', verseId: ishaVerses[0].id);

      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      // Open Timer sheet and select 5 min
      await tester.tap(find.byKey(const ValueKey('grantha_vaani_timer_pill')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('5 min'));
      await tester.pump();
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(find.text('05:00'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('grantha_vaani_start_stop_button')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tts.spokenTexts.length, 1);
      expect(find.text('Pause'), findsOneWidget);

      // Advance 5 minutes so the timer expires WHILE verse 1 is still playing
      await tester.pump(const Duration(minutes: 5));
      await tester.pump(const Duration(milliseconds: 200));

      // Still listening until the current verse finishes naturally!
      expect(find.text('Pause'), findsOneWidget);
      expect(find.text('Finishing…'), findsOneWidget);

      // Now finish the currently playing verse -> stops cleanly without advancing
      tts.completeCurrentSpeak();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Start Listening'), findsOneWidget);
      expect(tts.spokenTexts.length, 1);

      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  testWidgets(
    'Grantha Vaani 3-dot menu includes Chant Setting and Vagdhenu shows 10-Dipa Continue Listening popup',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final app = AppController(
        catalog,
        speechService: SanskritSpeechService(enableBackgroundTanpura: false),
      )..enterPreview();
      app.resetDipti(50);
      app.speechEngine = SanskritSpeechService.engineAi;
      final ishaVerses = catalog.versesFor('isha');
      app.openGranthaVaani(scriptureId: 'isha', verseId: ishaVerses[0].id);

      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      // 1. Open 3-dot menu and verify "Chant Setting" is present
      await tester.tap(find.byKey(const ValueKey('grantha_vaani_menu')));
      await tester.pumpAndSettle();
      expect(find.text('Chant Setting'), findsOneWidget);
      await tester.tap(find.text('Chant Setting'));
      await tester.pumpAndSettle();
      // Close the TtsSettingsBottomSheet
      Navigator.of(tester.element(find.byType(GranthaVaaniScreen))).pop();
      await tester.pumpAndSettle();

      // 2. Tap Start Listening with AI voice selected -> shows Dipa popup with Continue Listening
      await tester.tap(
        find.byKey(const ValueKey('grantha_vaani_start_stop_button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Grantha Vaani · ${DiptiAction.shlokaRecitation.cost} Dipas / Verse',
        ),
        findsOneWidget,
      );
      expect(find.text('Continue Listening'), findsOneWidget);
      // Dipas have NOT been deducted yet before playing
      expect(app.diptiBalance, 50);

      // Dismiss popup cleanly
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  test('SanskritSpeechService keeps at most 10 cached chant files and disposes cache cleanly', () async {
    final tempDir = await Directory.systemTemp.createTemp(
      'grantha_vaani_cache_test_',
    );
    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    final service = SanskritSpeechService(enableBackgroundTanpura: false);
    service.setCacheDirectoryForTesting(tempDir);

    // Create 14 dummy wav files with staggered modified times
    final baseTime = DateTime(2026, 1, 1, 12, 0, 0);
    for (var i = 0; i < 14; i++) {
      final f = File('${tempDir.path}/chant_$i.wav');
      await f.writeAsBytes(List<int>.filled(64, i));
      await f.setLastModified(baseTime.add(Duration(seconds: i)));
    }

    await service.enforceChantCacheLimitForTesting();
    final remaining = tempDir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.wav'))
        .map((f) => f.uri.pathSegments.last)
        .toSet();

    expect(remaining.length, SanskritSpeechService.maxCachedChantFiles);
    expect(remaining.length, 10);
    // Oldest 4 files (0..3) were evicted; newest 10 (4..13) were kept
    for (var i = 0; i < 4; i++) {
      expect(remaining.contains('chant_$i.wav'), isFalse);
    }
    for (var i = 4; i < 14; i++) {
      expect(remaining.contains('chant_$i.wav'), isTrue);
    }

    // Disposing / clearing cache removes all files
    await service.clearChantCache();
    final afterClear = tempDir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.wav'))
        .toList();
    expect(afterClear, isEmpty);

    service.dispose();
  });
}
