import 'dart:convert';

import 'package:drift/drift.dart';

import '../content_catalog.dart';
import '../services/cloud_asset_manager.dart';
import 'database.dart';

class DatabaseSeeder {
  DatabaseSeeder(this.db);
  final AppDatabase db;

  /// Ensures database is populated with initial scriptures and content from App Data.
  /// Runs inside a transaction and deletes any removed content rows when updating.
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

    final rawScriptures = _asMapList(data['scriptures']);
    final rawChapters = _asMapList(data['chapters']);
    final rawVerses = _asMapList(data['verses']);
    final rawReadingBlocks = _asMapList(data['reading_blocks']);
    final rawVidhiSteps = _asMapList(data['vidhi_steps']);
    final rawDictionary = _asMapList(data['dictionary']);
    final rawConcepts = _asMapList(data['concepts']);
    final rawFaqs = _asMapList(data['faqs']);

    final mapped = _mapCollections(
      rawScriptures: rawScriptures,
      rawChapters: rawChapters,
      rawVerses: rawVerses,
      rawReadingBlocks: rawReadingBlocks,
      rawVidhiSteps: rawVidhiSteps,
      rawDictionary: rawDictionary,
      rawConcepts: rawConcepts,
      rawFaqs: rawFaqs,
    );

    if (count > 0) {
      await db.syncCatalogDelta(
        newScriptures: mapped.scriptures,
        activeScriptureIds: mapped.scriptureIds,
        newChapters: mapped.chapters,
        activeChapterIds: mapped.chapterIds,
        newVerses: mapped.verses,
        activeVerseIds: mapped.verseIds,
        newReadingBlocks: mapped.readingBlocks,
        activeReadingBlockIds: mapped.readingBlockIds,
        newVidhiSteps: mapped.vidhiSteps,
        activeVidhiStepIds: mapped.vidhiStepIds,
        newDictionary: mapped.dictionary,
        activeDictionaryIds: mapped.dictionaryIds,
        newConcepts: mapped.concepts,
        activeConceptIds: mapped.conceptIds,
        newFaqs: mapped.faqs,
        activeFaqIds: mapped.faqIds,
      );
      return false;
    }

    await db.batchInsertContent(
      newScriptures: mapped.scriptures,
      newChapters: mapped.chapters,
      newVerses: mapped.verses,
      newReadingBlocks: mapped.readingBlocks,
      newVidhiSteps: mapped.vidhiSteps,
      newDictionary: mapped.dictionary,
      newConcepts: mapped.concepts,
      newFaqs: mapped.faqs,
      contentVersion: '2.0.0',
    );

