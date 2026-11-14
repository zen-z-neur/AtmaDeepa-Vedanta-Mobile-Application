import 'dart:math';

import '../content_catalog.dart';
import '../database/database.dart';

/// Service managing the curated pool of 365 unique celebrated verse IDs
/// across scriptures, supporting date-specific mapping and weighted random selection.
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

  /// Get the unique verse ID for any date in the year (1 to 365).
  static String getVerseIdForDate(DateTime date) {
    final dayOfYear = date.difference(DateTime(date.year, 1, 1)).inDays + 1;
    final index = (dayOfYear - 1) % pool.length;
    return pool[index];
  }

  /// Returns the selection weight for a given verse ID.
  /// Popular scriptures receive higher weights.
  /// Brihadaranyaka long verses or uncurated verses are suppressed (weight 0).
  static int getWeightForVerseId(String id) {
    if (id.startsWith('brihadaranyaka_')) return 0;
    if (id.startsWith('gita_')) return 10;
    if (id.startsWith('vivekachudamani_') ||
        id.startsWith('bhaja_govindam_') ||
        id.startsWith('nirvana_shatkam_')) {
      return 8;
    }
    if (id.startsWith('isha_') ||
        id.startsWith('katha_') ||
        id.startsWith('mundaka_') ||
        id.startsWith('mandukya_')) {
      return 7;
    }
    if (id.startsWith('atmabodha_') || id.startsWith('ashtavakra_')) {
      return 6;
    }
    if (id.startsWith('kena_') ||
        id.startsWith('shvetashvatara_') ||
        id.startsWith('kaivalya_') ||
        id.startsWith('tattvabodha_') ||
        id.startsWith('aparokshanubhuti_') ||
        id.startsWith('drik_drishya_')) {
      return 3;
    }
    return 1;
  }

  /// Randomly select a verse ID from the pool using weighted random selection
  /// favoring popular scriptures (Bhagavad Gita, Vivekachudamani, Upanishads, etc.).
  static String getRandomVerseId({String? excludeId}) {
    if (pool.length <= 1) return pool.first;

    int totalWeight = 0;
    for (final id in pool) {
      if (id == excludeId) continue;
      totalWeight += getWeightForVerseId(id);
    }

    if (totalWeight <= 0) {
      for (final id in pool) {
        if (id != excludeId) return id;
      }
      return pool.first;
    }

    final target = _random.nextInt(totalWeight);
    var running = 0;
    for (final id in pool) {
      if (id == excludeId) continue;
      final w = getWeightForVerseId(id);
      if (w <= 0) continue;
      running += w;
      if (running > target) {
        return id;
      }
    }
    return pool.first;
  }

  /// Fetch the Passage from ContentCatalog using the unique verse key.
  static Passage getPassageForId(ContentCatalog catalog, String verseId) {
    final match = catalog.findPassage(verseId);
    if (match != null) return match;
    return catalog.passages.first;
  }

  /// Fetch today's date-specific verse from the catalog.
  static Passage getTodaysPassage(ContentCatalog catalog, {DateTime? date}) {
    if (catalog.passages.isEmpty) {
      throw StateError('Catalog has no passages.');
    }
    final id = getVerseIdForDate(date ?? DateTime.now());
    return getPassageForId(catalog, id);
  }

  /// Randomly select and fetch a passage from the 365 pool using weighted randomization.
  static Passage getRandomPassage(ContentCatalog catalog, {String? excludeId}) {
    if (catalog.passages.isEmpty) {
      throw StateError('Catalog has no passages.');
    }
    final id = getRandomVerseId(excludeId: excludeId);
    return getPassageForId(catalog, id);
  }

  /// Fetch directly from Drift/SQLite database using the unique verse key.
  static Future<Verse?> fetchFromDatabase(AppDatabase db, String verseId) {
    return db.getVerseById(verseId);
  }
}
