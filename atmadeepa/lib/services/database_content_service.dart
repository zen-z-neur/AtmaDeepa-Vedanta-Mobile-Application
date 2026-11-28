import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../content_catalog.dart';

/// DatabaseContentService connects the mobile client directly to Cloud Firestore
/// collections ('scriptures', 'chapters', 'verses').
///
/// Features:
/// 1. Dynamic retrieval of live scriptures (e.g. newly added Upanishads).
/// 2. Offline-first local caching of all retrieved records.
/// 3. Language-aware verse fetching (English, Hindi, Nepali).
class DatabaseContentService {
  DatabaseContentService({
    FirebaseFirestore? firestore,
    SharedPreferencesAsync? prefs,
  }) : _db = firestore,
       // ignore: prefer_initializing_formals
       _prefs = prefs;

  final FirebaseFirestore? _db;
  final SharedPreferencesAsync? _prefs;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _scripturesSub;
  Future<void> _cacheWriteQueue = Future<void>.value();
  final Map<String, Passage> _verseRamCache = {};

  FirebaseFirestore? get db {
    if (_db != null) return _db;
    if (Firebase.apps.isNotEmpty) {
      return FirebaseFirestore.instance;
    }
    return null;
  }

  static const String _scripturesCacheKey =
      'atmadeepa_cached_live_scriptures_v1';
  static const String _versesCacheKey = 'atmadeepa_cached_live_verses_v1';
  static const String _chaptersCacheKey = 'atmadeepa_cached_live_chapters_v1';
  static const String _readingBlocksCacheKey =
      'atmadeepa_cached_live_reading_blocks_v1';
  static const String _vidhiStepsCacheKey =
      'atmadeepa_cached_live_vidhi_steps_v1';

  /// Loads cached scriptures, chapters, verses, reading blocks, and vidhi steps
  /// from device storage into the catalog.
  Future<void> restoreCachedContent(LocalCatalog catalog) async {
    final localPrefs = _prefs;
    if (localPrefs == null) return;
    try {
      final rawScriptures = await localPrefs.getString(_scripturesCacheKey);
      if (rawScriptures != null && rawScriptures.isNotEmpty) {
        final scriptures = kIsWeb
            ? _decodeScripturesWorker(rawScriptures)
            : await compute(_decodeScripturesWorker, rawScriptures);
        catalog.mergeScriptures(scriptures);
      }

      final rawChapters = await localPrefs.getString(_chaptersCacheKey);
      if (rawChapters != null && rawChapters.isNotEmpty) {
        final chapters = kIsWeb
            ? _decodeChaptersWorker(rawChapters)
            : await compute(_decodeChaptersWorker, rawChapters);
        catalog.mergeChapters(chapters);
      }

      final rawVerses = await localPrefs.getString(_versesCacheKey);
      if (rawVerses != null && rawVerses.isNotEmpty) {
        final passages = kIsWeb
            ? _decodePassagesWorker(rawVerses)
            : await compute(_decodePassagesWorker, rawVerses);
        catalog.mergePassages(passages);
        for (final p in passages) {
          _verseRamCache[p.id] = p;
        }
      }

      final rawBlocks = await localPrefs.getString(_readingBlocksCacheKey);
      if (rawBlocks != null && rawBlocks.isNotEmpty) {
        final blocks = kIsWeb
            ? _decodeReadingBlocksWorker(rawBlocks)
            : await compute(_decodeReadingBlocksWorker, rawBlocks);
        catalog.mergeReadingBlocks(blocks);
      }

      final rawSteps = await localPrefs.getString(_vidhiStepsCacheKey);
      if (rawSteps != null && rawSteps.isNotEmpty) {
        final steps = kIsWeb
            ? _decodeVidhiStepsWorker(rawSteps)
            : await compute(_decodeVidhiStepsWorker, rawSteps);
        catalog.mergeVidhiSteps(steps);
      }
    } catch (e) {
      debugPrint('Error restoring cached database content: $e');
    }
  }

