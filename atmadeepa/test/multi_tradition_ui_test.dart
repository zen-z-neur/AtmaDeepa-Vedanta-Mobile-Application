import 'dart:io';
import 'dart:ui' as ui;

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/direct_reader_screen.dart';
import 'package:atmadeepa/screens/library_screens.dart';
import 'package:atmadeepa/screens/reader_screen.dart';
import 'package:atmadeepa/ui_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const String _artifactDir =
    r'C:\Users\CYBORG\.gemini\antigravity\brain\8ad17a58-5721-4fc5-b384-733355734083';

LocalCatalog _buildPilotCatalog() {
  return LocalCatalog.fromJson({
    'scriptures': [
      {
        'id': 'gita',
        'titleEnglish': 'Bhagavad Gita',
        'titleSanskrit': 'भगवद्गीता',
        'category': 'BHAGAVAD_GITA',
        'realm': 'CORE_VEDANTA',
        'contentEngine': 'SHLOKA_STUDY',
        'authenticityTier': 'CANONICAL_SHASTRIC',
        'totalChapters': 1,
        'totalVerses': 1,
      },
      {
        'id': 'isha',
        'titleEnglish': 'Isha Upanishad',
        'titleSanskrit': 'ईशावास्योपनिषद्',
        'category': 'UPANISHADS',
        'realm': 'CORE_VEDANTA',
        'contentEngine': 'SHLOKA_STUDY',
        'authenticityTier': 'CANONICAL_SHASTRIC',
        'vedaOrigin': 'Shukla Yajurveda',
        'totalChapters': 1,
        'totalVerses': 1,
      },
      {
        'id': 'tattvabodha',
        'titleEnglish': 'Tattvabodha',
        'titleSanskrit': 'तत्त्वबोधः',
        'category': 'PRAKARANA_GRANTHAS',
        'realm': 'CORE_VEDANTA',
        'contentEngine': 'SHLOKA_STUDY',
        'authenticityTier': 'CANONICAL_SHASTRIC',
        'totalChapters': 1,
        'totalVerses': 1,
      },
      {
        'id': 'durga_saptashati',
        'titleEnglish': 'Devi Mahatmya (Durga Saptashati)',
        'titleSanskrit': 'दुर्गासप्तशती (चण्डीपाठः)',
        'category': 'PURANAS',
        'realm': 'SACRED_HERITAGE',
        'contentEngine': 'SHLOKA_STUDY',
        'authenticityTier': 'CANONICAL_SHASTRIC',
        'hasSanskrit': true,
        'hasShlokas': true,
        'hasChapters': true,
        'availableLanguages': ['en', 'ne'],
        'enabledLayers': {
          'meaning': true,
          'word_breakdown': false,
          'anvaya': false,
          'contemplation': false,
          'commentary': true,
        },
        'summary': 'The sacred 700-verse hymn of the Divine Mother recited during Dashain & Navaratri.',
        'totalChapters': 1,
        'totalVerses': 1,
      },
      {
        'id': 'swasthani_vrata_katha',
        'titleEnglish': 'Swasthani Vrata Katha',
        'titleSanskrit': 'श्री स्वस्थानी व्रत कथा',
        'titles': {
          'en': 'Swasthani Vrata Katha',
          'ne': 'श्री स्वस्थानी व्रत कथा',
        },
        'category': 'KATHA',
        'realm': 'SACRED_HERITAGE',
        'contentEngine': 'DIRECT_READING',
        'authenticityTier': 'TRADITIONAL_PARAMPARA',
        'hasSanskrit': false,
        'hasShlokas': true,
        'hasChapters': true,
        'isLocalized': true,
        'regionOrigin': 'NEPAL',
        'primaryLanguage': 'ne',
        'availableLanguages': ['ne', 'en'],
        'summary': 'Beloved Paush–Magh sacred storytelling tradition of Nepal.',
        'totalChapters': 2,
        'totalVerses': 0,
      },
      {
        'id': 'machhindranath_lok_katha',
        'titleEnglish': 'Rato Machhindranath Lok Katha',
        'titleSanskrit': 'रातो मच्छिन्द्रनाथ लोककथा',
        'titles': {
          'en': 'Rato Machhindranath Lok Katha',
          'ne': 'रातो मच्छिन्द्रनाथ लोककथा',
        },
        'category': 'KATHA',
        'realm': 'SACRED_HERITAGE',
        'contentEngine': 'DIRECT_READING',
        'authenticityTier': 'FOLK_CULTURAL',
        'hasSanskrit': false,
        'hasShlokas': false,
        'hasChapters': false,
        'isLocalized': true,
        'regionOrigin': 'NEPAL',
        'primaryLanguage': 'ne',
        'availableLanguages': ['ne', 'en'],
        'summary': 'Traditional folk legend of compassion and rain in Kathmandu Valley.',
        'totalChapters': 1,
        'totalVerses': 0,
      },
    ],
    'chapters': [
      {
        'id': 'gita_ch1',
        'scriptureId': 'gita',
        'chapterNumber': 1,
        'titleEnglish': 'Sankhya Yoga',
        'titleSanskrit': 'सांख्ययोगः',
      },
      {
        'id': 'isha_ch1',
        'scriptureId': 'isha',
        'chapterNumber': 1,
        'titleEnglish': 'Isha',
        'titleSanskrit': 'ईश',
      },
      {
        'id': 'tb_ch1',
        'scriptureId': 'tattvabodha',
        'chapterNumber': 1,
        'titleEnglish': 'Tattvabodha',
        'titleSanskrit': 'तत्त्वबोधः',
      },
      {
        'id': 'ds_ch1',
        'scriptureId': 'durga_saptashati',
        'chapterNumber': 1,
        'titleEnglish': 'Narayani Stuti',
        'titleSanskrit': 'नारायणी स्तुतिः',
      },
      {
        'id': 'sw_ch1',
        'scriptureId': 'swasthani_vrata_katha',
        'chapterNumber': 1,
        'titleEnglish': 'Chapter 1: Invocation & Creation',
        'titleSanskrit': 'प्रथम अध्याय',
        'titles': {
          'en': 'Chapter 1: Invocation & Creation',
          'ne': 'प्रथम अध्याय : सृष्टि वर्णन',
        },
        'summary': 'Opening prayer and sacred cosmological account.',
        'vedanticReflection': {
          'en': 'Behind the mythic imagery of creation stands Brahman—the one non-dual Consciousness.',
          'ne': 'सृष्टिको पौराणिक कथाको भित्री तात्पर्य अद्वैत ब्रह्मचैतन्यको बोध हो।',
        },
      },
      {
        'id': 'sw_ch2',
        'scriptureId': 'swasthani_vrata_katha',
        'chapterNumber': 2,
        'titleEnglish': 'Chapter 2: Daksha Yajna',
        'titleSanskrit': 'द्वितीय अध्याय',
      },
      {
        'id': 'mk_ch1',
        'scriptureId': 'machhindranath_lok_katha',
        'chapterNumber': 1,
        'titleEnglish': 'The Rain of Compassion',
        'titleSanskrit': 'करुणाको वर्षा',
      },
    ],
    'verses': [
      {
        'id': 'gita_2_47',
        'scriptureId': 'gita',
        'chapterNumber': 1,
        'verseNumber': 1,
        'sanskritVerse': 'कर्मण्येवाधिकारस्ते मा फलेषु कदाचन।',
        'asItIsMeaning': 'You have a right to action alone, never to its fruits.',
        'vedanticExplanation': 'Nishkama Karma purifies the mind for Self-knowledge.',
      },
      {
        'id': 'isha_1',
        'scriptureId': 'isha',
        'chapterNumber': 1,
        'verseNumber': 1,
        'sanskritVerse': 'ईशा वास्यमिदं सर्वम्।',
        'asItIsMeaning': 'All this is pervaded by the Lord.',
        'vedanticExplanation': 'See the non-dual Self everywhere.',
      },
      {
        'id': 'tb_1',
        'scriptureId': 'tattvabodha',
        'chapterNumber': 1,
        'verseNumber': 1,
        'sanskritVerse': 'साधनचतुष्टयसम्पन्नः अधिकारी।',
        'asItIsMeaning': 'One endowed with the fourfold qualifications is fit for inquiry.',
        'vedanticExplanation': 'Viveka and Vairagya prepare the seeker.',
      },
      {
        'id': 'ds_1_1',
        'scriptureId': 'durga_saptashati',
        'chapterNumber': 1,
        'verseNumber': 1,
        'sanskritVerse': 'या देवी सर्वभूतेषु शक्तिरूपेण संस्थिता।\nनमस्तस्यै नमस्तस्यै नमस्तस्यै नमो नमः॥',
        'transliteration': 'yā devī sarvabhūteṣu śaktirūpeṇa saṃsthitā |\nnamastasyai namastasyai namastasyai namo namaḥ ||',
        'asItIsMeaning': 'Salutations again and again to the Divine Mother who abides in all beings as Sacred Power.',
        'vedanticExplanation': 'In Advaita Vedanta, Devi represents Chit-Shakti—Pure Consciousness expressing itself as the entire cosmos.',
        'translations': {
          'en': {
            'meaning': 'Salutations again and again to the Divine Mother who abides in all beings as Sacred Power.',
            'commentary': 'In Advaita Vedanta, Devi represents Chit-Shakti—Pure Consciousness expressing itself as the entire cosmos.',
          },
          'ne': {
            'meaning': 'समस्त प्राणीमा शक्तिस्वरूपमा विराजमान देवीलाई बारम्बार नमस्कार छ।',
            'commentary': 'अद्वैत वेदान्तमा देवी नै चित्-शक्ति अर्थात् शुद्ध चेतनाको स्वरूप हुनुहुन्छ।',
          },
        },
      },
    ],
    'reading_blocks': [
      {
        'id': 'sw_1_1',
        'scriptureId': 'swasthani_vrata_katha',
        'chapterNumber': 1,
        'blockNumber': 1,
        'blockType': 'EMBEDDED_SHLOKA',
        'sanskritText': 'यं ब्रह्मा वरुणेन्द्ररुद्रमरुतः स्तुन्वन्ति दिव्यैः स्तवैः।',
        'primaryText': 'जसको ब्रह्मा, वरुण, इन्द्र, रुद्र र मरुद्गणहरूले दिव्य स्तोत्रद्वारा स्तुति गर्दछन्।',
        'contentTranslations': {
          'ne': 'जसको ब्रह्मा, वरुण, इन्द्र, रुद्र र मरुद्गणहरूले दिव्य स्तोत्रद्वारा स्तुति गर्दछन्।',
          'en': 'Whom Brahma, Varuna, Indra, Rudra, and the Maruts praise with divine hymns.',
        },
      },
      {
        'id': 'sw_1_2',
        'scriptureId': 'swasthani_vrata_katha',
        'chapterNumber': 1,
        'blockNumber': 2,
        'blockType': 'PROSE',
        'primaryText': 'पौष शुक्ल पूर्णिमादेखि माघ शुक्ल पूर्णिमासम्म श्री स्वस्थानी परमेश्वरीको व्रत र कथा श्रवण गर्ने पावन परम्परा छ।',
        'contentTranslations': {
          'ne': 'पौष शुक्ल पूर्णिमादेखि माघ शुक्ल पूर्णिमासम्म श्री स्वस्थानी परमेश्वरीको व्रत र कथा श्रवण गर्ने पावन परम्परा छ।',
          'en': 'From Pausha Shukla Purnima to Magha Shukla Purnima, devotees observe the sacred Swasthani Vrata and listen to the Katha.',
        },
      },
      {
        'id': 'mk_1_1',
        'scriptureId': 'machhindranath_lok_katha',
        'chapterNumber': 1,
        'blockNumber': 1,
        'blockType': 'PROSE',
        'primaryText': 'प्राचीन कालमा काठमाडौँ उपत्यकामा बाह्र वर्षसम्म अनिकाल पर्दा करुणामय मच्छिन्द्रनाथको आगमनले वर्षा भयो।',
        'contentTranslations': {
          'ne': 'प्राचीन कालमा काठमाडौँ उपत्यकामा बाह्र वर्षसम्म अनिकाल पर्दा करुणामय मच्छिन्द्रनाथको आगमनले वर्षा भयो।',
          'en': 'In ancient times, when Kathmandu Valley suffered a twelve-year drought, the arrival of compassionate Machhindranath brought rain.',
        },
      },
    ],
    'dictionary': const [],
    'concepts': const [],
    'faqs': const [],
    'canon': const [],
  });
}

