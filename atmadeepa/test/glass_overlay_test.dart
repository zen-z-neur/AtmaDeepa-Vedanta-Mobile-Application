import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/ui_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;
  setUpAll(() async => catalog = await LocalCatalog.load());
  testWidgets(
    'nested overlays stay sharp and scene blur clears only after the last pop',
    (tester) async {
      final app = AppController(catalog)..enterPreview();
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();
      final scene = find.byKey(const ValueKey('background-overlay-blur'));
      expect(tester.widget<ImageFiltered>(scene).enabled, isFalse);
      final context = tester.element(find.byType(AtmaNavigationDock));
      showGlassBottomSheet<void>(
        context: context,
        builder: (sheet) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Glass sheet'),
            TextButton(
              onPressed: () => showGlassDialog<void>(
                context: sheet,
                builder: (_) =>
                    const AlertDialog(title: Text('Sharp foreground')),
              ),
              child: const Text('Open nested dialog'),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<ImageFiltered>(scene).enabled, isTrue);
      expect(
        find.descendant(of: scene, matching: find.text('Glass sheet')),
        findsNothing,
      );
      await tester.tap(find.text('Open nested dialog'));
      await tester.pumpAndSettle();
      expect(find.text('Sharp foreground'), findsOneWidget);
      expect(
        find.descendant(of: scene, matching: find.text('Sharp foreground')),
        findsNothing,
      );
      Navigator.of(tester.element(find.text('Sharp foreground'))).pop();
      await tester.pumpAndSettle();
      expect(tester.widget<ImageFiltered>(scene).enabled, isTrue);
      Navigator.of(tester.element(find.text('Glass sheet'))).pop();
      await tester.pumpAndSettle();
      expect(tester.widget<ImageFiltered>(scene).enabled, isFalse);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  testWidgets('compact popup menus do not blur the application scene', (
    tester,
  ) async {
    final app = AppController(catalog)..enterPreview();
    await tester.pumpWidget(AtmadipaApp(controller: app));
    await tester.pumpAndSettle();
    final scene = find.byKey(const ValueKey('background-overlay-blur'));
    final context = tester.element(find.byType(AtmaNavigationDock));
    showMenu<String>(
      context: context,
      position: const RelativeRect.fromLTRB(20, 20, 200, 200),
      items: const [PopupMenuItem(value: 'one', child: Text('One'))],
    );
    await tester.pumpAndSettle();
    expect(find.text('One'), findsOneWidget);
    expect(tester.widget<ImageFiltered>(scene).enabled, isFalse);
    Navigator.of(tester.element(find.text('One'))).pop();
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });

  testWidgets('switching to light glass retains readable inherited card text', (
    tester,
  ) async {
    final app = AppController(catalog)..enterPreview();
    await tester.pumpWidget(AtmadipaApp(controller: app));
    await tester.pumpAndSettle();
    app.setTheme(ThemeMode.light);
    app.home();
    await tester.pumpAndSettle();
    final title = find.text(app.currentScripture.title).first;
    final scheme = Theme.of(tester.element(title)).colorScheme;
    expect(scheme.brightness, Brightness.light);
    expect(
      tester.renderObject<RenderParagraph>(title).text.style?.color,
      scheme.onSurface,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });

  testWidgets(
    'five glass dock destinations remain tappable with enlarged text',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = AppController(catalog)..enterPreview();
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('acharya-transparent-logo')),
        findsOneWidget,
      );
      const expected = <int, Destination>{
        0: Destination.home,
        1: Destination.darshanam,
        3: Destination.dictionary,
        4: Destination.sangha,
      };
      for (final index in [3, 4, 1, 0]) {
        final destination = find.byKey(ValueKey('dock-destination-$index'));
        expect(destination, findsOneWidget);
        await tester.tap(destination);
        await tester.pumpAndSettle();
        expect(app.route.destination, expected[index]);
        expect(tester.takeException(), isNull);
      }
      await tester.tap(find.byKey(const ValueKey('dock-destination-2')));
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.acharya);
      expect(find.byType(AtmaNavigationDock), findsNothing);
      app.back();
      await tester.pumpAndSettle();
      expect(find.byType(AtmaNavigationDock), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  testWidgets(
    'overlays, bottom sheets, dialogs, and menus are 90% opaque with no overriding gradient in light and dark modes',
    (tester) async {
      final app = AppController(catalog)..enterPreview();
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        app.setTheme(mode);
        await tester.pumpWidget(AtmadipaApp(controller: app));
        await tester.pumpAndSettle();

        final context = tester.element(find.byType(AtmaNavigationDock));
        final theme = Theme.of(context);
        expect(theme.dialogTheme.backgroundColor?.a, closeTo(0.90, 0.01));
        expect(theme.popupMenuTheme.color?.a, closeTo(0.90, 0.01));
        expect(
          theme.dropdownMenuTheme.menuStyle?.backgroundColor
              ?.resolve(const <WidgetState>{})
              ?.a,
          closeTo(0.90, 0.01),
        );

        showGlassBottomSheet<void>(
          context: context,
          builder: (_) => const Text('Sheet content'),
        );
        await tester.pumpAndSettle();

        final sheetGlass = find.byKey(
          const ValueKey('opaque-bottom-sheet-surface'),
        );
        expect(sheetGlass, findsOneWidget);
        final decoratedBoxes = tester
            .widgetList<DecoratedBox>(
              find.descendant(
                of: sheetGlass,
                matching: find.byType(DecoratedBox),
              ),
            )
            .where((box) {
              final d = box.decoration;
              return d is BoxDecoration && d.color != null;
            })
            .toList();
        expect(decoratedBoxes, isNotEmpty);
        final surfaceDecoration =
            decoratedBoxes.first.decoration as BoxDecoration;
        expect(surfaceDecoration.color!.a, closeTo(0.90, 0.01));
        expect(surfaceDecoration.gradient, isNull);

        Navigator.of(tester.element(find.text('Sheet content'))).pop();
        await tester.pumpAndSettle();
      }
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );
}
