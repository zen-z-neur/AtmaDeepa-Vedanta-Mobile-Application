import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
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

        // Canonical scripture receives the light Accent Tint
        expect(AtmaTone.scripture.surface(ctx), AtmaColors.accentTintLight);
        expect(AtmaTone.scripture.surface(ctx), const Color(0xFFFFF2EA));

        // All explanatory layers share the crisp white card surface.
        expect(AtmaTone.meaning.surface(ctx), AtmaColors.surfaceLight);
        expect(AtmaTone.meaning.surface(ctx), const Color(0xFFFFFFFF));

        expect(AtmaTone.study.surface(ctx), AtmaColors.surfaceLight);
        expect(AtmaTone.study.surface(ctx), const Color(0xFFFFFFFF));

        expect(AtmaTone.wisdom.surface(ctx), AtmaColors.surfaceLight);
        expect(AtmaTone.wisdom.surface(ctx), const Color(0xFFFFFFFF));

        expect(AtmaTone.contemplation.surface(ctx), AtmaColors.surfaceLight);
        expect(AtmaTone.contemplation.surface(ctx), const Color(0xFFFFFFFF));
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

        // Canonical scripture receives the dark Accent Tint
        expect(AtmaTone.scripture.surface(ctx), AtmaColors.accentTintDark);
        expect(AtmaTone.scripture.surface(ctx), const Color(0xFF241C18));

        // All explanatory layers share the matte charcoal dark card surface.
        expect(AtmaTone.meaning.surface(ctx), AtmaColors.surfaceDark);
        expect(AtmaTone.meaning.surface(ctx), const Color(0xFF1B1C1F));

        expect(AtmaTone.study.surface(ctx), AtmaColors.surfaceDark);
        expect(AtmaTone.study.surface(ctx), const Color(0xFF1B1C1F));

        expect(AtmaTone.wisdom.surface(ctx), AtmaColors.surfaceDark);
        expect(AtmaTone.wisdom.surface(ctx), const Color(0xFF1B1C1F));

        expect(AtmaTone.contemplation.surface(ctx), AtmaColors.surfaceDark);
        expect(AtmaTone.contemplation.surface(ctx), const Color(0xFF1B1C1F));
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

        // Canonical manuscript card uses the light Accent Tint
        final folio = find.byKey(const ValueKey('manuscript_verse_card'));
        expect(folio, findsOneWidget);
        final folioBox = tester.widget<Container>(folio);
        expect(
          (folioBox.decoration as BoxDecoration).color,
          AtmaColors.accentTintLight,
        );
        expect(
          find.byKey(const ValueKey('verse_layer_original_verse')),
          findsOneWidget,
        );

        // Canonical Sanskrit verse text is center-aligned
        final verseText = tester.widget<SelectableText>(
          find.byKey(const ValueKey('canonical_sanskrit_verse')),
        );
        expect(verseText.textAlign, TextAlign.center);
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

        // Meaning layer is rendered inside ReaderScreen
        expect(
          find.byKey(const ValueKey('verse_layer_meaning')),
          findsOneWidget,
        );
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
