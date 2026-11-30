import 'dart:async';
import 'dart:convert';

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
  bool _hasInitialScriptureSnapshot = false;
  String? _lastScripturesPayload;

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
    await _removeRecordsNotMatchingScriptures(
      localPrefs,
      activeScriptureIds,
    );
    await _updateDeletedScriptureIds(
      localPrefs,
      resurrect: activeScriptureIds,
    );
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
    if (existing != null && existing.isNotEmpty && existing != encoded) {
      await localPrefs.setString(_backupKeyFor(key), existing);
    }
    await localPrefs.setString(key, encoded);
  }

  Future<void> _restoreCollectionWithBackup<T>(
    SharedPreferencesAsync localPrefs,
    String key,
    T Function(String raw) decode,
    void Function(T decoded) apply,
  ) async {
    final raw = await localPrefs.getString(key);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = decode(raw);
        apply(decoded);
        return;
      } catch (e) {
        debugPrint('Primary cache corrupt for $key, trying backup: $e');
      }
    }
    final backupRaw = await localPrefs.getString(_backupKeyFor(key));
    if (backupRaw != null && backupRaw.isNotEmpty) {
      try {
        final decoded = decode(backupRaw);
        apply(decoded);
        await localPrefs.setString(key, backupRaw);
        debugPrint('Restored $key from previous backup.');
      } catch (e) {
        debugPrint('Backup cache unavailable for $key: $e');
      }
    }
  }

  /// Loads cached scriptures, chapters, verses, reading blocks, and vidhi steps
  /// from device storage into the catalog, falling back to backups if needed.
  Future<void> restoreCachedContent(LocalCatalog catalog) async {
    final localPrefs = _prefs;
    if (localPrefs == null) return;
    try {
      await _restoreCollectionWithBackup<List<Scripture>>(
        localPrefs,
        _scripturesCacheKey,
        _decodeScripturesWorker,
        catalog.mergeScriptures,
      );

      await _restoreCollectionWithBackup<List<Map<String, dynamic>>>(
        localPrefs,
        _chaptersCacheKey,
        _decodeChaptersWorker,
        catalog.mergeChapters,
      );

      await _restoreCollectionWithBackup<List<Passage>>(
        localPrefs,
        _versesCacheKey,
        _decodePassagesWorker,
        (passages) {
          catalog.mergePassages(passages);
          for (final p in passages) {
            _verseRamCache[p.id] = p;
          }
        },
      );

      await _restoreCollectionWithBackup<List<ReadingBlock>>(
        localPrefs,
        _readingBlocksCacheKey,
        _decodeReadingBlocksWorker,
        catalog.mergeReadingBlocks,
      );

      await _restoreCollectionWithBackup<List<VidhiStep>>(
        localPrefs,
        _vidhiStepsCacheKey,
        _decodeVidhiStepsWorker,
        catalog.mergeVidhiSteps,
      );

      final deletedIds = await _loadDeletedScriptureIds(localPrefs);
      if (deletedIds.isNotEmpty) {
        catalog.removeScripturesByIds(deletedIds);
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
            (a, b) => (a['id'] as String? ?? '').compareTo(
              b['id'] as String? ?? '',
            ),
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
      final cachedSignature = _canonicalRawSignature(cachedRaw);
      if (hasBaseline) {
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
        encodedToWrite = _canonicalScripturesSignature(byId.values.toList());
        cacheChanged = encodedToWrite != cachedSignature;
      } else {
        encodedToWrite = _canonicalScripturesSignature(changedList);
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
          await _writeCacheWithBackup(prefs, _scripturesCacheKey, encodedToWrite);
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
                if (ts is Timestamp && ts.millisecondsSinceEpoch > maxUpdatedMs) {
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

              final encoded = _canonicalScripturesSignature(rawList);
              final cached =
                  _lastScripturesPayload ??
                  _canonicalRawSignature(
                    await _prefs?.getString(_scripturesCacheKey),
                  );
              final removedFromCatalog =
                  removedIds.isNotEmpty &&
                  catalog.scriptures.any((s) => removedIds.contains(s.id));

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

              final prefs = _prefs;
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
                  final prevMs = await prefs.getInt(_scripturesLastSyncMsKey) ?? 0;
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
      // 1. Fetch all collections before committing any partial state
      final chSnap = await firestore
          .collection('chapters')
          .where('scriptureId', isEqualTo: scriptureId)
          .get(getOptions)
          .timeout(chapterTimeout);

      final vSnap = await firestore
          .collection('verses')
          .where('scriptureId', isEqualTo: scriptureId)
          .get(getOptions)
          .timeout(verseTimeout);

      final rbSnap = await firestore
          .collection('reading_blocks')
          .where('scriptureId', isEqualTo: scriptureId)
          .get(getOptions)
          .timeout(verseTimeout);

      final vsSnap = await firestore
          .collection('vidhi_steps')
          .where('scriptureId', isEqualTo: scriptureId)
          .get(getOptions)
          .timeout(verseTimeout);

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

      // 2. Persist caches atomically with backups, then update catalog
      if (chRes.deletedIds.isNotEmpty) {
        await _enqueueCacheRemoval(_chaptersCacheKey, chRes.deletedIds);
        catalog.removeChaptersByIds(chRes.deletedIds);
      }
      if (chaptersList.isNotEmpty) {
        await _enqueueCacheWrite(_chaptersCacheKey, chaptersList, 'id');
        catalog.mergeChapters(chaptersList);
      }
      if (vRes.deletedIds.isNotEmpty) {
        await _enqueueCacheRemoval(_versesCacheKey, vRes.deletedIds);
        catalog.removePassagesByIds(vRes.deletedIds);
        _verseRamCache.removeWhere((id, _) => vRes.deletedIds.contains(id));
      }
      if (passagesList.isNotEmpty) {
        await _enqueueCacheWrite(_versesCacheKey, rawVerses, 'id');
        catalog.mergePassages(passagesList);
        for (final p in passagesList) {
          _verseRamCache[p.id] = p;
        }
      }
      if (rbRes.deletedIds.isNotEmpty) {
        await _enqueueCacheRemoval(_readingBlocksCacheKey, rbRes.deletedIds);
        catalog.removeReadingBlocksByIds(rbRes.deletedIds);
      }
      if (blocksList.isNotEmpty) {
        await _enqueueCacheWrite(_readingBlocksCacheKey, rawBlocks, 'id');
        catalog.mergeReadingBlocks(blocksList);
      }
      if (vsRes.deletedIds.isNotEmpty) {
        await _enqueueCacheRemoval(_vidhiStepsCacheKey, vsRes.deletedIds);
        catalog.removeVidhiStepsByIds(vsRes.deletedIds);
      }
      if (stepsList.isNotEmpty) {
        await _enqueueCacheWrite(_vidhiStepsCacheKey, rawSteps, 'id');
        catalog.mergeVidhiSteps(stepsList);
      }

      final recordedMs = maxUpdatedMs > 0
          ? maxUpdatedMs
          : DateTime.now().millisecondsSinceEpoch;
      await _prefs?.setInt('atmadeepa_sc_sync_ms_$scriptureId', recordedMs);
      onUpdated?.call();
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
        return true;
      }

      var maxMs = lastMs;
      void trackTs(Map<String, dynamic> d) {
        final ts = d['updatedAt'];
        if (ts is Timestamp && ts.millisecondsSinceEpoch > maxMs) {
          maxMs = ts.millisecondsSinceEpoch;
        }
      }

      ({List<Map<String, dynamic>> active, Set<String> deletedIds}) extractDelta(
        List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
      ) {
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
        await _enqueueCacheRemoval(_chaptersCacheKey, chDelta.deletedIds);
        catalog.removeChaptersByIds(chDelta.deletedIds);
        changedAny = true;
      }
      if (changedChapters.isNotEmpty) {
        await _enqueueCacheWrite(_chaptersCacheKey, changedChapters, 'id');
        catalog.mergeChapters(changedChapters);
        changedAny = true;
      }

      if (verseDelta != null && verseDelta.deletedIds.isNotEmpty) {
        await _enqueueCacheRemoval(_versesCacheKey, verseDelta.deletedIds);
        catalog.removePassagesByIds(verseDelta.deletedIds);
        _verseRamCache.removeWhere(
          (id, _) => verseDelta.deletedIds.contains(id),
        );
        changedAny = true;
      }
      if (rawVerses.isNotEmpty) {
        await _enqueueCacheWrite(_versesCacheKey, rawVerses, 'id');
        final passages = rawVerses.map(Passage.new).toList();
        catalog.mergePassages(passages);
        for (final p in passages) {
          _verseRamCache[p.id] = p;
        }
        changedAny = true;
      }

      if (blockDelta != null && blockDelta.deletedIds.isNotEmpty) {
        await _enqueueCacheRemoval(
          _readingBlocksCacheKey,
          blockDelta.deletedIds,
        );
        catalog.removeReadingBlocksByIds(blockDelta.deletedIds);
        changedAny = true;
      }
      if (rawBlocks.isNotEmpty) {
        await _enqueueCacheWrite(_readingBlocksCacheKey, rawBlocks, 'id');
        catalog.mergeReadingBlocks(rawBlocks.map(ReadingBlock.new).toList());
        changedAny = true;
      }

      if (stepDelta != null && stepDelta.deletedIds.isNotEmpty) {
        await _enqueueCacheRemoval(_vidhiStepsCacheKey, stepDelta.deletedIds);
        catalog.removeVidhiStepsByIds(stepDelta.deletedIds);
        changedAny = true;
      }
      if (rawSteps.isNotEmpty) {
        await _enqueueCacheWrite(_vidhiStepsCacheKey, rawSteps, 'id');
        catalog.mergeVidhiSteps(rawSteps.map(VidhiStep.new).toList());
        changedAny = true;
      }

      if (maxMs > lastMs) {
        await prefs.setInt(syncKey, maxMs);
      }
      if (changedAny) {
        onUpdated?.call();
      }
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
