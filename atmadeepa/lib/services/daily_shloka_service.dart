import 'dart:math';

import '../content_catalog.dart';
import '../database/database.dart';

/// Scripture-balanced daily and random selections from the available catalog.
/// The legacy ID pool remains for saved references, never as a content filter.
class DailyShlokaService {
  DailyShlokaService._();

  static final Random _random = Random();

  /// Curated pool of exactly 365 unique verse IDs primarily from popular scriptures
  /// (Bhagavad Gita, Vivekachudamani, Bhaja Govindam, Upanishads, etc.)
  /// with concise, metric, inspirational verses for daily sadhana.
  static const List<String> pool = [
    'gita_2_11',
    'vivekachudamani_1_1',
    'bhaja_govindam_1_1',
    'atmabodha_1_1',
    'ashtavakra_1_1',
    'isha_1',
    'katha_1_1',
    'mundaka_1_1',
    'mandukya_1',
    'nirvana_shatkam_1',
    'kena_1_1',
    'shvetashvatara_1_1',
    'kaivalya_1_1',
    'tattvabodha_1_1',
    'aparokshanubhuti_1_1',
    'gita_2_12',
    'vivekachudamani_1_2',
    'bhaja_govindam_1_2',
    'atmabodha_1_2',
    'ashtavakra_1_2',
    'isha_2',
    'katha_1_2',
    'mundaka_1_2',
    'mandukya_2',
    'nirvana_shatkam_2',
    'kena_1_2',
    'shvetashvatara_1_2',
    'kaivalya_1_2',
    'tattvabodha_1_2',
    'aparokshanubhuti_1_2',
    'gita_2_13',
    'vivekachudamani_1_3',
    'bhaja_govindam_1_3',
    'atmabodha_1_3',
    'ashtavakra_1_3',
    'isha_3',
    'katha_1_3',
    'mundaka_1_3',
    'mandukya_3',
    'nirvana_shatkam_3',
    'kena_1_3',
    'shvetashvatara_1_3',
    'kaivalya_1_3',
    'tattvabodha_1_3',
    'aparokshanubhuti_1_3',
    'gita_2_14',
    'vivekachudamani_1_4',
    'bhaja_govindam_1_4',
    'atmabodha_1_4',
    'ashtavakra_1_4',
    'isha_4',
    'katha_1_4',
    'mundaka_1_4',
    'mandukya_4',
    'nirvana_shatkam_4',
    'kena_1_4',
    'shvetashvatara_1_4',
    'kaivalya_1_4',
    'gita_2_16',
    'vivekachudamani_1_5',
    'bhaja_govindam_1_5',
    'atmabodha_1_5',
    'ashtavakra_1_5',
    'isha_5',
    'katha_1_5',
    'mundaka_1_5',
    'mandukya_5',
    'nirvana_shatkam_5',
    'kena_1_5',
    'shvetashvatara_1_5',
    'gita_2_17',
    'vivekachudamani_1_6',
    'bhaja_govindam_1_6',
    'atmabodha_1_6',
    'ashtavakra_gita_1_6',
    'isha_6',
    'katha_1_6',
    'mundaka_1_6',
    'mandukya_6',
    'nirvana_shatkam_6',
    'kena_1_6',
    'shvetashvatara_1_6',
    'gita_2_19',
    'vivekachudamani_1_7',
    'bhaja_govindam_1_7',
    'atmabodha_1_7',
    'ashtavakra_gita_1_7',
    'isha_7',
    'katha_1_7',
    'mundaka_1_7',
    'mandukya_7',
    'kena_1_7',
    'shvetashvatara_1_7',
    'gita_2_20',
    'vivekachudamani_1_8',
    'bhaja_govindam_1_8',
    'atmabodha_1_8',
    'ashtavakra_gita_1_8',
    'isha_8',
    'katha_1_8',
    'mundaka_1_8',
    'mandukya_8',
    'kena_1_8',
    'shvetashvatara_1_8',
    'gita_2_21',
    'vivekachudamani_1_9',
    'bhaja_govindam_1_9',
    'atmabodha_1_9',
    'ashtavakra_gita_1_9',
    'isha_9',
    'katha_1_9',
    'mundaka_1_9',
    'mandukya_9',
    'gita_2_22',
    'vivekachudamani_1_10',
    'bhaja_govindam_1_10',
    'atmabodha_1_10',
    'ashtavakra_gita_1_10',
    'isha_10',
    'katha_1_10',
    'mundaka_2_1',
    'mandukya_10',
    'gita_2_23',
    'vivekachudamani_1_11',
    'bhaja_govindam_1_11',
    'atmabodha_2_1',
    'ashtavakra_1_11',
    'isha_11',
    'katha_1_11',
    'mundaka_2_2',
    'mandukya_11',
    'gita_2_24',
    'vivekachudamani_1_12',
    'bhaja_govindam_1_12',
    'atmabodha_2_2',
    'ashtavakra_gita_1_12',
    'isha_12',
    'katha_1_12',
    'mundaka_2_3',
    'mandukya_12',
    'gita_2_25',
    'vivekachudamani_1_13',
    'bhaja_govindam_1_13',
    'atmabodha_2_3',
    'ashtavakra_gita_1_13',
    'isha_13',
    'katha_1_13',
    'mundaka_2_4',
    'gita_2_27',
    'vivekachudamani_1_14',
    'bhaja_govindam_1_14',
    'atmabodha_2_4',
    'ashtavakra_gita_1_14',
    'isha_14',
    'katha_1_14',
    'mundaka_2_5',
    'gita_2_28',
    'vivekachudamani_1_15',
    'bhaja_govindam_1_15',
    'atmabodha_2_5',
    'ashtavakra_gita_1_15',
    'isha_15',
    'katha_1_15',
    'mundaka_2_6',
    'gita_2_30',
    'vivekachudamani_1_16',
    'bhaja_govindam_2_1',
    'atmabodha_2_6',
    'ashtavakra_gita_1_16',
    'isha_16',
    'katha_1_16',
    'gita_2_31',
    'vivekachudamani_1_17',
    'bhaja_govindam_2_2',
    'atmabodha_1_17',
    'ashtavakra_gita_1_17',
    'katha_1_17',
    'gita_2_38',
    'vivekachudamani_1_18',
    'bhaja_govindam_2_3',
    'atmabodha_1_18',
    'ashtavakra_gita_1_18',
    'katha_1_18',
    'gita_2_40',
    'vivekachudamani_1_19',
    'bhaja_govindam_2_4',
    'atmabodha_1_19',
    'ashtavakra_gita_1_19',
    'katha_1_19',
    'gita_2_41',
    'vivekachudamani_1_20',
    'bhaja_govindam_2_5',
    'atmabodha_1_20',
    'ashtavakra_gita_1_20',
    'katha_1_20',
    'gita_2_47',
    'vivekachudamani_1_21',
    'ashtavakra_2_1',
    'katha_1_21',
    'gita_2_48',
    'vivekachudamani_1_22',
    'ashtavakra_2_2',
    'katha_1_22',
    'gita_2_50',
    'vivekachudamani_1_23',
    'ashtavakra_gita_2_3',
    'katha_1_23',
    'gita_2_51',
    'vivekachudamani_1_24',
    'ashtavakra_gita_2_4',
    'katha_1_24',
    'gita_2_55',
    'vivekachudamani_1_25',
    'ashtavakra_gita_2_5',
    'katha_1_25',
    'gita_2_56',
    'vivekachudamani_1_26',
    'gita_2_57',
    'vivekachudamani_1_27',
    'gita_2_58',
    'vivekachudamani_1_28',
    'gita_2_59',
    'vivekachudamani_1_29',
    'gita_2_60',
    'vivekachudamani_1_30',
    'gita_2_61',
    'vivekachudamani_1_31',
    'gita_2_62',
    'vivekachudamani_1_32',
    'gita_2_63',
    'vivekachudamani_1_33',
    'gita_2_64',
    'vivekachudamani_1_34',
    'gita_2_65',
    'vivekachudamani_1_35',
    'gita_2_66',
    'gita_2_69',
    'gita_2_70',
    'gita_2_71',
    'gita_2_72',
    'gita_3_8',
    'gita_3_9',
    'gita_3_19',
    'gita_3_20',
    'gita_3_21',
    'gita_3_25',
    'gita_3_27',
    'gita_3_28',
    'gita_3_30',
    'gita_3_35',
    'gita_3_37',
    'gita_3_42',
    'gita_3_43',
    'gita_4_7',
    'gita_4_8',
    'gita_4_9',
    'gita_4_10',
    'gita_4_14',
    'gita_4_18',
    'gita_4_19',
    'gita_4_20',
    'gita_4_24',
    'gita_4_34',
    'gita_4_35',
    'gita_4_36',
    'gita_4_37',
    'gita_4_38',
    'gita_4_39',
    'gita_4_41',
    'gita_4_42',
    'gita_5_10',
    'gita_5_11',
    'gita_5_12',
    'gita_5_15',
    'gita_5_16',
    'gita_5_18',
    'gita_5_19',
    'gita_5_20',
    'gita_5_21',
    'gita_5_22',
    'gita_5_23',
    'gita_5_24',
    'gita_5_25',
    'gita_5_26',
    'gita_5_28',
    'gita_5_29',
    'gita_6_5',
    'gita_6_6',
    'gita_6_10',
    'gita_6_11',
    'gita_6_12',
    'gita_6_13',
    'gita_6_14',
    'gita_6_15',
    'gita_6_16',
    'gita_6_17',
    'gita_6_19',
    'gita_6_20',
    'gita_6_22',
    'gita_6_25',
    'gita_6_26',
    'gita_6_27',
    'gita_6_28',
    'gita_6_29',
    'gita_6_30',
    'gita_6_31',
    'gita_6_32',
    'gita_6_34',
    'gita_6_35',
    'gita_6_40',
    'gita_6_44',
    'gita_6_47',
    'gita_7_4',
    'gita_7_5',
    'gita_7_7',
    'gita_7_8',
    'gita_7_9',
    'gita_7_10',
    'gita_7_14',
    'gita_7_16',
    'gita_7_17',
    'gita_7_18',
    'gita_7_19',
    'gita_8_5',
    'gita_8_6',
    'gita_8_7',
    'gita_8_8',
    'gita_8_9',
    'gita_8_12',
    'gita_8_13',
    'gita_8_15',
    'gita_8_16',
    'gita_8_20',
    'gita_8_21',
    'gita_8_22',
    'gita_8_24',
    'gita_8_28',
    'gita_9_2',
    'gita_9_4',
    'gita_9_5',
    'gita_9_10',
    'gita_9_13',
    'gita_9_14',
    'gita_9_17',
    'gita_9_18',
    'gita_9_19',
    'gita_9_22',
    'gita_9_26',
    'gita_9_27',
    'gita_9_29',
    'gita_9_30',
    'gita_9_31',
    'gita_9_32',
    'gita_9_34',
    'gita_10_8',
    'gita_10_9',
    'gita_10_10',
    'gita_10_11',
    'gita_10_12',
    'gita_10_20',
    'gita_10_41',
    'gita_10_42',
    'gita_11_15',
    'gita_11_18',
    'gita_11_32',
  ];