Future<void> _loadFonts() async {
  Future<void> loadFont(String family, String path) async {
    final file = File(path);
    if (!await file.exists()) return;
    final bytes = await file.readAsBytes();
    final loader = FontLoader(family)
      ..addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
  }

  await loadFont('Mulish', 'assets/fonts/Mulish-Variable.ttf');
  await loadFont('GoogleSans', 'assets/fonts/GoogleSans-Variable.ttf');
  await loadFont('NotoSans', 'assets/fonts/NotoSans-Variable.ttf');
  await loadFont(
    'NotoSansDevanagari',
    'assets/fonts/NotoSansDevanagari-Variable.ttf',
  );
  await loadFont(
    'NotoSerifDevanagari',
    'assets/fonts/NotoSerifDevanagari-Variable.ttf',
  );
  await loadFont(
    'MaterialIcons',
    r'C:\flutter_windows_3.47.7-stable\flutter\bin\cache\artifacts\material_fonts\MaterialIcons-Regular.otf',
  );
}

Future<void> _saveScreenshot(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String filename,
) async {
  await tester.pumpAndSettle();
  if (!Directory(_artifactDir).existsSync()) return;
  await tester.runAsync(() async {
    final boundary =
        boundaryKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData != null) {
      final file = File('$_artifactDir\\$filename');
      await file.writeAsBytes(byteData.buffer.asUint8List());
    }
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadFonts();
  });

  testWidgets('DarshanamScreen keeps Vedanta default, filters Sacred Heritage, and captures screenshots', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final app = AppController(_buildPilotCatalog());
    addTearDown(app.dispose);
    final key = GlobalKey();

    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: atmaTheme(Brightness.light, AppLanguage.english),
          home: DarshanamScreen(app: app),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Default realm MUST be Vedanta (non-Vedantic books must not clutter default view)
    await tester.drag(find.byType(NestedScrollView), const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(find.text('Prasthāna Trayī'), findsAtLeastNWidgets(1));
    expect(find.text('Swasthani Vrata Katha'), findsNothing);
    await _saveScreenshot(tester, key, 'app_vedanta_library.png');

    // Switch to Sacred Heritage
    await tester.tap(find.byKey(const ValueKey('realm_tab_heritage')));
    await tester.pumpAndSettle();

    expect(find.text('Devi Mahatmya (Durga Saptashati)'), findsOneWidget);
    expect(find.text('Swasthani Vrata Katha'), findsOneWidget);
    expect(find.text('Rato Machhindranath Lok Katha'), findsOneWidget);
    await _saveScreenshot(tester, key, 'app_heritage_library.png');

    // Open Filter Sheet and uncheck Folk & Cultural Stories
    await tester.tap(find.byKey(const ValueKey('heritage_filter_button')));
    await tester.pumpAndSettle();
    await _saveScreenshot(tester, key, 'app_heritage_library_and_filters.png');

    await tester.tap(find.byKey(const ValueKey('filter_folk')));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byKey(const ValueKey('filter_folk')))).pop();
    await tester.pumpAndSettle();

    // Folk story hidden; Shastric & Vrata Parampara remain visible
    expect(find.text('Rato Machhindranath Lok Katha'), findsNothing);
    expect(find.text('Swasthani Vrata Katha'), findsOneWidget);
    expect(find.text('Devi Mahatmya (Durga Saptashati)'), findsOneWidget);
  });

  testWidgets('Custom Sacred Heritage category like PURANAS_VRATA stays out of Vedanta and shows in Sacred Heritage', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final catalog = LocalCatalog.fromJson({
      'categories': [
        {
          'code': 'PURANAS_VRATA',
          'titleEnglish': 'Puranas & Vrata Katha',
          'titleSanskrit': 'पुराण-व्रत-कथाः',
        },
      ],
      'scriptures': [
        {
          'id': 'tattvabodha',
          'titleEnglish': 'Tattvabodha',
          'titleSanskrit': 'तत्त्वबोधः',
          'category': 'PRAKARANA_GRANTHAS',
          'realm': 'CORE_VEDANTA',
          'totalChapters': 1,
          'totalVerses': 1,
        },
        {
          'id': 'swasthani_brata_katha',
          'titleEnglish': 'Swasthani Brata Katha',
          'titleSanskrit': 'स्वस्थानी व्रत कथा',
          'category': 'PURANAS_VRATA',
          'realm': 'SACRED_HERITAGE',
          'contentEngine': 'SHLOKA_STUDY',
          'authenticityTier': 'CANONICAL_SHASTRIC',
          'regionOrigin': 'NEPAL',
          'totalChapters': 31,
          'totalVerses': 4,
        },
      ],
      'chapters': const [],
      'verses': const [],
    });

    final app = AppController(catalog);
    addTearDown(app.dispose);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: atmaTheme(Brightness.light, AppLanguage.english),
        home: DarshanamScreen(app: app),
      ),
    );
    await tester.pumpAndSettle();

    // Must NOT leak into Core Vedanta (Prakarana Granthas)
    expect(find.text('Tattvabodhaḥ'), findsOneWidget);
    expect(find.text('Swasthani Brata Katha'), findsNothing);

    // Switch to Sacred Heritage -> must appear under Puranas & Vrata Katha
    await tester.tap(find.byKey(const ValueKey('realm_tab_heritage')));
    await tester.pumpAndSettle();

    expect(find.text('Puranas & Vrata Katha'), findsAtLeastNWidgets(1));
    expect(find.text('Swasthani Brata Katha'), findsOneWidget);

    // Filter chip for PURANAS_VRATA works cleanly
    await tester.tap(find.byKey(const ValueKey('heritage_cat_PURANAS_VRATA')));
    await tester.pumpAndSettle();
    expect(find.text('Swasthani Brata Katha'), findsOneWidget);
  });

  testWidgets('Realm tabs sit below My Books, anchor below heading on scroll, and swipe horizontally', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final app = AppController(_buildPilotCatalog());
    addTearDown(app.dispose);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: atmaTheme(Brightness.light, AppLanguage.english),
        home: DarshanamScreen(app: app),
      ),
    );
    await tester.pumpAndSettle();

    final headerBottom = tester.getBottomLeft(find.byType(PageHeader)).dy;
    final myBooksBottom = tester.getBottomLeft(find.text('My Books')).dy;
    final tabsTopInitial = tester
        .getTopLeft(find.byKey(const ValueKey('realm_tab_vedanta')))
        .dy;

    // Tabs start below My Books section and Prasthana Trayi sits below the tabs header
    expect(tabsTopInitial, greaterThan(myBooksBottom));
    final tabsHeaderBottomInitial = tester
        .getBottomLeft(find.byKey(const ValueKey('realm_tabs_header')))
        .dy;
    final prasthanaTopInitial = tester
        .getTopLeft(find.text('Prasthāna Trayī').last)
        .dy;
    expect(prasthanaTopInitial, greaterThanOrEqualTo(tabsHeaderBottomInitial));

    // Scroll down so My Books scrolls away and tabs anchor directly below PageHeader
    await tester.drag(find.byType(NestedScrollView), const Offset(0, -800));
    await tester.pumpAndSettle();

    final tabsTopPinned = tester
        .getTopLeft(find.byKey(const ValueKey('realm_tab_vedanta')))
        .dy;
    expect(tabsTopPinned, closeTo(headerBottom + 10, 4.0));

    // Header bar remains completely opaque so scrolling cards never show through
    final headerDecoratedBox = tester.widget<DecoratedBox>(
      find.ancestor(
        of: find.byKey(const ValueKey('realm_tabs_header')),
        matching: find.byType(DecoratedBox),
      ).first,
    );
    final decoration = headerDecoratedBox.decoration as BoxDecoration;
    expect(decoration.color?.a, 1.0);

    // Swipe left on TabBarView to switch from Vedanta to Sacred Heritage
    await tester.drag(find.byType(TabBarView), const Offset(-320, 0));
    await tester.pumpAndSettle();
    expect(find.text('Swasthani Vrata Katha'), findsOneWidget);

    // Swipe right to return to Vedanta
    await tester.drag(find.byType(TabBarView), const Offset(320, 0));
    await tester.pumpAndSettle();
    expect(find.text('Prasthāna Trayī'), findsAtLeastNWidgets(1));

    // Scroll state remains pinned after shifting tabs
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('realm_tab_vedanta'))).dy,
      closeTo(headerBottom + 10, 4.0),
    );

    // Tapping a category chip does not jump the outer scroll back to top
    await tester.tap(find.text('Prakaraṇa Granthas').first);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('realm_tab_vedanta'))).dy,
      closeTo(headerBottom + 10, 4.0),
    );
  });

  testWidgets('DirectReaderScreen renders Nepali/English Katha & collapsed Vedantic Perspective', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final app = AppController(_buildPilotCatalog());
    addTearDown(app.dispose);
    app.openDirectScripture('swasthani_vrata_katha', chapterNumber: 1);
    final key = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        theme: atmaTheme(Brightness.light, AppLanguage.english),
        home: RepaintBoundary(
          key: key,
          child: DirectReaderScreen(
            app: app,
            scriptureId: 'swasthani_vrata_katha',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Embedded shloka + English prose visible; Vedantic reflection collapsed by default
    expect(find.textContaining('Pausha Shukla Purnima'), findsOneWidget);
    expect(
      find.textContaining('changeless witness'),
      findsNothing,
    );
    expect(
      find.textContaining('Behind the mythic imagery'),
      findsNothing,
    );

    // Tap optional Vedantic Explanation toggle to expand (scroll clear of bottom dock)
    await tester.drag(find.byType(ListView).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('direct_vedantic_toggle')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Behind the mythic imagery'), findsOneWidget);

    await _saveScreenshot(tester, key, 'app_direct_reader_katha.png');
  });

  testWidgets('ReaderScreen shows collapsed Vedantic Explanation only for non-Vedantic shloka texts', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final app = AppController(_buildPilotCatalog());
    addTearDown(app.dispose);
    app.openPassage('ds_1_1');
    final key = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        theme: atmaTheme(Brightness.light, AppLanguage.english),
        home: RepaintBoundary(
          key: key,
          child: ReaderScreen(app: app),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Commentary is hidden until user expands the optional Vedantic Explanation card
    expect(find.text('Vedantic Explanation (Optional)'), findsOneWidget);
    expect(find.textContaining('Chit-Shakti'), findsNothing);

    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -450));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('vedantic_toggle_ds_1_1')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Chit-Shakti'), findsOneWidget);

    await _saveScreenshot(tester, key, 'app_non_vedantic_shloka_reader.png');
  });
}
