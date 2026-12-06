import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../content_catalog.dart';
import 'cloud_asset_manager.dart';

const int maxOfflineReleaseBytes = 250 * 1024 * 1024;
const int maxOfflineReleaseCollectionRows = 50000;

const contentCollections = [
  'scriptures',
  'chapters',
  'verses',
  'dictionary',
  'concepts',
  'faqs',
  'canon',
];

const optionalV2ContentCollections = [
  'reading_blocks',
  'vidhi_steps',
  'calendar_events',
];

String canonicalJson(dynamic value) {
  if (value is List) return '[${value.map(canonicalJson).join(',')}]';
  if (value is Map) {
    final keys = value.keys.cast<String>().toList()..sort();
    return '{${keys.map((k) => '${jsonEncode(k)}:${canonicalJson(value[k])}').join(',')}}';
  }
  return jsonEncode(value);
}

/// Pure validation shared by network installation and offline cache recovery.
LocalCatalog verifiedCatalog(Json manifest, Json corpus) {
  final schemaVersion = manifest['schemaVersion'];
  if ((schemaVersion != 1 && schemaVersion != 2) ||
      manifest['status'] != 'published' ||
      manifest['version'] is! String) {
    throw const FormatException('Unsupported content release.');
  }
  final counts = manifest['counts'] as Map, hashes = manifest['hashes'] as Map;
  final collectionsToVerify = <String>[
    ...contentCollections,
    if (schemaVersion == 2)
      for (final opt in optionalV2ContentCollections)
        if (counts.containsKey(opt)) opt,
  ];
  for (final collection in collectionsToVerify) {
    final rows = (corpus[collection] as List? ?? const [])
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
    if (rows.length != counts[collection] ||
        rows.length > maxOfflineReleaseCollectionRows) {
      throw FormatException('Incomplete $collection snapshot.');
    }
    rows.sort((a, b) => (a['id'] as String).compareTo(b['id'] as String));
    if (rows.map((row) => row['id']).toSet().length != rows.length) {
      throw FormatException('Duplicate $collection IDs.');
    }
    final bytes = utf8.encode(
      rows.map((row) => '${canonicalJson(row)}\n').join(),
    );
    if (sha256.convert(bytes).toString() != hashes[collection]) {
      throw FormatException('Checksum mismatch for $collection.');
    }
  }
  if ((corpus['scriptures'] as List).isEmpty ||
      (corpus['verses'] as List).isEmpty) {
    throw const FormatException('Empty release.');
  }
  final scriptures = (corpus['scriptures'] as List)
      .map((s) => (s as Map)['id'])
      .toSet();
  final chapters = (corpus['chapters'] as List)
      .map((c) => '${(c as Map)['scriptureId']}:${c['chapterNumber']}')
      .toSet();
  for (final verse in corpus['verses'] as List) {
    if (!scriptures.contains(verse['scriptureId']) ||
        !chapters.contains(
          '${verse['scriptureId']}:${verse['chapterNumber']}',
        )) {
      throw const FormatException('Orphan verse in release.');
    }
  }
  for (final opt in optionalV2ContentCollections) {
    if (opt == 'calendar_events') continue;
    for (final row in (corpus[opt] as List? ?? const [])) {
      if (!scriptures.contains(row['scriptureId'])) {
        throw FormatException('Orphan record in $opt.');
      }
    }
  }
  final orderedCanon = List<Json>.from(
    (corpus['canon'] as List).map(
      (row) => Map<String, dynamic>.from(row as Map),
    ),
  )..sort((a, b) => (a['number'] as int).compareTo(b['number'] as int));
  return LocalCatalog.fromJson({...corpus, 'canon': orderedCanon});
}

({LocalCatalog catalog, String version, DateTime? syncedAt})
_decodeCachedRelease(String source) {
  final cached = jsonDecode(source) as Json;
  final manifest = cached['manifest'] as Json;
  return (
    catalog: verifiedCatalog(manifest, cached['corpus'] as Json),
    version: manifest['version'] as String,
    syncedAt: DateTime.tryParse(cached['syncedAt'] as String? ?? ''),
  );
}

Json _cloneCorpusMap(Json rawCorpus, List<String> collections) => {
  for (final col in collections)
    col: [
      for (final row in (rawCorpus[col] as List? ?? const []))
        Map<String, dynamic>.from(row as Map),
    ],
};