  /// Fetches all active scriptures directly from Firestore and merges them into catalog.
  Future<List<Scripture>> syncScriptures(
    LocalCatalog catalog, {
    VoidCallback? onUpdated,
  }) async {
    final firestore = db;
    if (firestore == null) return catalog.scriptures;

    try {
      final snap = await firestore
          .collection('scriptures')
          .get(const GetOptions(source: Source.serverAndCache))
          .timeout(const Duration(seconds: 10));

      final docs = snap.docs
          .where((d) => d.data()['isDeleted'] != true)
          .toList();
      if (docs.isEmpty) return catalog.scriptures;

      final List<Map<String, dynamic>> rawList = [];
      final List<Scripture> liveScriptures = [];

      for (final doc in docs) {
        final data = Map<String, dynamic>.from(doc.data());
        data['id'] = doc.id;
        // Strip Firestore Timestamps before JSON encoding
        data.remove('createdAt');
        data.remove('updatedAt');
        rawList.add(data);
        liveScriptures.add(Scripture(data));
      }

      catalog.mergeScriptures(liveScriptures);
      await _prefs?.setString(_scripturesCacheKey, jsonEncode(rawList));
      onUpdated?.call();
      return catalog.scriptures;
    } catch (e) {
      debugPrint('Live scripture sync notice: $e');
      return catalog.scriptures;
    }
  }

  /// Listens to real-time changes in the 'scriptures' collection.
  void watchScriptures(
    LocalCatalog catalog, {
    required VoidCallback onUpdated,
  }) {
    final firestore = db;
    if (firestore == null || _scripturesSub != null) return;

    try {
      _scripturesSub = firestore
          .collection('scriptures')
          .snapshots(includeMetadataChanges: false)
          .listen(
            (snap) async {
              final docs = snap.docs
                  .where((d) => d.data()['isDeleted'] != true)
                  .toList();
              if (docs.isEmpty) return;

              final List<Map<String, dynamic>> rawList = [];
              final List<Scripture> liveScriptures = [];

              for (final doc in docs) {
                final data = Map<String, dynamic>.from(doc.data());
                data['id'] = doc.id;
                data.remove('createdAt');
                data.remove('updatedAt');
                rawList.add(data);
                liveScriptures.add(Scripture(data));
              }

              catalog.mergeScriptures(liveScriptures);
              await _prefs?.setString(_scripturesCacheKey, jsonEncode(rawList));
              onUpdated();
            },
            onError: (e) {
              debugPrint('Real-time scriptures watch error: $e');
            },
          );
    } catch (e) {
      debugPrint('Failed to start scriptures snapshot listener: $e');
    }
  }

