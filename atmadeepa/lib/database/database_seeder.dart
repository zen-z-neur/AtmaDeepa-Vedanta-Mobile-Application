import 'dart:convert';

import 'package:drift/drift.dart';

import '../content_catalog.dart';
import '../services/cloud_asset_manager.dart';
import 'database.dart';

class DatabaseSeeder {
  DatabaseSeeder(this.db);
  final AppDatabase db;

  /// Ensures database is populated with initial scriptures and content from App Data.
  /// Runs inside a transaction and returns true if new data was seeded.
  Future<bool> ensureSeeded() async {
    final count = await db.countScriptures();

    final rawJson =
        await CloudAssetManager.instance.loadTextAsset(
          CloudAssetManager.scriptureCorpusAssetKey,
        ) ??
        await CloudAssetManager.instance.loadTextAsset(
          'assets/content/ui_fixture.json',
        );
    if (rawJson == null || rawJson.isEmpty) {
      return false;
    }
    final Map<String, dynamic> data =
        jsonDecode(rawJson) as Map<String, dynamic>;

    final rawScriptures = data['scriptures'] as List? ?? [];
    final rawChapters = data['chapters'] as List? ?? [];
    final rawVerses = data['verses'] as List? ?? [];
    final rawReadingBlocks = data['reading_blocks'] as List? ?? [];
    final rawVidhiSteps = data['vidhi_steps'] as List? ?? [];
    final rawDictionary = data['dictionary'] as List? ?? [];
    final rawConcepts = data['concepts'] as List? ?? [];
    final rawFaqs = data['faqs'] as List? ?? [];

    final scriptures = <ScripturesCompanion>[];
    for (var i = 0; i < rawScriptures.length; i++) {
      final s = Map<String, dynamic>.from(rawScriptures[i] as Map);
      final rawCategory = s['category'] as String? ?? 'PRAKARANA_GRANTHAS';
      final defaultRealm = ScriptureCategory.fromCode(
        rawCategory,
      ).defaultRealm.code;
      scriptures.add(
        ScripturesCompanion.insert(
          id: s['id'] as String,
          titleSanskrit: s['titleSanskrit'] as String? ?? '',
          titleEnglish: s['titleEnglish'] as String? ?? '',
          category: rawCategory,
          realm: Value(s['realm'] as String? ?? defaultRealm),
          contentEngine: Value(s['contentEngine'] as String? ?? 'SHLOKA_STUDY'),
          authenticityTier: Value(
            s['authenticityTier'] as String? ?? 'CANONICAL_SHASTRIC',
          ),
          hasSanskrit: Value(s['hasSanskrit'] as bool? ?? true),
          hasShlokas: Value(s['hasShlokas'] as bool? ?? true),
          hasChapters: Value(s['hasChapters'] as bool? ?? true),
          isLocalized: Value(s['isLocalized'] as bool? ?? false),
          regionOrigin: Value(s['regionOrigin'] as String? ?? 'UNIVERSAL'),
          primaryLanguage: Value(s['primaryLanguage'] as String? ?? 'sa'),
          availableLanguagesJson: Value(
            jsonEncode(s['availableLanguages'] ?? ['en', 'hi', 'ne']),
          ),
          enabledLayersJson: Value(jsonEncode(s['enabledLayers'] ?? {})),
          titlesJson: Value(jsonEncode(s['titles'] ?? {})),
          vedaOrigin: Value(s['vedaOrigin'] as String? ?? ''),
          summary: Value(s['summary'] as String? ?? ''),
          centralTheme: Value(s['centralTheme'] as String? ?? ''),
          badgeSymbol: Value(s['badgeSymbol'] as String? ?? 'ॐ'),
          authorOrRishi: Value(s['authorOrRishi'] as String? ?? ''),
          totalVerses: Value((s['totalVerses'] as num?)?.toInt() ?? 0),
          totalChapters: Value((s['totalChapters'] as num?)?.toInt() ?? 1),
          sortOrder: Value(i),
          coverAssetPath: Value(
            s['coverAssetPath'] as String? ?? 'assets/covers/${s['id']}.jpg',
          ),
          thumbnailUrl: Value(s['thumbnailUrl'] as String?),
        ),
      );
    }

    if (count > 0) {
      // Sync canonical scripture metadata (totalChapters, totalVerses, covers) into existing DB
      await db.batch((b) {
        b.insertAllOnConflictUpdate(db.scriptures, scriptures);
      });
      return false; // Already seeded other tables
    }

    final chapters = <ChaptersCompanion>[];
    for (final c in rawChapters) {
      final map = Map<String, dynamic>.from(c as Map);
      chapters.add(
        ChaptersCompanion.insert(
          id: map['id'] as String,
          scriptureId: map['scriptureId'] as String,
          chapterNumber: (map['chapterNumber'] as num?)?.toInt() ?? 1,
          titleSanskrit: map['titleSanskrit'] as String? ?? '',
          titleEnglish: map['titleEnglish'] as String? ?? '',
          titlesJson: Value(jsonEncode(map['titles'] ?? {})),
          summary: Value(map['summary'] as String? ?? ''),
          vedanticReflectionJson: Value(
            jsonEncode(map['vedanticReflection'] ?? {}),
          ),
          audioAssetUrl: Value(map['audioAssetUrl'] as String?),
          verseCount: Value((map['verseCount'] as num?)?.toInt() ?? 0),
        ),
      );
    }

    final readingBlocks = <ReadingBlocksCompanion>[];
    for (var i = 0; i < rawReadingBlocks.length; i++) {
      final b = Map<String, dynamic>.from(rawReadingBlocks[i] as Map);
      readingBlocks.add(
        ReadingBlocksCompanion.insert(
          id: b['id'] as String,
          scriptureId: b['scriptureId'] as String,
          chapterNumber: Value((b['chapterNumber'] as num?)?.toInt() ?? 1),
          blockNumber: (b['blockNumber'] as num?)?.toInt() ?? (i + 1),
          blockType: Value(b['blockType'] as String? ?? 'PROSE'),
          primaryText: Value(b['primaryText'] as String? ?? ''),
          sanskritText: Value(b['sanskritText'] as String?),
          transliteration: Value(b['transliteration'] as String?),
          contentTranslationsJson: Value(
            jsonEncode(b['contentTranslations'] ?? {}),
          ),
          vedanticExplanationJson: Value(
            jsonEncode(b['vedanticExplanation'] ?? {}),
          ),
          audioAssetUrl: Value(b['audioAssetUrl'] as String?),
          sortOrder: Value((b['sortOrder'] as num?)?.toInt() ?? i),
        ),
      );
    }

    final vidhiSteps = <VidhiStepsCompanion>[];
    for (var i = 0; i < rawVidhiSteps.length; i++) {
      final st = Map<String, dynamic>.from(rawVidhiSteps[i] as Map);
      vidhiSteps.add(
        VidhiStepsCompanion.insert(
          id: st['id'] as String,
          scriptureId: st['scriptureId'] as String,
          chapterNumber: Value((st['chapterNumber'] as num?)?.toInt() ?? 1),
          stepNumber: (st['stepNumber'] as num?)?.toInt() ?? (i + 1),
          stepType: Value(st['stepType'] as String? ?? 'PUJA_STEP'),
          titleTranslationsJson: Value(
            jsonEncode(st['titleTranslations'] ?? {}),
          ),
          instructionTranslationsJson: Value(
            jsonEncode(st['instructionTranslations'] ?? {}),
          ),
          mantraSanskrit: Value(st['mantraSanskrit'] as String?),
          mantraTransliteration: Value(st['mantraTransliteration'] as String?),
          vedanticSymbolismJson: Value(
            jsonEncode(st['vedanticSymbolism'] ?? {}),
          ),
          audioAssetUrl: Value(st['audioAssetUrl'] as String?),
          sortOrder: Value((st['sortOrder'] as num?)?.toInt() ?? i),
        ),
      );
    }

    final verses = <VersesCompanion>[];
    for (var i = 0; i < rawVerses.length; i++) {
      final v = Map<String, dynamic>.from(rawVerses[i] as Map);
      verses.add(
        VersesCompanion.insert(
          id: v['id'] as String,
          scriptureId: v['scriptureId'] as String,
          chapterNumber: Value((v['chapterNumber'] as num?)?.toInt() ?? 1),
          verseNumber: (v['verseNumber'] as num?)?.toInt() ?? 1,
          chapterTitle: Value(v['chapterTitle'] as String? ?? ''),
          reference: Value(v['reference'] as String? ?? ''),
          sanskritVerse: v['sanskritVerse'] as String? ?? '',
          transliteration: Value(v['transliteration'] as String? ?? ''),
          anvaya: Value(v['anvaya'] as String? ?? ''),
          wordBreakdownJson: Value(jsonEncode(v['wordBreakdown'] ?? [])),
          asItIsMeaning: Value(v['asItIsMeaning'] as String? ?? ''),
          vedanticExplanation: Value(v['vedanticExplanation'] as String? ?? ''),
          keyConceptsJson: Value(jsonEncode(v['keyConcepts'] ?? [])),
          isMahavakya: Value(
            v['isMahavakya'] == true || v['ismahavakyam'] == true,
          ),
          mahavakyaText: Value(v['mahavakyaText'] as String?),
          contemplationQuestion: Value(
            v['contemplationQuestion'] as String? ?? '',
          ),
          translationsJson: Value(jsonEncode(v['translations'] ?? {})),
          sortOrder: Value(i),
        ),
      );
    }

    final dictionary = <DictionaryEntriesCompanion>[];
    for (final d in rawDictionary) {
      final map = Map<String, dynamic>.from(d as Map);
      dictionary.add(
        DictionaryEntriesCompanion.insert(
          id: map['id'] as String,
          sanskritWord: map['sanskritWord'] as String? ?? '',
          transliteration: map['transliteration'] as String? ?? '',
          grammaticalCategory: Value(
            map['grammaticalCategory'] as String? ?? '',
          ),
          rootAndBreakdown: Value(map['rootAndBreakdown'] as String? ?? ''),
          literalMeaning: Value(map['literalMeaning'] as String? ?? ''),
          vedanticMeaning: Value(map['vedanticMeaning'] as String? ?? ''),
          classicalAnalogy: Value(map['classicalAnalogy'] as String? ?? ''),
          category: Value(map['category'] as String? ?? ''),
          keyVersesJson: Value(jsonEncode(map['keyVerses'] ?? [])),
          translationsJson: Value(jsonEncode(map['translations'] ?? {})),
        ),
      );
    }

    final concepts = <ConceptsCompanion>[];
    for (final cp in rawConcepts) {
      final map = Map<String, dynamic>.from(cp as Map);
      concepts.add(
        ConceptsCompanion.insert(
          id: map['id'] as String,
          title: map['titleEnglish'] as String? ?? '',
          titleSanskrit: Value(map['titleSanskrit'] as String? ?? ''),
          transliteration: Value(map['transliteration'] as String? ?? ''),
          definition: map['coreDefinition'] as String? ?? '',
          category: Value(map['category'] as String? ?? ''),
          scripturalReferencesJson: Value(
            jsonEncode(map['relatedVerseIds'] ?? []),
          ),
          translationsJson: Value(jsonEncode(map['translations'] ?? {})),
        ),
      );
    }

    final faqs = <FaqsCompanion>[];
    for (var i = 0; i < rawFaqs.length; i++) {
      final f = Map<String, dynamic>.from(rawFaqs[i] as Map);
      faqs.add(
        FaqsCompanion.insert(
          id: f['id'] as String,
          question: f['questionEnglish'] as String? ?? '',
          answer: f['quickAnswerEnglish'] as String? ?? '',
          category: Value(f['category'] as String? ?? ''),
          scriptureReferencesJson: Value(
            jsonEncode([if (f['primaryVerseId'] != null) f['primaryVerseId']]),
          ),
          translationsJson: Value(
            jsonEncode({
              'ne': {
                'question': f['questionNepali'] ?? '',
                'answer': f['quickAnswerNepali'] ?? '',
              },
              'hi': {
                'question': f['questionHindi'] ?? '',
                'answer': f['quickAnswerHindi'] ?? '',
              },
            }),
          ),
          sortOrder: Value(i),
        ),
      );
    }

    await db.batchInsertContent(
      newScriptures: scriptures,
      newChapters: chapters,
      newVerses: verses,
      newReadingBlocks: readingBlocks,
      newVidhiSteps: vidhiSteps,
      newDictionary: dictionary,
      newConcepts: concepts,
      newFaqs: faqs,
      contentVersion: '2.0.0',
    );

    return true;
  }
}