Json _decodeGzipBundleCorpus(
  Uint8List gzBytes,
  String expectedSha256,
  List<String> collections,
) {
  final actualSha = sha256.convert(gzBytes).toString();
  if (actualSha != expectedSha256) {
    throw const FormatException('Bundle SHA-256 mismatch.');
  }
  final decodedJson = utf8.decode(gzip.decode(gzBytes));
  final parsed = jsonDecode(decodedJson) as Json;
  return _cloneCorpusMap(parsed, collections);
}

Json _applyDeltaHopsToCorpus(
  String? cachedSource,
  Json? fallbackCorpus,
  List<List<Json>> deltaHops,
  List<String> collections,
) {
  Json? baseRaw;
  if (cachedSource != null) {
    final decoded = jsonDecode(cachedSource) as Json;
    baseRaw = (decoded['corpus'] as Json?) ?? decoded;
  } else {
    baseRaw = fallbackCorpus;
  }
  final corpus = _cloneCorpusMap(baseRaw!, collections);
  final byColId = <String, Map<String, Json>>{};
  for (final col in collections) {
    final map = <String, Json>{};
    for (final row in corpus[col] as List<Json>) {
      final id = row['id'] as String?;
      if (id != null && id.isNotEmpty) map[id] = row;
    }
    byColId[col] = map;
  }

  for (final hopOps in deltaHops) {
    for (final item in hopOps) {
      final col = item['collection'] as String?;
      final op = item['op'] as String?;
      final docId = (item['docId'] as String?) ?? (item['id'] as String?);
      if (col == null || docId == null || docId.isEmpty) continue;
      final map = byColId[col];
      if (map == null) continue;
      if (op == 'delete') {
        map.remove(docId);
      } else if (op == 'upsert') {
        final rawData = item['data'];
        if (rawData is Map) {
          final record = Map<String, dynamic>.from(rawData);
          record['id'] ??= docId;
          map[docId] = record;
        }
      }
    }
  }

  return {for (final col in collections) col: byColId[col]!.values.toList()};
}

enum ScriptureSyncStatus {
  idle,
  checking,
  downloading,
  upToDate,
  ready,
  offline,
  error,
  unavailable,
  noRelease,
}

/// Only the published manifest is watched, never the full scripture corpus.
abstract interface class ContentReleaseSource {
  Future<Json?> latest();
  Future<List<Json>> page(String version, String collection, String? after);
  Stream<String?> watchVersions();
}

/// Optional extension for release sources supporting incremental delta patches
/// and single-file compressed bundle fallback downloads.
abstract interface class IncrementalContentReleaseSource
    implements ContentReleaseSource {
  Future<Json?> releaseManifest(String version);
  Future<Uint8List> downloadBundleBytes(String url);
}

class FirestoreContentReleaseSource
    implements IncrementalContentReleaseSource {
  FirestoreContentReleaseSource(this.db, {http.Client? httpClient})
    : _http = httpClient ?? http.Client();
  final FirebaseFirestore db;
  final http.Client _http;
  @override
  Future<Json?> latest() async =>
      (await db
              .doc('content_releases/latest')
              .get(const GetOptions(source: Source.server))
              .timeout(const Duration(seconds: 15)))
          .data();

  @override
  Future<Json?> releaseManifest(String version) async =>
      (await db
              .collection('content_releases')
              .doc(version)
              .get(const GetOptions(source: Source.server))
              .timeout(const Duration(seconds: 15)))
          .data();

  @override
  Future<Uint8List> downloadBundleBytes(String url) async {
    final res = await _http
        .get(Uri.parse(url))
        .timeout(const Duration(seconds: 30));
    if (res.statusCode != 200) {
      throw HttpException('Bundle HTTP ${res.statusCode}');
    }
    return res.bodyBytes;
  }

  @override
  Future<List<Json>> page(
    String version,
    String collection,
    String? after,
  ) async {
    Query<Json> query = db
        .collection('content_releases')
        .doc(version)
        .collection(collection)
        .orderBy(FieldPath.documentId)
        .limit(250);
    if (after != null) query = query.startAfter([after]);
    final result = await query
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 20));
    return result.docs
        .map((d) => <String, dynamic>{...d.data(), 'id': d.id})
        .toList();
  }

  @override
  Stream<String?> watchVersions() => db
      .doc('content_releases/latest')
      .snapshots(includeMetadataChanges: true)
      .where((snapshot) => !snapshot.metadata.isFromCache)
      .map((snapshot) => snapshot.data()?['version'] as String?);
}

