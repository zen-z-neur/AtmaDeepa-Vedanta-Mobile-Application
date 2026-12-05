import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/screens/startup_screens.dart';
import 'package:atmadeepa/ui_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/backend_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;
  setUpAll(() async => catalog = await LocalCatalog.load());

  testWidgets('primary actions compress on touch and recover smoothly', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: AtmaFilledButton(
              onPressed: () {},
              child: const Text('Continue'),
            ),
          ),
        ),
      ),
    );
    final motion = find.descendant(
      of: find.byType(AtmaFilledButton),
      matching: find.byType(AnimatedScale),
    );
    expect(tester.widget<AnimatedScale>(motion).scale, 1);
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Continue')),
    );
    await tester.pump();
    expect(tester.widget<AnimatedScale>(motion).scale, lessThan(1));
    await gesture.moveBy(const Offset(8, 0));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedScale>(motion).scale, 1);
  });

  testWidgets('application shell lets the full page continue behind the dock', (
    tester,
  ) async {
    final app = AppController(catalog)..enterPreview();
    await tester.pumpWidget(AtmadipaApp(controller: app));
    await tester.pump(const Duration(milliseconds: 1400));
    final shell = tester
        .widgetList<Scaffold>(find.byType(Scaffold))
        .firstWhere((scaffold) => scaffold.bottomNavigationBar != null);
    expect(shell.extendBody, isTrue);
    final glass = tester.widget<AtmaGlass>(
      find.byKey(const ValueKey('tonal-navigation-dock')),
    );
    expect(glass.fillOpacity, 1.0);
    expect(glass.blurBackground, isFalse);
    expect(glass.border, isFalse);
    expect(
      tester
          .getSize(find.byKey(const ValueKey('tonal-navigation-dock')))
          .height,
      56,
    );
    final cradleFinder = find.byKey(
      const ValueKey('navigation-dock-center-cradle'),
    );
    final cradle = tester.widget<ClipPath>(cradleFinder);
    final cradleSize = tester.getSize(cradleFinder);
    final cradlePath = cradle.clipper!.getClip(cradleSize);
    expect(
      cradlePath.contains(Offset(cradleSize.width / 2, 2)),
      isFalse,
      reason: 'the top center is cut away for the Acharya medallion',
    );
    expect(
      cradlePath.contains(Offset(cradleSize.width / 2, cradleSize.height - 2)),
      isTrue,
      reason: 'the circular cut remains a single connected bottom bar',
    );
    expect(
      cradlePath.contains(Offset(20, cradleSize.height / 2)),
      isTrue,
      reason: 'the glass surface remains behind the side destinations',
    );
    final mark = tester.widget<Image>(
      find.byKey(const ValueKey('acharya-transparent-logo')),
    );
    final markProvider = mark.image is ResizeImage
        ? (mark.image as ResizeImage).imageProvider
        : mark.image;
    expect(
      (markProvider as AssetImage).assetName,
      'assets/branding/logo_mark_transparent.webp',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });

  testWidgets('Acharya medallion expands and opens a bottom-up full page', (
    tester,
  ) async {
    final app = AppController(catalog, auth: signedInTestAuth())
      ..enterPreview();
    await tester.pumpWidget(AtmadipaApp(controller: app));
    await tester.pumpAndSettle();

    final center = find.byKey(const ValueKey('dock-hit-AI Acharya'));
    final scaleAncestor = find.ancestor(
      of: center,
      matching: find.byType(AnimatedScale),
    );
    final gesture = await tester.startGesture(tester.getCenter(center));
    await tester.pump();
    expect(
      tester
          .widgetList<AnimatedScale>(scaleAncestor)
          .any((item) => item.scale > 1),
      isTrue,
    );
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 80));
    expect(app.route.destination, Destination.acharya);
    expect(find.byType(AtmaNavigationDock), findsNothing);
    expect(find.text('Namaskaram Sadhak!'), findsOneWidget);
    final verticalSlide = tester
        .widgetList<SlideTransition>(find.byType(SlideTransition))
        .any((transition) => transition.position.value.dy > 0);
    expect(verticalSlide, isTrue);
    await tester.pumpAndSettle();
    app.back();
    await tester.pumpAndSettle();
    expect(find.byType(AtmaNavigationDock), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });

  testWidgets('source verse size sheet uses an opaque foreground', (
    tester,
  ) async {
    final app = AppController(catalog)..enterPreview();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showSizePicker(context, app),
              child: const Text('Open size'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open size'));
    await tester.pumpAndSettle();
    final surface = tester.widget<AtmaGlass>(
      find.byKey(const ValueKey('opaque-bottom-sheet-surface')),
    );
    expect(surface.fillOpacity, 1.0);
    expect(surface.blurBackground, isFalse);
    expect(find.text('Source verse size'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });

  testWidgets(
    'splash renders minimal bold Cinzel wordmark and Sanskrit motto without loading clutter',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: SplashScreen(),
          ),
        ),
      );
      final wordmarkFinder = find.byKey(const ValueKey('splash-wordmark'));
      expect(wordmarkFinder, findsOneWidget);
      final wordmarkText = tester.widget<Text>(wordmarkFinder);
      expect(wordmarkText.data, 'ĀtmaDīpa');
      expect(wordmarkText.style?.fontFamily, 'Cinzel');
      expect(wordmarkText.style?.fontWeight, FontWeight.w700);
      expect(find.text('असतो मा सद्गमय'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(AtmaTwinkleField), findsNothing);
    },
  );

  testWidgets('verse layers reflow with an unclipped elevated drag proxy', (
    tester,
  ) async {
    final app = AppController(catalog)..enterPreview();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showLayerEditor(context, app),
                child: const Text('Open layout'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open layout'));
    await tester.pumpAndSettle();

    final reorderable = tester.widget<ReorderableListView>(
      find.byType(ReorderableListView),
    );
    expect(reorderable.clipBehavior, Clip.none);
    expect(reorderable.proxyDecorator, isNotNull);
    final originalOrder = app.layerOrder.map((layer) => layer.id).toList();

    final handle = find.byIcon(Icons.drag_indicator_rounded).first;
    final gesture = await tester.startGesture(tester.getCenter(handle));
    await tester.pump(const Duration(milliseconds: 120));
    await gesture.moveBy(const Offset(0, 180));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(ReorderableDragStartListener), findsWidgets);
    await gesture.up();
    await tester.pumpAndSettle();

    expect(app.layerOrder.map((layer) => layer.id), isNot(originalOrder));
    expect(app.layerOrder.first.id, originalOrder.first);
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });
}
