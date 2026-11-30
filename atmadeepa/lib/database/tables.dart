import 'package:drift/drift.dart';

/// 1. Scriptures Table
/// Contains metadata for Core Vedanta and Sacred Heritage texts across
/// Shloka Study, Direct Reading (Katha/Prose), and Ritual Vidhi engines.
class Scriptures extends Table {
  TextColumn get id => text()(); // e.g. 'gita', 'isha', 'swasthani_katha'
  TextColumn get titleSanskrit => text()();
  TextColumn get titleEnglish => text()();
  TextColumn get category => text()(); // 'UPANISHADS', 'KATHA', 'PURANAS', etc.
  TextColumn get realm => text().withDefault(const Constant('CORE_VEDANTA'))();
  TextColumn get contentEngine =>
      text().withDefault(const Constant('SHLOKA_STUDY'))();
  TextColumn get authenticityTier =>
      text().withDefault(const Constant('CANONICAL_SHASTRIC'))();
  BoolColumn get hasSanskrit => boolean().withDefault(const Constant(true))();
  BoolColumn get hasShlokas => boolean().withDefault(const Constant(true))();
  BoolColumn get hasChapters => boolean().withDefault(const Constant(true))();
  BoolColumn get isLocalized => boolean().withDefault(const Constant(false))();
  TextColumn get regionOrigin =>
      text().withDefault(const Constant('UNIVERSAL'))();
  TextColumn get primaryLanguage =>
      text().withDefault(const Constant('sa'))();
  TextColumn get availableLanguagesJson =>
      text().withDefault(const Constant('["en","hi","ne"]'))();
  TextColumn get enabledLayersJson =>
      text().withDefault(const Constant('{}'))();
  TextColumn get titlesJson => text().withDefault(const Constant('{}'))();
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
/// Hierarchical subdivision within scriptures, stories, and ritual guides.
class Chapters extends Table {
  TextColumn get id => text()(); // e.g. 'gita_ch_1'
  TextColumn get scriptureId => text().references(Scriptures, #id)();
  IntColumn get chapterNumber => integer()();
  TextColumn get titleSanskrit => text()();
  TextColumn get titleEnglish => text()();
  TextColumn get titlesJson => text().withDefault(const Constant('{}'))();
  TextColumn get summary => text().withDefault(const Constant(''))();
  TextColumn get vedanticReflectionJson =>
      text().withDefault(const Constant('{}'))();
  TextColumn get audioAssetUrl => text().nullable()();
  IntColumn get verseCount => integer().withDefault(const Constant(0))();
  BoolColumn get isChapter => boolean().withDefault(const Constant(true))();
  TextColumn get sectionType =>
      text().withDefault(const Constant('CHAPTER'))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get hasVerses => boolean().withDefault(const Constant(true))();
  TextColumn get readingFormat => text().nullable()();
  TextColumn get chapterBodyJson => text().withDefault(const Constant('{}'))();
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

/// 11. Reading Blocks Table (DIRECT_READING Engine)
/// Ordered narrative blocks for Kathas, folk stories, prose Puranas/Itihasa,
/// and saint biographies. Supports pure vernacular prose as well as optional
/// embedded Sanskrit shlokas and optional Vedantic notes.
class ReadingBlocks extends Table {
  TextColumn get id => text()();
  TextColumn get scriptureId => text().references(Scriptures, #id)();
  IntColumn get chapterNumber => integer().withDefault(const Constant(1))();
  IntColumn get blockNumber => integer()();
  TextColumn get blockType => text().withDefault(const Constant('PROSE'))();
  TextColumn get primaryText => text().withDefault(const Constant(''))();
  TextColumn get sanskritText => text().nullable()();
  TextColumn get transliteration => text().nullable()();
  TextColumn get contentTranslationsJson =>
      text().withDefault(const Constant('{}'))();
  TextColumn get vedanticExplanationJson =>
      text().withDefault(const Constant('{}'))();
  TextColumn get audioAssetUrl => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 12. Vidhi Steps Table (RITUAL_VIDHI Engine)
/// Ordered Puja, Vrata, and Samskara ritual steps with localized instructions,
/// optional mantras, and optional symbolic Vedantic meanings.
class VidhiSteps extends Table {
  TextColumn get id => text()();
  TextColumn get scriptureId => text().references(Scriptures, #id)();
  IntColumn get chapterNumber => integer().withDefault(const Constant(1))();
  IntColumn get stepNumber => integer()();
  TextColumn get stepType => text().withDefault(const Constant('PUJA_STEP'))();
  TextColumn get titleTranslationsJson =>
      text().withDefault(const Constant('{}'))();
  TextColumn get instructionTranslationsJson =>
      text().withDefault(const Constant('{}'))();
  TextColumn get mantraSanskrit => text().nullable()();
  TextColumn get mantraTransliteration => text().nullable()();
  TextColumn get vedanticSymbolismJson =>
      text().withDefault(const Constant('{}'))();
  TextColumn get audioAssetUrl => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 13. Unified Library Bookmarks (for ReadingBlocks and VidhiSteps)
class UserLibraryBookmarks extends Table {
  TextColumn get unitId => text()();
  TextColumn get scriptureId => text().references(Scriptures, #id)();
  TextColumn get contentEngine => text()();
  IntColumn get chapterNumber => integer().withDefault(const Constant(1))();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {unitId};
}

/// 14. Unified Library Reading Positions (for ReadingBlocks and VidhiSteps)
class UserLibraryPositions extends Table {
  TextColumn get scriptureId => text().references(Scriptures, #id)();
  TextColumn get contentEngine => text()();
  TextColumn get unitId => text()();
  IntColumn get chapterNumber => integer().withDefault(const Constant(1))();
  RealColumn get scrollOffset => real().withDefault(const Constant(0.0))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {scriptureId};
}

/// 15. AtmaDeepa Cultural & Scriptural Calendar Events
/// Stores India & Nepal festivals, vratas, jayantis, and lunar observances
/// paired with recommended scriptures and early reminder windows.
/// Managed by the owner from AtmaDeepa Scripture Studio and synced via cloud.
class CalendarEvents extends Table {
  TextColumn get id => text()();
  TextColumn get titleEn => text()();
  TextColumn get titleNe => text().withDefault(const Constant(''))();
  TextColumn get titleHi => text().withDefault(const Constant(''))();
  TextColumn get titleSanskrit => text().withDefault(const Constant(''))();
  TextColumn get subtitleEn => text().withDefault(const Constant(''))();
  TextColumn get subtitleNe => text().withDefault(const Constant(''))();
  TextColumn get subtitleHi => text().withDefault(const Constant(''))();
  TextColumn get descriptionEn => text().withDefault(const Constant(''))();
  TextColumn get descriptionNe => text().withDefault(const Constant(''))();
  TextColumn get descriptionHi => text().withDefault(const Constant(''))();

  /// FESTIVAL, VRATA, JAYANTI, EKADASHI, PURNIMA, SANKRANTI, SEASONAL, CULTURAL
  TextColumn get category => text().withDefault(const Constant('FESTIVAL'))();

  /// BOTH (India & Nepal), NEPAL, INDIA, UNIVERSAL
  TextColumn get region => text().withDefault(const Constant('BOTH'))();

  /// LUNAR_TITHI, FIXED_BS, FIXED_AD, EXACT_AD
  TextColumn get dateType =>
      text().withDefault(const Constant('LUNAR_TITHI'))();
  IntColumn get adMonth => integer().nullable()();
  IntColumn get adDay => integer().nullable()();
  IntColumn get bsMonth => integer().nullable()();
  IntColumn get bsDay => integer().nullable()();
  TextColumn get exactStartDate => text().nullable()(); // YYYY-MM-DD
  TextColumn get exactEndDate => text().nullable()(); // YYYY-MM-DD

  /// 0 = every lunar month, 1..12 = Chaitra..Phalguna (Amanta index)
  IntColumn get lunarMonth => integer().nullable()();

  /// SHUKLA, KRISHNA, ANY
  TextColumn get lunarPaksha => text().nullable()();

  /// 1..15 (15 = Purnima in SHUKLA, Amavasya in KRISHNA)
  IntColumn get lunarTithi => integer().nullable()();
  IntColumn get durationDays => integer().withDefault(const Constant(1))();

  /// How many days before the occasion to surface early reminders & suggestions
  IntColumn get earlyReminderDays => integer().withDefault(const Constant(2))();
  TextColumn get earlyReminderEn => text().withDefault(const Constant(''))();
  TextColumn get earlyReminderNe => text().withDefault(const Constant(''))();
  TextColumn get earlyReminderHi => text().withDefault(const Constant(''))();

  /// JSON array of scripture IDs recommended for this occasion
  TextColumn get recommendedScriptureIdsJson =>
      text().withDefault(const Constant('[]'))();

  /// Optional JSON array of verse IDs for direct contemplation
  TextColumn get recommendedVerseIdsJson =>
      text().withDefault(const Constant('[]'))();
  TextColumn get culturalNoteEn => text().withDefault(const Constant(''))();
  TextColumn get culturalNoteNe => text().withDefault(const Constant(''))();
  TextColumn get culturalNoteHi => text().withDefault(const Constant(''))();

  /// Homepage banner callout & notification controls (managed from Studio)
  BoolColumn get showOnHome => boolean().withDefault(const Constant(true))();
  TextColumn get homeHeadlineEn => text().withDefault(const Constant(''))();
  TextColumn get homeHeadlineNe => text().withDefault(const Constant(''))();
  TextColumn get homeHeadlineHi => text().withDefault(const Constant(''))();
  TextColumn get homeCtaEn => text().withDefault(const Constant(''))();
  TextColumn get homeCtaNe => text().withDefault(const Constant(''))();
  TextColumn get homeCtaHi => text().withDefault(const Constant(''))();
  BoolColumn get notifyPhone => boolean().withDefault(const Constant(true))();
  BoolColumn get notifyInApp => boolean().withDefault(const Constant(true))();

  BoolColumn get isMajor => boolean().withDefault(const Constant(false))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// 16. User Personal Calendar Events (1-day or Multi-Day Range)
/// Stored locally in SQLite; never overwritten by Studio catalog syncs.
class UserCalendarEvents extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get notes => text().withDefault(const Constant(''))();

  /// PARAYANA, VRATA, PUJA, SANKALPA, PERSONAL
  TextColumn get eventType => text().withDefault(const Constant('PARAYANA'))();

  /// ISO YYYY-MM-DD start and end dates (equal for single-day event)
  TextColumn get startDate => text()();
  TextColumn get endDate => text()();

  /// Optional linked scripture ID from catalog
  TextColumn get linkedScriptureId => text().nullable()();
  BoolColumn get reminderEnabled =>
      boolean().withDefault(const Constant(true))();
  IntColumn get earlyReminderDays => integer().withDefault(const Constant(1))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}
