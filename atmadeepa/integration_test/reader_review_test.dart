import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/ui_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('canonical Sanskrit and source-style word study on Android', (
    tester,
  ) async {
    final catalog = await LocalCatalog.load();
    final app = AppController(catalog)
      ..enterPreview()
      ..openPassage('gita_2_47');
    await tester.pumpWidget(AtmadipaApp(controller: app));
    await binding.convertFlutterSurfaceToImage();
    await tester.pumpAndSettle();

    Future<void> capture(String name) async {
      await tester.pumpAndSettle();
      await binding.takeScreenshot(name);
    }

    Future<void> scrollTo(Finder finder) async {
      await tester.scrollUntilVisible(
        finder,
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
    }

    final source = find.byKey(const ValueKey('canonical_sanskrit_verse'));
    expect(
      tester.widget<SelectableText>(source).data,
      contains('कर्मण्येवाधिकारस्ते'),
    );
    await capture('reader_compact_sanskrit');
    await tester.tap(find.byType(DropdownButton<AppLanguage>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hindi').last);
    await tester.pumpAndSettle();
    expect(app.uiLanguage, AppLanguage.english);
    expect(app.readingLanguage, AppLanguage.hindi);
    expect(
      tester.widget<SelectableText>(source).data,
      contains('कर्मण्येवाधिकारस्ते'),
    );
    await capture('reader_english_ui_hindi_study');
    app.setReadingLanguage(AppLanguage.english);

    final row = find.byKey(const ValueKey('word_row_0'));
    await scrollTo(row);
    expect(
      find.descendant(
        of: row,
        matching: find.text(app.current.words.first['sanskritWord'] as String),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: row,
        matching: find.text(app.current.words.first['directMeaning'] as String),
      ),
      findsOneWidget,
    );
    await capture('reader_word_rows');
    await tester.tap(row);
    await tester.pumpAndSettle();
    await scrollTo(find.byKey(const ValueKey('inspected_word_card')));
    await capture('reader_word_inspection');

    await scrollTo(find.byKey(const ValueKey('verse_layer_commentary')));
    await capture('reader_commentary_color');
    await scrollTo(find.byKey(const ValueKey('verse_layer_nididhyasana')));
    await capture('reader_contemplation_color');
    app.setTheme(ThemeMode.dark);
    await capture('reader_contemplation_dark');
    app.setTheme(ThemeMode.light);
    app.setFullscreen(true);
    await tester.pumpAndSettle();
    expect(find.byType(AtmaNavigationDock), findsNothing);
    expect(find.byKey(const ValueKey('verse_navigation')), findsOneWidget);
    final top = tester
        .getTopLeft(find.byKey(const ValueKey('verse_navigation')))
        .dy;
    tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .jumpTo(0);
    await capture('reader_fullscreen_top_navigation');
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -1200));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('verse_navigation'))).dy,
      top,
    );
    await capture('reader_fullscreen_scrolled');
    await tester.tap(find.byTooltip('Next verse'));
    await tester.pumpAndSettle();
    expect(app.current.id, 'gita_2_48');
    await tester.tap(find.byTooltip('Exit full screen'));
    await tester.pumpAndSettle();
    expect(find.byType(AtmaNavigationDock), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
