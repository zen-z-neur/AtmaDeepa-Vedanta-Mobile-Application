import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/screens/startup_screens.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('source workflow and screen review', (tester) async {
    final catalog = await LocalCatalog.load();
    final app = AppController(catalog)..themeMode = ThemeMode.light;
    // The test owns startup timing and captures the completed reveal sequence.
    await tester.pumpWidget(
      AtmadipaApp(controller: app, autoAdvanceSplash: false),
    );
    await binding.convertFlutterSurfaceToImage();
    await tester.pump(SplashScreen.revealDuration);
    expect(find.text('ĀtmaDīpa — Vedānta Darśana'), findsOneWidget);
    expect(find.text('ĀtmaDīpa • The Light of the Self'), findsOneWidget);
    _expectNoDevanagari(tester, 'splash');
    await binding.takeScreenshot('00_splash');
    Future<void> capture(String name) async {
      await tester.pumpAndSettle();
      _expectNoDevanagari(tester, name);
      await binding.takeScreenshot(name);
    }

    Future<void> scrollTo(Finder finder, [double delta = 350]) async {
      await tester.scrollUntilVisible(
        finder,
        delta,
        scrollable: find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .first,
      );
      await tester.pumpAndSettle();
    }

    app.finishSplash();
    await capture('01_onboarding');
    await tester.tap(find.text('Continue'));
    await capture('02_onboarding_reader');
    await tester.tap(find.text('Continue'));
    await capture('03_onboarding_research');
    await tester.tap(find.text('Begin your journey'));
    await capture('04_welcome');
    expect(find.text('Start Journey'), findsOneWidget);
    await tester.tap(find.text('Start Journey'));
    await capture('05_home');
    await tester.tap(find.text('Vedānta'));
    await capture('06_darshanam');
    await tester.tap(find.text('Major Upanishads'));
    await capture('07_category');
    await tester.tap(find.text('108 Upanishads'));
    await capture('30_upanishad_canon');
    await tester.tap(find.text('Available texts'));
    await tester.pumpAndSettle();
    final isha = find.text('Isha Upanishad');
    await tester.scrollUntilVisible(
      isha,
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(isha);
    await capture('08_scripture_description');
    await tester.tap(find.text('Start Reading'));
    await capture('09_reader_isha');
    app.openPassage('gita_2_47');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Table of contents'));
    await capture('10_reader_drawer_collapsed');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(app.readerDrawerOpen, isFalse);
    expect(app.route.destination, Destination.reader);
    await tester.tap(find.byTooltip('Table of contents'));
    await tester.pumpAndSettle();
    final drawerField = find.descendant(
      of: find.byType(Drawer),
      matching: find.byType(TextField),
    );
    await tester.enterText(drawerField, '2.47');
    await capture('11_reader_drawer_filter');
    await tester.tap(
      find.descendant(
        of: find.byType(Drawer),
        matching: find.byWidgetPredicate((w) => w is Text && w.data == '2.47'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Bookmark verse'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Reader options'));
    await capture('12_reader_options');
    await tester.tap(find.text('Customize Verse layout'));
    await capture('13_verse_layout');
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Reader options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Go to verse'));
    await capture('14_jump_to_verse');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Enter full screen'));
    await capture('15_reader_fullscreen');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(app.fullscreen, isFalse);
    app.go(Destination.settings);
    await capture('16_settings');
    await scrollTo(find.text('CHANTING VOICE & AUDIO'));
    await capture('31_settings_audio');
    await scrollTo(find.text('VEDĀNTA ĀCĀRYA'));
    await capture('32_settings_ai');
    await scrollTo(find.text('DATA & PRIVACY'));
    await capture('33_settings_privacy');
    await scrollTo(find.text('APPEARANCE'), -500);
    app.setTheme(ThemeMode.dark);
    await capture('17_settings_dark');
    app.back();
    await capture('18_reader_dark');
    final wordLayer = find.byKey(const ValueKey('verse_layer_word_breakdown'));
    await scrollTo(wordLayer);
    await tester.tap(
      find.descendant(
        of: wordLayer,
        matching: find.byKey(const ValueKey('word_row_0')),
      ),
    );
    await capture('34_reader_word_study');
    await scrollTo(find.byKey(const ValueKey('verse_layer_commentary')));
    await capture('35_reader_commentary');
    await scrollTo(find.byKey(const ValueKey('verse_layer_nididhyasana')));
    await capture('36_reader_contemplation');
    app.setTheme(ThemeMode.light);
    app.go(Destination.saved);
    await capture('19_saved');
    app.go(Destination.search, id: 'karmany evadhikaras');
    await capture('20_search');
    final result = find.text('Read in context');
    for (var i = 0; i < 6 && result.evaluate().isEmpty; i++) {
      await tester.drag(
        find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .first,
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
    }
    expect(result, findsOneWidget);
    await capture('21_search_results');
    app.go(Destination.dictionary);
    await capture('22_dictionary');
    await tester.enterText(find.byType(TextField).first, 'adhyaropa');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ExpansionTile).first);
    await capture('23_dictionary_detail');
    app.go(Destination.acharya);
    await capture('24_acharya');
    await tester.tap(find.text('FAQ'));
    await capture('25_faq');
    await tester.tap(
      find.text(catalog.faqs.first['questionEnglish'] as String).last,
    );
    await capture('26_authored_answer');
    app.go(Destination.concepts);
    await capture('27_concepts');
    app.go(Destination.concept, id: catalog.concepts.first['id'] as String);
    await capture('28_concept_detail');
    app.home();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await capture('29_departure');
    await tester.tap(find.text('Stay here'));
    await tester.pumpAndSettle();
    expect(app.route.destination, Destination.home);
  });
}

void _expectNoDevanagari(WidgetTester tester, String screen) {
  final devanagari = RegExp(r'[\u0900-\u097F\u1CD0-\u1CFF\uA8E0-\uA8FF]');
  final visible = <String>[
    for (final widget in tester.widgetList<Text>(find.byType(Text)))
      widget.data ?? widget.textSpan?.toPlainText() ?? '',
    for (final widget in tester.widgetList<SelectableText>(
      find.byType(SelectableText),
    ))
      widget.data ?? widget.textSpan?.toPlainText() ?? '',
  ];
  final leaks = visible.where(devanagari.hasMatch).toList();
  expect(leaks, isEmpty, reason: '$screen contains Devanagari: $leaks');
}
