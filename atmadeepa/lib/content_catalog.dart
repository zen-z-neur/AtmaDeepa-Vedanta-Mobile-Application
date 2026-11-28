import 'dart:convert';
import 'dart:io' as io;
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'app_localizations.dart';
import 'services/cloud_asset_manager.dart';

typedef Json = Map<String, dynamic>;

String normalizeSearch(String value) {
  var result = value.toLowerCase();
  const replacements = {
    'ā': 'a',
    'ī': 'i',
    'ū': 'u',
    'ṛ': 'r',
    'ṝ': 'r',
    'ḷ': 'l',
    'ṃ': 'm',
    'ṁ': 'm',
    'ṅ': 'n',
    'ñ': 'n',
    'ṭ': 't',
    'ḍ': 'd',
    'ṇ': 'n',
    'ś': 's',
    'ṣ': 's',
    'ḥ': 'h',
  };
  for (final entry in replacements.entries) {
    result = result.replaceAll(entry.key, entry.value);
  }
  const devanagariDigits = {
    '०': '0',
    '१': '1',
    '२': '2',
    '३': '3',
    '४': '4',
    '५': '5',
    '६': '6',
    '७': '7',
    '८': '8',
    '९': '9',
  };
  for (final entry in devanagariDigits.entries) {
    result = result.replaceAll(entry.key, entry.value);
  }
  return result
      .replaceAll(RegExp(r'[\u0300-\u036f\u093c\u200c\u200d]'), '')
      .replaceAll(
        RegExp(r'''[_\-\u2010-\u2015.,;:!?/\\|()[\]{}"'“”‘’।॥]+'''),
        ' ',
      )
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

/// Matches a query across independently authored English, Hindi, Nepali and
/// Sanskrit fields. Every normalized query term must occur, but the terms may
/// live in different fields (for example, "Gita 2.47").
bool matchesSearchQuery(String query, Iterable<Object?> fields) {
  return matchesSearchIndex(query, buildSearchIndex(fields));
}

String buildSearchIndex(Iterable<Object?> fields) =>
    normalizeSearch(fields.whereType<Object>().join(' '));

bool matchesSearchIndex(String query, String normalizedIndex) {
  final normalizedQuery = normalizeSearch(query);
  if (normalizedQuery.isEmpty) return true;
  if (normalizedIndex.contains(normalizedQuery)) return true;
  return normalizedQuery.split(' ').every(normalizedIndex.contains);
}

String _flattenSearchValue(Object? value) {
  if (value == null) return '';
  if (value is Map) {
    return value.entries
        .map((entry) => '${entry.key} ${_flattenSearchValue(entry.value)}')
        .join(' ');
  }
  if (value is Iterable) return value.map(_flattenSearchValue).join(' ');
  return value.toString();
}

enum ScriptureRealm {
  coreVedanta('CORE_VEDANTA', 'Vedanta'),
  sacredHeritage('SACRED_HERITAGE', 'Sacred Heritage');

  const ScriptureRealm(this.code, this.label);
  final String code, label;

  static ScriptureRealm fromCode(String? code, {ScriptureRealm? fallback}) {
    final normalized = (code ?? '').trim().toUpperCase().replaceAll(' ', '_');
    if (normalized == 'CORE_VEDANTA' || normalized == 'VEDANTA') {
      return ScriptureRealm.coreVedanta;
    }
    if (normalized == 'SACRED_HERITAGE' ||
        normalized == 'HERITAGE' ||
        normalized == 'TRADITION') {
      return ScriptureRealm.sacredHeritage;
    }
    return fallback ?? ScriptureRealm.coreVedanta;
  }
}

enum ContentEngine {
  shlokaStudy('SHLOKA_STUDY', 'Shloka Study'),
  directReading('DIRECT_READING', 'Direct Reading'),
  ritualVidhi('RITUAL_VIDHI', 'Pūjā & Vidhi');

  const ContentEngine(this.code, this.label);
  final String code, label;

  static ContentEngine fromCode(String? code) {
    final normalized = (code ?? '').trim().toUpperCase().replaceAll(' ', '_');
    if (normalized == 'DIRECT_READING' ||
        normalized == 'DIRECT' ||
        normalized == 'KATHA' ||
        normalized == 'PROSE') {
      return ContentEngine.directReading;
    }
    if (normalized == 'RITUAL_VIDHI' ||
        normalized == 'VIDHI' ||
        normalized == 'PUJA') {
      return ContentEngine.ritualVidhi;
    }
    return ContentEngine.shlokaStudy;
  }
}

enum AuthenticityTier {
  canonicalShastric('CANONICAL_SHASTRIC', 'Canonical Śāstra'),
  traditionalParampara('TRADITIONAL_PARAMPARA', 'Vrata & Paramparā'),
  folkCultural('FOLK_CULTURAL', 'Folk & Cultural Story'),
  moralWisdom('MORAL_WISDOM', 'Moral & Wisdom Tale');

  const AuthenticityTier(this.code, this.label);
  final String code, label;

  static AuthenticityTier fromCode(String? code) {
    final normalized = (code ?? '').trim().toUpperCase().replaceAll(' ', '_');
    if (normalized == 'TRADITIONAL_PARAMPARA' ||
        normalized == 'PARAMPARA' ||
        normalized == 'VRATA') {
      return AuthenticityTier.traditionalParampara;
    }
    if (normalized == 'FOLK_CULTURAL' ||
        normalized == 'FOLK' ||
        normalized == 'LOK_KATHA') {
      return AuthenticityTier.folkCultural;
    }
    if (normalized == 'MORAL_WISDOM' || normalized == 'MORAL') {
      return AuthenticityTier.moralWisdom;
    }
    return AuthenticityTier.canonicalShastric;
  }
}

enum ScriptureCategory {
  upanishads(
    'UPANISHADS',
    'उपनिषदः',
    'Major Upanishads',
    'Śruti Prasthāna',
    'Revelations of the Self and pure consciousness.',
  ),
  gita(
    'BHAGAVAD_GITA',
    'भगवद्गीता',
    'Bhagavad Gita',
    'Smṛti Prasthāna',
    'Krishna and Arjuna’s dialogue on action, devotion and Self-knowledge.',
  ),
  sutras(
    'BRAHMA_SUTRAS',
    'ब्रह्मसूत्राणि',
    'Brahma Sutras',
    'Nyāya Prasthāna',
    'Badarayana’s systematic inquiry into the teachings of the Upanishads.',
  ),
  prakarana(
    'PRAKARANA_GRANTHAS',
    'प्रकरणग्रन्थाः',
    'Prakarana Granthas',
    'Foundational manuals',
    'Treatises introducing discrimination, inquiry and the foundations of Vedanta.',
  ),
  vedas(
    'VEDAS',
    'वेदाः',
    'Vedas & Sūktas',
    'Śruti Saṃhitā',
    'Vedic hymns, Śānti Mantras, and foundational Sūktas of Sanātana tradition.',
  ),
  itihasa(
    'ITIHASA',
    'इतिहासः',
    'Itihāsa (Epics)',
    'Epic Heritage',
    'Rāmāyaṇa, Mahābhārata, Bhānubhakta Rāmāyaṇa, and Yoga Vāsiṣṭha.',
  ),
  puranas(
    'PURANAS',
    'पुराणानि',
    'Purāṇas & Māhātmyas',
    'Paurāṇika Tradition',
    'Devī Māhātmya (Durgā Saptaśatī), Bhāgavata, Nepāl Māhātmya, and sacred chronicles.',
  ),
  katha(
    'KATHA',
    'कथाः',
    'Kathā (Sacred & Folk)',
    'Storytelling & Vrata',
    'Swasthani Vrata Kathā, Satyanārāyaṇa, Nepali & Indian legends, and moral tales.',
  ),
  stotras(
    'STOTRAS',
    'स्तोत्राणि',
    'Stotras & Mantras',
    'Devotional Chants',
    'Hanumān Chālīsā, Sahasranāmas, Aṣṭakams, Kavachas, and daily Āratīs.',
  ),
  darshanaYoga(
    'DARSHANA_YOGA',
    'दर्शनं योगश्च',
    'Darśana & Yoga',
    'Contemplative Philosophy',
    'Patañjali Yoga Sūtras, Sāṃkhya, Bhakti Sūtras, and Eastern contemplative wisdom.',
  ),
  agamaPuja(
    'AGAMA_PUJA',
    'आगमः पूजा च',
    'Āgama, Tantra & Pūjā',
    'Sacred Ritual & Practice',
    'Śiva Sūtras, Vijñāna Bhairava, and festival Pūjā Vidhi guides.',
  ),
  nitiDharma(
    'NITI_DHARMA',
    'नीतिः शास्त्रं च',
    'Nīti, Dharma & Śāstras',
    'Ethics & Classical Sciences',
    'Chāṇakya Nīti, Vidura Nīti, Subhāṣitas, Saṃskāras, and classical sciences.',
  );

  const ScriptureCategory(
    this.code,
    this.sanskrit,
    this.title,
    this.stream,
    this.description,
  );
  final String code, sanskrit, title, stream, description;

  bool get isCoreVedanta =>
      this == upanishads || this == gita || this == sutras || this == prakarana;

  ScriptureRealm get defaultRealm => isCoreVedanta
      ? ScriptureRealm.coreVedanta
      : ScriptureRealm.sacredHeritage;

  static ScriptureCategory fromCode(String code, {ScriptureRealm? realmHint}) {
    final normalized = normalizeCategoryCode(code);
    if (normalized == 'UPANISHAD' ||
        normalized == 'UPANISHADS' ||
        normalized == 'SRUTI' ||
        normalized == 'SHRUTI') {
      return ScriptureCategory.upanishads;
    }
    if (normalized == 'BHAGAVAD_GITA' ||
        normalized == 'BHAGAVADGITA' ||
        normalized == 'GITA' ||
        normalized == 'SMIRTI' ||
        normalized == 'SMRITI') {
      return ScriptureCategory.gita;
    }
    if (normalized == 'BRAHMA_SUTRAS' ||
        normalized == 'BRAHMA_SUTRA' ||
        normalized == 'BRAHMASUTRAS' ||
        normalized == 'BRAHMASUTRA' ||
        normalized == 'NYAYA') {
      return ScriptureCategory.sutras;
    }
    if (normalized == 'PRAKARANA_GRANTHAS' ||
        normalized == 'PRAKARANA_GRANTHA' ||
        normalized == 'PRAKARANA') {
      return ScriptureCategory.prakarana;
    }
    if (normalized == 'VEDAS' ||
        normalized == 'VEDA' ||
        normalized == 'SAMHITA' ||
        normalized == 'SUKTA') {
      return ScriptureCategory.vedas;
    }
    if (normalized == 'ITIHASA' ||
        normalized == 'EPICS' ||
        normalized == 'RAMAYANA' ||
        normalized == 'MAHABHARATA') {
      return ScriptureCategory.itihasa;
    }
    if (normalized == 'PURANAS' ||
        normalized == 'PURANA' ||
        normalized == 'PURANAS_VRATA' ||
        normalized == 'PURANA_VRATA' ||
        normalized == 'PURANAS_AND_VRATA' ||
        normalized == 'MAHATMYA' ||
        normalized == 'CHANDI') {
      return ScriptureCategory.puranas;
    }
    if (normalized == 'KATHA' ||
        normalized == 'KATHAS' ||
        normalized == 'VRATA' ||
        normalized == 'VRATA_KATHA' ||
        normalized == 'LOK_KATHA' ||
        normalized == 'STORY' ||
        normalized == 'STORIES') {
      return ScriptureCategory.katha;
    }
    if (normalized == 'STOTRAS' ||
        normalized == 'STOTRA' ||
        normalized == 'CHALISA' ||
        normalized == 'MANTRA' ||
        normalized == 'MANTRAS') {
      return ScriptureCategory.stotras;
    }
    if (normalized == 'DARSHANA_YOGA' ||
        normalized == 'YOGA' ||
        normalized == 'DARSHANA') {
      return ScriptureCategory.darshanaYoga;
    }
    if (normalized == 'AGAMA_PUJA' ||
        normalized == 'AGAMA' ||
        normalized == 'TANTRA' ||
        normalized == 'PUJA' ||
        normalized == 'VIDHI') {
      return ScriptureCategory.agamaPuja;
    }
    if (normalized == 'NITI_DHARMA' ||
        normalized == 'NITI' ||
        normalized == 'DHARMA' ||
        normalized == 'SHASTRA' ||
        normalized == 'SHASTRA_VIDYA') {
      return ScriptureCategory.nitiDharma;
    }
    for (final v in values) {
      if (v.code == normalized) return v;
    }
    if (normalized.isEmpty) {
      return realmHint == ScriptureRealm.sacredHeritage ? katha : prakarana;
    }
    return realmHint == ScriptureRealm.coreVedanta ? prakarana : katha;
  }

  static String normalizeCategoryCode(String? code) =>
      (code ?? '').trim().toUpperCase().replaceAll(RegExp(r'\s+'), '_');

  static bool isBuiltInCodeOrAlias(String? code) {
    final normalized = normalizeCategoryCode(code);
    if (normalized.isEmpty) return false;
    const builtInAliases = {
      'UPANISHAD',
      'UPANISHADS',
      'SRUTI',
      'SHRUTI',
      'BHAGAVAD_GITA',
      'BHAGAVADGITA',
      'GITA',
      'SMIRTI',
      'SMRITI',
      'BRAHMA_SUTRAS',
      'BRAHMA_SUTRA',
      'BRAHMASUTRAS',
      'BRAHMASUTRA',
      'NYAYA',
      'PRAKARANA_GRANTHAS',
      'PRAKARANA_GRANTHA',
      'PRAKARANA',
      'VEDAS',
      'VEDA',
      'SAMHITA',
      'SUKTA',
      'ITIHASA',
      'EPICS',
      'RAMAYANA',
      'MAHABHARATA',
      'PURANAS',
      'PURANA',
      'MAHATMYA',
      'CHANDI',
      'KATHA',
      'KATHAS',
      'VRATA_KATHA',
      'LOK_KATHA',
      'STORY',
      'STORIES',
      'STOTRAS',
      'STOTRA',
      'CHALISA',
      'MANTRA',
      'MANTRAS',
      'DARSHANA_YOGA',
      'YOGA',
      'DARSHANA',
      'AGAMA_PUJA',
      'AGAMA',
      'TANTRA',
      'PUJA',
      'VIDHI',
      'NITI_DHARMA',
      'NITI',
      'DHARMA',
      'SHASTRA',
      'SHASTRA_VIDYA',
    };
    return builtInAliases.contains(normalized) ||
        values.any((v) => v.code == normalized);
  }

  String get coverAssetPath => switch (this) {
    ScriptureCategory.upanishads => 'assets/covers/category_upanishads.jpg',
    ScriptureCategory.gita => 'assets/covers/category_gita.jpg',
    ScriptureCategory.sutras => 'assets/covers/category_sutras.jpg',
    ScriptureCategory.prakarana => 'assets/covers/category_prakarana.jpg',
    ScriptureCategory.vedas => 'assets/covers/category_upanishads.jpg',
    ScriptureCategory.itihasa => 'assets/covers/category_gita.jpg',
    ScriptureCategory.puranas => 'assets/covers/category_gita.jpg',
    ScriptureCategory.katha => 'assets/covers/category_prakarana.jpg',
    ScriptureCategory.stotras => 'assets/covers/category_prakarana.jpg',
    ScriptureCategory.darshanaYoga => 'assets/covers/category_sutras.jpg',
    ScriptureCategory.agamaPuja => 'assets/covers/category_upanishads.jpg',
    ScriptureCategory.nitiDharma => 'assets/covers/category_prakarana.jpg',
  };
}

List<String> _parseStringList(Object? raw, List<String> fallback) {
  if (raw is List) {
    final items = raw
        .map((e) => e?.toString().trim() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
    if (items.isNotEmpty) return items;
  }
  return fallback;
}

Map<String, bool> _parseBoolMap(Object? raw) {
  if (raw is Map) {
    return {
      for (final entry in raw.entries)
        if (entry.value is bool) entry.key.toString(): entry.value as bool,
    };
  }
  return const {};
}

Map<String, String> _parseStringMap(Object? raw) {
  if (raw is Map) {
    return {
      for (final entry in raw.entries)
        if (entry.value is String && (entry.value as String).trim().isNotEmpty)
          entry.key.toString(): (entry.value as String).trim(),
    };
  }
  return const {};
}

Map<String, Map<String, String>> _parseTranslationsMap(Object? raw) {
  if (raw is Map) {
    final result = <String, Map<String, String>>{};
    for (final entry in raw.entries) {
      final parsed = _parseStringMap(entry.value);
      if (parsed.isNotEmpty) {
        result[entry.key.toString()] = parsed;
      }
    }
    if (result.isNotEmpty) return result;
  }
  return const {};
}

class CatalogCategoryInfo {
  CatalogCategoryInfo(Json j)
    : code = ScriptureCategory.normalizeCategoryCode(j['code'] as String?),
      realm = ScriptureRealm.fromCode(
        j['realm'] as String?,
        fallback: ScriptureCategory.fromCode(j['code'] as String? ?? '')
            .defaultRealm,
      ),
      titleEnglish = (j['titleEnglish'] as String? ?? '').trim(),
      titleSanskrit = (j['titleSanskrit'] as String? ?? '').trim(),
      stream = (j['stream'] as String? ?? '').trim(),
      description = (j['description'] as String? ?? '').trim(),
      titles = _parseStringMap(j['titles']),
      sortOrder = (j['sortOrder'] as num? ?? 999).toInt();

  final String code, titleEnglish, titleSanskrit, stream, description;
  final ScriptureRealm realm;
  final Map<String, String> titles;
  final int sortOrder;

  String titleFor(AppLanguage language) {
    final direct = titles[language.code];
    if (direct != null && direct.trim().isNotEmpty) return direct.trim();
    if (language == AppLanguage.english) {
      return titleEnglish.isNotEmpty ? titleEnglish : code;
    }
    if (titleSanskrit.isNotEmpty) return titleSanskrit;
    return titleEnglish.isNotEmpty ? titleEnglish : code;
  }
}

class Scripture {
  factory Scripture(Json j) {
    final rawCat = ScriptureCategory.normalizeCategoryCode(
      j['category'] as String?,
    );
    final explicitRealmRaw = j['realm'] as String?;
    final realmHint =
        explicitRealmRaw != null && explicitRealmRaw.trim().isNotEmpty
        ? ScriptureRealm.fromCode(explicitRealmRaw)
        : null;
    final resolvedCategory = ScriptureCategory.fromCode(
      rawCat,
      realmHint: realmHint,
    );
    final resolvedRealm = ScriptureRealm.fromCode(
      explicitRealmRaw,
      fallback: resolvedCategory.defaultRealm,
    );
    return Scripture._(
      j,
      rawCategoryCode: rawCat.isEmpty ? resolvedCategory.code : rawCat,
      category: resolvedCategory,
      realm: resolvedRealm,
    );
  }

  Scripture._(
    Json j, {
    required this.rawCategoryCode,
    required this.category,
    required this.realm,
  }) : id = j['id'] as String,
       titleEnglish =
           j['titleEnglish'] as String? ?? j['title'] as String? ?? '',
       sanskrit =
           j['titleSanskrit'] as String? ?? j['sanskritTitle'] as String? ?? '',
       contentEngine = ContentEngine.fromCode(j['contentEngine'] as String?),
       authenticityTier = AuthenticityTier.fromCode(
         j['authenticityTier'] as String?,
       ),
       hasSanskrit = j['hasSanskrit'] as bool? ?? true,
       hasShlokas = j['hasShlokas'] as bool? ?? true,
       hasChapters = j['hasChapters'] as bool? ?? true,
       isLocalized = j['isLocalized'] as bool? ?? false,
       regionOrigin = (j['regionOrigin'] as String? ?? 'UNIVERSAL')
           .trim()
           .toUpperCase(),
       primaryLanguage = (j['primaryLanguage'] as String? ?? 'sa')
           .trim()
           .toLowerCase(),
       availableLanguages = _parseStringList(j['availableLanguages'], const [
         'en',
         'hi',
         'ne',
       ]),
       enabledLayers = _parseBoolMap(j['enabledLayers']),
       titles = _parseStringMap(j['titles']),
       translations = _parseTranslationsMap(j['translations']),
       origin = j['vedaOrigin'] as String? ?? '',
       summary = j['summary'] as String? ?? j['description'] as String? ?? '',
       theme = j['centralTheme'] as String? ?? '',
       symbol = j['badgeSymbol'] as String? ?? 'ॐ',
       author = j['authorOrRishi'] as String? ?? j['author'] as String? ?? '',
       totalChapters =
           canonicalCounts[j['id']]?.chapters ??
           (j['totalChapters'] as num?)?.toInt() ??
           1,
       totalVerses =
           canonicalCounts[j['id']]?.verses ??
           (j['totalVerses'] as num?)?.toInt() ??
           0,
       thumbnailUrl =
           j['thumbnailUrl'] as String? ??
           j['thumbnail'] as String? ??
           j['coverAssetPath'] as String? ??
           j['imageUrl'] as String?;
  final String id,
      titleEnglish,
      sanskrit,
      rawCategoryCode,
      origin,
      summary,
      theme,
      symbol,
      author,
      regionOrigin,
      primaryLanguage;
  final String? thumbnailUrl;
  final int totalChapters, totalVerses;
  final ScriptureCategory category;
  final ScriptureRealm realm;
  final ContentEngine contentEngine;
  final AuthenticityTier authenticityTier;
  final bool hasSanskrit, hasShlokas, hasChapters, isLocalized;
  final List<String> availableLanguages;
  final Map<String, bool> enabledLayers;
  final Map<String, String> titles;
  final Map<String, Map<String, String>> translations;

  /// Canonical group code used by library sectioning. Preserves custom
  /// categories (such as `PURANAS_VRATA`) while normalizing standard aliases
  /// (such as `GITA` -> `BHAGAVAD_GITA`).
  String get categoryGroupCode =>
      ScriptureCategory.isBuiltInCodeOrAlias(rawCategoryCode)
      ? category.code
      : rawCategoryCode;

  bool get isCoreVedanta =>
      realm == ScriptureRealm.coreVedanta && category.isCoreVedanta;

  bool get isDirectReading => contentEngine == ContentEngine.directReading;

  bool get isRitualVidhi => contentEngine == ContentEngine.ritualVidhi;

  bool isLayerEnabled(VerseLayer layer) {
    final explicit = enabledLayers[layer.id];
    if (explicit != null) return explicit;
    if (isCoreVedanta) return true;
    if (layer == VerseLayer.original) return hasSanskrit || hasShlokas;
    return true;
  }

  String _translatedField(AppLanguage language, String key, String fallback) {
    final direct = translations[language.code]?[key];
    if (direct != null && direct.trim().isNotEmpty) return direct.trim();
    if (language != AppLanguage.english) {
      return fallback;
    }
    final en = translations['en']?[key];
    if (en != null && en.trim().isNotEmpty) return en.trim();
    return fallback;
  }

  bool hasTranslatedField(AppLanguage language, String key) =>
      (translations[language.code]?[key]?.trim().isNotEmpty ?? false);

  String summaryFor(AppLanguage language) =>
      _translatedField(language, 'summary', summary);

  String themeFor(AppLanguage language) =>
      _translatedField(language, 'centralTheme', theme);

  String authorFor(AppLanguage language) =>
      _translatedField(language, 'authorOrRishi', author);

  String originFor(AppLanguage language) =>
      _translatedField(language, 'vedaOrigin', origin);

  String localizedTitle(AppLanguage language) {
    final direct = titles[language.code];
    if (direct != null && direct.trim().isNotEmpty) return direct.trim();
    if (language == AppLanguage.english) return title;
    final sa = titles['sa'] ?? sanskrit;
    return sa.trim().isNotEmpty ? sa.trim() : title;
  }

  /// Traditional chapter (adhyāya) and verse counts for the well-known texts.
  /// These stay authoritative even when a stale Firestore document or on-device
  /// cache carries missing/incorrect numbers. Texts not listed here (e.g. newly
  /// added from the admin panel) use the values supplied by their record.
  static const Map<String, ({int chapters, int verses})> canonicalCounts = {
    'gita': (chapters: 18, verses: 700),
    'brahma_sutras': (chapters: 4, verses: 555),
    'isha': (chapters: 1, verses: 18),
    'kena': (chapters: 4, verses: 34),
    'katha': (chapters: 2, verses: 119),
    'prashna': (chapters: 6, verses: 67),
    'mundaka': (chapters: 3, verses: 64),
    'mandukya': (chapters: 1, verses: 12),
    'taittiriya': (chapters: 3, verses: 31),
    'aitareya': (chapters: 3, verses: 33),
    'chandogya': (chapters: 8, verses: 627),
    'brihadaranyaka': (chapters: 6, verses: 435),
    'shvetashvatara': (chapters: 6, verses: 113),
    'kaivalya': (chapters: 2, verses: 25),
    'vivekachudamani': (chapters: 1, verses: 580),
    'ashtavakra_gita': (chapters: 20, verses: 298),
    'avadhuta_gita': (chapters: 8, verses: 288),
    'atmabodha': (chapters: 1, verses: 68),
    'aparokshanubhuti': (chapters: 1, verses: 144),
    'drik_drishya_viveka': (chapters: 1, verses: 46),
    'tattvabodha': (chapters: 1, verses: 38),
    'nirvana_shatkam': (chapters: 1, verses: 6),
    'bhaja_govindam': (chapters: 1, verses: 31),
  };

  String get effectiveThumbnail {
    if (thumbnailUrl != null && thumbnailUrl!.trim().isNotEmpty) {
      final t = thumbnailUrl!.trim();
      if (t.startsWith('http://') || t.startsWith('https://')) {
        return t;
      }
    }
    return CloudAssetManager.instance.getCloudUrl(coverAssetPath);
  }

  /// Canonical Veda name for Vedic scriptures / Upanishads
  String vedaName({bool sanskrit = false}) {
    final o = origin.toLowerCase();
    if (o.contains('shukla') || o.contains('śukla')) {
      return sanskrit ? 'शुक्ल यजुर्वेद' : 'Śukla Yajurveda';
    } else if (o.contains('krishna') || o.contains('kṛṣṇa')) {
      return sanskrit ? 'कृष्ण यजुर्वेद' : 'Kṛṣṇa Yajurveda';
    } else if (o.contains('sama') || o.contains('sāma')) {
      return sanskrit ? 'सामवेद' : 'Sāmaveda';
    } else if (o.contains('rig') || o.contains('ṛg')) {
      return sanskrit ? 'ऋग्वेद' : 'Ṛgveda';
    } else if (o.contains('atharva')) {
      return sanskrit ? 'अथर्ववेद' : 'Atharvaveda';
    }
    return '';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'titleEnglish': titleEnglish,
    'titleSanskrit': sanskrit,
    'category': category.code,
    'realm': realm.code,
    'contentEngine': contentEngine.code,
    'authenticityTier': authenticityTier.code,
    'hasSanskrit': hasSanskrit,
    'hasShlokas': hasShlokas,
    'hasChapters': hasChapters,
    'isLocalized': isLocalized,
    'regionOrigin': regionOrigin,
    'primaryLanguage': primaryLanguage,
    'availableLanguages': availableLanguages,
    if (enabledLayers.isNotEmpty) 'enabledLayers': enabledLayers,
    if (titles.isNotEmpty) 'titles': titles,
    if (translations.isNotEmpty) 'translations': translations,
    'vedaOrigin': origin,
    'summary': summary,
    'centralTheme': theme,
    'badgeSymbol': symbol,
    'authorOrRishi': author,
    'totalChapters': totalChapters,
    'totalVerses': totalVerses,
    'thumbnailUrl': thumbnailUrl,
    'coverAssetPath': coverAssetPath,
  };

  static const Set<String> knownCoverIds = {
    'aitareya',
    'aparokshanubhuti',
    'ashtavakra_gita',
    'atmabodha',
    'avadhuta_gita',
    'bhaja_govindam',
    'brahma_sutras',
    'brihadaranyaka',
    'chandogya',
    'drik_drishya_viveka',
    'gita',
    'isha',
    'kaivalya',
    'katha',
    'kena',
    'mandukya',
    'mundaka',
    'nirvana_shatkam',
    'prashna',
    'shvetashvatara',
    'taittiriya',
    'tattvabodha',
    'vivekachudamani',
  };

  bool get hasCoverAsset => knownCoverIds.contains(id);

  String get coverAssetPath => 'assets/covers/$id.jpg';

  String get transliteratedTitle => switch (id) {
    'isha' => 'Īśāvāsya Upaniṣad',
    'mandukya' => 'Māṇḍūkya Upaniṣad',
    'katha' => 'Kaṭha Upaniṣad',
    'kena' => 'Kena Upaniṣad',
    'mundaka' => 'Muṇḍaka Upaniṣad',
    'chandogya' => 'Chāndogya Upaniṣad',
    'brihadaranyaka' => 'Bṛhadāraṇyaka Upaniṣad',
    'taittiriya' => 'Taittirīya Upaniṣad',
    'aitareya' => 'Aitareya Upaniṣad',
    'prashna' => 'Praśna Upaniṣad',
    'shvetashvatara' => 'Śvetāśvatara Upaniṣad',
    'kaivalya' => 'Kaivalya Upaniṣad',
    'gita' => 'Bhagavad Gītā',
    'brahma_sutras' => 'Brahma Sūtrāṇi',
    'vivekachudamani' => 'Vivekacūḍāmaṇi',
    'tattvabodha' => 'Tattvabodhaḥ',
    'atmabodha' => 'Ātmabodhaḥ',
    'aparokshanubhuti' => 'Aparokṣānubhūtiḥ',
    'drik_drishya_viveka' => 'Dṛg-Dṛśya-Vivekaḥ',
    'nirvana_shatkam' => 'Nirvāṇa-Ṣaṭkam',
    'bhaja_govindam' => 'Bhaja Govindam',
    'ashtavakra_gita' => 'Aṣṭāvakra Gītā',
    'avadhuta_gita' => 'Avadhūta Gītā',
    _ => titleEnglish,
  };

  String get title => transliteratedTitle;

  static const Map<String, String> _searchAliases = {
    'isha': 'Isha Isa Isavasya Ishavasya ईश ईशा ईशावास्य',
    'mandukya': 'Mandukya Maandukya माण्डूक्य मांडूक्य माण्डुक्य',
    'katha': 'Katha Kathopanishad कठ कठोपनिषद',
    'kena': 'Kena केन केनोपनिषद',
    'mundaka': 'Mundaka Mundak मुण्डक मुंडक',
    'chandogya': 'Chandogya छान्दोग्य छांदोग्य',
    'brihadaranyaka': 'Brihadaranyaka Brhadaranyaka बृहदारण्यक',
    'taittiriya': 'Taittiriya Taitiriya तैत्तिरीय',
    'aitareya': 'Aitareya ऐतरेय',
    'prashna': 'Prashna Prasna प्रश्न',
    'shvetashvatara': 'Shvetashvatara Svetasvatara श्वेताश्वतर',
    'kaivalya': 'Kaivalya कैवल्य',
    'gita': 'Gita Geeta Bhagavad Gita Bhagavad Geeta Bhagwat Gita श्रीमद्भगवद्गीता भगवद्गीता भगवत गीता गीता',
    'brahma_sutras': 'Brahma Sutra Brahma Sutras Vedanta Sutra Vedanta Sutras ब्रह्मसूत्र ब्रह्म सूत्र वेदान्तसूत्र वेदांत सूत्र',
    'vivekachudamani': 'Vivekachudamani Viveka Chudamani विवेकचूडामणि',
    'tattvabodha': 'Tattvabodha Tattva Bodha तत्त्वबोध तत्वबोध',
    'atmabodha': 'Atmabodha Atma Bodha आत्मबोध',
    'aparokshanubhuti': 'Aparokshanubhuti Aparoksha Anubhuti अपरोक्षानुभूति',
    'drik_drishya_viveka': 'Drik Drishya Viveka Drig Drishya Viveka दृग्दृश्यविवेक दृक् दृश्य विवेक',
    'nirvana_shatkam': 'Nirvana Shatkam Nirvana Shatakam Atma Shatkam निर्वाणषट्कम् निर्वाण षट्कम्',
    'bhaja_govindam': 'Bhaja Govindam Bhaj Govindam भज गोविन्दम् भज गोविंदम',
    'ashtavakra_gita':
        'Ashtavakra Gita Ashtavakra Geeta अष्टावक्रगीता अष्टावक्र गीता',
    'avadhuta_gita': 'Avadhuta Gita Avadhoota Geeta अवधूतगीता अवधूत गीता',
  };

  Iterable<Object?> get searchFields => [
    id.replaceAll('_', ' '),
    titleEnglish,
    title,
    sanskrit,
    _flattenSearchValue(titles),
    _flattenSearchValue(translations),
    _searchAliases[id],
    category.title,
    authenticityTier.label,
    regionOrigin,
    summary,
    theme,
    author,
    origin,
  ];

  late final String searchIndex = buildSearchIndex(searchFields);

  bool matchesSearch(String query) => matchesSearchIndex(query, searchIndex);

  String titleFor(AppLanguage language) {
    final direct = titles[language.code];
    if (direct != null && direct.trim().isNotEmpty) return direct.trim();
    if (language == AppLanguage.english) return title;
    return sanskrit.trim().isNotEmpty ? sanskrit : title;
  }

  String get latinMonogram {
    final words = title
        .split(RegExp(r'[^A-Za-zĀĪŪṚṜḶṄÑṬḌṆŚṢḤāīūṛṝḷṅñṭḍṇśṣḥ]+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.isEmpty) return 'V';
    if (words.length > 1) {
      return '${String.fromCharCode(words.first.runes.first)}${String.fromCharCode(words.last.runes.first)}'
          .toUpperCase();
    }
    return String.fromCharCodes(words.first.runes.take(2)).toUpperCase();
  }
}

/// Registry verifying whether cover art is actually available in the bundle or
/// on disk, allowing missing covers to fall back cleanly to the Vedic placeholder.
class BookCoverRegistry {
  static Set<String>? _availableAssets;
  static bool _isLoading = false;

  /// Loads the set of assets bundled with the app from the asset manifest.
  static Future<void> initialize([AssetBundle? bundle]) async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(
        bundle ?? rootBundle,
      );
      _availableAssets = manifest.listAssets().toSet();
    } catch (_) {
      _availableAssets = <String>{};
    }
  }

  /// Resolves an asset path to whichever extension exists (.jpg or .png).
  static String resolveCoverPath(String path) {
    if (path.isEmpty) return path;
    final cached = CloudAssetManager.instance.getCachedFile(path);
    if (cached != null) return cached.path;
    if (isAssetAvailable(path)) {
      if (_availableAssets != null) {
        if (_availableAssets!.contains(path)) return path;
        final alt = path.endsWith('.jpg') || path.endsWith('.jpeg')
            ? path.replaceAll(RegExp(r'\.jpe?g$', caseSensitive: false), '.png')
            : (path.endsWith('.png')
                  ? path.replaceAll(
                      RegExp(r'\.png$', caseSensitive: false),
                      '.jpg',
                    )
                  : null);
        if (alt != null && _availableAssets!.contains(alt)) return alt;
      }
      if (!kIsWeb) {
        try {
          if (io.File(path).existsSync() ||
              io.File('atmadeepa/$path').existsSync()) {
            return path;
          }
          final alt = path.endsWith('.jpg') || path.endsWith('.jpeg')
              ? path.replaceAll(
                  RegExp(r'\.jpe?g$', caseSensitive: false),
                  '.png',
                )
              : (path.endsWith('.png')
                    ? path.replaceAll(
                        RegExp(r'\.png$', caseSensitive: false),
                        '.jpg',
                      )
                    : null);
          if (alt != null &&
              (io.File(alt).existsSync() ||
                  io.File('atmadeepa/$alt').existsSync())) {
            return alt;
          }
        } catch (_) {}
      }
      return path;
    }
    return path;
  }

  /// Synchronously checks if an asset path exists in the bundle or on disk.
  static bool isAssetAvailable(String path) {
    if (path.isEmpty) return false;
    if (CloudAssetManager.instance.hasCachedFile(path)) return true;
    if (CloudAssetManager.isKnownAsset(path)) return true;
    if (path.startsWith('http://') || path.startsWith('https://')) return true;
    if (_availableAssets != null) {
      if (_availableAssets!.contains(path)) return true;
      final alt = path.endsWith('.jpg') || path.endsWith('.jpeg')
          ? path.replaceAll(RegExp(r'\.jpe?g$', caseSensitive: false), '.png')
          : (path.endsWith('.png')
                ? path.replaceAll(
                    RegExp(r'\.png$', caseSensitive: false),
                    '.jpg',
                  )
                : null);
      if (alt != null && _availableAssets!.contains(alt)) return true;
      return false;
    }
    if (!kIsWeb) {
      try {
        if (io.File(path).existsSync()) return true;
        if (io.File('atmadeepa/$path').existsSync()) return true;
        final alt = path.endsWith('.jpg') || path.endsWith('.jpeg')
            ? path.replaceAll(RegExp(r'\.jpe?g$', caseSensitive: false), '.png')
            : (path.endsWith('.png')
                  ? path.replaceAll(
                      RegExp(r'\.png$', caseSensitive: false),
                      '.jpg',
                    )
                  : null);
        if (alt != null) {
          if (io.File(alt).existsSync()) return true;
          if (io.File('atmadeepa/$alt').existsSync()) return true;
        }
      } catch (_) {}
    }
    if (!_isLoading) {
      _isLoading = true;
      initialize().whenComplete(() => _isLoading = false);
    }
    if (!kIsWeb && io.Platform.environment.containsKey('FLUTTER_TEST')) {
      return false;
    }
    return true;
  }
}

class Passage {
  Passage(Json j)
    : id = j['id'] as String,
      scriptureId = j['scriptureId'] as String,
      chapter = (j['chapterNumber'] as num? ?? 1).toInt(),
      number = (j['verseNumber'] as num? ?? 1).toInt(),
      chapterTitle = j['chapterTitle'] as String? ?? '',
      reference = j['reference'] as String? ?? '',
      original = j['sanskritVerse'] as String? ?? '',
      transliteration = j['transliteration'] as String? ?? '',
      anvaya = j['anvaya'] as String? ?? '',
      meaning = j['asItIsMeaning'] as String? ?? '',
      commentary = j['vedanticExplanation'] as String? ?? '',
      contemplation = j['contemplationQuestion'] as String? ?? '',
      translations = j['translations'] is Map<String, dynamic>
          ? j['translations'] as Map<String, dynamic>
          : Map<String, dynamic>.from(j['translations'] as Map? ?? const {}),
      words = (j['wordBreakdown'] as List? ?? j['words'] as List? ?? const [])
          .map(
            (v) => v is Map<String, dynamic>
                ? v
                : Map<String, dynamic>.from(v as Map),
          )
          .toList(growable: false),
      concepts = List<String>.from(j['keyConcepts'] as List? ?? const []),
      isMahavakya = j['isMahavakya'] == true || j['ismahavakyam'] == true,
      mahavakya = j['mahavakyaText'] as String? ?? '';
  final String id,
      scriptureId,
      chapterTitle,
      reference,
      original,
      transliteration,
      anvaya,
      meaning,
      commentary,
      contemplation,
      mahavakya;
  final Json translations;
  final int chapter, number;
  final List<Json> words;
  final List<String> concepts;
  final bool isMahavakya;
  String get location => '$chapter.$number';

  static Expando<String> _searchIndexCache = Expando<String>('passageSearch');

  static void clearSearchIndexCache() {
    _searchIndexCache = Expando<String>('passageSearch');
  }

  Iterable<Object?> searchFields({Scripture? scripture}) => [
    if (scripture != null) ...scripture.searchFields,
    id.replaceAll('_', ' '),
    location,
    reference,
    'chapter $chapter adhyaya $chapter अध्याय $chapter अध्यायः $chapter',
    'verse $number shloka $number mantra $number श्लोक $number मन्त्र $number मंत्र $number',
    chapterTitle,
    original,
    transliteration,
    anvaya,
    meaning,
    commentary,
    contemplation,
    mahavakya,
    concepts,
    _flattenSearchValue(words),
    _flattenSearchValue(translations),
  ];

  String get searchIndex =>
      _searchIndexCache[this] ??= buildSearchIndex(searchFields());

  bool matchesSearch(String query, {Scripture? scripture}) =>
      matchesSearchIndex(
        query,
        scripture == null
            ? searchIndex
            : '${scripture.searchIndex} $searchIndex',
      );

  bool hasTranslation(String languageCode) =>
      languageCode == 'en' ||
      (translations[languageCode] is Map &&
          (translations[languageCode] as Map).isNotEmpty);

  String meaningFor(String languageCode) =>
      _translated(languageCode, 'meaning', meaning);
  String commentaryFor(String languageCode) =>
      _translated(languageCode, 'commentary', commentary);
  String contemplationFor(String languageCode) =>
      _translated(languageCode, 'contemplation', contemplation);
  String anvayaFor(String languageCode) =>
      _translated(languageCode, 'anvaya', anvaya);

  /// Returns the translation strictly for [languageCode].
  /// Does NOT fall back to English if Hindi or Nepali has no data.
  String meaningStrict(String languageCode) =>
      _strictTranslated(languageCode, 'meaning', meaning);

  String commentaryStrict(String languageCode) =>
      _strictTranslated(languageCode, 'commentary', commentary);

  String contemplationStrict(String languageCode) =>
      _strictTranslated(languageCode, 'contemplation', contemplation);

  String anvayaStrict(String languageCode) =>
      _strictTranslated(languageCode, 'anvaya', anvaya);

  bool hasWordsForLanguage(String languageCode) {
    if (words.isEmpty) return false;
    if (languageCode == 'en') return true;
    final lang = translations[languageCode];
    if (lang is Map && lang['words'] is List) {
      final list = lang['words'] as List;
      return list.any(
        (w) =>
            w is Map &&
            ((w['meaning'] as String?)?.trim().isNotEmpty == true ||
                (w['directMeaning'] as String?)?.trim().isNotEmpty == true),
      );
    }
    return false;
  }

  String wordMeaningStrict(int index, String languageCode) {
    return _strictWordField(index, languageCode, 'directMeaning');
  }

  String wordGrammarStrict(int index, String languageCode) {
    return _strictWordField(index, languageCode, 'grammaticalRole');
  }

  String _strictWordField(int index, String languageCode, String field) {
    if (index < 0) return '';
    final altField = field == 'directMeaning'
        ? 'meaning'
        : (field == 'grammaticalRole' ? 'grammar' : field);

    if (languageCode == 'en') {
      final en = translations['en'];
      if (en is Map && en['words'] is List) {
        final list = en['words'] as List;
        if (index < list.length && list[index] is Map) {
          final val =
              (list[index] as Map)[field] ?? (list[index] as Map)[altField];
          if (val is String && val.trim().isNotEmpty) return val.trim();
        }
      }
      if (index < words.length) {
        final val = words[index][field] ?? words[index][altField];
        return val is String ? val.trim() : '';
      }
      return '';
    }

    final lang = translations[languageCode];
    if (lang is Map && lang['words'] is List) {
      final list = lang['words'] as List;
      if (index < list.length && list[index] is Map) {
        final val =
            (list[index] as Map)[field] ?? (list[index] as Map)[altField];
        if (val is String && val.trim().isNotEmpty) return val.trim();
      }
    }
    return '';
  }

  String _strictTranslated(
    String languageCode,
    String field,
    String englishFallback,
  ) {
    if (languageCode == 'en') {
      final en = translations['en'];
      if (en is Map &&
          en[field] is String &&
          (en[field] as String).trim().isNotEmpty) {
        return (en[field] as String).trim();
      }
      return englishFallback.trim();
    }
    final lang = translations[languageCode];
    if (lang is Map && lang[field] is String) {
      final val = (lang[field] as String).trim();
      if (val.isNotEmpty) return val;
    }
    return '';
  }

  String wordMeaningFor(int index, String languageCode) {
    return _wordFieldFor(index, languageCode, 'directMeaning');
  }

  String wordGrammarFor(int index, String languageCode) {
    return _wordFieldFor(index, languageCode, 'grammaticalRole');
  }

  String _wordFieldFor(int index, String languageCode, String field) {
    if (index < 0) return '';
    final altField = field == 'directMeaning'
        ? 'meaning'
        : (field == 'grammaticalRole' ? 'grammar' : field);

    if (languageCode == 'en') {
      final en = translations['en'];
      if (en is Map && en['words'] is List) {
        final list = en['words'] as List;
        if (index < list.length && list[index] is Map) {
          final val =
              (list[index] as Map)[field] ?? (list[index] as Map)[altField];
          if (val is String && val.trim().isNotEmpty) return val;
        }
      }
      if (index < words.length) {
        final val = words[index][field] ?? words[index][altField];
        return val is String ? val : '';
      }
      return '';
    }

    final language = translations[languageCode];
    if (language is Map) {
      final translatedWords = language['words'];
      if (translatedWords is List && index < translatedWords.length) {
        final word = translatedWords[index];
        if (word is Map) {
          final val = word[field] ?? word[altField];
          if (val is String && val.trim().isNotEmpty) {
            return val;
          }
        }
      }
    }

    if (index < words.length) {
      final val = words[index][field] ?? words[index][altField];
      return val is String ? val : '';
    }
    return '';
  }

  String _translated(String languageCode, String field, String fallback) {
    if (languageCode == 'en') {
      final en = translations['en'];
      if (en is Map &&
          en[field] is String &&
          (en[field] as String).trim().isNotEmpty) {
        return en[field] as String;
      }
      return fallback;
    }
    final language = translations[languageCode];
    if (language is Map && language[field] is String) {
      final value = language[field] as String;
      if (value.trim().isNotEmpty) return value;
    }
    return fallback;
  }

  Passage copyWith({
    Json? translations,
    List<Json>? words,
    String? meaning,
    String? commentary,
    String? contemplation,
    String? anvaya,
    String? original,
    String? transliteration,
    String? mahavakya,
    bool? isMahavakya,
  }) {
    return Passage({
      'id': id,
      'scriptureId': scriptureId,
      'chapterNumber': chapter,
      'verseNumber': number,
      'chapterTitle': chapterTitle,
      'reference': reference,
      'sanskritVerse': original ?? this.original,
      'transliteration': transliteration ?? this.transliteration,
      'anvaya': anvaya ?? this.anvaya,
      'asItIsMeaning': meaning ?? this.meaning,
      'vedanticExplanation': commentary ?? this.commentary,
      'contemplationQuestion': contemplation ?? this.contemplation,
      'translations': translations ?? this.translations,
      'wordBreakdown': words ?? this.words,
      'keyConcepts': concepts,
      'isMahavakya': isMahavakya ?? this.isMahavakya,
      'mahavakyaText': mahavakya ?? this.mahavakya,
    });
  }
}

class ChapterInfo {
  const ChapterInfo(
    this.number,
    this.title,
    this.sanskrit,
    this.summary,
    this.verses, {
    this.titles = const {},
    this.summaries = const {},
    this.vedanticReflection = const {},
    this.audioAssetUrl,
    this.unitCount = 0,
  });
  final int number;
  final String title, sanskrit, summary;
  final List<Passage> verses;
  final Map<String, String> titles;
  final Map<String, String> summaries;
  final Map<String, String> vedanticReflection;
  final String? audioAssetUrl;
  final int unitCount;

  String summaryFor(AppLanguage language) {
    final direct = summaries[language.code];
    if (direct != null && direct.trim().isNotEmpty) return direct.trim();
    if (language == AppLanguage.english) {
      final en = summaries['en'];
      if (en != null && en.trim().isNotEmpty) return en.trim();
    }
    return summary;
  }

  bool hasLocalizedSummary(AppLanguage language) =>
      (summaries[language.code]?.trim().isNotEmpty ?? false);

  String titleFor(AppLanguage language) {
    final direct = titles[language.code];
    if (direct != null && direct.trim().isNotEmpty) return direct.trim();
    if (language == AppLanguage.english) {
      return title.isEmpty ? 'Chapter $number' : title;
    }
    return sanskrit.trim().isNotEmpty
        ? sanskrit
        : (title.isEmpty ? 'Chapter $number' : title);
  }

  String vedanticReflectionFor(String languageCode) {
    final direct = vedanticReflection[languageCode];
    if (direct != null && direct.trim().isNotEmpty) return direct.trim();
    final en = vedanticReflection['en'];
    if (en != null && en.trim().isNotEmpty) return en.trim();
    for (final v in vedanticReflection.values) {
      if (v.trim().isNotEmpty) return v.trim();
    }
    return '';
  }
}

class ReadingBlock {
  ReadingBlock(Json j)
    : id = j['id'] as String,
      scriptureId = j['scriptureId'] as String,
      chapter = (j['chapterNumber'] as num? ?? 1).toInt(),
      number = (j['blockNumber'] as num? ?? 1).toInt(),
      blockType = (j['blockType'] as String? ?? 'PROSE').trim().toUpperCase(),
      primaryText = j['primaryText'] as String? ?? '',
      sanskritText = j['sanskritText'] as String? ?? '',
      transliteration = j['transliteration'] as String? ?? '',
      contentTranslations = _parseStringMap(j['contentTranslations']),
      vedanticExplanation = _parseStringMap(j['vedanticExplanation']),
      audioAssetUrl = j['audioAssetUrl'] as String?,
      sortOrder = (j['sortOrder'] as num? ?? 0).toInt();

  final String id,
      scriptureId,
      blockType,
      primaryText,
      sanskritText,
      transliteration;
  final int chapter, number, sortOrder;
  final Map<String, String> contentTranslations;
  final Map<String, String> vedanticExplanation;
  final String? audioAssetUrl;

  bool get isEmbeddedShloka =>
      blockType == 'EMBEDDED_SHLOKA' || blockType == 'PHALASHRUTI';

  String textFor(String languageCode) {
    final direct = contentTranslations[languageCode];
    if (direct != null && direct.trim().isNotEmpty) return direct.trim();
    if (primaryText.trim().isNotEmpty) return primaryText.trim();
    final en = contentTranslations['en'];
    if (en != null && en.trim().isNotEmpty) return en.trim();
    for (final val in contentTranslations.values) {
      if (val.trim().isNotEmpty) return val.trim();
    }
    return '';
  }

  String vedanticNoteFor(String languageCode) {
    final direct = vedanticExplanation[languageCode];
    if (direct != null && direct.trim().isNotEmpty) return direct.trim();
    final en = vedanticExplanation['en'];
    if (en != null && en.trim().isNotEmpty) return en.trim();
    for (final val in vedanticExplanation.values) {
      if (val.trim().isNotEmpty) return val.trim();
    }
    return '';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'scriptureId': scriptureId,
    'chapterNumber': chapter,
    'blockNumber': number,
    'blockType': blockType,
    'primaryText': primaryText,
    if (sanskritText.isNotEmpty) 'sanskritText': sanskritText,
    if (transliteration.isNotEmpty) 'transliteration': transliteration,
    if (contentTranslations.isNotEmpty)
      'contentTranslations': contentTranslations,
    if (vedanticExplanation.isNotEmpty)
      'vedanticExplanation': vedanticExplanation,
    if (audioAssetUrl != null) 'audioAssetUrl': audioAssetUrl,
    'sortOrder': sortOrder,
  };
}

class VidhiStep {
  VidhiStep(Json j)
    : id = j['id'] as String,
      scriptureId = j['scriptureId'] as String,
      chapter = (j['chapterNumber'] as num? ?? 1).toInt(),
      number = (j['stepNumber'] as num? ?? 1).toInt(),
      stepType = (j['stepType'] as String? ?? 'PUJA_STEP').trim().toUpperCase(),
      titleTranslations = _parseStringMap(j['titleTranslations']),
      instructionTranslations = _parseStringMap(j['instructionTranslations']),
      mantraSanskrit = j['mantraSanskrit'] as String? ?? '',
      mantraTransliteration = j['mantraTransliteration'] as String? ?? '',
      vedanticSymbolism = _parseStringMap(j['vedanticSymbolism']),
      audioAssetUrl = j['audioAssetUrl'] as String?,
      sortOrder = (j['sortOrder'] as num? ?? 0).toInt();

  final String id, scriptureId, stepType, mantraSanskrit, mantraTransliteration;
  final int chapter, number, sortOrder;
  final Map<String, String> titleTranslations;
  final Map<String, String> instructionTranslations;
  final Map<String, String> vedanticSymbolism;
  final String? audioAssetUrl;

  String titleFor(String languageCode) {
    final direct = titleTranslations[languageCode];
    if (direct != null && direct.trim().isNotEmpty) return direct.trim();
    return titleTranslations['en'] ??
        titleTranslations.values.firstOrNull ??
        'Step $number';
  }

  String instructionFor(String languageCode) {
    final direct = instructionTranslations[languageCode];
    if (direct != null && direct.trim().isNotEmpty) return direct.trim();
    return instructionTranslations['en'] ??
        instructionTranslations.values.firstOrNull ??
        '';
  }

  String vedanticSymbolismFor(String languageCode) {
    final direct = vedanticSymbolism[languageCode];
    if (direct != null && direct.trim().isNotEmpty) return direct.trim();
    return vedanticSymbolism['en'] ??
        vedanticSymbolism.values.firstOrNull ??
        '';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'scriptureId': scriptureId,
    'chapterNumber': chapter,
    'stepNumber': number,
    'stepType': stepType,
    if (titleTranslations.isNotEmpty) 'titleTranslations': titleTranslations,
    if (instructionTranslations.isNotEmpty)
      'instructionTranslations': instructionTranslations,
    if (mantraSanskrit.isNotEmpty) 'mantraSanskrit': mantraSanskrit,
    if (mantraTransliteration.isNotEmpty)
      'mantraTransliteration': mantraTransliteration,
    if (vedanticSymbolism.isNotEmpty) 'vedanticSymbolism': vedanticSymbolism,
    if (audioAssetUrl != null) 'audioAssetUrl': audioAssetUrl,
    'sortOrder': sortOrder,
  };
}

extension FaqJsonX on Map<String, dynamic> {
  String faqQuestionFor(AppLanguage language) {
    final langKey = switch (language) {
      AppLanguage.nepali => 'Nepali',
      AppLanguage.hindi => 'Hindi',
      AppLanguage.english => 'English',
    };
    final direct = this['question$langKey'] as String?;
    if (direct != null && direct.trim().isNotEmpty) return direct;

    final code = language.code;
    final translations = this['translations'];
    if (translations is Map) {
      final entry = translations[code];
      if (entry is Map) {
        final q = entry['question'] as String?;
        if (q != null && q.trim().isNotEmpty) return q;
      }
    }

    return (this['questionEnglish'] as String?) ??
        (this['question'] as String?) ??
        '';
  }

  String faqAnswerFor(AppLanguage language) {
    final langKey = switch (language) {
      AppLanguage.nepali => 'Nepali',
      AppLanguage.hindi => 'Hindi',
      AppLanguage.english => 'English',
    };
    final direct = this['quickAnswer$langKey'] as String?;
    if (direct != null && direct.trim().isNotEmpty) return direct;

    final code = language.code;
    final translations = this['translations'];
    if (translations is Map) {
      final entry = translations[code];
      if (entry is Map) {
        final a = entry['answer'] as String?;
        if (a != null && a.trim().isNotEmpty) return a;
      }
    }

    return (this['quickAnswerEnglish'] as String?) ??
        (this['answer'] as String?) ??
        '';
  }
}

abstract interface class ContentCatalog {
  List<Scripture> get scriptures;
  List<CatalogCategoryInfo> get categories;
  List<Passage> get passages;
  List<ReadingBlock> get readingBlocks;
  List<VidhiStep> get vidhiSteps;
  List<Json> get dictionary;
  List<Json> get concepts;
  List<Json> get faqs;
  List<Json> get canon;
  CatalogCategoryInfo? categoryInfo(String code);
  Scripture scripture(String id);
  Passage? findPassage(String id);
  List<Passage> versesFor(String scriptureId);
  List<ReadingBlock> readingBlocksFor(String scriptureId);
  List<ReadingBlock> readingBlocksForChapter(String scriptureId, int chapter);
  List<VidhiStep> vidhiStepsFor(String scriptureId);
  List<VidhiStep> vidhiStepsForChapter(String scriptureId, int chapter);
  List<ChapterInfo> chaptersFor(String scriptureId);
}

class LocalCatalog implements ContentCatalog {
  LocalCatalog.empty()
    : scriptures = [],
      categories = [],
      passages = [],
      readingBlocks = [],
      vidhiSteps = [],
      _chapterMetadata = [],
      dictionary = [],
      concepts = [],
      faqs = [],
      canon = [];

  LocalCatalog.fromJson(Json json) {
    categories = (json['categories'] as List? ?? const [])
        .map(
          (v) => CatalogCategoryInfo(
            v is Map<String, dynamic> ? v : Map<String, dynamic>.from(v as Map),
          ),
        )
        .where((c) => c.code.isNotEmpty)
        .toList();
    for (final c in categories) {
      _categoriesByCode[c.code] = c;
    }
    scriptures = (json['scriptures'] as List)
        .map(
          (v) => Scripture(
            v is Map<String, dynamic> ? v : Map<String, dynamic>.from(v as Map),
          ),
        )
        .toList();
    for (final s in scriptures) {
      _scripturesById[s.id] = s;
    }
    passages = (json['verses'] as List)
        .map(
          (v) => Passage(
            v is Map<String, dynamic> ? v : Map<String, dynamic>.from(v as Map),
          ),
        )
        .toList();
    for (final v in passages) {
      _byId[v.id] = v;
      _byScripture.putIfAbsent(v.scriptureId, () => []).add(v);
    }
    for (final list in _byScripture.values) {
      list.sort(
        (a, b) => a.chapter != b.chapter
            ? a.chapter.compareTo(b.chapter)
            : a.number.compareTo(b.number),
      );
    }
    readingBlocks = (json['reading_blocks'] as List? ?? const [])
        .map(
          (v) => ReadingBlock(
            v is Map<String, dynamic> ? v : Map<String, dynamic>.from(v as Map),
          ),
        )
        .toList();
    for (final b in readingBlocks) {
      _readingBlocksByScripture.putIfAbsent(b.scriptureId, () => []).add(b);
    }
    for (final list in _readingBlocksByScripture.values) {
      list.sort(
        (a, b) => a.chapter != b.chapter
            ? a.chapter.compareTo(b.chapter)
            : a.number.compareTo(b.number),
      );
    }
    vidhiSteps = (json['vidhi_steps'] as List? ?? const [])
        .map(
          (v) => VidhiStep(
            v is Map<String, dynamic> ? v : Map<String, dynamic>.from(v as Map),
          ),
        )
        .toList();
    for (final st in vidhiSteps) {
      _vidhiStepsByScripture.putIfAbsent(st.scriptureId, () => []).add(st);
    }
    for (final list in _vidhiStepsByScripture.values) {
      list.sort(
        (a, b) => a.chapter != b.chapter
            ? a.chapter.compareTo(b.chapter)
            : a.number.compareTo(b.number),
      );
    }
    _chapterMetadata = _records(json, 'chapters');
    dictionary = _records(json, 'dictionary');
    concepts = _records(json, 'concepts');
    faqs = _records(json, 'faqs');
    canon = _records(json, 'canon');
  }

  static Future<LocalCatalog> load() async {
    if (!kIsWeb) {
      final cachedFile =
          CloudAssetManager.instance.getCachedFile(
            CloudAssetManager.scriptureCorpusAssetKey,
          ) ??
          CloudAssetManager.instance.getCachedFile(
            'assets/content/ui_fixture.json',
          );
      if (cachedFile != null) {
        final filePath = cachedFile.path;
        return Isolate.run(() => _loadCatalogFromFile(filePath));
      }
      // On first launch before PreparingSanctuaryScreen downloads App Data,
      // return an empty catalog instead of crashing on a missing bundle asset.
      return LocalCatalog.empty();
    }
    try {
      final source = await rootBundle.loadString(
        'assets/content/ui_fixture.json',
      );
      return _decodeLocalCatalog(source);
    } catch (_) {
      return LocalCatalog.empty();
    }
  }

  static List<Json> _records(Json j, String key) => (j[key] as List? ?? [])
      .map(
        (v) =>
            v is Map<String, dynamic> ? v : Map<String, dynamic>.from(v as Map),
      )
      .toList();

  @override
  late List<Scripture> scriptures;
  @override
  late List<CatalogCategoryInfo> categories;
  @override
  late List<Passage> passages;
  @override
  late List<ReadingBlock> readingBlocks;
  @override
  late List<VidhiStep> vidhiSteps;
  @override
  late List<Json> dictionary, concepts, faqs, canon;
  late List<Json> _chapterMetadata;
  final Map<String, CatalogCategoryInfo> _categoriesByCode = {};
  final Map<String, Scripture> _scripturesById = {};
  final Map<String, Passage> _byId = {};
  final Map<String, List<Passage>> _byScripture = {};
  final Map<String, List<ReadingBlock>> _readingBlocksByScripture = {};
  final Map<String, List<VidhiStep>> _vidhiStepsByScripture = {};
  final Map<String, List<ChapterInfo>> _chapters = {};

  void mergeScriptures(List<Scripture> newScriptures) {
    final indexes = <String, int>{
      for (var i = 0; i < scriptures.length; i++) scriptures[i].id: i,
    };
    for (final s in newScriptures) {
      _scripturesById[s.id] = s;
      final idx = indexes[s.id];
      if (idx != null) {
        scriptures[idx] = s;
      } else {
        indexes[s.id] = scriptures.length;
        scriptures.add(s);
      }
    }
  }

  void removeScripturesByIds(Set<String> ids) {
    if (ids.isEmpty) return;
    scriptures.removeWhere((s) => ids.contains(s.id));
    for (final id in ids) {
      _scripturesById.remove(id);
      _byScripture.remove(id);
      _readingBlocksByScripture.remove(id);
      _vidhiStepsByScripture.remove(id);
      _chapters.remove(id);
    }
  }

  void mergePassages(List<Passage> newPassages) {
    final passageIndexes = <String, int>{
      for (var i = 0; i < passages.length; i++) passages[i].id: i,
    };
    final scriptureIndexes = <String, Map<String, int>>{};
    final touchedScriptures = <String>{};
    for (final p in newPassages) {
      final previous = _byId[p.id];
      if (previous != null && previous.scriptureId != p.scriptureId) {
        _byScripture[previous.scriptureId]?.removeWhere(
          (existing) => existing.id == p.id,
        );
        touchedScriptures.add(previous.scriptureId);
        scriptureIndexes.remove(previous.scriptureId);
      }
      _byId[p.id] = p;
      final idx = passageIndexes[p.id];
      if (idx != null) {
        passages[idx] = p;
      } else {
        passageIndexes[p.id] = passages.length;
        passages.add(p);
      }
      final list = _byScripture.putIfAbsent(p.scriptureId, () => []);
      final indexes = scriptureIndexes.putIfAbsent(
        p.scriptureId,
        () => <String, int>{
          for (var i = 0; i < list.length; i++) list[i].id: i,
        },
      );
      final sIdx = indexes[p.id];
      if (sIdx != null) {
        list[sIdx] = p;
      } else {
        indexes[p.id] = list.length;
        list.add(p);
      }
      touchedScriptures.add(p.scriptureId);
    }
    for (final scriptureId in touchedScriptures) {
      final list = _byScripture[scriptureId];
      if (list == null) continue;
      list.sort(
        (a, b) => a.chapter != b.chapter
            ? a.chapter.compareTo(b.chapter)
            : a.number.compareTo(b.number),
      );
    }
    _chapters.clear();
  }

  void mergeChapters(List<Json> newChapters) {
    for (final c in newChapters) {
      final scriptureId = c['scriptureId'] as String?;
      final chapterNumber = (c['chapterNumber'] as num?)?.toInt();
      final idx = _chapterMetadata.indexWhere(
        (m) =>
            m['scriptureId'] == scriptureId &&
            m['chapterNumber'] == chapterNumber,
      );
      if (idx >= 0) {
        _chapterMetadata[idx] = c;
      } else {
        _chapterMetadata.add(c);
      }
    }
    _chapters.clear();
  }

  void mergeReadingBlocks(List<ReadingBlock> newBlocks) {
    final indexes = <String, int>{
      for (var i = 0; i < readingBlocks.length; i++) readingBlocks[i].id: i,
    };
    final touched = <String>{};
    for (final b in newBlocks) {
      final idx = indexes[b.id];
      if (idx != null) {
        readingBlocks[idx] = b;
      } else {
        indexes[b.id] = readingBlocks.length;
        readingBlocks.add(b);
      }
      final list = _readingBlocksByScripture.putIfAbsent(
        b.scriptureId,
        () => [],
      );
      final sIdx = list.indexWhere((existing) => existing.id == b.id);
      if (sIdx >= 0) {
        list[sIdx] = b;
      } else {
        list.add(b);
      }
      touched.add(b.scriptureId);
    }
    for (final scId in touched) {
      _readingBlocksByScripture[scId]?.sort(
        (a, b) => a.chapter != b.chapter
            ? a.chapter.compareTo(b.chapter)
            : a.number.compareTo(b.number),
      );
    }
    _chapters.clear();
  }

  void mergeVidhiSteps(List<VidhiStep> newSteps) {
    final indexes = <String, int>{
      for (var i = 0; i < vidhiSteps.length; i++) vidhiSteps[i].id: i,
    };
    final touched = <String>{};
    for (final st in newSteps) {
      final idx = indexes[st.id];
      if (idx != null) {
        vidhiSteps[idx] = st;
      } else {
        indexes[st.id] = vidhiSteps.length;
        vidhiSteps.add(st);
      }
      final list = _vidhiStepsByScripture.putIfAbsent(st.scriptureId, () => []);
      final sIdx = list.indexWhere((existing) => existing.id == st.id);
      if (sIdx >= 0) {
        list[sIdx] = st;
      } else {
        list.add(st);
      }
      touched.add(st.scriptureId);
    }
    for (final scId in touched) {
      _vidhiStepsByScripture[scId]?.sort(
        (a, b) => a.chapter != b.chapter
            ? a.chapter.compareTo(b.chapter)
            : a.number.compareTo(b.number),
      );
    }
    _chapters.clear();
  }

  void updatePassage(Passage passage) {
    _byId[passage.id] = passage;
    final pIdx = passages.indexWhere((p) => p.id == passage.id);
    if (pIdx >= 0) {
      passages[pIdx] = passage;
    }
    final list = _byScripture[passage.scriptureId];
    if (list != null) {
      final idx = list.indexWhere((p) => p.id == passage.id);
      if (idx >= 0) {
        list[idx] = passage;
      } else {
        list.add(passage);
      }
    }
    _chapters.remove(passage.scriptureId);
  }

  @override
  CatalogCategoryInfo? categoryInfo(String code) =>
      _categoriesByCode[ScriptureCategory.normalizeCategoryCode(code)];
  @override
  Scripture scripture(String id) =>
      _scripturesById[id] ?? scriptures.firstWhere((v) => v.id == id);
  @override
  Passage? findPassage(String id) => _byId[id];
  @override
  List<Passage> versesFor(String scriptureId) =>
      _byScripture[scriptureId] ?? const [];
  @override
  List<ReadingBlock> readingBlocksFor(String scriptureId) =>
      _readingBlocksByScripture[scriptureId] ?? const [];
  @override
  List<ReadingBlock> readingBlocksForChapter(String scriptureId, int chapter) =>
      readingBlocksFor(scriptureId)
          .where((b) => b.chapter == chapter)
          .toList(growable: false);
  @override
  List<VidhiStep> vidhiStepsFor(String scriptureId) =>
      _vidhiStepsByScripture[scriptureId] ?? const [];
  @override
  List<VidhiStep> vidhiStepsForChapter(String scriptureId, int chapter) =>
      vidhiStepsFor(scriptureId)
          .where((s) => s.chapter == chapter)
          .toList(growable: false);
  @override
  List<ChapterInfo> chaptersFor(String scriptureId) => _chapters.putIfAbsent(
    scriptureId,
    () {
      final groupedVerses = <int, List<Passage>>{};
      for (final verse in versesFor(scriptureId)) {
        groupedVerses.putIfAbsent(verse.chapter, () => []).add(verse);
      }
      final blockCounts = <int, int>{};
      for (final b in readingBlocksFor(scriptureId)) {
        blockCounts[b.chapter] = (blockCounts[b.chapter] ?? 0) + 1;
      }
      final stepCounts = <int, int>{};
      for (final s in vidhiStepsFor(scriptureId)) {
        stepCounts[s.chapter] = (stepCounts[s.chapter] ?? 0) + 1;
      }
      final metaByNumber = <int, Json>{};
      for (final m in _chapterMetadata) {
        if (m['scriptureId'] == scriptureId) {
          final chNum = (m['chapterNumber'] as num?)?.toInt();
          if (chNum != null) metaByNumber[chNum] = m;
        }
      }
      final numbers = <int>{
        ...groupedVerses.keys,
        ...blockCounts.keys,
        ...stepCounts.keys,
        ...metaByNumber.keys,
      }.toList()..sort();

      return numbers.map((chNum) {
        final metadata = metaByNumber[chNum];
        final chVerses = groupedVerses[chNum] ?? const <Passage>[];
        final fallbackTitle = chVerses.isNotEmpty
            ? chVerses.first.chapterTitle
            : 'Chapter $chNum';
        final count = chVerses.isNotEmpty
            ? chVerses.length
            : (blockCounts[chNum] ?? stepCounts[chNum] ?? 0);
        return ChapterInfo(
          chNum,
          metadata?['titleEnglish'] as String? ?? fallbackTitle,
          metadata?['titleSanskrit'] as String? ?? '',
          metadata?['summary'] as String? ?? '',
          chVerses,
          titles: _parseStringMap(metadata?['titles']),
          summaries: _parseStringMap(metadata?['summaries']),
          vedanticReflection: _parseStringMap(metadata?['vedanticReflection']),
          audioAssetUrl: metadata?['audioAssetUrl'] as String?,
          unitCount: count,
        );
      }).toList();
    },
  );
}

LocalCatalog _decodeLocalCatalog(String source) =>
    LocalCatalog.fromJson(jsonDecode(source) as Json);

LocalCatalog _loadCatalogFromFile(String filePath) {
  final bytes = io.File(filePath).readAsBytesSync();
  final source = filePath.endsWith('.gz')
      ? utf8.decode(io.gzip.decode(bytes))
      : utf8.decode(bytes);
  return _decodeLocalCatalog(source);
}

enum VerseLayer {
  original('Original Sanskrit Verse', 'मूलसंस्कृतम्', 'original_verse'),
  transliteration('Roman Transliteration', 'लिप्यन्तरणम्', 'transliteration'),
  meaning('Meaning As It Is', 'सरलार्थः', 'meaning'),
  anvaya('Word Order & Translation', 'अन्वयः एवं अनुवादः', 'anvaya'),
  words('Word-by-Word Breakdown', 'पदच्छेदः', 'word_breakdown'),
  commentary(
    'Commentary & Vedantic Purport',
    'भाष्यम् एवं तात्पर्यम्',
    'commentary',
  ),
  contemplation('Nididhyāsana', 'निदिध्यासनम्', 'nididhyasana');

  const VerseLayer(this.title, this.sanskrit, this.id);
  final String title, sanskrit, id;

  String get englishSubtitle => switch (this) {
    VerseLayer.original => 'Source text',
    VerseLayer.transliteration => 'IAST',
    VerseLayer.meaning => 'Translation',
    VerseLayer.anvaya => 'Prose order',
    VerseLayer.words => 'Word study',
    VerseLayer.commentary => 'Explanation',
    VerseLayer.contemplation => 'Reflection',
  };
}
