import 'package:drift/drift.dart';

/// 1. Scriptures Table
/// Contains metadata for Vedic scriptures, Upanishads, Gita, and manuals.
class Scriptures extends Table {
  TextColumn get id => text()(); // e.g. 'gita', 'isha', 'tattvabodha'
  TextColumn get titleSanskrit => text()();
  TextColumn get titleEnglish => text()();
  TextColumn get category => text()(); // 'UPANISHADS', 'BHAGAVAD_GITA', etc.
  TextColumn get vedaOrigin => text().withDefault(const Constant(''))();
  TextColumn get summary => text().withDefault(const Constant(''))();
  TextColumn get centralTheme => text().withDefault(const Constant(''))();
  TextColumn get badgeSymbol => text().withDefault(const Constant('ॐ'))();
  TextColumn get authorOrRishi => text().withDefault(const Constant(''))();
  IntColumn get totalVerses => integer().withDefault(const Constant(0))();
  IntColumn get totalChapters => integer().withDefault(const Constant(1))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  TextColumn get coverAssetPath => text().nullable()();
  TextColumn get thumbnailUrl => text().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 2. Chapters Table
/// Hierarchical subdivision within scriptures.
class Chapters extends Table {
  TextColumn get id => text()(); // e.g. 'gita_ch_1'
  TextColumn get scriptureId => text().references(Scriptures, #id)();
  IntColumn get chapterNumber => integer()();
  TextColumn get titleSanskrit => text()();
  TextColumn get titleEnglish => text()();
  TextColumn get summary => text().withDefault(const Constant(''))();
  IntColumn get verseCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 3. Verses Table
/// Individual mantras, shlokas, and sutras with complete multi-layered content.
class Verses extends Table {
  TextColumn get id => text()(); // e.g. 'gita_1_1', 'isha_1'
  TextColumn get scriptureId => text().references(Scriptures, #id)();
  IntColumn get chapterNumber => integer().withDefault(const Constant(1))();
  IntColumn get verseNumber => integer()();
  TextColumn get chapterTitle => text().withDefault(const Constant(''))();
  TextColumn get reference => text().withDefault(const Constant(''))();
  TextColumn get sanskritVerse => text()();
  TextColumn get transliteration => text().withDefault(const Constant(''))();
  TextColumn get anvaya => text().withDefault(const Constant(''))();
  TextColumn get wordBreakdownJson =>
      text().withDefault(const Constant('[]'))();
  TextColumn get asItIsMeaning => text().withDefault(const Constant(''))();
  TextColumn get vedanticExplanation =>
      text().withDefault(const Constant(''))();
  TextColumn get keyConceptsJson => text().withDefault(const Constant('[]'))();
  BoolColumn get isMahavakya => boolean().withDefault(const Constant(false))();
  TextColumn get mahavakyaText => text().nullable()();
  TextColumn get contemplationQuestion =>
      text().withDefault(const Constant(''))();
  TextColumn get audioAssetUrl => text().nullable()();
  TextColumn get translationsJson => text().withDefault(const Constant('{}'))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 4. Dictionary Table
/// Vedanta philosophical terminology, roots, analogies, and meanings.
class DictionaryEntries extends Table {
  TextColumn get id => text()(); // e.g. 'atman', 'brahman', 'maya'
  TextColumn get sanskritWord => text()();
  TextColumn get transliteration => text()();
  TextColumn get grammaticalCategory =>
      text().withDefault(const Constant(''))();
  TextColumn get rootAndBreakdown => text().withDefault(const Constant(''))();
  TextColumn get literalMeaning => text().withDefault(const Constant(''))();
  TextColumn get vedanticMeaning => text().withDefault(const Constant(''))();
  TextColumn get classicalAnalogy => text().withDefault(const Constant(''))();
  TextColumn get category => text().withDefault(const Constant(''))();
  TextColumn get keyVersesJson => text().withDefault(const Constant('[]'))();
  TextColumn get translationsJson => text().withDefault(const Constant('{}'))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 5. Philosophical Concepts Table
/// Core Advaita principles, Prakriyas (Adhyaropa-Apavada, Pancha Koshas, etc.)
class Concepts extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get titleSanskrit => text().withDefault(const Constant(''))();
  TextColumn get transliteration => text().withDefault(const Constant(''))();
  TextColumn get definition => text()();
  TextColumn get category => text().withDefault(const Constant(''))();
  TextColumn get scripturalReferencesJson =>
      text().withDefault(const Constant('[]'))();
  TextColumn get translationsJson => text().withDefault(const Constant('{}'))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 6. Acharya FAQs / Canon Table
/// Authored Q&A dialogues on metaphysics, inquiry, and practical Vedanta.
class Faqs extends Table {
  TextColumn get id => text()();
  TextColumn get question => text()();
  TextColumn get answer => text()();
  TextColumn get category => text().withDefault(const Constant(''))();
  TextColumn get scriptureReferencesJson =>
      text().withDefault(const Constant('[]'))();
  TextColumn get translationsJson => text().withDefault(const Constant('{}'))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 7. User Bookmarks (User-owned local store)
class UserBookmarks extends Table {
  TextColumn get verseId => text().references(Verses, #id)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  TextColumn get tagsJson => text().withDefault(const Constant('[]'))();
  TextColumn get note => text().nullable()();

  @override
  Set<Column> get primaryKey => {verseId};
}

/// 8. User Reading Positions (Resuming reader progress per scripture)
class UserReadingPositions extends Table {
  TextColumn get scriptureId => text().references(Scriptures, #id)();
  TextColumn get verseId => text().references(Verses, #id)();
  IntColumn get chapterNumber => integer().withDefault(const Constant(1))();
  RealColumn get scrollOffset => real().withDefault(const Constant(0.0))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {scriptureId};
}

/// 9. User Notes and Reflections on Verses
class UserReflections extends Table {
  TextColumn get id => text()(); // UUID string
  TextColumn get verseId => text().references(Verses, #id)();
  TextColumn get noteText => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 10. Content Sync & Release Metadata Table
/// Records content version, hash, and timestamps for delta synchronizations.
class ContentSyncMetadata extends Table {
  TextColumn get keyName => text()(); // e.g. 'content_manifest_version'
  TextColumn get contentVersion => text()(); // e.g. '1.0.0'
  TextColumn get checksum => text().nullable()();
  DateTimeColumn get lastSyncedAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {keyName};
}
