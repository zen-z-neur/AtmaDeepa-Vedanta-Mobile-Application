import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/screens/reader_screen.dart';

void main() {
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  testWidgets(
    'Scroll state is remembered during session and forgotten when session ends',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final app = AppController(catalog)..enterPreview();
      final verses = catalog.versesFor('gita');
      expect(verses.length, greaterThanOrEqualTo(3));

      // Open first verse
      app.openPassage(verses[0].id);

      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      expect(find.byType(ReaderScreen), findsOneWidget);
      expect(find.byType(PageView), findsOneWidget);

      // Verify initial verse is shown
      expect(app.currentId, verses[0].id);

      // Find the vertical ListView for verse 0
      final verse0List = find.byKey(
        ValueKey('reader_content_list_${verses[0].id}'),
      );
      expect(verse0List, findsOneWidget);

      // Scroll down on verse 0
      await tester.drag(verse0List, const Offset(0, -600));
      await tester.pumpAndSettle();

      final scrollable0State = tester.state<ScrollableState>(
        find
            .descendant(of: verse0List, matching: find.byType(Scrollable))
            .first,
      );
      final savedOffset = scrollable0State.position.pixels;
      expect(savedOffset, greaterThan(0));

      // Tap Next verse button in bottom nav
      final nextButton = find.byTooltip('Next verse');
      expect(nextButton, findsOneWidget);
      await tester.tap(nextButton);

      // Pump animation frames to ensure smooth PageView transition occurs
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      // We are now on verse 1
      expect(app.currentId, verses[1].id);

      // Verify that unvisited verse 1 starts from the top (offset 0.0)
      final verse1List = find.byKey(
        ValueKey('reader_content_list_${verses[1].id}'),
      );
      expect(verse1List, findsOneWidget);

      final scrollable1State = tester.state<ScrollableState>(
        find
            .descendant(of: verse1List, matching: find.byType(Scrollable))
            .first,
      );
      expect(scrollable1State.position.pixels, 0.0);

      // Tap Previous verse button to return to verse 0 during the same session
      final prevButton = find.byTooltip('Previous verse');
      expect(prevButton, findsOneWidget);
      await tester.tap(prevButton);

      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(app.currentId, verses[0].id);

      // Verify that verse 0 retained its scroll position within this active session
      final scrollable0RestoredState = tester.state<ScrollableState>(
        find
            .descendant(of: verse0List, matching: find.byType(Scrollable))
            .first,
      );
      expect(scrollable0RestoredState.position.pixels, equals(savedOffset));

      // When the reader session is closed (user navigates back / exits reading session):
      app.back();
      await tester.pumpAndSettle();

      // All verse scroll offsets from the closed session are completely disposed
      expect(app.getScrollOffset('verse:${verses[0].id}'), 0.0);
      expect(app.getScrollOffset('verse:${verses[1].id}'), 0.0);

      // Reopening the verse starts a fresh session, always from the top (offset 0.0)
      app.openPassage(verses[0].id);
      await tester.pumpAndSettle();

      final reenteredVerse0List = find.byKey(
        ValueKey('reader_content_list_${verses[0].id}'),
      );
      expect(reenteredVerse0List, findsOneWidget);
      final reenteredScrollable0State = tester.state<ScrollableState>(
        find
            .descendant(
              of: reenteredVerse0List,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(reenteredScrollable0State.position.pixels, 0.0);
      expect(app.getScrollOffset('verse:${verses[0].id}'), 0.0);
    },
  );

  testWidgets(
    'Opening a new scripture page for the first time does not glitch or oscillate between prev/next',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final app = AppController(catalog)..enterPreview();
      final ishaVerses = catalog.versesFor('isha');
      expect(ishaVerses, isNotEmpty);

      // Start by opening Isha Upanishad from scratch
      app.openScripture('isha');

      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      // Must be on the reader screen
      expect(find.byType(ReaderScreen), findsOneWidget);
      expect(app.current.scriptureId, 'isha');
      expect(app.currentId, ishaVerses[0].id);

      // Verify that after multiple frames settling, we remain stably on verse 0
      for (int i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(app.currentId, ishaVerses[0].id);

      // Verify that switching to another scripture (e.g. Katha Upanishad) switches cleanly
      final kathaVerses = catalog.versesFor('katha');
      if (kathaVerses.isNotEmpty) {
        app.openScripture('katha');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pumpAndSettle();

        expect(app.current.scriptureId, 'katha');
        expect(app.currentId, kathaVerses[0].id);

        for (int i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(app.currentId, kathaVerses[0].id);
      }
    },
  );

  testWidgets(
    'Previous and next buttons and external navigation transition smoothly without jump-back oscillation',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final app = AppController(catalog)..enterPreview();
      final verses = catalog.versesFor('gita');
      expect(verses.length, greaterThanOrEqualTo(3));

      app.openPassage(verses[0].id);
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      expect(app.currentId, verses[0].id);

      // Tap Next verse button
      final nextButton = find.byTooltip('Next verse');
      await tester.tap(nextButton);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(app.currentId, verses[1].id);

      // Tap Previous verse button
      final prevButton = find.byTooltip('Previous verse');
      await tester.tap(prevButton);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(app.currentId, verses[0].id);
    },
  );

  testWidgets(
    'Horizontal swipe sliding navigates between verses and elastic rubber scroll is enabled',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final app = AppController(catalog)..enterPreview();
      final verses = catalog.versesFor('gita');
      expect(verses.length, greaterThanOrEqualTo(3));

      app.openPassage(verses[0].id);
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      expect(app.currentId, verses[0].id);

      // Verify PageView has PageScrollPhysics with elastic / bouncing scroll physics parent
      final pageViewFinder = find.byType(PageView);
      expect(pageViewFinder, findsOneWidget);
      final pageView = tester.widget<PageView>(pageViewFinder);
      expect(pageView.physics, isA<PageScrollPhysics>());
      final pageParent = (pageView.physics as PageScrollPhysics).parent;
      expect(pageParent, isA<BouncingScrollPhysics>());

      // Verify the verse vertical content list has elastic bouncing rubber scroll physics
      final verse0List = find.byKey(
        ValueKey('reader_content_list_${verses[0].id}'),
      );
      expect(verse0List, findsOneWidget);
      final scrollable = tester.widget<Scrollable>(
        find
            .descendant(of: verse0List, matching: find.byType(Scrollable))
            .first,
      );
      expect(scrollable.physics, isA<BouncingScrollPhysics>());

      // Swipe horizontally with finger to navigate to the next verse (swipe left)
      await tester.drag(pageViewFinder, const Offset(-600, 0));
      await tester.pumpAndSettle();

      expect(app.currentId, verses[1].id);

      // Swipe horizontally with finger back to previous verse (swipe right)
      await tester.drag(pageViewFinder, const Offset(600, 0));
      await tester.pumpAndSettle();

      expect(app.currentId, verses[0].id);

      // Swipe horizontally with finger back to previous verse (swipe right)
      await tester.fling(pageViewFinder, const Offset(800, 0), 1000);
      await tester.pumpAndSettle();

      expect(app.currentId, verses[0].id);
    },
  );
}
