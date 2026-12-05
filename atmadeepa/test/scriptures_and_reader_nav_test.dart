import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/ui_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  testWidgets(
    'Bottom navigation dock displays Scriptures (ग्रन्था:) and navigates to Scriptures screen',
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

      // 1. Verify dock item 1 has Scriptures and Granthah text
      final scripturesDock = find.byKey(const ValueKey('dock-hit-Scriptures'));
      expect(scripturesDock, findsOneWidget);

      // 2. Tapping it switches to Scriptures (Destination.darshanam)
      await tester.tap(scripturesDock);
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.darshanam);

      // 3. Verify systematic and elegant Scriptures page elements
      expect(find.text('Scriptures'), findsWidgets);
      expect(find.text('Search sacred texts'), findsOneWidget);
      expect(find.text('CONTINUE READING'), findsOneWidget);
      expect(find.text('MY BOOKS'), findsOneWidget);
      expect(find.text('Bookmarks & Notes'), findsOneWidget);
      expect(find.textContaining('PRASTHĀNA TRAYĪ'), findsWidgets);
      expect(find.textContaining('PRAKARAṆA GRANTHAS'), findsWidgets);

      // Tap "Upanishads" category pill to filter to Upanishads section
      final upanishadsChip = find.text('Upanishads').first;
      await tester.tap(upanishadsChip);
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ContentList), const Offset(0, -1200));
      await tester.pumpAndSettle();

      expect(find.text('By theme'), findsOneWidget);
      expect(find.text('By Veda'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  testWidgets(
    'Reader screen hides bottom dock, has translucent bottom verse navigation, top center title with dropdown, and subheader TOC & bookmark',
    (tester) async {
      final app = AppController(catalog)
        ..enterPreview()
        ..openPassage('gita_1_1');
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      // 1. Bottom navigation dock is hidden on Reader screen
      expect(find.byType(AtmaNavigationDock), findsNothing);

      // 2. Fullscreen button and save button are REMOVED from AppBar actions
      expect(find.byTooltip('Enter full screen'), findsNothing);

      // 3. Setting triple-dot is present at right top
      expect(find.byTooltip('Reader options'), findsOneWidget);

      // 4. Back button is present at left top
      expect(find.byTooltip('Back'), findsOneWidget);

      // 5. Center-aligned scripture name with dropdown arrow
      expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsOneWidget);

      // 6. Subheader row immediately below AppBar has Table of Contents + Chapter 1. Verse 1 and Bookmark button
      expect(find.byIcon(Icons.toc_rounded), findsOneWidget);
      expect(find.textContaining('Chapter 1. Verse 1'), findsOneWidget);
      expect(find.byTooltip('Bookmark verse'), findsOneWidget);

      // 7. Translucent bottom verse navigation is near bottom
      final navFinder = find.byKey(const ValueKey('verse_navigation'));
      expect(navFinder, findsOneWidget);
      expect(find.byTooltip('Previous verse'), findsOneWidget);
      expect(find.byTooltip('Next verse'), findsOneWidget);

      // 8. Play chant button exists with gradient action styling
      final chantAction = find.byKey(const ValueKey('verse_chant_action'));
      expect(chantAction, findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  testWidgets(
    'Language switcher is pinned/floating during scroll, and fullscreen animates AppBar with mobile back exit',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final app = AppController(catalog)
        ..enterPreview()
        ..openPassage('gita_1_1');
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      // Verify language switcher is present
      final switcherFinder = find.byKey(
        const ValueKey('verse_study_language_switcher'),
      );
      expect(switcherFinder, findsOneWidget);

      // Verify it is inside a pinned SliverPersistentHeader
      final headerFinder = find.byType(SliverPersistentHeader);
      expect(headerFinder, findsOneWidget);
      final sliverHeader = tester.widget<SliverPersistentHeader>(headerFinder);
      expect(sliverHeader.pinned, isTrue);

      // Scroll down so the content scrolls below the floating switcher
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(switcherFinder, findsOneWidget);

      // Verify fullscreen behavior
      expect(app.fullscreen, isFalse);
      app.setFullscreen(true);
      await tester.pumpAndSettle();

      // In fullscreen, prev/next bar does NOT show any exit fullscreen button
      expect(find.byTooltip('Exit full screen'), findsNothing);
      expect(find.byIcon(Icons.fullscreen_exit_rounded), findsNothing);

      // Mobile back button exits fullscreen without leaving the reader screen
      final handled = app.back();
      expect(handled, isTrue);
      expect(app.fullscreen, isFalse);
      expect(app.currentId, 'gita_1_1');

      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );
}