  /// Fetches chapters and verses for a specific scripture (e.g. newly added Upanishads).
  Future<void> fetchScripturePassages(
    String scriptureId,
    LocalCatalog catalog, {
    VoidCallback? onUpdated,
    bool offlineOnly = false,
  }) async {
    final firestore = db;
    if (firestore == null) return;

    final getOptions = GetOptions(
      source: offlineOnly ? Source.cache : Source.serverAndCache,
    );
    final chapterTimeout = Duration(seconds: offlineOnly ? 2 : 8);
    final verseTimeout = Duration(seconds: offlineOnly ? 2 : 10);

    try {
      // 1. Fetch Chapters
      final chSnap = await firestore
          .collection('chapters')
          .where('scriptureId', isEqualTo: scriptureId)
          .get(getOptions)
          .timeout(chapterTimeout);

      final chDocs = chSnap.docs
          .where((d) => d.data()['isDeleted'] != true)
          .toList();
      final List<Map<String, dynamic>> chaptersList = [];
      for (final doc in chDocs) {
        final data = Map<String, dynamic>.from(doc.data());
        data['id'] = doc.id;
        data.remove('createdAt');
        data.remove('updatedAt');
        chaptersList.add(data);
      }
      if (chaptersList.isNotEmpty) {
        catalog.mergeChapters(chaptersList);
        _queueLocalCacheUpdate(_chaptersCacheKey, chaptersList, 'id');
      }

      // 2. Fetch Verses
      final vSnap = await firestore
          .collection('verses')
          .where('scriptureId', isEqualTo: scriptureId)
          .get(getOptions)
          .timeout(verseTimeout);

      final vDocs = vSnap.docs
          .where((d) => d.data()['isDeleted'] != true)
          .toList();
      final List<Passage> passagesList = [];
      final List<Map<String, dynamic>> rawVerses = [];
      for (final doc in vDocs) {
        final data = Map<String, dynamic>.from(doc.data());
        data['id'] = doc.id;
        data.remove('createdAt');
        data.remove('updatedAt');
        rawVerses.add(data);
        passagesList.add(Passage(data));
      }
      if (passagesList.isNotEmpty) {
        catalog.mergePassages(passagesList);
        _queueLocalCacheUpdate(_versesCacheKey, rawVerses, 'id');
      }

      // 3. Fetch Direct Reading Blocks (if applicable)
      final rbSnap = await firestore
          .collection('reading_blocks')
          .where('scriptureId', isEqualTo: scriptureId)
          .get(getOptions)
          .timeout(verseTimeout);
      final rbDocs = rbSnap.docs
          .where((d) => d.data()['isDeleted'] != true)
          .toList();
      if (rbDocs.isNotEmpty) {
        final rawBlocks = <Map<String, dynamic>>[];
        final blocksList = <ReadingBlock>[];
        for (final doc in rbDocs) {
          final data = Map<String, dynamic>.from(doc.data());
          data['id'] = doc.id;
          data.remove('createdAt');
          data.remove('updatedAt');
          rawBlocks.add(data);
          blocksList.add(ReadingBlock(data));
        }
        catalog.mergeReadingBlocks(blocksList);
        _queueLocalCacheUpdate(_readingBlocksCacheKey, rawBlocks, 'id');
      }

      // 4. Fetch Ritual Vidhi Steps (if applicable)
      final vsSnap = await firestore
          .collection('vidhi_steps')
          .where('scriptureId', isEqualTo: scriptureId)
          .get(getOptions)
          .timeout(verseTimeout);
      final vsDocs = vsSnap.docs
          .where((d) => d.data()['isDeleted'] != true)
          .toList();
      if (vsDocs.isNotEmpty) {
        final rawSteps = <Map<String, dynamic>>[];
        final stepsList = <VidhiStep>[];
        for (final doc in vsDocs) {
          final data = Map<String, dynamic>.from(doc.data());
          data['id'] = doc.id;
          data.remove('createdAt');
          data.remove('updatedAt');
          rawSteps.add(data);
          stepsList.add(VidhiStep(data));
        }
        catalog.mergeVidhiSteps(stepsList);
        _queueLocalCacheUpdate(_vidhiStepsCacheKey, rawSteps, 'id');
      }

      onUpdated?.call();
    } catch (e) {
      debugPrint('Notice fetching scripture passages for $scriptureId: $e');
    }
  }

