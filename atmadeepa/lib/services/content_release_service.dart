import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

import '../content_catalog.dart';

const contentCollections = [
  'scriptures',
  'chapters',
  'verses',
  'dictionary',
  'concepts',
  'faqs',
  'canon',
];

const optionalV2ContentCollections = ['reading_blocks', 'vidhi_steps'];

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
    if (rows.length != counts[collection] || rows.length > 15000) {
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

class FirestoreContentReleaseSource implements ContentReleaseSource {
  FirestoreContentReleaseSource(this.db);
  final FirebaseFirestore db;
  @override
  Future<Json?> latest() async =>
      (await db
              .doc('content_releases/latest')
              .get(const GetOptions(source: Source.server))
              .timeout(const Duration(seconds: 15)))
          .data();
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
  Future<void>? _running;
  StreamSubscription<String?>? _watch;
  ScriptureSyncStatus status = ScriptureSyncStatus.idle;
  String? installedVersion, downloadedVersion;
  LocalCatalog? pendingCatalog;
  DateTime? lastCheckedAt, lastSyncedAt;
  int downloadedRecords = 0, totalRecords = 0;
  String? failureMessage;
  bool get isBusy =>
      status == ScriptureSyncStatus.checking ||
      status == ScriptureSyncStatus.downloading;
  double? get progress => totalRecords > 0
      ? (downloadedRecords / totalRecords).clamp(0.0, 1.0)
      : null;

  void _emit() {
    if (!_disposed) notifyListeners();
  }

  Future<LocalCatalog> load() async {
    if (kIsWeb) {
      status = ScriptureSyncStatus.unavailable;
      return _bundledCatalog();
    }
    try {
      final bundled = await _bundledCatalog();
      final file = _target = await _cacheFile();
      if (await file.exists()) {
        try {
          if (await file.length() > 50 * 1024 * 1024) {
            throw const FormatException('Oversized cache.');
          }
          final source = await file.readAsString();
          final cached = await Isolate.run(() => _decodeCachedRelease(source));
          if (cached.catalog.passages.length >= bundled.passages.length) {
            installedVersion = downloadedVersion = cached.version;
            lastSyncedAt = cached.syncedAt;
            return cached.catalog;
          } else {
            debugPrint(
              'Cached release has fewer passages (${cached.catalog.passages.length}) '
              'than bundled (${bundled.passages.length}); purging obsolete cache.',
            );
            unawaited(file.delete().catchError((_) => file));
          }
        } catch (error) {
          debugPrint('Content cache rejected; using bundle: $error');
        }
      }
      return bundled;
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
    unawaited(checkForUpdates());
  }

  void _listen() {
    if (_watch != null || _source == null || _disposed) return;
    _watch = _source!.watchVersions().listen(
      (version) {
        if (version != downloadedVersion ||
            status == ScriptureSyncStatus.offline ||
            status == ScriptureSyncStatus.error) {
          if (_running != null) {
            _checkAgain = true;
          } else {
            unawaited(checkForUpdates());
          }
        }
      },
      onError: (Object error) {
        if (!isBusy) _fail(error);
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _listen();
      unawaited(checkForUpdates());
    } else if (state == AppLifecycleState.paused) {
      unawaited(_watch?.cancel());
      _watch = null;
    }
  }

  Future<void> checkForUpdates() {
    if (_disposed) return Future.value();
    return _running ??= _checkLoop().whenComplete(() => _running = null);
  }

  Future<void> _checkLoop() async {
    do {
      _checkAgain = false;
      try {
        if (kIsWeb || _source == null || _target == null) {
          status = ScriptureSyncStatus.unavailable;
          _emit();
          return;
        }
        failureMessage = null;
        status = ScriptureSyncStatus.checking;
        _emit();
        await _refresh(_target!);
      } catch (error) {
        _fail(error);
      }
    } while (_checkAgain && !_disposed);
  }

  void _fail(Object error) {
    final offline =
        error is SocketException ||
        error is TimeoutException ||
        (error is FirebaseException &&
            [
              'unavailable',
              'deadline-exceeded',
              'network-request-failed',
            ].contains(error.code));
    status = offline ? ScriptureSyncStatus.offline : ScriptureSyncStatus.error;
    failureMessage = offline
        ? 'Cannot connect. Your saved scriptures are still available offline.'
        : error is FormatException
        ? 'The scripture update could not be verified. Your current edition is safe.'
        : 'Scripture sync could not finish. Your current edition is safe. Try again.';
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
    final corpus = <String, dynamic>{};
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
      if (count is! int || count < 0 || count > 15000) {
        throw const FormatException('Invalid snapshot count.');
      }
    }
    final bundled = await _bundledCatalog();
    final remoteVerseCount = counts['verses'] as int? ?? 0;
    if (bundled.passages.isNotEmpty &&
        remoteVerseCount < bundled.passages.length) {
      debugPrint(
        'Ignoring remote manifest ($remoteVerseCount verses) because bundled has ${bundled.passages.length}.',
      );
      status = ScriptureSyncStatus.upToDate;
      _emit();
      return;
    }
    totalRecords = counts.values.cast<int>().fold(0, (a, b) => a + b);
    status = ScriptureSyncStatus.downloading;
    _emit();
    var downloadedBytes = 0;
    for (final collection in collectionsToDownload) {
      final rows = <Json>[];
      String? after;
      while (true) {
        final page = await _source!.page(version, collection, after);
        if (_disposed) return;
        for (final row in page) {
          downloadedBytes += utf8.encode(jsonEncode(row)).length;
          if (downloadedBytes > 50 * 1024 * 1024) {
            throw const FormatException(
              'Release exceeds the offline cache limit.',
            );
          }
          rows.add(row);
        }
        if (rows.length > 15000) {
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
    final nextCatalog = verifiedCatalog(manifest, corpus);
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
    };
    final syncedAt = DateTime.now();
    final encoded = jsonEncode({
      'manifest': publicManifest,
      'corpus': corpus,
      'syncedAt': syncedAt.toIso8601String(),
    });
    if (utf8.encode(encoded).length > 50 * 1024 * 1024) {
      throw const FormatException('Release exceeds the offline cache limit.');
    }
    final staging = File('${target.path}.tmp');
    await staging.writeAsString(encoded, flush: true);
    await staging.rename(target.path);
    if (_disposed) return;
    downloadedVersion = version;
    lastSyncedAt = syncedAt;
    // A rollback to the already active edition needs no reader replacement.
    pendingCatalog = version == installedVersion ? null : nextCatalog;
    status = pendingCatalog == null
        ? ScriptureSyncStatus.upToDate
        : ScriptureSyncStatus.ready;
    _emit();
  }

  @override
  void dispose() {
    _disposed = true;
    if (_started) WidgetsBinding.instance.removeObserver(this);
    unawaited(_watch?.cancel());
    super.dispose();
  }
}