/// Offline first: a complete verified cache or the bundled edition is readable
/// immediately. Downloads never replace the active reader until explicitly
/// applied, or loaded at the next launch. No account is needed for scriptures.
class ContentReleaseService extends ChangeNotifier with WidgetsBindingObserver {
  ContentReleaseService({
    ContentReleaseSource? source,
    Future<File> Function()? cacheFile,
    Future<LocalCatalog> Function()? bundledCatalog,
    // Keep the injected public parameter independent of the mutable private source.
    // ignore: prefer_initializing_formals
  }) : _source = source,
       _cacheFile =
           cacheFile ??
           (() async => File(
             '${(await getApplicationSupportDirectory()).path}/content_release_v1.json',
           )),
       _bundledCatalog = bundledCatalog ?? LocalCatalog.load;

  ContentReleaseSource? _source;
  final Future<File> Function() _cacheFile;
  final Future<LocalCatalog> Function() _bundledCatalog;
  File? _target;
  bool _disposed = false, _started = false, _checkAgain = false;
  String? _queuedWatchVersion;
  String? _ignoredRemoteVersion;
  String? _lastSyncedAssetsVersion;
  String? _failedVersion;
  String? _inFlightRemoteVersion;
  bool _failedRetryBlocked = false;
  bool _silentCheck = false;
  Future<void>? _running;
  StreamSubscription<String?>? _watch;
  ScriptureSyncStatus status = ScriptureSyncStatus.idle;
  String? installedVersion, downloadedVersion;
  LocalCatalog? pendingCatalog;
  DateTime? lastCheckedAt, lastSyncedAt;
  int downloadedRecords = 0, totalRecords = 0;
  String? failureMessage;
  bool get isRetryBlocked => _failedRetryBlocked;
  bool get isBusy =>
      status == ScriptureSyncStatus.checking ||
      status == ScriptureSyncStatus.downloading;
  double? get progress => totalRecords > 0
      ? (downloadedRecords / totalRecords).clamp(0.0, 1.0)
      : null;

  void _emit() {
    if (!_disposed) notifyListeners();
  }

  File _backupFileFor(File target) => File('${target.path}.bak');

  static Future<({LocalCatalog catalog, String version, DateTime? syncedAt})>
  _readAndDecodeCachedReleaseAsync(String filePath) => Isolate.run(() {
    final source = File(filePath).readAsStringSync();
    return _decodeCachedRelease(source);
  });

  static Future<Json?> _readBundleFileIfValidAsync(
    String filePath,
    String? expectedSha,
    List<String> collections,
  ) => Isolate.run(() {
    final bytes = File(filePath).readAsBytesSync();
    if (expectedSha != null && expectedSha.isNotEmpty) {
      final actualSha = sha256.convert(bytes).toString();
      if (actualSha != expectedSha) return null;
    }
    final decodedJson = filePath.endsWith('.gz')
        ? utf8.decode(gzip.decode(bytes))
        : utf8.decode(bytes);
    final parsed = jsonDecode(decodedJson) as Json;
    return _cloneCorpusMap(parsed, collections);
  });

  Future<({LocalCatalog catalog, String version, DateTime? syncedAt})?>
  _tryReadVerifiedCacheFile(
    File file,
    Future<LocalCatalog> Function()? loadBundled, {
    bool purgeIfObsolete = false,
  }) async {
    if (!await file.exists()) return null;
    try {
      if (await file.length() > maxOfflineReleaseBytes) {
        throw const FormatException('Oversized cache.');
      }
      final filePath = file.path;
      final cached = await _readAndDecodeCachedReleaseAsync(filePath);
      if (cached.catalog.passages.isNotEmpty ||
          cached.catalog.scriptures.isNotEmpty) {
        return cached;
      }
      if (loadBundled != null) {
        final bundled = await loadBundled();
        if (bundled.passages.isEmpty) {
          return cached;
        }
        if (purgeIfObsolete) {
          debugPrint(
            'Cached release is empty while bundled has ${bundled.passages.length}; purging obsolete cache.',
          );
          unawaited(file.delete().catchError((_) => file));
        }
      }
      return null;
    } catch (error) {
      debugPrint('Content cache rejected (${file.path}): $error');
      return null;
    }
  }

  Future<void> _copyFileAtomically(File src, File dst) async {
    final tmp = File('${dst.path}.tmp');
    await src.copy(tmp.path);
    await tmp.rename(dst.path);
  }

