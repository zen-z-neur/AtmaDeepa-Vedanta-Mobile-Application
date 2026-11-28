import 'dart:convert';

import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/database/database.dart' hide Scripture, ReadingBlock, VidhiStep;
import 'package:atmadeepa/services/content_release_service.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AppDatabase v2 supports ReadingBlocks, VidhiSteps, and unified bookmarks', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    expect(db.schemaVersion, 2);

    await db.batchInsertContent(
      newScriptures: [
        ScripturesCompanion.insert(
          id: 'swasthani_katha',
          titleSanskrit: 'श्री स्वस्थानी व्रत कथा',
          titleEnglish: 'Swasthani Vrata Katha',
          category: 'KATHA',
          realm: const Value('SACRED_HERITAGE'),
          contentEngine: const Value('DIRECT_READING'),
          authenticityTier: const Value('TRADITIONAL_PARAMPARA'),
          hasSanskrit: const Value(false),
          hasShlokas: const Value(true),
          hasChapters: const Value(true),
          isLocalized: const Value(true),
          regionOrigin: const Value('NEPAL'),
          primaryLanguage: const Value('ne'),
          availableLanguagesJson: const Value('["ne","en"]'),
        ),
        ScripturesCompanion.insert(
          id: 'nitya_puja',
          titleSanskrit: 'नित्यपूजाविधिः',
          titleEnglish: 'Nitya Puja Vidhi',
          category: 'AGAMA_PUJA',
          realm: const Value('SACRED_HERITAGE'),
          contentEngine: const Value('RITUAL_VIDHI'),
          authenticityTier: const Value('TRADITIONAL_PARAMPARA'),
          hasSanskrit: const Value(true),
          hasShlokas: const Value(true),
          hasChapters: const Value(false),
        ),
      ],
      newChapters: [
        ChaptersCompanion.insert(
          id: 'swasthani_katha_ch1',
          scriptureId: 'swasthani_katha',
          chapterNumber: 1,
          titleSanskrit: 'प्रथम अध्याय',
          titleEnglish: 'Chapter 1',
          vedanticReflectionJson: const Value(
            '{"en":"Consciousness is the silent source behind cosmic myth."}',
          ),
        ),
      ],
      newVerses: const [],
      newReadingBlocks: [
        ReadingBlocksCompanion.insert(
          id: 'swasthani_ch1_b1',
          scriptureId: 'swasthani_katha',
          chapterNumber: const Value(1),
          blockNumber: 1,
          blockType: const Value('PROSE'),
          primaryText: const Value('पौष शुक्ल पूर्णिमादेखि स्वस्थानी व्रत प्रारम्भ हुन्छ।'),
          contentTranslationsJson: const Value(
            '{"ne":"पौष शुक्ल पूर्णिमादेखि स्वस्थानी व्रत प्रारम्भ हुन्छ।","en":"The Swasthani observance begins on Pausha Shukla Purnima."}',
          ),
        ),
      ],
      newVidhiSteps: [
        VidhiStepsCompanion.insert(
          id: 'nitya_puja_s1',
          scriptureId: 'nitya_puja',
          chapterNumber: const Value(1),
          stepNumber: 1,
          stepType: const Value('SANKALPA'),
          titleTranslationsJson: const Value('{"en":"Sankalpa","ne":"संकल्प"}'),
          instructionTranslationsJson: const Value('{"en":"Take water in palm."}'),
          mantraSanskrit: const Value('ॐ तत्सत्'),
        ),
      ],
      newDictionary: const [],
      newConcepts: const [],
      newFaqs: const [],
      contentVersion: '2.0.0',
    );

    final sc = await db.getScriptureById('swasthani_katha');
    expect(sc, isNotNull);
    expect(sc!.realm, 'SACRED_HERITAGE');
    expect(sc.contentEngine, 'DIRECT_READING');
    expect(sc.hasSanskrit, isFalse);
    expect(sc.regionOrigin, 'NEPAL');

    final blocks = await db.getReadingBlocksForChapter('swasthani_katha', 1);
    expect(blocks, hasLength(1));
    expect(blocks.first.blockType, 'PROSE');

    final steps = await db.getVidhiStepsForChapter('nitya_puja', 1);
    expect(steps, hasLength(1));
    expect(steps.first.stepType, 'SANKALPA');

    await db.saveLibraryPosition(
      scriptureId: 'swasthani_katha',
      contentEngine: 'DIRECT_READING',
      unitId: 'swasthani_ch1_b1',
      chapterNumber: 1,
      scrollOffset: 140.5,
    );
    final pos = await db.getLibraryPosition('swasthani_katha');
    expect(pos?.scrollOffset, 140.5);

    await db.toggleLibraryBookmark(
      unitId: 'swasthani_ch1_b1',
      scriptureId: 'swasthani_katha',
      contentEngine: 'DIRECT_READING',
    );
    expect(await db.isLibraryUnitBookmarked('swasthani_ch1_b1'), isTrue);
  });

  test('LocalCatalog.chaptersFor resolves DirectReading chapters with 0 verses', () {
    final catalog = LocalCatalog.fromJson({
      'scriptures': [
        {
          'id': 'swasthani_katha',
          'titleEnglish': 'Swasthani Vrata Katha',
          'titleSanskrit': 'श्री स्वस्थानी व्रत कथा',
          'category': 'KATHA',
          'realm': 'SACRED_HERITAGE',
          'contentEngine': 'DIRECT_READING',
          'authenticityTier': 'TRADITIONAL_PARAMPARA',
          'hasSanskrit': false,
          'hasShlokas': true,
          'regionOrigin': 'NEPAL',
          'isLocalized': true,
          'availableLanguages': ['ne', 'en'],
        },
      ],
      'chapters': [
        {
          'id': 'swasthani_ch1',
          'scriptureId': 'swasthani_katha',
          'chapterNumber': 1,
          'titleEnglish': 'Creation Story',
          'titleSanskrit': 'प्रथम अध्याय',
          'titles': {'ne': 'प्रथम अध्याय : सृष्टि'},
          'vedanticReflection': {'en': 'Brahman alone shines through all forms.'},
        },
      ],
      'verses': const [],
      'reading_blocks': [
        {
          'id': 'sw_1_1',
          'scriptureId': 'swasthani_katha',
          'chapterNumber': 1,
          'blockNumber': 1,
          'blockType': 'PROSE',
          'primaryText': 'कथा सुरु हुन्छ।',
          'contentTranslations': {'ne': 'कथा सुरु हुन्छ।', 'en': 'The story begins.'},
        },
      ],
      'dictionary': const [],
      'concepts': const [],
      'faqs': const [],
      'canon': const [],
    });

    final chapters = catalog.chaptersFor('swasthani_katha');
    expect(chapters, hasLength(1));
    expect(chapters.first.unitCount, 1);
    expect(chapters.first.vedanticReflectionFor('en'), contains('Brahman'));
    expect(catalog.readingBlocksForChapter('swasthani_katha', 1), hasLength(1));
  });

  test('verifiedCatalog accepts schemaVersion 2 with reading_blocks & vidhi_steps', () {
    final corpus = <String, dynamic>{
      'scriptures': [
        {
          'id': 'gita',
          'titleEnglish': 'Bhagavad Gita',
          'titleSanskrit': 'भगवद्गीता',
          'category': 'BHAGAVAD_GITA',
        },
        {
          'id': 'folk_katha',
          'titleEnglish': 'Machhindranath Story',
          'titleSanskrit': 'मच्छिन्द्रनाथ कथा',
          'category': 'KATHA',
          'contentEngine': 'DIRECT_READING',
          'authenticityTier': 'FOLK_CULTURAL',
          'hasSanskrit': false,
        },
      ],
      'chapters': [
        {
          'id': 'gita_ch1',
          'scriptureId': 'gita',
          'chapterNumber': 1,
          'titleEnglish': 'Arjuna Vishada',
          'titleSanskrit': 'अर्जुनविषादयोगः',
        },
      ],
      'verses': [
        {
          'id': 'gita_1_1',
          'scriptureId': 'gita',
          'chapterNumber': 1,
          'verseNumber': 1,
          'sanskritVerse': 'धर्मक्षेत्रे कुरुक्षेत्रे समवेता युयुत्सवः।',
        },
      ],
      'reading_blocks': [
        {
          'id': 'fk_1_1',
          'scriptureId': 'folk_katha',
          'chapterNumber': 1,
          'blockNumber': 1,
          'blockType': 'PROSE',
          'primaryText': 'कथा',
        },
      ],
      'vidhi_steps': <Map<String, dynamic>>[],
      'dictionary': <Map<String, dynamic>>[],
      'concepts': <Map<String, dynamic>>[],
      'faqs': <Map<String, dynamic>>[],
      'canon': <Map<String, dynamic>>[],
    };

    String hashCollection(List rows) {
      final sorted = rows.map((e) => Map<String, dynamic>.from(e as Map)).toList()
        ..sort((a, b) => (a['id'] as String).compareTo(b['id'] as String));
      final bytes = utf8.encode(sorted.map((r) => '${canonicalJson(r)}\n').join());
      return sha256.convert(bytes).toString();
    }

    final counts = <String, int>{};
    final hashes = <String, String>{};
    for (final col in [...contentCollections, ...optionalV2ContentCollections]) {
      final rows = corpus[col] as List;
      counts[col] = rows.length;
      hashes[col] = hashCollection(rows);
    }

    final manifest = <String, dynamic>{
      'schemaVersion': 2,
      'status': 'published',
      'version': '2.0.0',
      'counts': counts,
      'hashes': hashes,
    };

    final verified = verifiedCatalog(manifest, corpus);
    expect(verified.scriptures, hasLength(2));
    expect(verified.readingBlocksFor('folk_katha'), hasLength(1));
  });
}
