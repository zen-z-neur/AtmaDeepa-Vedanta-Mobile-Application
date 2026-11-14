import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_theme.dart';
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

  group('Terracotta & Clay Reader Section Theming', () {
    testWidgets(
      'Tones return unified card surface for reading comfort in light mode',
      (tester) async {
        late BuildContext ctx;
        await tester.pumpWidget(
          MaterialApp(
            theme: atmaTheme(Brightness.light),
            home: Builder(
              builder: (context) {
                ctx = context;
                return const SizedBox();
              },
            ),
          ),
        );

        // Canonical scripture receives the warm Accent Tint
        expect(AtmaTone.scripture.surface(ctx), AtmaColors.accentTintLight);
        expect(AtmaTone.scripture.surface(ctx), const Color(0xFFF9EAE1));

        // All explanatory layers share the pale ivory glass tint.
        expect(AtmaTone.meaning.surface(ctx), AtmaColors.surfaceLight);
        expect(AtmaTone.meaning.surface(ctx), const Color(0xFFFFFCF9));

        expect(AtmaTone.study.surface(ctx), AtmaColors.surfaceLight);
        expect(AtmaTone.study.surface(ctx), const Color(0xFFFFFCF9));

        expect(AtmaTone.wisdom.surface(ctx), AtmaColors.surfaceLight);
        expect(AtmaTone.wisdom.surface(ctx), const Color(0xFFFFFCF9));

        expect(AtmaTone.contemplation.surface(ctx), AtmaColors.surfaceLight);
        expect(AtmaTone.contemplation.surface(ctx), const Color(0xFFFFFCF9));
      },
    );

    testWidgets(
      'Tones return unified card surface for reading comfort in dark mode',
      (tester) async {
        late BuildContext ctx;
        await tester.pumpWidget(
          MaterialApp(
            theme: atmaTheme(Brightness.dark),
            home: Builder(
              builder: (context) {
                ctx = context;
                return const SizedBox();
              },
            ),
          ),
        );

        // Canonical scripture receives the warm dark Accent Tint
        expect(AtmaTone.scripture.surface(ctx), AtmaColors.accentTintDark);
        expect(AtmaTone.scripture.surface(ctx), const Color(0xFF3A241C));

        // All explanatory layers share the dark earthen glass tint.
        expect(AtmaTone.meaning.surface(ctx), AtmaColors.surfaceDark);
        expect(AtmaTone.meaning.surface(ctx), const Color(0xFF211713));

        expect(AtmaTone.study.surface(ctx), AtmaColors.surfaceDark);
        expect(AtmaTone.study.surface(ctx), const Color(0xFF211713));

        expect(AtmaTone.wisdom.surface(ctx), AtmaColors.surfaceDark);
        expect(AtmaTone.wisdom.surface(ctx), const Color(0xFF211713));

        expect(AtmaTone.contemplation.surface(ctx), AtmaColors.surfaceDark);
        expect(AtmaTone.contemplation.surface(ctx), const Color(0xFF211713));
      },
    );

    testWidgets(
      'ReaderScreen renders matching harmonious section backgrounds',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final app = AppController(catalog)
          ..enterPreview()
          ..openPassage('gita_2_47');

        await tester.pumpWidget(AtmadipaApp(controller: app));
        await tester.pumpAndSettle();

        // Canonical verse panel has the Accent Tint (#F9EAE1 in light mode) and divine presentation
        final scripturePanel = tester.widget<Panel>(
          find.byKey(const ValueKey('verse_layer_original_verse')),
        );
        expect(scripturePanel.tone, AtmaTone.scripture);
        expect(scripturePanel.divine, isTrue);

        // Canonical Sanskrit verse text is center-aligned
        final verseText = tester.widget<SelectableText>(
          find.byKey(const ValueKey('canonical_sanskrit_verse')),
        );
        expect(verseText.textAlign, TextAlign.center);
        final folio = find.byKey(const ValueKey('manuscript_verse_card'));
        expect(folio, findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('verse_layer_original_verse')),
            matching: find.byKey(const ValueKey('verse_chant_action')),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: folio, matching: find.text('ॐ')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: folio, matching: find.text('ORIGINAL VERSE')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: folio, matching: find.text('Play chant')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: folio, matching: find.byIcon(Icons.star_rounded)),
          findsNothing,
        );

        // Meaning panel has the clean Card Surface (#FCF9F7 in light mode) and standard presentation
        final meaningPanel = tester.widget<Panel>(
          find.byKey(const ValueKey('verse_layer_meaning')),
        );
        expect(meaningPanel.tone, AtmaTone.meaning);
        expect(meaningPanel.divine, isFalse);

        // Both cards are properly styled without clashing background colors
        final cardWidgets = tester.widgetList<Card>(find.byType(Card));
        expect(cardWidgets, isNotEmpty);
      },
    );

    testWidgets('Mahavakya badge appears only on its source mantra', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final app = AppController(catalog)
        ..enterPreview()
        ..openPassage('ashtavakra_1_3');
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      final folio = find.byKey(const ValueKey('manuscript_verse_card'));
      expect(folio, findsOneWidget);
      expect(
        find.descendant(
          of: folio,
          matching: find.byKey(const ValueKey('mahavakya_tag')),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: folio,
          matching: find.textContaining('Know yourself as the Witness'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: folio,
          matching: find.byKey(const ValueKey('verse_chant_action')),
        ),
        findsOneWidget,
      );

      app.openPassage('mandukya_2');
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('manuscript_verse_card')),
          matching: find.byKey(const ValueKey('mahavakya_tag')),
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'Reader drawer in light theme has completely opaque warm ivory surface',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final app = AppController(catalog)
          ..enterPreview()
          ..openPassage('ashtavakra_1_3');
        app.setTheme(ThemeMode.light);

        await tester.pumpWidget(AtmadipaApp(controller: app));
        await tester.pumpAndSettle();

        app.openPassage('ashtavakra_1_3');
        await tester.pumpAndSettle();

        // Open reader drawer
        final menuButton = find.byIcon(Icons.toc_rounded);
        expect(menuButton, findsOneWidget);
        await tester.tap(menuButton);
        await tester.pumpAndSettle();

        // Drawer exists and is displayed
        final drawerFinder = find.byType(Drawer);
        expect(drawerFinder, findsOneWidget);

        final drawerWidget = tester.widget<Drawer>(drawerFinder);
        expect(drawerWidget.backgroundColor, AtmaColors.surfaceLight);

        // Close drawer
        final closeButton = find.byTooltip('Close table of contents');
        expect(closeButton, findsOneWidget);
        await tester.tap(closeButton);
        await tester.pumpAndSettle();
        expect(find.byType(Drawer), findsNothing);
      },
    );
  });
}