  Future<void> _restoreFromBackupIfNeeded(File target) async {
    final backup = _backupFileFor(target);
    if (!await backup.exists()) return;
    try {
      if (!await target.exists() || await target.length() == 0) {
        await _copyFileAtomically(backup, target);
        return;
      }
      final source = await target.readAsString();
      await Isolate.run(() => _decodeCachedRelease(source));
    } catch (_) {
      try {
        final backupSource = await backup.readAsString();
        await Isolate.run(() => _decodeCachedRelease(backupSource));
        await _copyFileAtomically(backup, target);
        debugPrint('Restored primary scripture cache from previous backup.');
      } catch (e) {
        debugPrint('Backup cache restore skipped: $e');
      }
    }
  }

  Future<LocalCatalog> load() async {
    if (kIsWeb) {
      status = ScriptureSyncStatus.unavailable;
      return _bundledCatalog();
    }
    try {
      LocalCatalog? cachedBundled;
      Future<LocalCatalog> getBundled() async =>
          cachedBundled ??= await _bundledCatalog();

      final file = _target = await _cacheFile();
      final primary = await _tryReadVerifiedCacheFile(
        file,
        getBundled,
        purgeIfObsolete: true,
      );
      if (primary != null) {
        installedVersion = downloadedVersion = primary.version;
        lastSyncedAt = primary.syncedAt;
        status = ScriptureSyncStatus.upToDate;
        return primary.catalog;
      }

      // Fall back to the previous verified backup if the primary cache was
      // missing, damaged, or failed verification.
      final backupFile = _backupFileFor(file);
      final backup = await _tryReadVerifiedCacheFile(
        backupFile,
        getBundled,
        purgeIfObsolete: true,
      );
      if (backup != null) {
        try {
          await _copyFileAtomically(backupFile, file);
        } catch (_) {}
        installedVersion = downloadedVersion = backup.version;
        lastSyncedAt = backup.syncedAt;
        status = ScriptureSyncStatus.upToDate;
        debugPrint(
          'Restored scripture cache from verified backup (${backup.version}).',
        );
        return backup.catalog;
      }
      return await getBundled();
    } catch (error) {
      debugPrint('Offline content cache unavailable: $error');
    }
    return _bundledCatalog();
  }

  void start() {
    if (_started || _disposed) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    if (!kIsWeb && _source == null && Firebase.apps.isNotEmpty) {
      _source = FirestoreContentReleaseSource(FirebaseFirestore.instance);
    }
    _listen();
    unawaited(checkForUpdates(silent: downloadedVersion != null));
  }