  /// Retrieves the latest verse document from Firestore in the selected language.
  /// Merges translations into the Passage object and notifies listeners.
  /// Uses an in-memory RAM cache first for instantaneous 0ms retrieval.
  Future<Passage?> fetchVerseInLanguage(
    String verseId,
    String languageCode,
    LocalCatalog catalog, {
    VoidCallback? onUpdated,
    bool offlineOnly = false,
  }) async {
    // 1. RAM Cache check
    final ramPassage = _verseRamCache[verseId] ?? catalog.findPassage(verseId);
    if (ramPassage != null &&
        ramPassage.meaningStrict(languageCode).isNotEmpty &&
        ramPassage.commentaryStrict(languageCode).isNotEmpty) {
      _verseRamCache[verseId] = ramPassage;
      return ramPassage;
    }

    final firestore = db;
    if (firestore == null) return catalog.findPassage(verseId);

    try {
      final doc = await firestore
          .collection('verses')
          .doc(verseId)
          .get(
            GetOptions(
              source: offlineOnly ? Source.cache : Source.serverAndCache,
            ),
          )
          .timeout(Duration(seconds: offlineOnly ? 2 : 8));

      if (!doc.exists) return catalog.findPassage(verseId);
      final data = Map<String, dynamic>.from(doc.data()!);
      data['id'] = doc.id;
      data.remove('createdAt');
      data.remove('updatedAt');

      final passage = Passage(data);
      _verseRamCache[verseId] = passage;
      catalog.updatePassage(passage);
      onUpdated?.call();
      _queueLocalCacheUpdate(_versesCacheKey, [data], 'id');
      return passage;
    } catch (e) {
      debugPrint('Notice fetching verse $verseId for $languageCode: $e');
      return catalog.findPassage(verseId);
    }
  }

  void _queueLocalCacheUpdate(
    String key,
    List<Map<String, dynamic>> newItems,
    String idField,
  ) {
    _cacheWriteQueue = _cacheWriteQueue
        .then((_) => _appendToLocalCacheList(key, newItems, idField))
        .catchError((Object error) {
          debugPrint('Error queueing cache update for $key: $error');
        });
  }

  Future<void> _appendToLocalCacheList(
    String key,
    List<Map<String, dynamic>> newItems,
    String idField,
  ) async {
    final localPrefs = _prefs;
    if (localPrefs == null) return;
    try {
      final existingRaw = await localPrefs.getString(key);
      final encoded = kIsWeb
          ? _mergeJsonListWorker((
              existingRaw: existingRaw,
              newItems: newItems,
              idField: idField,
            ))
          : await compute(_mergeJsonListWorker, (
              existingRaw: existingRaw,
              newItems: newItems,
              idField: idField,
            ));
      await localPrefs.setString(key, encoded);
    } catch (e) {
      debugPrint('Error updating cache for $key: $e');
    }
  }

  void dispose() {
    _scripturesSub?.cancel();
    _scripturesSub = null;
    _verseRamCache.clear();
  }
}

String _mergeJsonListWorker(
  ({String? existingRaw, List<Map<String, dynamic>> newItems, String idField})
  args,
) {
  final List<dynamic> list =
      args.existingRaw != null && args.existingRaw!.isNotEmpty
      ? jsonDecode(args.existingRaw!) as List<dynamic>
      : [];
  final map = {for (final item in list) (item as Map)[args.idField]: item};
  for (final item in args.newItems) {
    map[item[args.idField]] = item;
  }
  return jsonEncode(map.values.toList());
}

List<Scripture> _decodeScripturesWorker(String raw) {
  final List list = jsonDecode(raw) as List;
  return list
      .map((item) => Scripture(Map<String, dynamic>.from(item as Map)))
      .toList();
}

List<Map<String, dynamic>> _decodeChaptersWorker(String raw) {
  final List list = jsonDecode(raw) as List;
  return list.map((item) => Map<String, dynamic>.from(item as Map)).toList();
}

List<Passage> _decodePassagesWorker(String raw) {
  final List list = jsonDecode(raw) as List;
  return list
      .map((item) => Passage(Map<String, dynamic>.from(item as Map)))
      .toList();
}

List<ReadingBlock> _decodeReadingBlocksWorker(String raw) {
  final List list = jsonDecode(raw) as List;
  return list
      .map((item) => ReadingBlock(Map<String, dynamic>.from(item as Map)))
      .toList();
}

List<VidhiStep> _decodeVidhiStepsWorker(String raw) {
  final List list = jsonDecode(raw) as List;
  return list
      .map((item) => VidhiStep(Map<String, dynamic>.from(item as Map)))
      .toList();
}
