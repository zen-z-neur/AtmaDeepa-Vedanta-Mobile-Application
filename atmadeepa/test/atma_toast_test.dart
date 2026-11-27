import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/ui_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() {
    dismissMessage();
  });

  Widget wrapHost(Widget child, {ThemeData? theme}) {
    return MaterialApp(
      theme: theme ?? atmaTheme(Brightness.light),
      home: Scaffold(body: child),
    );
  }

  testWidgets('appears from bottom with fast animation and auto-dismisses', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapHost(
        Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              onPressed: () => showMessage(context, 'Verse saved'),
              child: const Text('Save'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Save'));
    await tester.pump();

    // Immediately present and starting below its settled Y position.
    expect(find.text('Verse saved'), findsOneWidget);
    final initialY = tester.getCenter(find.text('Verse saved')).dy;

    await tester.pump(const Duration(milliseconds: 240));
    final settledY = tester.getCenter(find.text('Verse saved')).dy;
    expect(settledY, lessThan(initialY));

    // Still visible before auto-dismiss duration elapses.
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.text('Verse saved'), findsOneWidget);

    // Dismisses after duration + exit animation without leaving any timer.
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pumpAndSettle();
    expect(find.text('Verse saved'), findsNothing);
  });

  testWidgets(
    'never queues: immediately replaces active notification and resets timer',
    (tester) async {
      await tester.pumpWidget(
        wrapHost(
          Builder(
            builder: (context) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ElevatedButton(
                    onPressed: () => showMessage(context, 'First notice'),
                    child: const Text('First'),
                  ),
                  ElevatedButton(
                    onPressed: () => showMessage(context, 'Second notice'),
                    child: const Text('Second'),
                  ),
                  ElevatedButton(
                    onPressed: () => showMessage(context, 'Third notice'),
                    child: const Text('Third'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('First'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('First notice'), findsOneWidget);

      // Advance partway through First's lifetime, then trigger Second.
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.tap(find.text('Second'));
      await tester.pump();

      // Immediately shows Second, never queues First.
      expect(find.text('First notice'), findsNothing);
      expect(find.text('Second notice'), findsOneWidget);

      // Trigger Third immediately on top of Second.
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Third'));
      await tester.pump();

      expect(find.text('Second notice'), findsNothing);
      expect(find.text('Third notice'), findsOneWidget);

      // Past First/Second's original timeout, Third remains visible because
      // its timer was reset.
      await tester.pump(const Duration(milliseconds: 1200));
      expect(find.text('Third notice'), findsOneWidget);

      // Once Third finishes, nothing else appears from any queue.
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pumpAndSettle();
      expect(find.text('First notice'), findsNothing);
      expect(find.text('Second notice'), findsNothing);
      expect(find.text('Third notice'), findsNothing);
    },
  );

  testWidgets('replaces cleanly even if triggered mid-dismissal', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapHost(
        Builder(
          builder: (context) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ElevatedButton(
                  onPressed: () => showMessage(
                    context,
                    'Old notice',
                    duration: const Duration(milliseconds: 500),
                  ),
                  child: const Text('Old'),
                ),
                ElevatedButton(
                  onPressed: () => showMessage(context, 'Fresh notice'),
                  child: const Text('Fresh'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Old'));
    await tester.pumpAndSettle();

    // Advance just into the 150ms exit animation.
    await tester.pump(const Duration(milliseconds: 550));
    await tester.tap(find.text('Fresh'));
    await tester.pumpAndSettle();

    expect(find.text('Old notice'), findsNothing);
    expect(find.text('Fresh notice'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pumpAndSettle();
    expect(find.text('Fresh notice'), findsNothing);
  });

  testWidgets('supports action button and dismisses when action is tapped', (
    tester,
  ) async {
    var undone = false;
    await tester.pumpWidget(
      wrapHost(
        Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              onPressed: () => showMessage(
                context,
                'Bookmark removed',
                actionLabel: 'Undo',
                onAction: () => undone = true,
              ),
              child: const Text('Remove'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();

    expect(find.text('Bookmark removed'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    expect(undone, isTrue);
    expect(find.text('Bookmark removed'), findsNothing);
  });

  testWidgets('floats above modal bottom sheets and respects AtmaToastInset', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapHost(
        AtmaToastInset(
          extraBottom: 92,
          child: Builder(
            builder: (context) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ElevatedButton(
                    onPressed: () => showMessage(context, 'Above dock'),
                    child: const Text('DockToast'),
                  ),
                  ElevatedButton(
                    onPressed: () => showGlassBottomSheet<void>(
                      context: context,
                      builder: (sheetCtx) => Padding(
                        padding: const EdgeInsets.all(24),
                        child: ElevatedButton(
                          onPressed: () =>
                              showMessage(sheetCtx, 'Inside sheet'),
                          child: const Text('SheetToast'),
                        ),
                      ),
                    ),
                    child: const Text('OpenSheet'),
                  ),
                ],
              ),
            ),
          ),
        ),
        theme: atmaTheme(Brightness.dark),
      ),
    );

    await tester.tap(find.text('DockToast'));
    await tester.pumpAndSettle();
    final dockToastBottom = tester.getBottomLeft(find.text('Above dock')).dy;

    await tester.tap(find.text('OpenSheet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SheetToast'));
    await tester.pumpAndSettle();

    expect(find.text('Inside sheet'), findsOneWidget);
    final sheetToastBottom = tester.getBottomLeft(find.text('Inside sheet')).dy;
    // Modal sheet does not inherit the main dock inset, so it sits lower.
    expect(sheetToastBottom, greaterThan(dockToastBottom));

    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pumpAndSettle();
  });

  testWidgets('respects disableAnimations and swipe-down dismissal', (
    tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: wrapHost(
          Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => showMessage(context, 'Copied'),
                child: const Text('Copy'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Copy'));
    await tester.pump();
    expect(find.text('Copied'), findsOneWidget);

    await tester.fling(find.text('Copied'), const Offset(0, 80), 600);
    await tester.pumpAndSettle();
    expect(find.text('Copied'), findsNothing);
  });
}