  void _listen() {
    if (_watch != null || _source == null || _disposed) return;
    _watch = _source!.watchVersions().listen(
      (version) {
        if (version != null && version == _ignoredRemoteVersion) return;
        if (_failedRetryBlocked &&
            status == ScriptureSyncStatus.error &&
            version == _failedVersion) {
          return;
        }
        final needsSync =
            version != downloadedVersion ||
            status == ScriptureSyncStatus.offline ||
            (status == ScriptureSyncStatus.error && !_failedRetryBlocked);
        if (!needsSync) return;
        if (_running != null) {
          _queuedWatchVersion = version;
        } else {
          unawaited(checkForUpdates(silent: downloadedVersion != null));
        }
      },
      onError: (Object error) {
        if (!isBusy) {
          _fail(error, silent: downloadedVersion != null);
        }
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _listen();
      if (downloadedVersion == null ||
          status == ScriptureSyncStatus.offline ||
          (status == ScriptureSyncStatus.error && !_failedRetryBlocked) ||
          status == ScriptureSyncStatus.idle ||
          _watch == null) {
        unawaited(checkForUpdates(silent: downloadedVersion != null));
      }
    } else if (state == AppLifecycleState.paused) {
      unawaited(_watch?.cancel());
      _watch = null;
    }
  }

  Future<void> checkForUpdates({bool silent = false}) {
    if (_disposed) return Future.value();
    if (!silent) {
      _failedRetryBlocked = false;
      _failedVersion = null;
      _silentCheck = false;
      if (_running != null && status != ScriptureSyncStatus.downloading) {
        failureMessage = null;
        status = ScriptureSyncStatus.checking;
        _emit();
      }
    } else if (_running == null) {
      _silentCheck = true;
    }
    return _running ??= _checkLoop().whenComplete(() {
      _running = null;
      _silentCheck = false;
    });
  }

  Future<void> _checkLoop() async {
    do {
      _checkAgain = false;
      _queuedWatchVersion = null;
      _inFlightRemoteVersion = null;
      final wasSilent = _silentCheck && downloadedVersion != null;
      try {
        if (kIsWeb || _source == null || _target == null) {
          status = ScriptureSyncStatus.unavailable;
          _emit();
          return;
        }
        if (!wasSilent) {
          failureMessage = null;
          status = ScriptureSyncStatus.checking;
          _emit();
        }
        await _refresh(_target!);
      } catch (error) {
        _fail(
          error,
          version: _inFlightRemoteVersion,
          silent: wasSilent,
        );
      }
      _silentCheck = downloadedVersion != null;
    } while (!_disposed &&
        (_checkAgain ||
            (_queuedWatchVersion != null &&
                _queuedWatchVersion != downloadedVersion &&
                _queuedWatchVersion != _ignoredRemoteVersion &&
                !(_failedRetryBlocked &&
                    _queuedWatchVersion == _failedVersion))));
  }

  void _fail(Object error, {String? version, bool silent = false}) {
    downloadedRecords = 0;
    totalRecords = 0;
    if (_target != null &&
        (!_target!.existsSync() || _target!.lengthSync() == 0) &&
        _backupFileFor(_target!).existsSync()) {
      unawaited(_restoreFromBackupIfNeeded(_target!));
    }
    final offline =
        error is SocketException ||
        error is TimeoutException ||
        (error is FirebaseException &&
            [
              'unavailable',
              'deadline-exceeded',
              'network-request-failed',
            ].contains(error.code));
    final quotaOrPermission =
        error is FirebaseException &&
        ['resource-exhausted', 'permission-denied'].contains(error.code);
    if (error is FormatException || quotaOrPermission) {
      _failedVersion = version;
      _failedRetryBlocked = true;
    }
    if (silent && downloadedVersion != null && (offline || quotaOrPermission)) {
      failureMessage = null;
      status = pendingCatalog == null
          ? ScriptureSyncStatus.upToDate
          : ScriptureSyncStatus.ready;
      debugPrint('Background content check deferred: $error');
      _emit();
      return;
    }
    status = offline ? ScriptureSyncStatus.offline : ScriptureSyncStatus.error;
    failureMessage = offline
        ? 'Cannot connect. Your saved scriptures are still available offline.'
        : quotaOrPermission
        ? 'Scripture sync paused temporarily due to server quota. Your saved edition is safe.'
        : error is FormatException
        ? 'The scripture update could not be verified. Your previous edition is safe.'
        : 'Scripture sync could not finish. Your previous edition is safe. Try again.';
    debugPrint('Content update deferred: $error');
    _emit();
  }

  void markApplied() {
    if (pendingCatalog == null) return;
    pendingCatalog = null;
    installedVersion = downloadedVersion;
    if (!isBusy) status = ScriptureSyncStatus.upToDate;
    _emit();
  }

  Future<void> _refresh(File target) async {
    final manifest = await _source!.latest();
    if (_disposed) return;
    lastCheckedAt = DateTime.now();
    if (manifest == null) {
      status = ScriptureSyncStatus.noRelease;
      _emit();
      return;
    }
    final schemaVersion = manifest['schemaVersion'];
    if (manifest['status'] != 'published' ||
        (schemaVersion != 1 && schemaVersion != 2)) {
      throw const FormatException('Unsupported published manifest.');
    }
    if (manifest['version'] == downloadedVersion) {
      _failedVersion = null;
      _failedRetryBlocked = false;
      if (_lastSyncedAssetsVersion != downloadedVersion) {
        _lastSyncedAssetsVersion = downloadedVersion;
        unawaited(
          CloudAssetManager.instance.syncAssetsFromManifest(
            cacheBuster: downloadedVersion,
            cachedAssetsOnly: true,
            onAssetsChanged: _emit,
          ),
        );
      }
      status = pendingCatalog == null
          ? ScriptureSyncStatus.upToDate
          : ScriptureSyncStatus.ready;
      _emit();
      return;
    }
    final version = manifest['version'] as String;
    if (!RegExp(r'^\d+\.\d+\.\d+$').hasMatch(version)) {
      throw const FormatException('Invalid release version.');
    }
    _inFlightRemoteVersion = version;
    downloadedRecords = 0;
    final counts = manifest['counts'] as Map;
    final collectionsToDownload = <String>[
      ...contentCollections,
      if (schemaVersion == 2)
        for (final opt in optionalV2ContentCollections)
          if (counts.containsKey(opt)) opt,
    ];
    for (final collection in collectionsToDownload) {
      final count = counts[collection];
      if (count is! int ||
          count < 0 ||
          count > maxOfflineReleaseCollectionRows) {
        throw const FormatException('Invalid snapshot count.');
      }
    }
    final bundled = await _bundledCatalog();
    final remoteVerseCount = counts['verses'] as int? ?? 0;
    final remoteScriptureCount = counts['scriptures'] as int? ?? 0;
    if (bundled.passages.isNotEmpty &&
        (remoteVerseCount == 0 || remoteScriptureCount == 0)) {
      debugPrint(
        'Ignoring empty remote manifest ($remoteScriptureCount scriptures, '
        '$remoteVerseCount verses) because bundled has ${bundled.passages.length}.',
      );
      _ignoredRemoteVersion = version;
      status = ScriptureSyncStatus.upToDate;
      _emit();
      return;
    }
    _ignoredRemoteVersion = null;
    totalRecords = counts.values.cast<int>().fold(0, (a, b) => a + b);

    Json? corpus;
    LocalCatalog? nextCatalog;

    // 0. Zero-network Path: If cached Release does not exist yet, check if
    // PreparingSanctuaryScreen / CloudAssetManager already cached `ui_fixture.json.gz`
    // in App Data with matching collection hashes. If it matches, promote silently
    // without showing a 4,863-doc download!
    if (!await target.exists() &&
        !Platform.environment.containsKey('FLUTTER_TEST')) {
      final promoted = await _tryPromoteAppDataBundle(
        targetManifest: manifest,
        collections: collectionsToDownload,
      );
      if (_disposed) return;
      if (promoted != null) {
        corpus = promoted.corpus;
        nextCatalog = promoted.catalog;
      }
    }

    if (corpus == null) {
      status = ScriptureSyncStatus.downloading;
      _emit();
    }

    // 1. Fast Path: Incremental delta patch chain from cached release version (or App Data bundle)
    if (corpus == null && manifest['releaseMode'] == 'delta') {
      final candidateBases = <String>[
        if (downloadedVersion != null)
          downloadedVersion!
        else ...[
          if (manifest['baseVersion'] is String)
            manifest['baseVersion'] as String,
          if (manifest['fullSnapshotVersion'] is String)
            manifest['fullSnapshotVersion'] as String,
        ],
      ];
      final seenBases = <String>{};
      for (final baseVer in candidateBases) {
        if (baseVer.isEmpty || baseVer == version || !seenBases.add(baseVer)) {
          continue;
        }
        final deltaResult = await _tryDeltaPatchFromCache(
          target: target,
          targetManifest: manifest,
          currentVersion: baseVer,
          collections: collectionsToDownload,
        );
        if (_disposed) return;
        if (deltaResult != null) {
          corpus = deltaResult.corpus;
          nextCatalog = deltaResult.catalog;
          break;
        }
      }
    }

    // 2. Fast Fallback: Single compressed gzip bundle HTTP GET (0 Firestore collection reads)
    if (corpus == null && _source is IncrementalContentReleaseSource) {
      final bundleResult = await _tryBundleHttpFallback(
        source: _source as IncrementalContentReleaseSource,
        targetManifest: manifest,
        collections: collectionsToDownload,
      );
      if (_disposed) return;
      if (bundleResult != null) {
        corpus = bundleResult.corpus;
        nextCatalog = bundleResult.catalog;
      }
    }

    // 3. Full Snapshot / Legacy Path:
    // If target release is a delta release and neither cache-patch nor HTTP bundle succeeded,
    // download its `fullSnapshotVersion` first and replay deltas on top!
    if (corpus == null) {
      final isDeltaRelease = manifest['releaseMode'] == 'delta';
      final fullVer = manifest['fullSnapshotVersion'] as String?;
      if (isDeltaRelease && fullVer != null && fullVer != version) {
        final baseCorpus = await _downloadPaginatedSnapshot(
          fullVer,
          collectionsToDownload,
          enforceByteLimit: true,
        );
        if (_disposed) return;
        final hops = await _resolveDeltaHopVersions(
          targetManifest: manifest,
          knownBaseVersion: fullVer,
          maxHops: 15,
        );
        if (hops != null) {
          final deltaOpsList = <List<Json>>[];
          for (final hopVer in hops) {
            deltaOpsList.add(await _downloadAllPages(hopVer, 'delta'));
            if (_disposed) return;
          }
          final patched = await Isolate.run(
            () => _applyDeltaHopsToCorpus(
              null,
              baseCorpus,
              deltaOpsList,
              collectionsToDownload,
            ),
          );
          corpus = patched;
          nextCatalog = verifiedCatalog(manifest, corpus);
        }
      }
    }

    if (corpus == null) {
      corpus = await _downloadPaginatedSnapshot(
        version,
        collectionsToDownload,
        enforceByteLimit: true,
      );
      if (_disposed) return;
      nextCatalog = verifiedCatalog(manifest, corpus);
    }

    nextCatalog ??= verifiedCatalog(manifest, corpus);
    // Persist only JSON-safe public manifest fields, never Firestore Timestamps.
    final publicManifest = {
      for (final k in [
        'version',
        'schemaVersion',
        'status',
        'counts',
        'hashes',
      ])
        k: manifest[k],
      'releaseMode': ?manifest['releaseMode'],
      'baseVersion': ?manifest['baseVersion'],
      'fullSnapshotVersion': ?manifest['fullSnapshotVersion'],
    };
    final syncedAt = DateTime.now();
    final encoded = jsonEncode({
      'manifest': publicManifest,
      'corpus': corpus,
      'syncedAt': syncedAt.toIso8601String(),
    });
    if (utf8.encode(encoded).length > maxOfflineReleaseBytes) {
      throw const FormatException('Release exceeds the offline cache limit.');
    }
    final staging = File('${target.path}.tmp');
    await staging.writeAsString(encoded, flush: true);
    if (await target.exists()) {
      try {
        await _copyFileAtomically(target, _backupFileFor(target));
      } catch (e) {
        debugPrint('Backup snapshot rotation notice: $e');
      }
    }
    try {
      await staging.rename(target.path);
    } catch (e) {
      try {
        if (await staging.exists()) await staging.delete();
      } catch (_) {}
      await _restoreFromBackupIfNeeded(target);
      rethrow;
    }
    if (_disposed) return;
    downloadedVersion = version;
    lastSyncedAt = syncedAt;
    _lastSyncedAssetsVersion = version;
    _failedVersion = null;
    _failedRetryBlocked = false;
    _inFlightRemoteVersion = null;
    // Refresh cached assets after persisting the release snapshot. New assets
    // remain lazy and are fetched when a screen requests them.
    unawaited(
      CloudAssetManager.instance.syncAssetsFromManifest(
        cacheBuster: version,
        cachedAssetsOnly: true,
        onAssetsChanged: _emit,
      ),
    );
    // A rollback to the already active edition needs no reader replacement.
    pendingCatalog = version == installedVersion ? null : nextCatalog;
    status = pendingCatalog == null
        ? ScriptureSyncStatus.upToDate
        : ScriptureSyncStatus.ready;
    _emit();
  }

  Future<List<String>?> _resolveDeltaHopVersions({
    required Json targetManifest,
    required String knownBaseVersion,
    int maxHops = 10,
  }) async {
    final reverseHops = <String>[];
    var cursor = targetManifest;
    for (var i = 0; i < maxHops; i++) {
      if (cursor['releaseMode'] != 'delta') return null;
      final ver = cursor['version'] as String?;
      final base = cursor['baseVersion'] as String?;
      if (ver == null || base == null || base.isEmpty) return null;
      reverseHops.add(ver);
      if (base == knownBaseVersion) {
        return reverseHops.reversed.toList(growable: false);
      }
      if (_source is! IncrementalContentReleaseSource) return null;
      final prevManifest =
          await (_source as IncrementalContentReleaseSource).releaseManifest(
            base,
          );
      if (prevManifest == null || prevManifest['status'] != 'published') {
        return null;
      }
      cursor = prevManifest;
    }
    return null;
  }

  Future<({Json corpus, LocalCatalog catalog})?> _tryDeltaPatchFromCache({
    required File target,
    required Json targetManifest,
    required String currentVersion,
    required List<String> collections,
  }) async {
    if (targetManifest['releaseMode'] != 'delta') return null;
    try {
      final hops = await _resolveDeltaHopVersions(
        targetManifest: targetManifest,
        knownBaseVersion: currentVersion,
        maxHops: 25,
      );
      if (hops == null || hops.isEmpty) return null;

      final deltaOpsList = <List<Json>>[];
      var totalOps = 0;
      for (final hopVer in hops) {
        final ops = await _downloadAllPages(hopVer, 'delta');
        if (_disposed) return null;
        totalOps += ops.length;
        if (totalOps > 4000) {
          return null; // Prefer compressed bundle above 4,000 changed records
        }
        deltaOpsList.add(ops);
      }

      String? cachedSource;
      if (await target.exists()) {
        cachedSource = await target.readAsString();
      } else {
        final appBundle = CloudAssetManager.instance.getCachedFile(
          CloudAssetManager.scriptureCorpusAssetKey,
        );
        if (appBundle != null && appBundle.existsSync()) {
          final bytes = await appBundle.readAsBytes();
          cachedSource = appBundle.path.endsWith('.gz')
              ? utf8.decode(gzip.decode(bytes))
              : utf8.decode(bytes);
        }
      }
      if (cachedSource == null) return null;
      final sourceStr = cachedSource;
      final patchedCorpus = await Isolate.run(
        () => _applyDeltaHopsToCorpus(
          sourceStr,
          null,
          deltaOpsList,
          collections,
        ),
      );
      final catalog = verifiedCatalog(targetManifest, patchedCorpus);
      downloadedRecords = totalRecords;
      _emit();
      return (corpus: patchedCorpus, catalog: catalog);
    } catch (e) {
      debugPrint('Delta patch fallback triggered: $e');
      return null;
    }
  }

  Future<({Json corpus, LocalCatalog catalog})?> _tryPromoteAppDataBundle({
    required Json targetManifest,
    required List<String> collections,
  }) async {
    try {
      final cachedFile = CloudAssetManager.instance.getCachedFile(
        CloudAssetManager.scriptureCorpusAssetKey,
      );
      if (cachedFile == null || !cachedFile.existsSync()) return null;
      final filePath = cachedFile.path;
      final expectedSha = targetManifest['bundleSha256'] as String?;
      final corpus = await _readBundleFileIfValidAsync(
        filePath,
        expectedSha,
        collections,
      );
      if (corpus == null) return null;
      final catalog = verifiedCatalog(targetManifest, corpus);
      downloadedRecords = totalRecords;
      _emit();
      return (corpus: corpus, catalog: catalog);
    } catch (e) {
      debugPrint('App Data bundle promotion skipped: $e');
      return null;
    }
  }

  Future<({Json corpus, LocalCatalog catalog})?> _tryBundleHttpFallback({
    required IncrementalContentReleaseSource source,
    required Json targetManifest,
    required List<String> collections,
  }) async {
    final url = targetManifest['bundleUrl'] as String?;
    final sha = targetManifest['bundleSha256'] as String?;
    if (url == null || url.isEmpty || sha == null || sha.isEmpty) return null;
    try {
      final bytes = await source.downloadBundleBytes(url);
      if (_disposed) return null;
      final corpus = await Isolate.run(
        () => _decodeGzipBundleCorpus(bytes, sha, collections),
      );
      final catalog = verifiedCatalog(targetManifest, corpus);
      downloadedRecords = totalRecords;
      _emit();
      return (corpus: corpus, catalog: catalog);
    } catch (e) {
      debugPrint('HTTP bundle fallback skipped: $e');
      return null;
    }
  }

  Future<List<Json>> _downloadAllPages(String version, String collection) async {
    final rows = <Json>[];
    String? after;
    while (true) {
      final page = await _source!.page(version, collection, after);
      if (_disposed) return rows;
      rows.addAll(page);
      downloadedRecords += page.length;
      _emit();
      if (page.length < 250) break;
      final cursor = page.last['id'] as String;
      if (after != null && cursor.compareTo(after) <= 0) {
        throw const FormatException('Snapshot cursor did not advance.');
      }
      after = cursor;
    }
    return rows;
  }

  Future<Json> _downloadPaginatedSnapshot(
    String version,
    List<String> collectionsToDownload, {
    bool enforceByteLimit = true,
  }) async {
    final corpus = <String, dynamic>{};
    var downloadedBytes = 0;
    for (final collection in collectionsToDownload) {
      final rows = <Json>[];
      String? after;
      while (true) {
        final page = await _source!.page(version, collection, after);
        if (_disposed) return corpus;
        for (final row in page) {
          if (enforceByteLimit) {
            downloadedBytes += utf8.encode(jsonEncode(row)).length;
            if (downloadedBytes > maxOfflineReleaseBytes) {
              throw const FormatException(
                'Release exceeds the offline cache limit.',
              );
            }
          }
          rows.add(row);
        }
        if (rows.length > maxOfflineReleaseCollectionRows) {
          throw const FormatException('Release exceeds client limits.');
        }
        downloadedRecords += page.length;
        _emit();
        if (page.length < 250) break;
        final cursor = page.last['id'] as String;
        if (after != null && cursor.compareTo(after) <= 0) {
          throw const FormatException('Snapshot cursor did not advance.');
        }
        after = cursor;
      }
      corpus[collection] = rows;
    }
    return corpus;
  }

  @override
  void dispose() {
    _disposed = true;
    if (_started) WidgetsBinding.instance.removeObserver(this);
    unawaited(_watch?.cancel());
    super.dispose();
  }
}
