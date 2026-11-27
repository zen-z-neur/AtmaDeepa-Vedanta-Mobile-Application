import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/ui_components.dart';

import 'helpers/backend_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;
  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  test('fixture covers every source navigation collection', () {
    expect(catalog.scriptures.length, 23);
    expect(catalog.dictionary.length, 192);
    expect(catalog.canon.length, 108);
    expect(catalog.faqs.length, 33);
    expect(
      catalog.passages.map((v) => v.id).toSet().length,
      catalog.passages.length,
    );
    for (final scripture in catalog.scriptures) {
      expect(catalog.versesFor(scripture.id), isNotEmpty, reason: scripture.id);
      expect(
        catalog.chaptersFor(scripture.id).expand((c) => c.verses).length,
        catalog.versesFor(scripture.id).length,
      );
    }
    expect(normalizeSearch('Ātman Śaṅkara'), 'atman sankara');
  });

  test('reading position and locked original survive customization', () {
    final app = AppController(catalog);
    app.enterPreview();
    app.openPassage('gita_2_47');
    app.adjacent(1);
    expect(app.current.number, 48);
    app.openScripture('isha');
    app.openScripture('gita');
    expect(app.current.id, 'gita_2_48');
    app.toggleLayer(VerseLayer.original);
    app.reorderLayer(3, 0);
    expect(app.layerOrder.first, VerseLayer.original);
    expect(app.visibleLayers, contains(VerseLayer.original));
    app.dispose();
  });

  test(
    'local UI preferences restore while key drafts remain temporary',
    () async {
      Json? saved;
      final app = AppController(
        catalog,
        auth: signedInTestAuth(),
        writePreferences: (value) async {
          saved = value;
        },
      );
      app.openPassage('gita_2_47');
      app.toggleSaved('gita_2_47');
      app.apiKeyDraft = 'temporary-test-value';
      app.setTheme(ThemeMode.dark);
      app.setUiLanguage(AppLanguage.hindi);
      app.setReadingLanguage(AppLanguage.nepali);
      await app.flushPreferences();
      final restored = AppController(
        catalog,
        auth: signedInTestAuth(),
        preferences: saved,
      );
      expect(restored.current.id, 'gita_2_47');
      expect(restored.savedIds, contains('gita_2_47'));
      expect(restored.themeMode, ThemeMode.dark);
      expect(restored.uiLanguage, AppLanguage.hindi);
      expect(restored.readingLanguage, AppLanguage.nepali);
      expect(restored.apiKeyDraft, isEmpty);
      expect(saved.toString(), isNot(contains('temporary-test-value')));
      app.dispose();
      restored.dispose();
    },
  );

  testWidgets('first use follows onboarding, welcome transition and Home hub', (
    tester,
  ) async {
    final app = AppController(catalog)..finishSplash();
    await tester.pumpWidget(AtmadipaApp(controller: app));
    await tester.pumpAndSettle();
    expect(app.stage, StartupStage.language);
    expect(find.text('Choose Language'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();
    expect(app.stage, StartupStage.onboarding);
    expect(find.text('A quiet place to study Vedanta'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Vedanta — ĀtmaDīpa'), findsOneWidget);
    expect(find.text('Start Journey'), findsOneWidget);
    await tester.tap(find.text('Start Journey'));
    await tester.pumpAndSettle();
    expect(app.stage, StartupStage.auth);
    final continueWithoutLogin = find.text('Continue without login');
    expect(continueWithoutLogin, findsOneWidget);
    await tester.ensureVisible(continueWithoutLogin);
    await tester.tap(continueWithoutLogin);
    await tester.pumpAndSettle();
    expect(app.stage, StartupStage.ready);
    await tester.scrollUntilVisible(
      find.text('EXPLORE'),
      300,
      scrollable: find
          .byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text('EXPLORE'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('home-open-explore')));
    await tester.tap(find.byKey(const ValueKey('home-open-explore')));
    await tester.pumpAndSettle();
    expect(app.route.destination, Destination.explore);
    expect(find.text('Reader'), findsWidgets);
    expect(find.text('Vocabulary'), findsWidgets);
    expect(find.text('Scripture library'), findsOneWidget);
  });

  testWidgets(
    'language selection screen allows choosing language and persists choice',
    (tester) async {
      final app = AppController(catalog)..finishSplash();
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      expect(find.text('Choose Language'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('हिन्दी'), findsOneWidget);
      expect(find.text('नेपाली'), findsOneWidget);

      // Select Hindi
      await tester.tap(find.text('हिन्दी'));
      await tester.pumpAndSettle();

      // In Hindi, title and button reflect Hindi via AtmaLocaleScope
      expect(find.text('भाषा चुनें'), findsOneWidget);
      expect(find.text('आगे बढ़ें'), findsOneWidget);

      // Tap Continue
      await tester.tap(find.text('आगे बढ़ें'));
      await tester.pumpAndSettle();

      expect(app.languageSelected, isTrue);
      expect(app.uiLanguage, AppLanguage.hindi);
      expect(app.readingLanguage, AppLanguage.hindi);
      expect(app.stage, StartupStage.onboarding);
    },
  );

  testWidgets(
    'Home to scripture description to reader drawer retains source flow',
    (tester) async {
      final app = AppController(catalog, auth: signedInTestAuth())
        ..enterPreview();
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('home-open-explore')),
        300,
        scrollable: find
            .byWidgetPredicate(
              (widget) =>
                  widget is Scrollable &&
                  widget.axisDirection == AxisDirection.down,
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-open-explore')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('explore-library')));
      await tester.pumpAndSettle();
      final darshanamScrollable = find
          .descendant(
            of: find.byType(ContentList),
            matching: find.byType(Scrollable),
          )
          .first;
      final isha = find.text('Īśāvāsya Upaniṣad');
      await tester.scrollUntilVisible(
        isha,
        350,
        scrollable: darshanamScrollable,
      );
      await tester.pumpAndSettle();
      await tester.tap(isha.first);
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.scripture);
      await tester.tap(find.text('Start Reading'));
      await tester.pumpAndSettle();
      expect(app.current.scriptureId, 'isha');
      await tester.tap(find.byTooltip('Table of contents'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ExpansionTile>(find.byType(ExpansionTile).first)
            .initiallyExpanded,
        isFalse,
      );
      await tester.tap(find.byType(ExpansionTile).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('1.2'));
      await tester.pumpAndSettle();
      expect(app.current.id, 'isha_2');
      await tester.tap(find.byTooltip('Bookmark verse'));
      await tester.pumpAndSettle();
      expect(app.savedIds, contains('isha_2'));
      await tester.tap(find.byTooltip('Reader options'));
      await tester.pumpAndSettle();
      expect(find.text('Customize Verse layout'), findsOneWidget);
      expect(find.text('Shloka size'), findsOneWidget);
    },
  );

  testWidgets('English interface labels remain English across the app', (
    tester,
  ) async {
    final app = AppController(catalog);
    await tester.pumpWidget(
      AtmadipaApp(controller: app, autoAdvanceSplash: false),
    );
    await tester.pump();
    _expectNoDevanagari(tester, 'splash');

    app.finishSplash();
    await tester.pumpAndSettle();
    _expectNoDevanagari(tester, 'onboarding');

    app.completeOnboarding();
    await tester.pumpAndSettle();
    _expectNoDevanagari(tester, 'welcome');

    app.enterPreview();
    await tester.pumpAndSettle();
    _expectNoDevanagari(tester, 'home');

    final routes = <AppRoute>[
      const AppRoute(Destination.darshanam),
      const AppRoute(
        Destination.category,
        category: ScriptureCategory.upanishads,
      ),
      const AppRoute(Destination.scripture, id: 'isha'),
      const AppRoute(Destination.reader),
      const AppRoute(Destination.dictionary),
      const AppRoute(Destination.acharya),
      const AppRoute(Destination.saved),
      const AppRoute(Destination.search),
      const AppRoute(Destination.concepts),
      const AppRoute(Destination.concept, id: 'brahman'),
      const AppRoute(Destination.settings),
    ];
    for (final route in routes) {
      app.go(route.destination, id: route.id, category: route.category);
      await tester.pumpAndSettle();
      _expectNoDevanagari(tester, route.destination.name);
    }

    app.dispose();
  });

  testWidgets('search state returns after reading a result', (tester) async {
    final app = AppController(catalog)
      ..enterPreview()
      ..go(Destination.search, id: 'karmany evadhikaras');
    await tester.pumpWidget(AtmadipaApp(controller: app));
    await tester.pumpAndSettle();
    final read = find.text('Read in context');
    for (var i = 0; i < 6 && read.evaluate().isEmpty; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -350));
      await tester.pumpAndSettle();
    }
    expect(read, findsOneWidget);
    await tester.ensureVisible(read.first);
    await tester.pumpAndSettle();
    await tester.tap(read.first);
    await tester.pumpAndSettle();
    expect(app.route.destination, Destination.reader);
    app.back();
    await tester.pumpAndSettle();
    final fields = tester.widgetList<TextField>(find.byType(TextField));
    expect(
      fields.any((field) => field.controller?.text == 'karmany evadhikaras'),
      isTrue,
    );
  });

  testWidgets('UI locale and reader language remain independent', (
    tester,
  ) async {
    final app = AppController(catalog)
      ..enterPreview()
      ..setUiLanguage(AppLanguage.nepali)
      ..setReadingLanguage(AppLanguage.hindi)
      ..openPassage('gita_2_47');
    await tester.pumpWidget(AtmadipaApp(controller: app));
    await tester.pumpAndSettle();
    expect(app.uiLanguage, AppLanguage.nepali);
    expect(app.readingLanguage, AppLanguage.hindi);
    expect(find.textContaining('कर्मण्येवाधिकारस्ते'), findsOneWidget);

    // Verify Verse Study Language in Settings
    app.go(Destination.settings);
    await tester.pumpAndSettle();
    expect(find.text('श्लोक-अध्ययन भाषा'), findsOneWidget);
    expect(find.text('हिन्दी'), findsWidgets);
  });

  testWidgets('Sanskrit source survives every UI and study language choice', (
    tester,
  ) async {
    final app = AppController(catalog)
      ..enterPreview()
      ..openPassage('gita_2_47');
    app.visibleLayers = {VerseLayer.original, VerseLayer.transliteration};
    await tester.pumpWidget(AtmadipaApp(controller: app));
    for (final ui in AppLanguage.values) {
      for (final reading in AppLanguage.values) {
        app.setUiLanguage(ui);
        app.setReadingLanguage(reading);
        await tester.pumpAndSettle();
        final original = tester.widget<SelectableText>(
          find.byKey(const ValueKey('canonical_sanskrit_verse')),
        );
        expect(
          original.data,
          contains(app.current.original.trim()),
          reason: '${ui.name}/${reading.name}',
        );
        expect(original.data, contains('कर्मण्येवाधिकारस्ते'));
        expect(original.data, isNot(contains('karmaṇy')));
      }
    }
    app.setUiLanguage(AppLanguage.english);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('verse_layer_transliteration')),
      220,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('karmaṇy'), findsWidgets);
  });

  testWidgets(
    'Hindi study content and Sanskrit word rows survive an English UI',
    (tester) async {
      final verse = catalog.findPassage('gita_2_47')!;
      // Editorial test data only: the shipped corpus still uses honest fallback.
      verse.translations['hi'] = {
        'meaning': 'कर्म करने में ही तुम्हारा अधिकार है।',
        'commentary': 'फलासक्ति त्यागकर कर्तव्य का पालन करें।',
        'contemplation': 'आज मैं किस फलासक्ति को छोड़ सकता हूँ?',
        'words': [
          {'directMeaning': 'कर्म में', 'grammaticalRole': 'सप्तमी विभक्ति'},
        ],
      };
      addTearDown(() => verse.translations.remove('hi'));
      final app = AppController(catalog)
        ..enterPreview()
        ..setReadingLanguage(AppLanguage.hindi)
        ..openPassage(verse.id);
      app.visibleLayers = {
        VerseLayer.original,
        VerseLayer.meaning,
        VerseLayer.words,
        VerseLayer.commentary,
        VerseLayer.contemplation,
      };
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();
      final scrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('कर्म करने में ही तुम्हारा अधिकार है।'),
        220,
        scrollable: scrollable,
      );
      expect(find.text('कर्म करने में ही तुम्हारा अधिकार है।'), findsOneWidget);
      final row = find.byKey(const ValueKey('word_row_0'));
      await tester.scrollUntilVisible(row, 220, scrollable: scrollable);
      expect(
        find.descendant(
          of: row,
          matching: find.text(verse.words.first['sanskritWord'] as String),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: row,
          matching: find.text(verse.words.first['transliteration'] as String),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: row, matching: find.text('कर्म में')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: row, matching: find.text('सप्तमी विभक्ति')),
        findsOneWidget,
      );
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('inspected_word_card')), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('फलासक्ति त्यागकर कर्तव्य का पालन करें।'),
        300,
        scrollable: scrollable,
      );
      expect(
        find.text('फलासक्ति त्यागकर कर्तव्य का पालन करें।'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('आज मैं किस फलासक्ति को छोड़ सकता हूँ?'),
        220,
        scrollable: scrollable,
      );
      expect(
        find.text('आज मैं किस फलासक्ति को छोड़ सकता हूँ?'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'reader hides bottom dock and has translucent bottom verse navigation',
    (tester) async {
      final app = AppController(catalog)
        ..enterPreview()
        ..openPassage('gita_2_47');
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();
      expect(find.byType(AtmaNavigationDock), findsNothing);
      final navigator = find.byKey(const ValueKey('verse_navigation'));
      expect(navigator, findsOneWidget);
      expect(find.byTooltip('Next verse'), findsOneWidget);
      await tester.tap(find.byTooltip('Next verse'));
      await tester.pumpAndSettle();
      expect(app.current.id, 'gita_2_48');
      await tester.tap(find.byTooltip('Previous verse'));
      await tester.pumpAndSettle();
      expect(app.current.id, 'gita_2_47');
    },
  );

  testWidgets(
    'commentary and Nididhyasana actions are centered and contemplation has no copy or share controls',
    (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final app = AppController(catalog)
        ..enterPreview()
        ..openPassage('gita_2_47');
      addTearDown(app.dispose);
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      final commentaryAction = find.byKey(
        const ValueKey('commentary_ai_action'),
      );
      await tester.scrollUntilVisible(
        commentaryAction,
        450,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.getCenter(commentaryAction).dx, closeTo(210, 1));

      final contemplation = find.byKey(
        const ValueKey('verse_layer_nididhyasana'),
      );
      expect(
        find.descendant(
          of: contemplation,
          matching: find.byIcon(Icons.copy_outlined),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: contemplation,
          matching: find.byIcon(Icons.ios_share_rounded),
        ),
        findsNothing,
      );
      final ask = find.byKey(const ValueKey('nididhyasana_ask_acharya'));
      await tester.scrollUntilVisible(
        ask,
        350,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.getCenter(ask).dx, closeTo(210, 1));
    },
  );

  test('Hindi and Nepali cover labels from every application area', () {
    const labels = [
      'Profile & Cloud Sync',
      'Sign In',
      'Create Account',
      'Continue without login',
      'Available texts',
      'Bookshelf grid',
      'No scriptures found',
      'Word-by-Word Breakdown',
      'Commentary & Vedantic Purport',
      'Source text',
      'Prose order',
      'Word study',
      'Explanation',
      'Reflection',
      'Device Voice',
      'Slow',
      'Balanced',
      'Quick',
      'Choose Profile Picture',
      'Save Profile Changes',
      'Search scriptures & verses',
      'Try adjusting your scripture, chapter or search term.',
      'More commentary from Acharya AI',
      'Bring this verse into daily life',
      'Set up AI in Settings first.',
    ];
    for (final label in labels) {
      expect(
        UiCopy.translate(label, AppLanguage.hindi),
        isNot(label),
        reason: 'Missing Hindi: $label',
      );
      expect(
        UiCopy.translate(label, AppLanguage.nepali),
        isNot(label),
        reason: 'Missing Nepali: $label',
      );
    }
  });

  testWidgets('large text retains startup, reader and settings controls', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final app = AppController(catalog)..enterPreview();
    await tester.pumpWidget(AtmadipaApp(controller: app));
    await tester.pumpAndSettle();
    app.openPassage('gita_2_47');
    await tester.pumpAndSettle();
    expect(find.byTooltip('Next verse'), findsWidgets);
    await tester.tap(find.byTooltip('Reader options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enter full screen'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Next verse').hitTestable(), findsOneWidget);
    expect(find.byTooltip('Exit full screen').hitTestable(), findsOneWidget);
    await tester.tap(find.byTooltip('Exit full screen'));
    await tester.pumpAndSettle();
    app.go(Destination.settings);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Verse Layout'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Verse Layout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    app.replayJourney();
    await tester.pumpAndSettle();
    expect(find.text('Continue'), findsOneWidget);
  });
}

void _expectNoDevanagari(WidgetTester tester, String screen) {
  final devanagari = RegExp(r'[\u0900-\u097F\u1CD0-\u1CFF\uA8E0-\uA8FF]');
  // Interface copy is localized; scripture and translated study content keep
  // their own language and must never be subject to this interface check.
  final visible = tester
      .widgetList<AtmaText>(find.byType(AtmaText))
      .where((widget) => widget.translate)
      .map(
        (widget) => UiCopy.forDisplay(
          widget.data,
          AppLanguage.english,
          translate: true,
        ),
      );
  final leaks = visible.where(devanagari.hasMatch).toList();
  expect(leaks, isEmpty, reason: '$screen contains Devanagari: $leaks');
}
