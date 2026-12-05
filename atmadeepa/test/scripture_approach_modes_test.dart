import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/screens/grantha_vaani_screen.dart';
import 'package:atmadeepa/screens/reader_screen.dart';
import 'package:atmadeepa/ui_components.dart';
import 'package:atmadeepa/widgets/quick_read_view.dart';
import 'package:atmadeepa/widgets/scripture_approach_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  testWidgets(
    'ReaderScreen displays borderless floating 3-mode approach bar and shifts cleanly between Verse Reading, Quick Read, and Grantha Vaani',
    (tester) async {
      tester.view.physicalSize = const Size(420, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final app = AppController(catalog)
        ..enterPreview()
        ..go(Destination.scripture, id: 'gita')
        ..openPassage('gita_2_1');
      addTearDown(app.dispose);

      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      // 1. Floating approach bar is shown in Verse Reading mode with zero borders
      final barFinder = find.byKey(const ValueKey('scripture_approach_bar'));
      expect(barFinder, findsOneWidget);
      final barContainer = tester.widget<Container>(barFinder);
      final barDecoration = barContainer.decoration! as BoxDecoration;
      expect(barDecoration.border, isNull);

      expect(find.text('Verse Reading'), findsOneWidget);
      expect(find.text('Grantha Vaani'), findsOneWidget);
      expect(find.text('Quick Read'), findsOneWidget);
      expect(find.byKey(const ValueKey('manuscript_verse_card')), findsOneWidget);

      // 2. Switch to Quick Read
      await tester.tap(find.byKey(const ValueKey('approach_mode_quick_read')));
      await tester.pumpAndSettle();

      expect(app.readerMode, ScriptureReadingMode.quickRead);
      expect(find.byType(QuickReadView), findsOneWidget);
      expect(find.byKey(const ValueKey('manuscript_verse_card')), findsNothing);
      expect(find.byKey(const ValueKey('canonical_sanskrit_verse')), findsNothing);

      // Quick Read renders Chapter 2 verses serially in consistent Panel(tone: meaning) containers with centered "Verse 2.1" heading
      final firstVerseTile = find.byKey(const ValueKey('quick_read_verse_gita_2_1'));
      expect(firstVerseTile, findsOneWidget);
      final panel = tester.widget<Panel>(firstVerseTile);
      expect(panel.tone, AtmaTone.meaning);
      expect(panel.onTap, isNull);

      final headingFinder = find.descendant(
        of: firstVerseTile,
        matching: find.text('VERSE 2.1'),
      );
      expect(headingFinder, findsOneWidget);
      expect(tester.widget<Text>(headingFinder).textAlign, TextAlign.center);

      final gita21 = catalog.findPassage('gita_2_1')!;
      expect(
        find.descendant(
          of: firstVerseTile,
          matching: find.text(gita21.meaningStrict('en').trim()),
        ),
        findsOneWidget,
      );
      // Sanskrit original is NOT shown in Quick Read
      expect(find.textContaining(gita21.original.trim()), findsNothing);

      // 3. Language switcher works in Quick Read (switch to Hindi)
      await tester.tap(find.byKey(const ValueKey('study_lang_hi')));
      await tester.pumpAndSettle();
      expect(app.readingLanguage, AppLanguage.hindi);
      final hiMeaning = gita21.meaningStrict('hi').trim();
      if (hiMeaning.isNotEmpty) {
        expect(
          find.descendant(
            of: firstVerseTile,
            matching: find.text(hiMeaning),
          ),
          findsOneWidget,
        );
      }

      // 4. Selecting a verse in Table of Contents scrolls Quick Read to that particular verse
      await tester.tap(find.byIcon(Icons.toc_rounded));
      await tester.pumpAndSettle();
      final ch2Tile = find
          .descendant(
            of: find.byType(Drawer),
            matching: find.byType(ExpansionTile),
          )
          .at(1);
      await tester.ensureVisible(ch2Tile);
      await tester.tap(ch2Tile);
      await tester.pumpAndSettle();
      final tocVerse20 = find.descendant(
        of: find.byType(Drawer),
        matching: find.text('2.20'),
      );
      await tester.scrollUntilVisible(
        tocVerse20,
        220,
        scrollable: find
            .descendant(
              of: find.byType(Drawer),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.ensureVisible(tocVerse20);
      await tester.pumpAndSettle();
      await tester.tap(tocVerse20);
      await tester.pumpAndSettle();
      expect(app.currentId, 'gita_2_20');
      expect(
        find.byKey(const ValueKey('quick_read_verse_gita_2_20')),
        findsOneWidget,
      );

      // 5. Switch back to Verse Reading on that exact verse
      await tester.tap(find.byKey(const ValueKey('approach_mode_verse_reading')));
      await tester.pumpAndSettle();
      expect(app.readerMode, ScriptureReadingMode.verseReading);
      expect(app.currentId, 'gita_2_20');
      expect(find.byKey(const ValueKey('manuscript_verse_card')), findsOneWidget);

      // 6. Switch from Verse Reading to Grantha Vaani, then to Quick Read, and verify back-stack stays clean
      await tester.tap(find.byKey(const ValueKey('approach_mode_grantha_vaani')));
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.granthaVaani);
      expect(find.byType(GranthaVaaniScreen), findsOneWidget);
      expect(app.currentId, 'gita_2_20');
      expect(find.byType(ScriptureApproachBar), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('approach_mode_quick_read')));
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.reader);
      expect(app.readerMode, ScriptureReadingMode.quickRead);
      expect(find.byType(ReaderScreen), findsOneWidget);

      // Back returns straight to Scripture overview rather than ping-ponging modes
      expect(app.back(), isTrue);
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.scripture);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Quick Read navigates chapters serially on multi-chapter scriptures and hides chapter dock on single-chapter scriptures',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final app = AppController(catalog)
        ..enterPreview()
        ..setReaderMode(ScriptureReadingMode.quickRead)
        ..openPassage('gita_1_1');
      addTearDown(app.dispose);

      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('quick_read_chapter_navigation')),
        findsOneWidget,
      );
      expect(find.text('1 / 18'), findsOneWidget);

      await tester.tap(find.byTooltip('Next chapter'));
      await tester.pumpAndSettle();
      expect(app.current.chapter, 2);
      expect(find.text('2 / 18'), findsOneWidget);

      await tester.tap(find.byTooltip('Previous chapter'));
      await tester.pumpAndSettle();
      expect(app.current.chapter, 1);
      expect(find.text('1 / 18'), findsOneWidget);

      // Single-chapter scripture (Isha Upanishad) omits chapter dock and uses "Verse 1"
      app.openPassage('isha_1');
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('quick_read_chapter_navigation')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('scripture_approach_bar')), findsOneWidget);
      final ishaTile = find.byKey(const ValueKey('quick_read_verse_isha_1'));
      expect(ishaTile, findsOneWidget);
      expect(
        find.descendant(of: ishaTile, matching: find.text('VERSE 1')),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'ScriptureApproachBar and QuickReadView handle large text scaling (2x) on compact screens without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final app = AppController(catalog)
        ..enterPreview()
        ..openPassage('gita_2_1');
      addTearDown(app.dispose);

      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('scripture_approach_bar')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('approach_mode_quick_read')));
      await tester.pumpAndSettle();

      expect(find.byType(QuickReadView), findsOneWidget);
      expect(find.byKey(const ValueKey('quick_read_chapter_navigation')), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