    return true;
  }

  /// Synchronizes an authoritative [LocalCatalog] (including deletions, edits,
  /// and additions) into the local Drift SQLite offline database without
  /// touching user bookmarks, notes, or reading positions.
  Future<bool> syncCatalogToDatabase(
    LocalCatalog catalog, {
    String? contentVersion,
    bool force = false,
  }) async {
    if (catalog.scriptures.isEmpty) return false;
    final catalogScriptureIds = catalog.scriptures.map((s) => s.id).toSet();
    final existingIds = await db.getAllScriptureIds();
    final existingVersion = await db.getContentVersion();

    final idsMatch =
        existingIds.length == catalogScriptureIds.length &&
        existingIds.containsAll(catalogScriptureIds);
    final versionMatches =
        contentVersion == null || existingVersion == contentVersion;
    if (!force && existingIds.isNotEmpty && idsMatch && versionMatches) {
      return false;
    }

    final mapped = _mapCollections(
      rawScriptures: catalog.scriptures.map((s) => s.toJson()).toList(),
      rawChapters: catalog.chapterMetadata,
      rawVerses: catalog.passages.map((p) => p.toJson()).toList(),
      rawReadingBlocks: catalog.readingBlocks.map((b) => b.toJson()).toList(),
      rawVidhiSteps: catalog.vidhiSteps.map((st) => st.toJson()).toList(),
      rawDictionary: catalog.dictionary,
      rawConcepts: catalog.concepts,
      rawFaqs: catalog.faqs,
    );

    await db.syncCatalogDelta(
      newScriptures: mapped.scriptures,
      activeScriptureIds: mapped.scriptureIds,
      newChapters: mapped.chapters,
      activeChapterIds: mapped.chapterIds,
      newVerses: mapped.verses,
      activeVerseIds: mapped.verseIds,
      newReadingBlocks: mapped.readingBlocks,
      activeReadingBlockIds: mapped.readingBlockIds,
      newVidhiSteps: mapped.vidhiSteps,
      activeVidhiStepIds: mapped.vidhiStepIds,
      newDictionary: mapped.dictionary,
      activeDictionaryIds: mapped.dictionaryIds,
      newConcepts: mapped.concepts,
      activeConceptIds: mapped.conceptIds,
      newFaqs: mapped.faqs,
      activeFaqIds: mapped.faqIds,
      contentVersion: contentVersion,
    );
    return true;
  }

  /// Immediately removes deleted scriptures and their chapters/verses from the
  /// offline SQLite database without touching user data.
  Future<void> pruneRemovedScriptures(Set<String> scriptureIds) =>
      db.deleteScripturesByIds(scriptureIds);

  static List<Map<String, dynamic>> _asMapList(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .map(
          (e) => e is Map<String, dynamic>
              ? e
              : Map<String, dynamic>.from(e as Map),
        )
        .toList(growable: false);
  }

  static ({
    List<ScripturesCompanion> scriptures,
    Set<String> scriptureIds,
    List<ChaptersCompanion> chapters,
    Set<String> chapterIds,
    List<VersesCompanion> verses,
    Set<String> verseIds,
    List<ReadingBlocksCompanion> readingBlocks,
    Set<String> readingBlockIds,
    List<VidhiStepsCompanion> vidhiSteps,
    Set<String> vidhiStepIds,
    List<DictionaryEntriesCompanion> dictionary,
    Set<String> dictionaryIds,
    List<ConceptsCompanion> concepts,
    Set<String> conceptIds,
    List<FaqsCompanion> faqs,
    Set<String> faqIds,
  }) _mapCollections({
    required List<Map<String, dynamic>> rawScriptures,
    required List<Map<String, dynamic>> rawChapters,
    required List<Map<String, dynamic>> rawVerses,
    required List<Map<String, dynamic>> rawReadingBlocks,
    required List<Map<String, dynamic>> rawVidhiSteps,
    required List<Map<String, dynamic>> rawDictionary,
    required List<Map<String, dynamic>> rawConcepts,
    required List<Map<String, dynamic>> rawFaqs,
  }) {
    final scriptures = <ScripturesCompanion>[];
    final scriptureIds = <String>{};
    for (var i = 0; i < rawScriptures.length; i++) {
      final s = rawScriptures[i];
      final id = s['id'] as String?;
      if (id == null || id.isEmpty) continue;
      scriptureIds.add(id);
      final rawCategory = s['category'] as String? ?? 'PRAKARANA_GRANTHAS';
      final defaultRealm = ScriptureCategory.fromCode(
        rawCategory,
      ).defaultRealm.code;
      scriptures.add(
        ScripturesCompanion.insert(
          id: id,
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
            s['coverAssetPath'] as String? ?? 'assets/covers/$id.webp',
          ),
          thumbnailUrl: Value(s['thumbnailUrl'] as String?),
        ),
      );
    }

    final chapters = <ChaptersCompanion>[];
    final chapterIds = <String>{};
    for (final map in rawChapters) {
      final scriptureId = map['scriptureId'] as String?;
      if (scriptureId == null || scriptureId.isEmpty) continue;
      final chapterNumber = (map['chapterNumber'] as num?)?.toInt() ?? 1;
      final rawId = map['id'] as String?;
      final id = (rawId != null && rawId.isNotEmpty)
          ? rawId
          : '${scriptureId}_ch_$chapterNumber';
      chapterIds.add(id);
      chapters.add(
        ChaptersCompanion.insert(
          id: id,
          scriptureId: scriptureId,
          chapterNumber: chapterNumber,
          titleSanskrit: map['titleSanskrit'] as String? ?? '',
          titleEnglish: map['titleEnglish'] as String? ?? '',
          titlesJson: Value(jsonEncode(map['titles'] ?? {})),
          summary: Value(map['summary'] as String? ?? ''),
          vedanticReflectionJson: Value(
            jsonEncode(map['vedanticReflection'] ?? {}),
          ),
          audioAssetUrl: Value(map['audioAssetUrl'] as String?),
          verseCount: Value((map['verseCount'] as num?)?.toInt() ?? 0),
          isChapter: Value(
            (map['is_chapter'] as bool?) ?? (map['isChapter'] as bool?) ?? true,
          ),
          sectionType: Value(map['sectionType'] as String? ?? 'CHAPTER'),
          sortOrder: Value((map['sortOrder'] as num?)?.toInt() ?? 0),
          hasVerses: Value(
            (map['hasVerses'] as bool?) ?? (map['has_verses'] as bool?) ?? true,
          ),
          readingFormat: Value(
            map['readingFormat'] as String? ?? map['reading_format'] as String?,
          ),
          chapterBodyJson: Value(
            jsonEncode(map['chapterBody'] ?? map['chapter_body'] ?? {}),
          ),
        ),
      );
    }

    final readingBlocks = <ReadingBlocksCompanion>[];
    final readingBlockIds = <String>{};
    for (var i = 0; i < rawReadingBlocks.length; i++) {
      final b = rawReadingBlocks[i];
      final id = b['id'] as String?;
      final scriptureId = b['scriptureId'] as String?;
      if (id == null || id.isEmpty || scriptureId == null) continue;
      readingBlockIds.add(id);
      readingBlocks.add(
        ReadingBlocksCompanion.insert(
          id: id,
          scriptureId: scriptureId,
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
    final vidhiStepIds = <String>{};
    for (var i = 0; i < rawVidhiSteps.length; i++) {
      final st = rawVidhiSteps[i];
      final id = st['id'] as String?;
      final scriptureId = st['scriptureId'] as String?;
      if (id == null || id.isEmpty || scriptureId == null) continue;
      vidhiStepIds.add(id);
      vidhiSteps.add(
        VidhiStepsCompanion.insert(
          id: id,
          scriptureId: scriptureId,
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
    final verseIds = <String>{};
    for (var i = 0; i < rawVerses.length; i++) {
      final v = rawVerses[i];
      final id = v['id'] as String?;
      final scriptureId = v['scriptureId'] as String?;
      if (id == null || id.isEmpty || scriptureId == null) continue;
      verseIds.add(id);
      verses.add(
        VersesCompanion.insert(
          id: id,
          scriptureId: scriptureId,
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
    final dictionaryIds = <String>{};
    for (final map in rawDictionary) {
      final id = map['id'] as String?;
      if (id == null || id.isEmpty) continue;
      dictionaryIds.add(id);
      dictionary.add(
        DictionaryEntriesCompanion.insert(
          id: id,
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
    final conceptIds = <String>{};
    for (final map in rawConcepts) {
      final id = map['id'] as String?;
      if (id == null || id.isEmpty) continue;
      conceptIds.add(id);
      concepts.add(
        ConceptsCompanion.insert(
          id: id,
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
    final faqIds = <String>{};
    for (var i = 0; i < rawFaqs.length; i++) {
      final f = rawFaqs[i];
      final id = f['id'] as String?;
      if (id == null || id.isEmpty) continue;
      faqIds.add(id);
      faqs.add(
        FaqsCompanion.insert(
          id: id,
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

    return (
      scriptures: scriptures,
      scriptureIds: scriptureIds,
      chapters: chapters,
      chapterIds: chapterIds,
      verses: verses,
      verseIds: verseIds,
      readingBlocks: readingBlocks,
      readingBlockIds: readingBlockIds,
      vidhiSteps: vidhiSteps,
      vidhiStepIds: vidhiStepIds,
      dictionary: dictionary,
      dictionaryIds: dictionaryIds,
      concepts: concepts,
      conceptIds: conceptIds,
      faqs: faqs,
      faqIds: faqIds,
    );
  }
}
