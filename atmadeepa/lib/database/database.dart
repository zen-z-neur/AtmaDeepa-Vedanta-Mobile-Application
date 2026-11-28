import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: [
    Scriptures,
    Chapters,
    Verses,
    ReadingBlocks,
    VidhiSteps,
    DictionaryEntries,
    Concepts,
    Faqs,
    UserBookmarks,
    UserReadingPositions,
    UserReflections,
    UserLibraryBookmarks,
    UserLibraryPositions,
    ContentSyncMetadata,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _ensureIndexes();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(scriptures, scriptures.realm);
        await m.addColumn(scriptures, scriptures.contentEngine);
        await m.addColumn(scriptures, scriptures.authenticityTier);
        await m.addColumn(scriptures, scriptures.hasSanskrit);
        await m.addColumn(scriptures, scriptures.hasShlokas);
        await m.addColumn(scriptures, scriptures.hasChapters);
        await m.addColumn(scriptures, scriptures.isLocalized);
        await m.addColumn(scriptures, scriptures.regionOrigin);
        await m.addColumn(scriptures, scriptures.primaryLanguage);
        await m.addColumn(scriptures, scriptures.availableLanguagesJson);
        await m.addColumn(scriptures, scriptures.enabledLayersJson);
        await m.addColumn(scriptures, scriptures.titlesJson);

        await m.addColumn(chapters, chapters.titlesJson);
        await m.addColumn(chapters, chapters.vedanticReflectionJson);
        await m.addColumn(chapters, chapters.audioAssetUrl);

        await m.createTable(readingBlocks);
        await m.createTable(vidhiSteps);
        await m.createTable(userLibraryBookmarks);
        await m.createTable(userLibraryPositions);
        await _ensureIndexes();
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA journal_mode = WAL;');
      await customStatement('PRAGMA synchronous = NORMAL;');
      await _ensureIndexes();
    },
  );

  Future<void> _ensureIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_verses_scripture ON verses(scripture_id);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_verses_chap_num ON verses(scripture_id, chapter_number, verse_number);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_chapters_scripture ON chapters(scripture_id);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_reading_blocks_chap_num ON reading_blocks(scripture_id, chapter_number, block_number);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_vidhi_steps_chap_num ON vidhi_steps(scripture_id, chapter_number, step_number);',
    );
  }

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'atmadeepa_database',
      native: DriftNativeOptions(tempDirectoryPath: () async => null),
    );
  }

  // -------------------------------------------------------------
  // Content Queries (Scriptures, Chapters, Verses, Dictionary)
  // -------------------------------------------------------------

  Future<List<Scripture>> getAllScriptures() {
    return (select(
      scriptures,
    )..orderBy([(t) => OrderingTerm(expression: t.sortOrder)])).get();
  }

  Future<Scripture?> getScriptureById(String id) {
    return (select(
      scriptures,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<Chapter>> getChaptersForScripture(String scriptureId) {
    return (select(chapters)
          ..where((t) => t.scriptureId.equals(scriptureId))
          ..orderBy([(t) => OrderingTerm(expression: t.chapterNumber)]))
        .get();
  }

  Future<List<Verse>> getVersesForScripture(String scriptureId) {
    return (select(verses)
          ..where((t) => t.scriptureId.equals(scriptureId))
          ..orderBy([
            (t) => OrderingTerm(expression: t.chapterNumber),
            (t) => OrderingTerm(expression: t.verseNumber),
          ]))
        .get();
  }

  Future<Verse?> getVerseById(String id) {
    return (select(verses)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<Verse>> searchVerses(String query, {int limit = 100}) {
    final pattern = '%$query%';
    return (select(verses)
          ..where(
            (t) =>
                t.sanskritVerse.like(pattern) |
                t.transliteration.like(pattern) |
                t.asItIsMeaning.like(pattern) |
                t.vedanticExplanation.like(pattern),
          )
          ..limit(limit))
        .get();
  }

  Future<List<DictionaryEntry>> getAllDictionaryEntries() {
    return (select(
      dictionaryEntries,
    )..orderBy([(t) => OrderingTerm(expression: t.sanskritWord)])).get();
  }

  Future<DictionaryEntry?> getDictionaryEntryById(String id) {
    return (select(
      dictionaryEntries,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<DictionaryEntry>> searchDictionary(
    String query, {
    int limit = 50,
  }) {
    final pattern = '%$query%';
    return (select(dictionaryEntries)
          ..where(
            (t) =>
                t.sanskritWord.like(pattern) |
                t.transliteration.like(pattern) |
                t.literalMeaning.like(pattern) |
                t.vedanticMeaning.like(pattern),
          )
          ..limit(limit))
        .get();
  }

  Future<List<Concept>> getAllConcepts() {
    return select(concepts).get();
  }

  Future<List<Faq>> getAllFaqs() {
    return (select(
      faqs,
    )..orderBy([(t) => OrderingTerm(expression: t.sortOrder)])).get();
  }

  // -------------------------------------------------------------
  // User Data Queries (Bookmarks, Reading Positions, Reflections)
  // -------------------------------------------------------------

  Stream<List<UserBookmark>> watchBookmarks() {
    return (select(
      userBookmarks,
    )..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch();
  }

  Future<List<UserBookmark>> getAllBookmarks() {
    return (select(
      userBookmarks,
    )..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).get();
  }

  Future<bool> isVerseBookmarked(String verseId) async {
    final result = await (select(
      userBookmarks,
    )..where((t) => t.verseId.equals(verseId))).getSingleOrNull();
    return result != null;
  }

  Future<void> toggleBookmark(
    String verseId, {
    String? note,
    List<String>? tags,
  }) async {
    final exists = await isVerseBookmarked(verseId);
    if (exists) {
      await (delete(
        userBookmarks,
      )..where((t) => t.verseId.equals(verseId))).go();
    } else {
      await into(userBookmarks).insertOnConflictUpdate(
        UserBookmarksCompanion.insert(
          verseId: verseId,
          tagsJson: Value(jsonEncode(tags ?? [])),
          note: Value(note),
        ),
      );
    }
  }

  Future<UserReadingPosition?> getReadingPosition(String scriptureId) {
    return (select(
      userReadingPositions,
    )..where((t) => t.scriptureId.equals(scriptureId))).getSingleOrNull();
  }

  Future<void> saveReadingPosition({
    required String scriptureId,
    required String verseId,
    int chapterNumber = 1,
    double scrollOffset = 0.0,
  }) {
    return into(userReadingPositions).insertOnConflictUpdate(
      UserReadingPositionsCompanion.insert(
        scriptureId: scriptureId,
        verseId: verseId,
        chapterNumber: Value(chapterNumber),
        scrollOffset: Value(scrollOffset),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  // -------------------------------------------------------------
  // User Reflections & Personal Notes
  // -------------------------------------------------------------

  Future<UserReflection?> getReflectionForVerse(String verseId) {
    return (select(userReflections)
          ..where((t) => t.verseId.equals(verseId))
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])
          ..limit(1))
        .getSingleOrNull();
  }

  Stream<UserReflection?> watchReflectionForVerse(String verseId) {
    return (select(userReflections)
          ..where((t) => t.verseId.equals(verseId))
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])
          ..limit(1))
        .watchSingleOrNull();
  }

  Future<List<UserReflection>> getAllReflections() {
    return (select(
      userReflections,
    )..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])).get();
  }

  Stream<List<UserReflection>> watchAllReflections() {
    return (select(
      userReflections,
    )..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])).watch();
  }

  Future<void> saveReflection({
    required String verseId,
    required String noteText,
  }) async {
    final existing = await getReflectionForVerse(verseId);
    final now = DateTime.now();
    if (existing != null) {
      await (update(
        userReflections,
      )..where((t) => t.id.equals(existing.id))).write(
        UserReflectionsCompanion(
          noteText: Value(noteText),
          updatedAt: Value(now),
        ),
      );
    } else {
      await into(userReflections).insert(
        UserReflectionsCompanion.insert(
          id: '${verseId}_note_${now.millisecondsSinceEpoch}',
          verseId: verseId,
          noteText: noteText,
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
    }
  }

  Future<int> deleteReflectionForVerse(String verseId) {
    return (delete(
      userReflections,
    )..where((t) => t.verseId.equals(verseId))).go();
  }

  // -------------------------------------------------------------
  // Content Batch Seeding & Sync
  // -------------------------------------------------------------

  Future<int> countScriptures() async {
    final countExp = scriptures.id.count();
    final query = selectOnly(scriptures)..addColumns([countExp]);
    final result = await query.map((row) => row.read(countExp)).getSingle();
    return result ?? 0;
  }

  Future<void> batchInsertContent({
    required List<ScripturesCompanion> newScriptures,
    required List<ChaptersCompanion> newChapters,
    required List<VersesCompanion> newVerses,
    required List<DictionaryEntriesCompanion> newDictionary,
    required List<ConceptsCompanion> newConcepts,
    required List<FaqsCompanion> newFaqs,
    List<ReadingBlocksCompanion> newReadingBlocks = const [],
    List<VidhiStepsCompanion> newVidhiSteps = const [],
    String? contentVersion,
  }) async {
    await transaction(() async {
      await batch((b) {
        b.insertAllOnConflictUpdate(scriptures, newScriptures);
        b.insertAllOnConflictUpdate(chapters, newChapters);
        b.insertAllOnConflictUpdate(verses, newVerses);
        if (newReadingBlocks.isNotEmpty) {
          b.insertAllOnConflictUpdate(readingBlocks, newReadingBlocks);
        }
        if (newVidhiSteps.isNotEmpty) {
          b.insertAllOnConflictUpdate(vidhiSteps, newVidhiSteps);
        }
        b.insertAllOnConflictUpdate(dictionaryEntries, newDictionary);
        b.insertAllOnConflictUpdate(concepts, newConcepts);
        b.insertAllOnConflictUpdate(faqs, newFaqs);
      });

      if (contentVersion != null) {
        await into(contentSyncMetadata).insertOnConflictUpdate(
          ContentSyncMetadataCompanion.insert(
            keyName: 'manifest_version',
            contentVersion: contentVersion,
            lastSyncedAt: Value(DateTime.now()),
          ),
        );
      }
    });
  }

  // -------------------------------------------------------------
  // Direct Reading Blocks & Ritual Vidhi Queries
  // -------------------------------------------------------------

  Future<List<ReadingBlock>> getReadingBlocksForScripture(String scriptureId) {
    return (select(readingBlocks)
          ..where((t) => t.scriptureId.equals(scriptureId))
          ..orderBy([
            (t) => OrderingTerm(expression: t.chapterNumber),
            (t) => OrderingTerm(expression: t.blockNumber),
          ]))
        .get();
  }

  Future<List<ReadingBlock>> getReadingBlocksForChapter(
    String scriptureId,
    int chapterNumber,
  ) {
    return (select(readingBlocks)
          ..where(
            (t) =>
                t.scriptureId.equals(scriptureId) &
                t.chapterNumber.equals(chapterNumber),
          )
          ..orderBy([(t) => OrderingTerm(expression: t.blockNumber)]))
        .get();
  }

  Future<List<ReadingBlock>> searchReadingBlocks(
    String query, {
    int limit = 100,
  }) {
    final pattern = '%$query%';
    return (select(readingBlocks)
          ..where(
            (t) =>
                t.primaryText.like(pattern) |
                t.sanskritText.like(pattern) |
                t.contentTranslationsJson.like(pattern) |
                t.vedanticExplanationJson.like(pattern),
          )
          ..limit(limit))
        .get();
  }

  Future<void> upsertReadingBlocks(List<ReadingBlocksCompanion> entries) async {
    if (entries.isEmpty) return;
    await batch((b) {
      b.insertAllOnConflictUpdate(readingBlocks, entries);
    });
  }

  Future<List<VidhiStep>> getVidhiStepsForScripture(String scriptureId) {
    return (select(vidhiSteps)
          ..where((t) => t.scriptureId.equals(scriptureId))
          ..orderBy([
            (t) => OrderingTerm(expression: t.chapterNumber),
            (t) => OrderingTerm(expression: t.stepNumber),
          ]))
        .get();
  }

  Future<List<VidhiStep>> getVidhiStepsForChapter(
    String scriptureId,
    int chapterNumber,
  ) {
    return (select(vidhiSteps)
          ..where(
            (t) =>
                t.scriptureId.equals(scriptureId) &
                t.chapterNumber.equals(chapterNumber),
          )
          ..orderBy([(t) => OrderingTerm(expression: t.stepNumber)]))
        .get();
  }

  Future<void> upsertVidhiSteps(List<VidhiStepsCompanion> entries) async {
    if (entries.isEmpty) return;
    await batch((b) {
      b.insertAllOnConflictUpdate(vidhiSteps, entries);
    });
  }

  // -------------------------------------------------------------
  // Unified Library Progress & Bookmarks (Direct Reading & Vidhi)
  // -------------------------------------------------------------

  Future<UserLibraryPosition?> getLibraryPosition(String scriptureId) {
    return (select(
      userLibraryPositions,
    )..where((t) => t.scriptureId.equals(scriptureId))).getSingleOrNull();
  }

  Future<void> saveLibraryPosition({
    required String scriptureId,
    required String contentEngine,
    required String unitId,
    int chapterNumber = 1,
    double scrollOffset = 0.0,
  }) {
    return into(userLibraryPositions).insertOnConflictUpdate(
      UserLibraryPositionsCompanion.insert(
        scriptureId: scriptureId,
        contentEngine: contentEngine,
        unitId: unitId,
        chapterNumber: Value(chapterNumber),
        scrollOffset: Value(scrollOffset),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Stream<List<UserLibraryBookmark>> watchLibraryBookmarks() {
    return (select(
      userLibraryBookmarks,
    )..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch();
  }

  Future<bool> isLibraryUnitBookmarked(String unitId) async {
    final existing = await (select(
      userLibraryBookmarks,
    )..where((t) => t.unitId.equals(unitId))).getSingleOrNull();
    return existing != null;
  }

  Future<void> toggleLibraryBookmark({
    required String unitId,
    required String scriptureId,
    required String contentEngine,
    int chapterNumber = 1,
    String? note,
  }) async {
    final exists = await isLibraryUnitBookmarked(unitId);
    if (exists) {
      await (delete(
        userLibraryBookmarks,
      )..where((t) => t.unitId.equals(unitId))).go();
    } else {
      await into(userLibraryBookmarks).insertOnConflictUpdate(
        UserLibraryBookmarksCompanion.insert(
          unitId: unitId,
          scriptureId: scriptureId,
          contentEngine: contentEngine,
          chapterNumber: Value(chapterNumber),
          note: Value(note),
        ),
      );
    }
  }
}
