import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/screens/book_chapter_screen.dart';
import 'package:atmadeepa/screens/grantha_vaani_screen.dart';
import 'package:atmadeepa/screens/reader_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('is_chapter=false sections sort around chapters without counting in main totals', () {
    final catalog = LocalCatalog.fromJson({
      'categories': [
        {
          'code': 'PURANAS',
          'titleEnglish': 'Puranas',
          'titleSanskrit': 'पुराणानि',
          'stream': 'Paurāṇika',
          'description': '',
        },
      ],
      'scriptures': [
        {
          'id': 'devi_test',
          'titleEnglish': 'Devi Mahatmya',
          'titleSanskrit': 'देवीमाहात्म्यम्',
          'category': 'PURANAS',
          'totalChapters': 2,
          'totalVerses': 2,
        },
      ],
      'chapters': [
        {
          'id': 'dm_ch1',
          'scriptureId': 'devi_test',
          'chapterNumber': 1,
          'is_chapter': true,
          'sectionType': 'CHAPTER',
          'sortOrder': 200,
          'titleEnglish': 'Madhu Kaitabha Vadha',
          'titleSanskrit': 'मधुकैटभवधः',
        },
        {
          'id': 'dm_ch2',
          'scriptureId': 'devi_test',
          'chapterNumber': 2,
          'is_chapter': true,
          'sectionType': 'CHAPTER',
          'sortOrder': 300,
          'titleEnglish': 'Mahishasura Sainya Vadha',
          'titleSanskrit': 'महिषासुरसैन्यवधः',
        },
        {
          'id': 'dm_kavacha',
          'scriptureId': 'devi_test',
          'chapterNumber': 3,
          'is_chapter': false,
          'sectionType': 'MANGALACHARANA',
          'sortOrder': 100,
          'titleEnglish': 'Devi Kavacham (Preliminary)',
          'titleSanskrit': 'देवीकवचम्',
        },
        {
          'id': 'dm_kshama',
          'scriptureId': 'devi_test',
          'chapterNumber': 4,
          'is_chapter': false,
          'sectionType': 'PHALASHRUTI',
          'sortOrder': 400,
          'titleEnglish': 'Kshama Prarthana',
          'titleSanskrit': 'क्षमाप्रार्थना',
        },
      ],
      'verses': [
        {
          'id': 'v_ch1_1',
          'scriptureId': 'devi_test',
          'chapterNumber': 1,
          'verseNumber': 1,
          'sanskritVerse': 'ॐ १.१ ॥',
        },
        {
          'id': 'v_ch2_1',
          'scriptureId': 'devi_test',
          'chapterNumber': 2,
          'verseNumber': 1,
          'sanskritVerse': 'ॐ २.१ ॥',
        },
        {
          'id': 'v_pre_1',
          'scriptureId': 'devi_test',
          'chapterNumber': 3,
          'verseNumber': 1,
          'sanskritVerse': 'ॐ नमश्चण्डिकायै ॥',
        },
        {
          'id': 'v_post_1',
          'scriptureId': 'devi_test',
          'chapterNumber': 4,
          'verseNumber': 1,
          'sanskritVerse': 'अपराधसहस्राणि ॥',
        },
      ],
      'dictionary': const [],
      'concepts': const [],
      'faqs': const [],
      'canon': const [],
    });

    final chapters = catalog.chaptersFor('devi_test');
    expect(chapters.length, 4);
    expect(chapters[0].sectionType, 'MANGALACHARANA');
    expect(chapters[0].isChapter, isFalse);
    expect(chapters[0].displayNumber, isNull);
    expect(chapters[0].shortTag(AppLanguage.nepali), 'मङ्गला.');
    expect(chapters[0].shortTag(AppLanguage.hindi), 'मङ्गला.');
    expect(chapters[0].shortTag(AppLanguage.english), 'Invoc');

    expect(chapters[1].number, 1);
    expect(chapters[1].isChapter, isTrue);
    expect(chapters[1].displayNumber, 1);

    expect(chapters[2].number, 2);
    expect(chapters[2].displayNumber, 2);

    expect(chapters[3].sectionType, 'PHALASHRUTI');
    expect(chapters[3].isChapter, isFalse);

    // Main counts exclude is_chapter=false chapters and their verses!
    expect(catalog.mainChapterCountFor('devi_test'), 2);
    expect(catalog.mainVerseCountFor('devi_test'), 2);

    // Swipe sequence follows sortOrder: Mangalacharana -> Ch 1 -> Ch 2 -> Phalashruti
    final verses = catalog.versesFor('devi_test');
    expect(
      verses.map((v) => v.id).toList(),
      ['v_pre_1', 'v_ch1_1', 'v_ch2_1', 'v_post_1'],
    );
  });

  LocalCatalog buildPrecedingNonCountableCatalog() {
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
          'id': 'shloka_non_count',
          'titleEnglish': 'Test Upanishad',
          'titleSanskrit': 'परीक्षोपनिषद्',
          'realm': 'CORE_VEDANTA',
          'category': 'UPANISHADS',
          'contentEngine': 'SHLOKA_STUDY',
          'primaryLanguage': 'sa',
          'availableLanguages': ['en'],
          'totalChapters': 2,
          'totalVerses': 2,
        },
        {
          'id': 'book_non_count',
          'titleEnglish': 'Local Katha Book',
          'titleSanskrit': 'स्थानीय कथा',
          'realm': 'SACRED_HERITAGE',
          'category': 'KATHA',
          'contentEngine': 'DIRECT_READING',
          'primaryLanguage': 'en',
          'availableLanguages': ['en'],
          'totalChapters': 1,
        },
      ],
      'chapters': [
        // Canonical Shloka Scripture: Non-countable Preface (raw chapterNumber 1)
        // followed by 2 main chapters (raw chapterNumbers 2 & 3 -> display 1 & 2).
        {
          'id': 'sh_preface',
          'scriptureId': 'shloka_non_count',
          'chapterNumber': 1,
          'is_chapter': false,
          'sectionType': 'PURVANGA',
          'sortOrder': 100,
          'titleEnglish': 'Preface',
          'titleSanskrit': 'Preface',
        },
        {
          'id': 'sh_main_1',
          'scriptureId': 'shloka_non_count',
          'chapterNumber': 2,
          'is_chapter': true,
          'sectionType': 'CHAPTER',
          'sortOrder': 200,
          'titleEnglish': 'First Teaching',
          'titleSanskrit': 'First Teaching',
        },
        {
          'id': 'sh_main_2',
          'scriptureId': 'shloka_non_count',
          'chapterNumber': 3,
          'is_chapter': true,
          'sectionType': 'CHAPTER',
          'sortOrder': 300,
          'titleEnglish': 'Second Teaching',
          'titleSanskrit': 'Second Teaching',
        },
        // Book Scripture: Non-countable Abstract (raw chapterNumber 1)
        // followed by Main Chapter 1 (raw chapterNumber 2 -> display 1).
        {
          'id': 'bk_abstract',
          'scriptureId': 'book_non_count',
          'chapterNumber': 1,
          'is_chapter': false,
          'sectionType': 'PURVANGA',
          'sortOrder': 100,
          'titleEnglish': 'Abstract',
          'titleSanskrit': 'Abstract',
          'chapterBody': {'en': 'Opening abstract paragraph.'},
        },
        {
          'id': 'bk_main_1',
          'scriptureId': 'book_non_count',
          'chapterNumber': 2,
          'is_chapter': true,
          'sectionType': 'CHAPTER',
          'sortOrder': 200,
          'titleEnglish': 'Main Narrative',
          'titleSanskrit': 'Main Narrative',
          'chapterBody': {'en': 'Main chapter body text.'},
        },
      ],
      'verses': [
        {
          'id': 'sh_v_pre_1',
          'scriptureId': 'shloka_non_count',
          'chapterNumber': 1,
          'verseNumber': 1,
          'sanskritVerse': 'ॐ सह नाववतु ॥',
          'englishTranslation': 'May the Supreme protect us.',
        },
        {
          'id': 'sh_v_m1_1',
          'scriptureId': 'shloka_non_count',
          'chapterNumber': 2,
          'verseNumber': 1,
          'sanskritVerse': 'ॐ तत्सत् ॥',
          'englishTranslation': 'Om is Reality.',
        },
        {
          'id': 'sh_v_m2_1',
          'scriptureId': 'shloka_non_count',
          'chapterNumber': 3,
          'verseNumber': 1,
          'sanskritVerse': 'ॐ शान्तिः ॥',
          'englishTranslation': 'Om Peace.',
        },
      ],
      'dictionary': const [],
      'concepts': const [],
      'faqs': const [],
      'canon': const [],
    });
  }

  testWidgets(
    'non-countable sections never show Chapter label or inflate main chapter numbers in BookChapterScreen',
    (tester) async {
      tester.view.physicalSize = const Size(420, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final catalog = buildPrecedingNonCountableCatalog();
      final app = AppController(catalog)..enterPreview();
      addTearDown(app.dispose);
      app.openBookChapter('book_non_count', chapterNumber: 1);

      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      expect(find.byType(BookChapterScreen), findsOneWidget);
      // Only shows section name ("Abstract"), never tagged as Chapter / Chapter 1
      expect(find.text('Abstract'), findsWidgets);
      expect(find.textContaining('Chapter'), findsNothing);

      // Navigate to the actual first countable chapter (raw chapterNumber 2, display 1)
      app.openBookChapter('book_non_count', chapterNumber: 2);
      await tester.pumpAndSettle();

      expect(find.text('Chapter 1'), findsOneWidget);
      expect(find.text('1 / 1'), findsOneWidget);
      expect(find.textContaining('Chapter 2'), findsNothing);
    },
  );

  testWidgets(
    'non-countable sections never show Chapter label or inflate main chapter numbers in ReaderScreen, QuickReadView, and GranthaVaaniScreen',
    (tester) async {
      tester.view.physicalSize = const Size(420, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final catalog = buildPrecedingNonCountableCatalog();
      final app = AppController(catalog)..enterPreview();
      addTearDown(app.dispose);
      app.openPassage('sh_v_pre_1');

      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      expect(find.byType(ReaderScreen), findsOneWidget);
      // Sub-header and dock show "Preface" and "Verse 1", never "Chapter"
      expect(find.text('Preface · Verse 1'), findsOneWidget);
      expect(find.textContaining('Chapter'), findsNothing);
      expect(find.text('1.1'), findsNothing);

      // Switch to Quick Read mode on non-countable Preface -> shows Verse 1 & Preface (no Chapter tag)
      await tester.tap(find.byKey(const ValueKey('approach_mode_quick_read')));
      await tester.pumpAndSettle();

      expect(find.text('Preface'), findsWidgets);
      expect(find.text('Verse 1'), findsOneWidget);
      expect(find.text('Chapter'), findsNothing);
      expect(find.textContaining('Chapter 1'), findsNothing);
      expect(find.text('1.1'), findsNothing);

      // Return to Verse Reading mode and open main countable Chapter 1 (raw chapterNumber 2, displayNumber 1)
      await tester.tap(find.byKey(const ValueKey('approach_mode_verse_reading')));
      await tester.pumpAndSettle();
      app.openPassage('sh_v_m1_1');
      await tester.pumpAndSettle();

      expect(find.text('Chapter 1. Verse 1'), findsOneWidget);
      expect(find.text('1.1'), findsOneWidget);
      expect(find.textContaining('Chapter 2'), findsNothing);
      expect(find.text('2.1'), findsNothing);

      // Grantha Vaani on non-countable section then swipe to main countable chapter
      app.openGranthaVaani(
        scriptureId: 'shloka_non_count',
        verseId: 'sh_v_pre_1',
      );
      await tester.pumpAndSettle();

      expect(find.byType(GranthaVaaniScreen), findsOneWidget);
      expect(find.text('Preface · 1/1'), findsOneWidget);
      expect(find.text('Preface · Verse 1'), findsOneWidget);
      expect(find.textContaining('Chapter'), findsNothing);
      expect(find.textContaining('Ch.'), findsNothing);

      await tester.drag(
        find.byKey(const ValueKey('grantha_vaani_pager_shloka_non_count')),
        const Offset(-400, 0),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ch. 1 · 1/1'), findsOneWidget);
      expect(find.text('Chapter 1 · Verse 1'), findsOneWidget);
      expect(find.textContaining('Chapter 2'), findsNothing);
      expect(find.textContaining('Ch. 2'), findsNothing);
    },
  );
}
