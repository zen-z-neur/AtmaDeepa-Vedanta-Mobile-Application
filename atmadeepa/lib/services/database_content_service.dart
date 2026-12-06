import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../content_catalog.dart';
import 'cloud_asset_manager.dart';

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
  final Map<String, DateTime> _lastDeltaCheckByScripture = {};
  final Set<String> _missingVerseDocIds = {};
  bool _hasInitialScriptureSnapshot = false;
  String? _lastScripturesPayload;

  static const Duration _deltaSyncCooldown = Duration(minutes: 5);

  FirebaseFirestore? get db {
    if (_db != null) return _db;
    if (Firebase.apps.isNotEmpty) {
      return FirebaseFirestore.instance;
    }
    return null;
  }

  static const String _scripturesCacheKey =
      'atmadeepa_cached_live_scriptures_v1';
  static const String _scripturesLastSyncMsKey =
      'atmadeepa_scriptures_last_sync_ms_v1';
  static const String _deletedScripturesCacheKey =
      'atmadeepa_cached_deleted_scripture_ids_v1';
  static const String _reconciledReleaseVersionKey =
      'atmadeepa_reconciled_release_version_v1';
  static const String _versesCacheKey = 'atmadeepa_cached_live_verses_v1';
  static const String _chaptersCacheKey = 'atmadeepa_cached_live_chapters_v1';
  static const String _readingBlocksCacheKey =
      'atmadeepa_cached_live_reading_blocks_v1';
  static const String _vidhiStepsCacheKey =
      'atmadeepa_cached_live_vidhi_steps_v1';

  Future<Set<String>> _loadDeletedScriptureIds(
    SharedPreferencesAsync localPrefs,
  ) async {
    final raw = await localPrefs.getString(_deletedScripturesCacheKey);
    if (raw == null || raw.isEmpty) return <String>{};
    try {
      return (jsonDecode(raw) as List).whereType<String>().toSet();
    } catch (_) {
      return <String>{};
    }
  }

  Future<void> _updateDeletedScriptureIds(
    SharedPreferencesAsync localPrefs, {
    Set<String> add = const {},
    Set<String> resurrect = const {},
  }) async {
    if (add.isEmpty && resurrect.isEmpty) return;
    final current = await _loadDeletedScriptureIds(localPrefs);
    current.addAll(add);
    current.removeAll(resurrect);
    await localPrefs.setString(
      _deletedScripturesCacheKey,
      jsonEncode(current.toList()..sort()),
    );
  }

  /// Removes deleted or obsolete scriptures from the live SharedPreferences
  /// caches when a new authoritative release edition is loaded or applied.
  Future<void> reconcileWithAuthoritativeCatalog(
    LocalCatalog authoritative, {
    String? releaseVersion,
  }) async {
    final localPrefs = _prefs;
    if (localPrefs == null) return;
    if (releaseVersion != null && releaseVersion.isNotEmpty) {
      final previous = await localPrefs.getString(_reconciledReleaseVersionKey);
      if (previous == releaseVersion) return;
    }

    final activeScriptureIds = authoritative.scriptures
        .map((s) => s.id)
        .toSet();
    await _removeRecordsNotMatchingScriptures(localPrefs, activeScriptureIds);
    await _updateDeletedScriptureIds(localPrefs, resurrect: activeScriptureIds);
    // Preserve or establish incremental baseline so the newly applied release
    // does not force a full re-read on every subsequent startup.
    final existingSyncMs = await localPrefs.getInt(_scripturesLastSyncMsKey);
    if (existingSyncMs == null) {
      await localPrefs.setInt(
        _scripturesLastSyncMsKey,
        DateTime.now().millisecondsSinceEpoch,
      );
    }
    _lastScripturesPayload = null;
    if (releaseVersion != null && releaseVersion.isNotEmpty) {
      await localPrefs.setString(_reconciledReleaseVersionKey, releaseVersion);
    }
  }

  Future<void> _removeRecordsNotMatchingScriptures(
    SharedPreferencesAsync localPrefs,
    Set<String> activeScriptureIds,
  ) async {
    await _pruneCacheList(
      localPrefs,
      _scripturesCacheKey,
      (item) => !activeScriptureIds.contains(item['id']),
    );
    for (final key in [
      _chaptersCacheKey,
      _versesCacheKey,
      _readingBlocksCacheKey,
      _vidhiStepsCacheKey,
    ]) {
      await _pruneCacheList(
        localPrefs,
        key,
        (item) => !activeScriptureIds.contains(item['scriptureId']),
      );
    }
    _verseRamCache.removeWhere(
      (_, p) => !activeScriptureIds.contains(p.scriptureId),
    );
  }

  Future<void> _removeScripturesFromDependentCaches(
    SharedPreferencesAsync localPrefs,
    Set<String> removedIds,
  ) async {
    if (removedIds.isEmpty) return;
    for (final key in [
      _chaptersCacheKey,
      _versesCacheKey,
      _readingBlocksCacheKey,
      _vidhiStepsCacheKey,
    ]) {
      await _pruneCacheList(
        localPrefs,
        key,
        (item) => removedIds.contains(item['scriptureId']),
      );
    }
    for (final id in removedIds) {
      await localPrefs.remove('atmadeepa_sc_sync_ms_$id');
    }
    _verseRamCache.removeWhere((_, p) => removedIds.contains(p.scriptureId));
  }

  Future<void> _pruneCacheList(
    SharedPreferencesAsync localPrefs,
    String key,
    bool Function(Map<String, dynamic> item) shouldRemove,
  ) async {
    Future<void> work() async {
      final raw = await localPrefs.getString(key);
      if (raw == null || raw.isEmpty) return;
      final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
      var removedAny = false;
      final kept = <Map<String, dynamic>>[];
      for (final entry in list) {
        final map = Map<String, dynamic>.from(entry as Map);
        if (shouldRemove(map)) {
          removedAny = true;
        } else {
          kept.add(map);
        }
      }
      if (removedAny) {
        await _writeCacheWithBackup(localPrefs, key, jsonEncode(kept));
      }
    }

    final next = _cacheWriteQueue.then((_) => work());
    _cacheWriteQueue = next.catchError((Object error) {
      debugPrint('Error pruning cache $key: $error');
    });
    return next;
  }

  static String _backupKeyFor(String key) => '${key}_backup_v1';

  Future<void> _writeCacheWithBackup(
    SharedPreferencesAsync localPrefs,
    String key,
    String encoded,
  ) async {
    final existing = await localPrefs.getString(key);
    if (existing == encoded) return;
    if (existing != null && existing.isNotEmpty) {
      await localPrefs.setString(_backupKeyFor(key), existing);
    }
    await localPrefs.setString(key, encoded);
  }

  static Future<T?> _decodeWithBackup<T>(
    SharedPreferencesAsync localPrefs,
    String key,
    String? primaryRaw,
    T Function(String raw) decode,
  ) async {
    Future<T> runDecode(String raw) => (kIsWeb || raw.length < 8192)
        ? Future<T>.value(decode(raw))
        : Isolate.run(() => decode(raw));

    if (primaryRaw != null && primaryRaw.isNotEmpty) {
      try {
        return await runDecode(primaryRaw);
      } catch (e) {
        debugPrint('Primary cache corrupt for $key, trying backup: $e');
      }
    }
    final backupRaw = await localPrefs.getString(_backupKeyFor(key));
    if (backupRaw != null && backupRaw.isNotEmpty) {
      try {
        final decoded = await runDecode(backupRaw);
        unawaited(localPrefs.setString(key, backupRaw).catchError((_) {}));
        debugPrint('Restored $key from previous backup.');
        return decoded;
      } catch (e) {
        debugPrint('Backup cache unavailable for $key: $e');
      }
    }
    return null;
  }

  /// Loads cached scriptures, chapters, verses, reading blocks, and vidhi steps
  /// from device storage into the catalog, falling back to backups if needed.
  Future<void> restoreCachedContent(LocalCatalog catalog) async {
    final localPrefs = _prefs;
    if (localPrefs == null) return;
    try {
      final rawValues = await Future.wait<String?>([
        localPrefs.getString(_scripturesCacheKey),
        localPrefs.getString(_chaptersCacheKey),
        localPrefs.getString(_versesCacheKey),
        localPrefs.getString(_readingBlocksCacheKey),
        localPrefs.getString(_vidhiStepsCacheKey),
        localPrefs.getString(_deletedScripturesCacheKey),
      ]);

      final decoded = await Future.wait<Object?>([
        _decodeWithBackup<List<Scripture>>(
          localPrefs,
          _scripturesCacheKey,
          rawValues[0],
          _decodeScripturesWorker,
        ),
        _decodeWithBackup<List<Map<String, dynamic>>>(
          localPrefs,
          _chaptersCacheKey,
          rawValues[1],
          _decodeChaptersWorker,
        ),
        _decodeWithBackup<List<Passage>>(
          localPrefs,
          _versesCacheKey,
          rawValues[2],
          _decodePassagesWorker,
        ),
        _decodeWithBackup<List<ReadingBlock>>(
          localPrefs,
          _readingBlocksCacheKey,
          rawValues[3],
          _decodeReadingBlocksWorker,
        ),
        _decodeWithBackup<List<VidhiStep>>(
          localPrefs,
          _vidhiStepsCacheKey,
          rawValues[4],
          _decodeVidhiStepsWorker,
        ),
      ]);

      final scriptures = decoded[0] as List<Scripture>?;
      if (scriptures != null && scriptures.isNotEmpty) {
        catalog.mergeScriptures(scriptures);
      }
      final chapters = decoded[1] as List<Map<String, dynamic>>?;
      if (chapters != null && chapters.isNotEmpty) {
        catalog.mergeChapters(chapters);
      }
      final passages = decoded[2] as List<Passage>?;
      if (passages != null && passages.isNotEmpty) {
        catalog.mergePassages(passages);
        for (final p in passages) {
          _verseRamCache[p.id] = p;
        }
      }
      final blocks = decoded[3] as List<ReadingBlock>?;
      if (blocks != null && blocks.isNotEmpty) {
        catalog.mergeReadingBlocks(blocks);
      }
      final steps = decoded[4] as List<VidhiStep>?;
      if (steps != null && steps.isNotEmpty) {
        catalog.mergeVidhiSteps(steps);
      }

      final deletedRaw = rawValues[5];
      if (deletedRaw != null && deletedRaw.isNotEmpty) {
        try {
          final deletedIds = (jsonDecode(deletedRaw) as List)
              .whereType<String>()
              .toSet();
          if (deletedIds.isNotEmpty) {
            catalog.removeScripturesByIds(deletedIds);
          }
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('Error restoring cached database content: $e');
    }
  }

  static String _canonicalScripturesSignature(
    List<Map<String, dynamic>> items,
  ) {
    dynamic normalize(dynamic value) {
      if (value is List) return value.map(normalize).toList();
      if (value is Map) {
        final sortedKeys = value.keys.map((k) => k.toString()).toList()..sort();
        return <String, dynamic>{
          for (final k in sortedKeys) k: normalize(value[k]),
        };
      }
      return value;
    }

    final sortedItems =
        items.map((item) => normalize(item) as Map<String, dynamic>).toList()
          ..sort(
            (a, b) =>
                (a['id'] as String? ?? '').compareTo(b['id'] as String? ?? ''),
          );
    return jsonEncode(sortedItems);
  }

  static String? _canonicalRawSignature(String? rawJson) {
    if (rawJson == null || rawJson.isEmpty) return null;
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! List) return null;
      return _canonicalScripturesSignature(
        decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList(),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<String> _canonicalScripturesSignatureAsync(
    List<Map<String, dynamic>> items,
  ) {
    if (kIsWeb || items.isEmpty) {
      return Future.value(_canonicalScripturesSignature(items));
    }
    return Isolate.run(() => _canonicalScripturesSignature(items));
  }

  static Future<String> _mergeAndCanonicalizeScripturesAsync(
    String cachedRaw,
    Set<String> removedIds,
    List<Map<String, dynamic>> changedList,
  ) => Isolate.run(() {
    final existingList = (jsonDecode(cachedRaw) as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final byId = <String, Map<String, dynamic>>{
      for (final item in existingList)
        if (item['id'] is String && !removedIds.contains(item['id']))
          item['id'] as String: item,
    };
    for (final item in changedList) {
      byId[item['id'] as String] = item;
    }
    return _canonicalScripturesSignature(byId.values.toList());
  });

  static Future<String?> _canonicalRawSignatureAsync(String? rawJson) {
    if (rawJson == null || rawJson.isEmpty || kIsWeb) {
      return Future.value(_canonicalRawSignature(rawJson));
    }
    return Isolate.run(() => _canonicalRawSignature(rawJson));
  }

  /// Fetches only newly updated scriptures (incremental `updatedAt` delta when cached)
  /// or full list on first sync, then merges them into catalog and prunes deletions.
  Future<List<Scripture>> syncScriptures(
    LocalCatalog catalog, {
    VoidCallback? onUpdated,
    void Function(Set<String> removedIds)? onScripturesRemoved,
  }) async {
    final firestore = db;
    if (firestore == null) return catalog.scriptures;

    try {
      final cachedRaw = await _prefs?.getString(_scripturesCacheKey);
      final lastSyncMs = await _prefs?.getInt(_scripturesLastSyncMsKey);
      final hasBaseline =
          cachedRaw != null && cachedRaw.isNotEmpty && lastSyncMs != null;

      Query<Map<String, dynamic>> query = firestore.collection('scriptures');
      if (hasBaseline) {
        query = query.where(
          'updatedAt',
          isGreaterThan: Timestamp.fromMillisecondsSinceEpoch(lastSyncMs),
        );
      }

      final snap = await query
          .get(const GetOptions(source: Source.serverAndCache))
          .timeout(const Duration(seconds: 10));

      if (snap.docs.isEmpty) {
        return catalog.scriptures;
      }

      int maxUpdatedMs = lastSyncMs ?? 0;
      final List<Map<String, dynamic>> changedList = [];
      final List<Scripture> changedScriptures = [];
      final Set<String> deletedIds = {};
      final Set<String> activeSnapshotIds = {};

      for (final doc in snap.docs) {
        final rawData = doc.data();
        final ts = rawData['updatedAt'];
        if (ts is Timestamp) {
          final ms = ts.millisecondsSinceEpoch;
          if (ms > maxUpdatedMs) maxUpdatedMs = ms;
        }
        if (rawData['isDeleted'] == true) {
          deletedIds.add(doc.id);
          continue;
        }
        final data = Map<String, dynamic>.from(rawData);
        data['id'] = doc.id;
        // Strip Firestore Timestamps before JSON encoding
        data.remove('createdAt');
        data.remove('updatedAt');
        activeSnapshotIds.add(doc.id);
        changedList.add(data);
        changedScriptures.add(Scripture(data));
      }

      // On a full collection sync (no incremental baseline), any scripture in
      // catalog absent from activeSnapshotIds was removed from Firestore.
      final Set<String> removedIds = {...deletedIds};
      if (!hasBaseline &&
          (activeSnapshotIds.isNotEmpty || deletedIds.isNotEmpty)) {
        for (final s in catalog.scriptures) {
          if (!activeSnapshotIds.contains(s.id)) {
            removedIds.add(s.id);
          }
        }
      }

      if (changedList.isEmpty && removedIds.isEmpty) {
        if (maxUpdatedMs > (lastSyncMs ?? 0)) {
          await _prefs?.setInt(_scripturesLastSyncMsKey, maxUpdatedMs);
        }
        return catalog.scriptures;
      }

      final hadRemovedInCatalog =
          removedIds.isNotEmpty &&
          catalog.scriptures.any((s) => removedIds.contains(s.id));

      String encodedToWrite;
      var cacheChanged = false;
      final cachedSignature = await _canonicalRawSignatureAsync(cachedRaw);
      if (hasBaseline) {
        final mergedInput = <Map<String, dynamic>>[];
        if (!kIsWeb) {
          encodedToWrite = await _mergeAndCanonicalizeScripturesAsync(
            cachedRaw,
            removedIds,
            changedList,
          );
        } else {
          final existingList = (jsonDecode(cachedRaw) as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
          final byId = <String, Map<String, dynamic>>{
            for (final item in existingList)
              if (item['id'] is String && !removedIds.contains(item['id']))
                item['id'] as String: item,
          };
          for (final item in changedList) {
            byId[item['id'] as String] = item;
          }
          mergedInput.addAll(byId.values);
          encodedToWrite = _canonicalScripturesSignature(mergedInput);
        }
        cacheChanged = encodedToWrite != cachedSignature;
      } else {
        encodedToWrite = await _canonicalScripturesSignatureAsync(changedList);
        cacheChanged = encodedToWrite != cachedSignature;
      }

      if (changedScriptures.isNotEmpty) {
        catalog.mergeScriptures(changedScriptures);
      }
      if (removedIds.isNotEmpty) {
        catalog.removeScripturesByIds(removedIds);
      }

      final prefs = _prefs;
      if (prefs != null) {
        if (cacheChanged) {
          await _writeCacheWithBackup(
            prefs,
            _scripturesCacheKey,
            encodedToWrite,
          );
        }
        if (removedIds.isNotEmpty) {
          await _removeScripturesFromDependentCaches(prefs, removedIds);
        }
        await _updateDeletedScriptureIds(
          prefs,
          add: removedIds,
          resurrect: activeSnapshotIds,
        );
        if (maxUpdatedMs > (lastSyncMs ?? 0)) {
          await prefs.setInt(_scripturesLastSyncMsKey, maxUpdatedMs);
        }
      }
      _lastScripturesPayload = encodedToWrite;
      if (removedIds.isNotEmpty && (hadRemovedInCatalog || cacheChanged)) {
        onScripturesRemoved?.call(removedIds);
      }
      if (cacheChanged || hadRemovedInCatalog) {
        onUpdated?.call();
      }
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
    void Function(Set<String> removedIds)? onScripturesRemoved,
  }) {
    final firestore = db;
    if (firestore == null || _scripturesSub != null) return;

    try {
      _scripturesSub = firestore
          .collection('scriptures')
          .snapshots(includeMetadataChanges: false)
          .listen(
            (snap) async {
              if (_hasInitialScriptureSnapshot && snap.docChanges.isEmpty) {
                return;
              }
              _hasInitialScriptureSnapshot = true;

              if (snap.docs.isEmpty) return;

              final List<Map<String, dynamic>> rawList = [];
              final List<Scripture> liveScriptures = [];
              final Set<String> deletedIds = {};
              final Set<String> activeIds = {};
              var maxUpdatedMs = 0;

              for (final doc in snap.docs) {
                final raw = doc.data();
                final ts = raw['updatedAt'];
                if (ts is Timestamp &&
                    ts.millisecondsSinceEpoch > maxUpdatedMs) {
                  maxUpdatedMs = ts.millisecondsSinceEpoch;
                }
                if (raw['isDeleted'] == true) {
                  deletedIds.add(doc.id);
                  continue;
                }
                final data = Map<String, dynamic>.from(raw);
                data['id'] = doc.id;
                data.remove('createdAt');
                data.remove('updatedAt');
                activeIds.add(doc.id);
                rawList.add(data);
                liveScriptures.add(Scripture(data));
              }

              final removedIds = <String>{...deletedIds};
              if (activeIds.isNotEmpty || deletedIds.isNotEmpty) {
                for (final s in catalog.scriptures) {
                  if (!activeIds.contains(s.id)) {
                    removedIds.add(s.id);
                  }
                }
              }
              final removedFromCatalog =
                  removedIds.isNotEmpty &&
                  catalog.scriptures.any((s) => removedIds.contains(s.id));

              // Fast path: if this initial Firestore snapshot comes from local
              // cache and matches the last persisted sync timestamp & active IDs,
              // skip re-encoding and comparing the entire scriptures catalog.
              final prefs = _prefs;
              if (snap.metadata.isFromCache &&
                  maxUpdatedMs > 0 &&
                  !removedFromCatalog &&
                  prefs != null) {
                final prevMs =
                    await prefs.getInt(_scripturesLastSyncMsKey) ?? 0;
                if (maxUpdatedMs <= prevMs &&
                    activeIds.every(
                      (id) => catalog.scriptures.any((s) => s.id == id),
                    )) {
                  return;
                }
              }

              final encoded = await _canonicalScripturesSignatureAsync(rawList);
              String? cached = _lastScripturesPayload;
              if (cached == null && prefs != null) {
                final rawCached = await prefs.getString(_scripturesCacheKey);
                cached = rawCached == encoded
                    ? rawCached
                    : await _canonicalRawSignatureAsync(rawCached);
              }

              if (encoded == cached && !removedFromCatalog) {
                _lastScripturesPayload = encoded;
                return;
              }

              if (liveScriptures.isNotEmpty) {
                catalog.mergeScriptures(liveScriptures);
              }
              if (removedIds.isNotEmpty) {
                catalog.removeScripturesByIds(removedIds);
              }

              if (prefs != null) {
                if (encoded != cached) {
                  await _writeCacheWithBackup(
                    prefs,
                    _scripturesCacheKey,
                    encoded,
                  );
                }
                if (removedIds.isNotEmpty) {
                  await _removeScripturesFromDependentCaches(prefs, removedIds);
                }
                await _updateDeletedScriptureIds(
                  prefs,
                  add: removedIds,
                  resurrect: activeIds,
                );
                if (maxUpdatedMs > 0) {
                  final prevMs =
                      await prefs.getInt(_scripturesLastSyncMsKey) ?? 0;
                  if (maxUpdatedMs > prevMs) {
                    await prefs.setInt(_scripturesLastSyncMsKey, maxUpdatedMs);
                  }
                }
              }
              _lastScripturesPayload = encoded;
              if (removedIds.isNotEmpty) {
                onScripturesRemoved?.call(removedIds);
              }
              onUpdated();
              unawaited(
                CloudAssetManager.instance.syncAssetsFromManifest(
                  cachedAssetsOnly: true,
                  onAssetsChanged: onUpdated,
                ),
              );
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
  /// Stages all collections before committing so partial failures never corrupt cache.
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
      // 1. Fetch all collections in parallel so loading never stacks timeouts
      final snapshots = await Future.wait([
        firestore
            .collection('chapters')
            .where('scriptureId', isEqualTo: scriptureId)
            .get(getOptions)
            .timeout(chapterTimeout),
        firestore
            .collection('verses')
            .where('scriptureId', isEqualTo: scriptureId)
            .get(getOptions)
            .timeout(verseTimeout),
        firestore
            .collection('reading_blocks')
            .where('scriptureId', isEqualTo: scriptureId)
            .get(getOptions)
            .timeout(verseTimeout),
        firestore
            .collection('vidhi_steps')
            .where('scriptureId', isEqualTo: scriptureId)
            .get(getOptions)
            .timeout(verseTimeout),
      ]);
      final chSnap = snapshots[0];
      final vSnap = snapshots[1];
      final rbSnap = snapshots[2];
      final vsSnap = snapshots[3];

      var maxUpdatedMs = 0;
      void trackMax(QueryDocumentSnapshot<Map<String, dynamic>> d) {
        final ts = d.data()['updatedAt'];
        if (ts is Timestamp && ts.millisecondsSinceEpoch > maxUpdatedMs) {
          maxUpdatedMs = ts.millisecondsSinceEpoch;
        }
      }

      ({List<Map<String, dynamic>> active, Set<String> deletedIds}) extractDocs(
        QuerySnapshot<Map<String, dynamic>> snap,
      ) {
        final out = <Map<String, dynamic>>[];
        final deletedIds = <String>{};
        for (final doc in snap.docs) {
          trackMax(doc);
          if (doc.data()['isDeleted'] == true) {
            deletedIds.add(doc.id);
            continue;
          }
          final data = Map<String, dynamic>.from(doc.data());
          data['id'] = doc.id;
          data.remove('createdAt');
          data.remove('updatedAt');
          out.add(data);
        }
        return (active: out, deletedIds: deletedIds);
      }

      final chRes = extractDocs(chSnap);
      final chaptersList = chRes.active;
      final vRes = extractDocs(vSnap);
      final rawVerses = vRes.active;
      final passagesList = rawVerses.map(Passage.new).toList();
      final rbRes = extractDocs(rbSnap);
      final rawBlocks = rbRes.active;
      final blocksList = rawBlocks.map(ReadingBlock.new).toList();
      final vsRes = extractDocs(vsSnap);
      final rawSteps = vsRes.active;
      final stepsList = rawSteps.map(VidhiStep.new).toList();

      // 2. Update in-memory catalog immediately and notify UI before disk persistence
      if (chRes.deletedIds.isNotEmpty) {
        catalog.removeChaptersByIds(chRes.deletedIds);
        unawaited(_enqueueCacheRemoval(_chaptersCacheKey, chRes.deletedIds));
      }
      if (chaptersList.isNotEmpty) {
        catalog.mergeChapters(chaptersList);
        _queueLocalCacheUpdate(_chaptersCacheKey, chaptersList, 'id');
      }
      if (vRes.deletedIds.isNotEmpty) {
        catalog.removePassagesByIds(vRes.deletedIds);
        _verseRamCache.removeWhere((id, _) => vRes.deletedIds.contains(id));
        unawaited(_enqueueCacheRemoval(_versesCacheKey, vRes.deletedIds));
      }
      if (passagesList.isNotEmpty) {
        catalog.mergePassages(passagesList);
        for (final p in passagesList) {
          _verseRamCache[p.id] = p;
        }
        _queueLocalCacheUpdate(_versesCacheKey, rawVerses, 'id');
      }
      if (rbRes.deletedIds.isNotEmpty) {
        catalog.removeReadingBlocksByIds(rbRes.deletedIds);
        unawaited(
          _enqueueCacheRemoval(_readingBlocksCacheKey, rbRes.deletedIds),
        );
      }
      if (blocksList.isNotEmpty) {
        catalog.mergeReadingBlocks(blocksList);
        _queueLocalCacheUpdate(_readingBlocksCacheKey, rawBlocks, 'id');
      }
      if (vsRes.deletedIds.isNotEmpty) {
        catalog.removeVidhiStepsByIds(vsRes.deletedIds);
        unawaited(_enqueueCacheRemoval(_vidhiStepsCacheKey, vsRes.deletedIds));
      }
      if (stepsList.isNotEmpty) {
        catalog.mergeVidhiSteps(stepsList);
        _queueLocalCacheUpdate(_vidhiStepsCacheKey, rawSteps, 'id');
      }

      onUpdated?.call();
      final recordedMs = maxUpdatedMs > 0
          ? maxUpdatedMs
          : DateTime.now().millisecondsSinceEpoch;
      unawaited(
        _prefs
                ?.setInt('atmadeepa_sc_sync_ms_$scriptureId', recordedMs)
                .catchError((_) {}) ??
            Future<void>.value(),
      );
    } catch (e) {
      debugPrint('Notice fetching scripture passages for $scriptureId: $e');
    }
  }

  /// Background incremental update for a scripture that is already cached locally.
  /// Queries only documents with `updatedAt > lastSyncMs`, avoiding full re-fetches.
  /// Returns true if the check completed cleanly (even with zero updates).
  Future<bool> syncScriptureUpdates(
    String scriptureId,
    LocalCatalog catalog, {
    VoidCallback? onUpdated,
  }) async {
    final firestore = db;
    final prefs = _prefs;
    if (firestore == null || prefs == null) return true;

    final now = DateTime.now();
    final lastCheck = _lastDeltaCheckByScripture[scriptureId];
    if (lastCheck != null && now.difference(lastCheck) < _deltaSyncCooldown) {
      return true;
    }

    final syncKey = 'atmadeepa_sc_sync_ms_$scriptureId';
    final lastMs = await prefs.getInt(syncKey);
    if (lastMs == null) {
      // Establish baseline silently so subsequent opens only pull newer updates.
      await prefs.setInt(syncKey, DateTime.now().millisecondsSinceEpoch);
      return true;
    }

    try {
      final since = Timestamp.fromMillisecondsSinceEpoch(lastMs);
      // Sync chapters, verses, reading_blocks, and vidhi_steps in parallel so
      // mixed-format scriptures (e.g. verse invocations + book body chapters)
      // always stay completely up to date.
      final results = await Future.wait([
        firestore
            .collection('chapters')
            .where('scriptureId', isEqualTo: scriptureId)
            .where('updatedAt', isGreaterThan: since)
            .get(const GetOptions(source: Source.server))
            .timeout(const Duration(seconds: 8)),
        firestore
            .collection('verses')
            .where('scriptureId', isEqualTo: scriptureId)
            .where('updatedAt', isGreaterThan: since)
            .get(const GetOptions(source: Source.server))
            .timeout(const Duration(seconds: 8)),
        firestore
            .collection('reading_blocks')
            .where('scriptureId', isEqualTo: scriptureId)
            .where('updatedAt', isGreaterThan: since)
            .get(const GetOptions(source: Source.server))
            .timeout(const Duration(seconds: 8)),
        firestore
            .collection('vidhi_steps')
            .where('scriptureId', isEqualTo: scriptureId)
            .where('updatedAt', isGreaterThan: since)
            .get(const GetOptions(source: Source.server))
            .timeout(const Duration(seconds: 8)),
      ]);

      final chDocs = results[0].docs;
      final verseDocs = results[1].docs;
      final blockDocs = results[2].docs;
      final stepDocs = results[3].docs;
      if (chDocs.isEmpty &&
          verseDocs.isEmpty &&
          blockDocs.isEmpty &&
          stepDocs.isEmpty) {
        _lastDeltaCheckByScripture[scriptureId] = now;
        return true;
      }

      var maxMs = lastMs;
      void trackTs(Map<String, dynamic> d) {
        final ts = d['updatedAt'];
        if (ts is Timestamp && ts.millisecondsSinceEpoch > maxMs) {
          maxMs = ts.millisecondsSinceEpoch;
        }
      }

      ({List<Map<String, dynamic>> active, Set<String> deletedIds})
      extractDelta(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
        final out = <Map<String, dynamic>>[];
        final deletedIds = <String>{};
        for (final doc in docs) {
          final raw = doc.data();
          trackTs(raw);
          if (raw['isDeleted'] == true) {
            deletedIds.add(doc.id);
            continue;
          }
          final data = Map<String, dynamic>.from(raw)..['id'] = doc.id;
          data.remove('createdAt');
          data.remove('updatedAt');
          out.add(data);
        }
        return (active: out, deletedIds: deletedIds);
      }

      final chDelta = chDocs.isNotEmpty ? extractDelta(chDocs) : null;
      final verseDelta = verseDocs.isNotEmpty ? extractDelta(verseDocs) : null;
      final blockDelta = blockDocs.isNotEmpty ? extractDelta(blockDocs) : null;
      final stepDelta = stepDocs.isNotEmpty ? extractDelta(stepDocs) : null;

      final changedChapters = chDelta?.active ?? const <Map<String, dynamic>>[];
      final rawVerses = verseDelta?.active ?? const <Map<String, dynamic>>[];
      final rawBlocks = blockDelta?.active ?? const <Map<String, dynamic>>[];
      final rawSteps = stepDelta?.active ?? const <Map<String, dynamic>>[];

      var changedAny = false;
      if (chDelta != null && chDelta.deletedIds.isNotEmpty) {
        catalog.removeChaptersByIds(chDelta.deletedIds);
        unawaited(_enqueueCacheRemoval(_chaptersCacheKey, chDelta.deletedIds));
        changedAny = true;
      }
      if (changedChapters.isNotEmpty) {
        catalog.mergeChapters(changedChapters);
        _queueLocalCacheUpdate(_chaptersCacheKey, changedChapters, 'id');
        changedAny = true;
      }

      if (verseDelta != null && verseDelta.deletedIds.isNotEmpty) {
        catalog.removePassagesByIds(verseDelta.deletedIds);
        _verseRamCache.removeWhere(
          (id, _) => verseDelta.deletedIds.contains(id),
        );
        unawaited(_enqueueCacheRemoval(_versesCacheKey, verseDelta.deletedIds));
        changedAny = true;
      }
      if (rawVerses.isNotEmpty) {
        final passages = rawVerses.map(Passage.new).toList();
        catalog.mergePassages(passages);
        for (final p in passages) {
          _verseRamCache[p.id] = p;
        }
        _queueLocalCacheUpdate(_versesCacheKey, rawVerses, 'id');
        changedAny = true;
      }

      if (blockDelta != null && blockDelta.deletedIds.isNotEmpty) {
        catalog.removeReadingBlocksByIds(blockDelta.deletedIds);
        unawaited(
          _enqueueCacheRemoval(_readingBlocksCacheKey, blockDelta.deletedIds),
        );
        changedAny = true;
      }
      if (rawBlocks.isNotEmpty) {
        catalog.mergeReadingBlocks(rawBlocks.map(ReadingBlock.new).toList());
        _queueLocalCacheUpdate(_readingBlocksCacheKey, rawBlocks, 'id');
        changedAny = true;
      }

      if (stepDelta != null && stepDelta.deletedIds.isNotEmpty) {
        catalog.removeVidhiStepsByIds(stepDelta.deletedIds);
        unawaited(
          _enqueueCacheRemoval(_vidhiStepsCacheKey, stepDelta.deletedIds),
        );
        changedAny = true;
      }
      if (rawSteps.isNotEmpty) {
        catalog.mergeVidhiSteps(rawSteps.map(VidhiStep.new).toList());
        _queueLocalCacheUpdate(_vidhiStepsCacheKey, rawSteps, 'id');
        changedAny = true;
      }

      if (changedAny) {
        onUpdated?.call();
      }
      if (maxMs > lastMs) {
        unawaited(prefs.setInt(syncKey, maxMs).catchError((_) {}));
      }
      _lastDeltaCheckByScripture[scriptureId] = now;
      return true;
    } catch (e) {
      debugPrint('Incremental scripture check skipped for $scriptureId: $e');
      return false;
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
    if (firestore == null || _missingVerseDocIds.contains(verseId)) {
      return catalog.findPassage(verseId);
    }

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

      if (!doc.exists) {
        if (!offlineOnly) {
          _missingVerseDocIds.add(verseId);
        }
        return catalog.findPassage(verseId);
      }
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

  Future<void> _enqueueCacheRemoval(String key, Set<String> idsToRemove) {
    final localPrefs = _prefs;
    if (localPrefs == null || idsToRemove.isEmpty) {
      return Future<void>.value();
    }
    return _pruneCacheList(
      localPrefs,
      key,
      (item) => idsToRemove.contains(item['id']),
    );
  }

  Future<void> _enqueueCacheWrite(
    String key,
    List<Map<String, dynamic>> newItems,
    String idField,
  ) {
    final next = _cacheWriteQueue.then(
      (_) => _appendToLocalCacheList(key, newItems, idField),
    );
    _cacheWriteQueue = next.catchError((Object error) {
      debugPrint('Error queueing cache update for $key: $error');
    });
    return next;
  }

  void _queueLocalCacheUpdate(
    String key,
    List<Map<String, dynamic>> newItems,
    String idField,
  ) {
    unawaited(_enqueueCacheWrite(key, newItems, idField));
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
      await _writeCacheWithBackup(localPrefs, key, encoded);
    } catch (e) {
      debugPrint('Error updating cache for $key: $e');
      rethrow;
    }
  }

  void dispose() {
    _scripturesSub?.cancel();
    _scripturesSub = null;
    _hasInitialScriptureSnapshot = false;
    _lastScripturesPayload = null;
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
