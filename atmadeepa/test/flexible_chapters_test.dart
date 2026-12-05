import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/screens/book_chapter_screen.dart';
import 'package:atmadeepa/screens/grantha_vaani_screen.dart';
import 'package:atmadeepa/screens/reader_screen.dart';
import 'package:atmadeepa/services/sanskrit_speech_service.dart';
import 'package:atmadeepa/widgets/ai_verse_study.dart';
import 'package:atmadeepa/widgets/reader_shared_ui.dart';
import 'package:atmadeepa/widgets/scripture_approach_bar.dart';
import 'package:atmadeepa/widgets/verse_note_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  LocalCatalog buildMixedCatalog() {
    return LocalCatalog.fromJson({
      'categories': [
        {
          'code': 'UPANISHADS',
          'realm': 'CORE_VEDANTA',
          'titleEnglish': 'Major Upanishads',
          'titleSanskrit': 'उपनिषदः',
          'stream': 'Sruti',
          'description': '',
        },
        {
          'code': 'KATHA',
          'realm': 'SACRED_HERITAGE',
          'titleEnglish': 'Katha',
          'titleSanskrit': 'कथाः',
          'stream': 'Storytelling & Vrata',
          'description': '',
        },
      ],
      'scriptures': [
        {
          'id': 'isha_test',
          'titleEnglish': 'Isha Upanishad',
          'titleSanskrit': 'ईशावास्योपनिषद्',
          'realm': 'CORE_VEDANTA',
          'category': 'UPANISHADS',
          'contentEngine': 'SHLOKA_STUDY',
          'primaryLanguage': 'sa',
          'availableLanguages': ['en', 'hi', 'ne'],
          'totalChapters': 1,
          'totalVerses': 1,
        },
        {
          'id': 'swasthani_test',
          'titleEnglish': 'Swasthani Vrata Katha',
          'titleSanskrit': 'श्री स्वस्थानी व्रत कथा',
          'realm': 'SACRED_HERITAGE',
          'category': 'KATHA',
          'contentEngine': 'DIRECT_READING',
          'primaryLanguage': 'ne',
          'availableLanguages': ['ne', 'en', 'hi'],
          'hasShlokas': true,
          'totalChapters': 2,
        },
      ],
      'chapters': [
        {
          'id': 'isha_ch1',
          'scriptureId': 'isha_test',
          'chapterNumber': 1,
          'is_chapter': true,
          'sectionType': 'CHAPTER',
          'titleEnglish': 'Isha Invocation',
          'titleSanskrit': 'ईश',
        },
        {
          'id': 'sw_ch1',
          'scriptureId': 'swasthani_test',
          'chapterNumber': 1,
          'is_chapter': true,
          'sectionType': 'CHAPTER',
          'sortOrder': 100,
          'titleEnglish': 'Chapter 1: Creation',
          'titleSanskrit': 'प्रथम अध्याय',
          'titles': {
            'en': 'Chapter 1: Creation',
            'ne': 'प्रथम अध्याय : सृष्टि वर्णन',
            'hi': 'प्रथम अध्याय : सृष्टि वर्णन',
          },
          'summary': 'Sacred narrative of cosmic creation.',
          'vedanticReflection': {
            'en':
                'Behind the narrative of creation abides the changeless non-dual Self.',
            'ne': 'सृष्टिको कथाभित्र एउटै अद्वैत आत्मतत्त्वको बोध लुकेको छ।',
          },
          'chapterBody': {
            'en':
                '<heading>The Gathering of Sages</heading>\n\nLong ago in the sacred **Naimisharanya** forest, the sages gathered.\n\n<shloka>\nयं ब्रह्मा वरुणेन्द्ररुद्रमरुतः स्तुन्वन्ति दिव्यैः स्तवैः\n</shloka>\n\n<dialogue>Agastya: O Kumara, tell us the origin of creation.</dialogue>\n\n<quote>Truth alone shines beyond changing forms.</quote>\n\n<moral>Listen with devotion and steady discernment.</moral>\n\n<note>Whoever reflects on this chapter attains inner peace.</note>',
            'ne':
                '<heading>ऋषिहरूको भेला</heading>\n\nप्राचीन कालमा नैमिषारण्यमा ऋषिमुनिहरू भेला भए।',
            'hi':
                '<heading>ऋषियों का समागम</heading>\n\nप्राचीन काल में नैमिषारण्य में ऋषि एकत्र हुए।',
          },
        },
        {
          'id': 'sw_ch2',
          'scriptureId': 'swasthani_test',
          'chapterNumber': 2,
          'is_chapter': true,
          'sectionType': 'CHAPTER',
          'sortOrder': 200,
          'titleEnglish': 'Chapter 2: Daksha Yajna',
          'titleSanskrit': 'द्वितीय अध्याय',
          'chapterBody': {
            'en': 'Daksha Prajapati performed a grand sacrifice.',
            'ne': 'दक्ष प्रजापतिले महान् यज्ञ गरे।',
          },
        },
      ],
      'verses': [
        {
          'id': 'isha_test_1',
          'scriptureId': 'isha_test',
          'chapterNumber': 1,
          'verseNumber': 1,
          'sanskritVerse': 'ईशा वास्यमिदं सर्वम्।',
          'asItIsMeaning': 'All this is pervaded by the Lord.',
          'vedanticExplanation': 'See Brahman everywhere.',
        },
      ],
      'reading_blocks': [],
      'vidhi_steps': [],
      'dictionary': [],
      'concepts': [],
      'faqs': [],
    });
  }

  test('chapters follow parent scripture type and parse rich book markup', () {
    final catalog = buildMixedCatalog();
    final isha = catalog.scripture('isha_test');
    final sw = catalog.scripture('swasthani_test');
    final ishaChs = catalog.chaptersFor('isha_test');
    final swChs = catalog.chaptersFor('swasthani_test');

    expect(ishaChs.single.effectiveEngineFor(isha), ContentEngine.shlokaStudy);
    expect(ishaChs.single.isVerseChapterFor(isha), isTrue);

    expect(swChs.length, 2);
    for (final ch in swChs) {
      expect(ch.effectiveEngineFor(sw), ContentEngine.directReading);
      expect(ch.isBookChapterFor(sw), isTrue);
    }

    final parsed = parseBookMarkup(swChs.first.bodyFor('en'));
    expect(parsed.map((s) => s.kind).toList(), [
      BookSegmentKind.heading,
      BookSegmentKind.paragraph,
      BookSegmentKind.shloka,
      BookSegmentKind.dialogue,
      BookSegmentKind.quote,
      BookSegmentKind.note,
      BookSegmentKind.note,
    ]);
    expect(parsed[5].label, 'MORAL');
  });

  test('scripture routing separates canonical shloka texts and book scriptures', () {
    final catalog = buildMixedCatalog();
    final app = AppController(catalog);
    addTearDown(app.dispose);

    // Canonical Sanskrit scripture opens Verse Reader
    app.openScripture('isha_test');
    expect(app.route.destination, Destination.reader);

    // Book / Katha scripture opens BookChapterScreen
    app.openScripture('swasthani_test');
    expect(app.route.destination, Destination.bookReader);

    // Prose-only Chapter 2 without shlokas stays in Book Reader when Grantha Vaani is requested
    app.openGranthaVaani(scriptureId: 'swasthani_test', chapterNumber: 2);
    expect(app.route.destination, Destination.bookReader);

    // Chapter 1 with embedded shlokas opens Grantha Vaani scoped to that chapter
    app.openGranthaVaani(scriptureId: 'swasthani_test', chapterNumber: 1);
    expect(app.route.destination, Destination.granthaVaani);
    expect(app.activeDirectChapterNumber, 1);
  });

  testWidgets(
    'BookChapterScreen mirrors ReaderScreen UI, highlights shlokas, includes all AI Vedantic options, and hides direct playback bar',
    (tester) async {
      tester.view.physicalSize = const Size(420, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final catalog = buildMixedCatalog();
      final app = AppController(catalog)..enterPreview();
      addTearDown(app.dispose);
      app.openScripture('swasthani_test');

      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      expect(find.byType(BookChapterScreen), findsOneWidget);
      expect(find.byType(ReaderScreen), findsNothing);
      expect(find.byType(GranthaVaaniScreen), findsNothing);

      // Highlighted shloka box and rich formatting elements render cleanly
      expect(find.text('SHLOKA'), findsOneWidget);
      expect(find.textContaining('यम') , findsNothing);
      expect(find.textContaining('यं ब्रह्मा वरुणेन्द्ररुद्रमरुतः'), findsOneWidget);
      expect(find.text('The Gathering of Sages'), findsOneWidget);
      expect(find.textContaining('Naimisharanya'), findsOneWidget);
      expect(find.textContaining('Agastya:'), findsOneWidget);
      expect(find.textContaining('Truth alone shines'), findsOneWidget);
      expect(find.text('MORAL & TAKEAWAY'), findsOneWidget);

      // Pinned language switcher, floating 2-option bar & bottom chapter dock exist
      expect(find.byType(StudyLanguagePill), findsOneWidget);
      expect(find.byType(BookApproachBar), findsOneWidget);
      expect(find.text('Book Reading'), findsOneWidget);
      expect(find.text('Grantha Vaani'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('book_listen_shlokas_ch1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('book_chapter_navigation')),
        findsOneWidget,
      );
      expect(find.byType(ReaderBottomNavDock), findsOneWidget);

      // No inline audio playback button directly on Book reader (Grantha Vaani handles chanting)
      expect(find.text('Start Listening'), findsNothing);
      expect(find.text('Play chant'), findsNothing);

      // Chapter 2 has NO shlokas -> 2-option bar & listen icon hide cleanly
      app.openBookChapter('swasthani_test', chapterNumber: 2);
      await tester.pumpAndSettle();
      expect(find.byType(BookApproachBar), findsNothing);
      expect(
        find.byKey(const ValueKey('book_listen_shlokas_ch2')),
        findsNothing,
      );

      // Return to Chapter 1 for remaining UI parity checks
      app.openBookChapter('swasthani_test', chapterNumber: 1);
      await tester.pumpAndSettle();

      // Switch language via floating pill to Nepali
      await tester.tap(find.byKey(const ValueKey('book_lang_ne')));
      await tester.pumpAndSettle();
      expect(app.readingLanguage, AppLanguage.nepali);
      expect(find.text('ऋषिहरूको भेला'), findsOneWidget);

      // Switch back to English and scroll to bottom AI Vedantic Explanation & Notes
      await tester.tap(find.byKey(const ValueKey('book_lang_en')));
      await tester.pumpAndSettle();

      final scrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('commentary_ai_action')),
        250,
        scrollable: scrollable,
      );
      expect(find.text('COMMENTARY & VEDANTIC PURPORT'), findsOneWidget);
      expect(
        find.textContaining('changeless non-dual Self'),
        findsOneWidget,
      );
      expect(find.byType(AiVerseStudy), findsAtLeastNWidgets(1));
      expect(find.text('Short'), findsOneWidget);
      expect(find.text('Medium'), findsOneWidget);
      expect(find.text('Long'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('nididhyasana_ai_action')),
        250,
        scrollable: scrollable,
      );
      expect(find.text('NIDIDHYĀSANA'), findsOneWidget);
      expect(
        find.text('Bring this chapter into daily life'),
        findsOneWidget,
      );

      await tester.scrollUntilVisible(
        find.byType(VerseNoteSection),
        250,
        scrollable: scrollable,
      );
      expect(find.text('My Notes'), findsOneWidget);
      expect(find.text('Ask Acharya'), findsOneWidget);
      expect(find.text('Share Chapter'), findsOneWidget);
    },
  );

  testWidgets(
    'Book chapter with multiple shlokas opens Grantha Vaani via 2-option bar to chant them one by one and returns cleanly',
    (tester) async {
      tester.view.physicalSize = const Size(420, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const ttsChannel = MethodChannel('flutter_tts');
      final spokenTexts = <String>[];
      var speakCalls = 0;
      var stopCalls = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(ttsChannel, (call) async {
            switch (call.method) {
              case 'speak':
                speakCalls++;
                final text = '${call.arguments}';
                spokenTexts.add(text);
                return 1;
              case 'stop':
                stopCalls++;
                return 1;
              default:
                return 1;
            }
          });
      const wakelockChannel = MethodChannel('dev.fluttercommunity.plus/wakelock');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(wakelockChannel, (call) async => true);
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(ttsChannel, null);
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(wakelockChannel, null);
      });

      final multiShlokaCatalog = LocalCatalog.fromJson({
        'categories': [
          {
            'code': 'KATHA',
            'realm': 'SACRED_HERITAGE',
            'titleEnglish': 'Katha',
            'titleSanskrit': 'कथाः',
            'stream': 'Storytelling & Vrata',
            'description': '',
          },
        ],
        'scriptures': [
          {
            'id': 'multi_shloka_book',
            'titleEnglish': 'Katha with Shlokas',
            'titleSanskrit': 'श्लोकयुता कथा',
            'realm': 'SACRED_HERITAGE',
            'category': 'KATHA',
            'contentEngine': 'DIRECT_READING',
            'primaryLanguage': 'en',
            'availableLanguages': ['en'],
            'hasShlokas': true,
            'totalChapters': 2,
          },
        ],
        'chapters': [
          {
            'id': 'ms_ch1',
            'scriptureId': 'multi_shloka_book',
            'chapterNumber': 1,
            'is_chapter': true,
            'sectionType': 'CHAPTER',
            'sortOrder': 100,
            'titleEnglish': 'Chapter One',
            'chapterBody': {
              'en':
                  'Opening story text.\n\n<shloka>\nॐ सह नाववतु\n</shloka>\n\nMiddle narration.\n\n<mantra>\nॐ शान्तिः शान्तिः शान्तिः\n</mantra>',
            },
          },
          {
            'id': 'ms_ch2',
            'scriptureId': 'multi_shloka_book',
            'chapterNumber': 2,
            'is_chapter': true,
            'sectionType': 'CHAPTER',
            'sortOrder': 200,
            'titleEnglish': 'Chapter Two (Other Chapter)',
            'chapterBody': {
              'en': '<shloka>\nअसतो मा सद्गमय\n</shloka>',
            },
          },
        ],
        'verses': [],
      });

      final app = AppController(
        multiShlokaCatalog,
        speechService: SanskritSpeechService(enableBackgroundTanpura: false),
      )..enterPreview();
      addTearDown(app.dispose);
      app.speechEngine = SanskritSpeechService.engineDevice;
      app.openBookChapter('multi_shloka_book', chapterNumber: 1);

      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      // Tap Grantha Vaani in the floating 2-option BookApproachBar
      await tester.tap(
        find.byKey(const ValueKey('book_approach_mode_grantha_vaani')),
      );
      await tester.pumpAndSettle();

      expect(app.route.destination, Destination.granthaVaani);
      expect(find.byType(GranthaVaaniScreen), findsOneWidget);
      // Floating bar in Grantha Vaani shows the 2 book options (not 3-option ScriptureApproachBar)
      expect(find.byType(BookApproachBar), findsOneWidget);
      expect(find.byType(ScriptureApproachBar), findsNothing);

      // Shows ONLY the 2 shlokas from Chapter 1 (NOT Chapter 2's shloka)
      expect(find.text('Ch. 1 · 1/2'), findsOneWidget);
      expect(find.text('Chapter 1 · Shloka 1'), findsOneWidget);
      expect(find.text('Chapter 1 · Shloka 2'), findsOneWidget);
      expect(find.textContaining('असतो मा सद्गमय'), findsNothing);

      // Step cleanly from Shloka 1 -> Shloka 2
      await tester.tap(
        find.byKey(const ValueKey('grantha_vaani_next_button')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ch. 1 · 2/2'), findsOneWidget);

      // Start Listening speaks the active shloka via Device TTS
      await tester.tap(
        find.byKey(const ValueKey('grantha_vaani_start_stop_button')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(speakCalls, greaterThanOrEqualTo(1));
      expect(spokenTexts.last, contains('ॐ शान्तिः शान्तिः शान्तिः'));

      // Switch back to Book Reading via the 2-option bar -> stops & restores BookChapterScreen
      await tester.tap(
        find.byKey(const ValueKey('book_approach_mode_reading')),
      );
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.bookReader);
      expect(find.byType(BookChapterScreen), findsOneWidget);
      expect(stopCalls, greaterThanOrEqualTo(1));
    },
  );
}