  static int _dayNumber(DateTime date) => DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).difference(DateTime.utc(2026, 1, 1)).inDays;

  static String _legacyScripture(String id) =>
      id.replaceFirst(RegExp(r'(_\d+)+$'), '');

  /// Compatibility for callers without a catalog; balances the legacy books.
  static String getVerseIdForDate(DateTime date) {
    final groups = <String, List<String>>{};
    for (final id in pool) {
      groups.putIfAbsent(_legacyScripture(id), () => []).add(id);
    }
    final books = groups.keys.toList()..sort();
    books.shuffle(Random(20261121));
    final day = _dayNumber(date);
    final verses = groups[books[day % books.length]]!;
    return verses[Random(day).nextInt(verses.length)];
  }

  static int getWeightForVerseId(String id) => 1;

  static String getRandomVerseId({String? excludeId}) {
    final groups = <String, List<String>>{};
    for (final id in pool) {
      if (id != excludeId) {
        groups.putIfAbsent(_legacyScripture(id), () => []).add(id);
      }
    }
    final books = groups.keys.toList();
    final verses = groups[books[_random.nextInt(books.length)]]!;
    return verses[_random.nextInt(verses.length)];
  }

  static final Expando<({int count, Map<String, List<Passage>> groups})>
  _availableCache = Expando<({int count, Map<String, List<Passage>> groups})>(
    'dailyShlokaAvailable',
  );

  static Map<String, List<Passage>> _available(ContentCatalog catalog) {
    final passageCount = catalog.passages.length;
    final cached = _availableCache[catalog];
    if (cached != null && cached.count == passageCount) {
      return cached.groups;
    }
    final coreBooks = catalog.scriptures
        .where((s) => s.isCoreVedanta)
        .map((s) => s.id)
        .toSet();
    final allBooks = catalog.scriptures.map((s) => s.id).toSet();
    final books = coreBooks.isNotEmpty ? coreBooks : allBooks;
    final groups = <String, List<Passage>>{};
    for (final passage in catalog.passages) {
      if (passage.original.trim().isNotEmpty &&
          books.contains(passage.scriptureId)) {
        groups.putIfAbsent(passage.scriptureId, () => []).add(passage);
      }
    }
    if (groups.isEmpty && coreBooks.isNotEmpty) {
      for (final passage in catalog.passages) {
        if (passage.original.trim().isNotEmpty &&
            allBooks.contains(passage.scriptureId)) {
          groups.putIfAbsent(passage.scriptureId, () => []).add(passage);
        }
      }
    }
    if (groups.isEmpty) throw StateError('Catalog has no readable passages.');
    for (final list in groups.values) {
      list.sort((a, b) => a.id.compareTo(b.id));
    }
    _availableCache[catalog] = (count: passageCount, groups: groups);
    return groups;
  }

  static Passage getPassageForId(ContentCatalog catalog, String verseId) =>
      catalog.findPassage(verseId) ?? getTodaysPassage(catalog);

  /// Every available scripture appears once per cycle in a shuffled order.
  /// Selection is stable throughout the local day, including notifications.
  /// Equal book weighting prevents larger books from dominating the home card.
  static Passage getTodaysPassage(ContentCatalog catalog, {DateTime? date}) {
    final groups = _available(catalog);
    final books = groups.keys.toList()..sort();
    books.shuffle(Random(20261121));
    final day = _dayNumber(date ?? DateTime.now());
    final verses = groups[books[day % books.length]]!;
    return verses[Random(day).nextInt(verses.length)];
  }

  /// Pick a scripture first, then a verse. Shuffle changes scripture whenever
  /// another book is available and never silently falls back to the first verse.
  static Passage getRandomPassage(ContentCatalog catalog, {String? excludeId}) {
    final groups = _available(catalog);
    final previousBook = catalog.findPassage(excludeId ?? '')?.scriptureId;
    final books = groups.keys
        .where((id) => groups.length == 1 || id != previousBook)
        .toList();
    final verses = groups[books[_random.nextInt(books.length)]]!;
    final candidates = verses.where((v) => v.id != excludeId).toList();
    return candidates.isEmpty
        ? verses.first
        : candidates[_random.nextInt(candidates.length)];
  }

  /// Fetch directly from Drift/SQLite database using the unique verse key.
  static Future<Verse?> fetchFromDatabase(AppDatabase db, String verseId) {
    return db.getVerseById(verseId);
  }
}
