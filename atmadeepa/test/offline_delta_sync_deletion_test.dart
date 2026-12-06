import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/database/database.dart' hide Scripture;
import 'package:atmadeepa/database/database_seeder.dart';
import 'package:atmadeepa/services/cloud_asset_manager.dart';
import 'package:atmadeepa/services/content_release_service.dart';
import 'package:atmadeepa/services/database_content_service.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _InMemoryPrefs implements SharedPreferencesAsync {
  final Map<String, Object> store = {};

  @override
  Future<void> clear({Set<String>? allowList}) async {
    if (allowList == null) {
      store.clear();
    } else {
      store.removeWhere((k, _) => allowList.contains(k));
    }
  }

  @override
  Future<Map<String, Object>> getAll({Set<String>? allowList}) async {
    if (allowList == null) return Map<String, Object>.from(store);
    return {
      for (final entry in store.entries)
        if (allowList.contains(entry.key)) entry.key: entry.value,
    };
  }

  @override
  Future<bool?> getBool(String key) async => store[key] as bool?;

  @override
  Future<double?> getDouble(String key) async => store[key] as double?;

  @override
  Future<int?> getInt(String key) async => store[key] as int?;

  @override
  Future<Set<String>> getKeys({Set<String>? allowList}) async =>
      store.keys.where((k) => allowList == null || allowList.contains(k)).toSet();

  @override
  Future<String?> getString(String key) async => store[key] as String?;

  @override
  Future<List<String>?> getStringList(String key) async =>
      store[key] as List<String>?;

  @override
  Future<bool> containsKey(String key) async => store.containsKey(key);

  @override
  Future<void> remove(String key) async {
    store.remove(key);
  }

  @override
  Future<void> setBool(String key, bool value) async {
    store[key] = value;
  }

  @override
  Future<void> setDouble(String key, double value) async {
    store[key] = value;
  }

  @override
  Future<void> setInt(String key, int value) async {
    store[key] = value;
  }

  @override
  Future<void> setString(String key, String value) async {
    store[key] = value;
  }

  @override
  Future<void> setStringList(String key, List<String> value) async {
    store[key] = value;
  }
}

Json _corpusWithTwoScriptures({String ishaMeaning = 'Initial meaning'}) => {
  for (final name in contentCollections) name: <Json>[],
  'scriptures': [
    <String, dynamic>{
      'id': 'isha',
      'titleEnglish': 'Isha Upanishad',
      'titleSanskrit': 'ईशावास्योपनिषत्',
      'category': 'UPANISHADS',
      'totalChapters': 1,
      'totalVerses': 2,
    },
    <String, dynamic>{
      'id': 'swasthani_brata_katha',
      'titleEnglish': 'Shree Swasthani Vrata Katha',
      'titleSanskrit': 'श्रीस्वस्थानीव्रतकथा',
      'category': 'PURANAS_VRATA',
      'realm': 'SACRED_HERITAGE',
      'totalChapters': 1,
      'totalVerses': 2,
    },
  ],
  'chapters': [
    <String, dynamic>{
      'id': 'isha_ch_1',
      'scriptureId': 'isha',
      'chapterNumber': 1,
      'titleEnglish': 'Chapter 1',
      'titleSanskrit': 'प्रथमोऽध्यायः',
    },
    <String, dynamic>{
      'id': 'swasthani_ch_1',
      'scriptureId': 'swasthani_brata_katha',
      'chapterNumber': 1,
      'titleEnglish': 'Katha 1',
      'titleSanskrit': 'प्रथमः अध्यायः',
    },
  ],
  'verses': [
    <String, dynamic>{
      'id': 'isha_001',
      'scriptureId': 'isha',
      'chapterNumber': 1,
      'verseNumber': 1,
      'sanskritVerse': 'ईशा वास्यमिदं सर्वम्',
      'asItIsMeaning': ishaMeaning,
    },
    <String, dynamic>{
      'id': 'isha_002',
      'scriptureId': 'isha',
      'chapterNumber': 1,
      'verseNumber': 2,
      'sanskritVerse': 'कुर्वन्नेवेह कर्माणि',
      'asItIsMeaning': 'Doing karma here',
    },
    <String, dynamic>{
      'id': 'swasthani_001',
      'scriptureId': 'swasthani_brata_katha',
      'chapterNumber': 1,
      'verseNumber': 1,
      'sanskritVerse': 'यं ब्रह्मा वरुणेन्द्ररुद्रमरुतः',
      'asItIsMeaning': 'Swasthani opening',
    },
    <String, dynamic>{
      'id': 'swasthani_002',
      'scriptureId': 'swasthani_brata_katha',
      'chapterNumber': 1,
      'verseNumber': 2,
      'sanskritVerse': 'इति श्रीस्कन्दपुराणे',
      'asItIsMeaning': 'Swasthani closing',
    },
  ],
};

Json _corpusAfterDeletingSwasthani({String ishaMeaning = 'Updated meaning'}) => {
  for (final name in contentCollections) name: <Json>[],
  'scriptures': [
    <String, dynamic>{
      'id': 'isha',
      'titleEnglish': 'Isha Upanishad',
      'titleSanskrit': 'ईशावास्योपनिषत्',
      'category': 'UPANISHADS',
      'totalChapters': 1,
      'totalVerses': 2,
    },
  ],
  'chapters': [
    <String, dynamic>{
      'id': 'isha_ch_1',
      'scriptureId': 'isha',
      'chapterNumber': 1,
      'titleEnglish': 'Chapter 1',
      'titleSanskrit': 'प्रथमोऽध्यायः',
    },
  ],
  'verses': [
    <String, dynamic>{
      'id': 'isha_001',
      'scriptureId': 'isha',
      'chapterNumber': 1,
      'verseNumber': 1,
      'sanskritVerse': 'ईशा वास्यमिदं सर्वम्',
      'asItIsMeaning': ishaMeaning,
    },
    <String, dynamic>{
      'id': 'isha_002',
      'scriptureId': 'isha',
      'chapterNumber': 1,
      'verseNumber': 2,
      'sanskritVerse': 'कुर्वन्नेवेह कर्माणि',
      'asItIsMeaning': 'Doing karma here',
    },
  ],
};

Json _manifestFor(
  String version,
  Json data, {
  String releaseMode = 'full',
  String? baseVersion,
  String? fullSnapshotVersion,
}) => {
  'version': version,
  'status': 'published',
  'schemaVersion': 1,
  'releaseMode': releaseMode,
  'baseVersion': ?baseVersion,
  'fullSnapshotVersion': ?fullSnapshotVersion,
  'counts': {
    for (final name in contentCollections) name: (data[name] as List).length,
  },
  'hashes': {
    for (final name in contentCollections)
      name: sha256
          .convert(
            utf8.encode(
              ([...data[name] as List]..sort(
                    (a, b) => (a['id'] as String).compareTo(b['id'] as String),
                  ))
                  .map((row) => '${canonicalJson(row)}\n')
                  .join(),
            ),
          )
          .toString(),
  },
};

class _FakeReleaseSource implements IncrementalContentReleaseSource {
  final Map<String, Json> snapshots = {};
  final Map<String, Json> manifests = {};
  final Map<String, List<Json>> deltas = {};
  late Json latestManifest;

  @override
  Future<Json?> latest() async => latestManifest;

  @override
  Future<Json?> releaseManifest(String version) async => manifests[version];

  @override
  Future<Uint8List> downloadBundleBytes(String url) async =>
      throw const SocketException('no bundle needed');

  @override
  Future<List<Json>> page(
    String version,
    String collection,
    String? after,
  ) async {
    if (collection == 'delta') {
      return List<Json>.from(
        (deltas[version] ?? const <Json>[])
            .where(
              (row) =>
                  after == null || (row['id'] as String).compareTo(after) > 0,
            )
            .take(250),
      );
    }
    return List<Json>.from(
      (snapshots[version]![collection] as List)
          .where(
            (row) =>
                after == null || (row['id'] as String).compareTo(after) > 0,
          )
          .take(250),
    );
  }

  @override
  Stream<String?> watchVersions() => const Stream.empty();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Offline delta deletion sync across release, prefs cache, and Drift DB', () {
    late Directory tempDir;
    late File cacheFile;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('atmadeepa-del-sync-');
      cacheFile = File('${tempDir.path}/content_release_v1.json');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test(
      'ContentReleaseService accepts and persists delta release that deletes scriptures even when bundled has more verses',
      () async {
        final v1Data = _corpusWithTwoScriptures();
        final v2Data = _corpusAfterDeletingSwasthani();
        final bundled = LocalCatalog.fromJson(v1Data); // 4 verses

        final source = _FakeReleaseSource();
        source.snapshots['1.0.0'] = v1Data;
        source.manifests['1.0.0'] = _manifestFor('1.0.0', v1Data);
        source.manifests['1.0.1'] = _manifestFor(
          '1.0.1',
          v2Data,
          releaseMode: 'delta',
          baseVersion: '1.0.0',
          fullSnapshotVersion: '1.0.0',
        );
        source.deltas['1.0.1'] = [
          {
            'id': 'op_01',
            'collection': 'scriptures',
            'op': 'delete',
            'docId': 'swasthani_brata_katha',
          },
          {
            'id': 'op_02',
            'collection': 'chapters',
            'op': 'delete',
            'docId': 'swasthani_ch_1',
          },
          {
            'id': 'op_03',
            'collection': 'verses',
            'op': 'delete',
            'docId': 'swasthani_001',
          },
          {
            'id': 'op_04',
            'collection': 'verses',
            'op': 'delete',
            'docId': 'swasthani_002',
          },
          {
            'id': 'op_05',
            'collection': 'verses',
            'op': 'upsert',
            'docId': 'isha_001',
            'data': (v2Data['verses'] as List).first,
          },
        ];

        // Start from v1.0.0 on phone (4 verses including Swasthani)
        source.latestManifest = source.manifests['1.0.0']!;
        final service = ContentReleaseService(
          source: source,
          cacheFile: () async => cacheFile,
          bundledCatalog: () async => bundled,
        );
        await service.load();
        await service.checkForUpdates();
        expect(service.downloadedVersion, '1.0.0');
        service.markApplied();

        // Publish delta 1.0.1 deleting Swasthani (2 verses < 4 bundled verses!)
        source.latestManifest = source.manifests['1.0.1']!;
        await service.checkForUpdates();

        expect(service.status, ScriptureSyncStatus.ready);
        expect(service.downloadedVersion, '1.0.1');
        expect(
          service.pendingCatalog!.scriptures.map((s) => s.id).toList(),
          ['isha'],
        );
        expect(
          service.pendingCatalog!.findPassage('swasthani_001'),
          isNull,
        );
        expect(
          service.pendingCatalog!.findPassage('isha_001')!.meaning,
          'Updated meaning',
        );

        // Cold restart while bundled STILL has 4 verses (Swasthani):
        // must load cached 1.0.1 (2 verses) and NOT purge it!
        final restarted = ContentReleaseService(
          source: source,
          cacheFile: () async => cacheFile,
          bundledCatalog: () async => bundled,
        );
        final loadedOnRestart = await restarted.load();
        expect(restarted.installedVersion, '1.0.1');
        expect(loadedOnRestart.scriptures.map((s) => s.id).toList(), ['isha']);
        expect(loadedOnRestart.findPassage('swasthani_001'), isNull);

        service.dispose();
        restarted.dispose();
      },
    );

    test(
      'AppController.applyScriptureUpdate syncs deletions into Drift SQLite DB and prunes SharedPreferences live cache without losing user data',
      () async {
        final v1Data = _corpusWithTwoScriptures();
        final v2Data = _corpusAfterDeletingSwasthani();
        final v1Catalog = LocalCatalog.fromJson(v1Data);

        final prefs = _InMemoryPrefs();
        // Pre-seed stale live SharedPreferences cache with swasthani_brata_katha
        await prefs.setString(
          'atmadeepa_cached_live_scriptures_v1',
          jsonEncode(v1Data['scriptures']),
        );
        await prefs.setString(
          'atmadeepa_cached_live_chapters_v1',
          jsonEncode(v1Data['chapters']),
        );
        await prefs.setString(
          'atmadeepa_cached_live_verses_v1',
          jsonEncode(v1Data['verses']),
        );

        final db = AppDatabase(NativeDatabase.memory());
        await DatabaseSeeder(db).syncCatalogToDatabase(
          v1Catalog,
          contentVersion: '1.0.0',
          force: true,
        );
        await db.toggleBookmark('isha_001', note: 'Keep user bookmark');
        await db.saveReflection(
          verseId: 'isha_001',
          noteText: 'Personal reflection stays safe',
        );

        expect(
          (await db.getAllScriptures()).map((s) => s.id).toSet(),
          {'isha', 'swasthani_brata_katha'},
        );

        final source = _FakeReleaseSource();
        source.snapshots['1.0.1'] = v2Data;
        source.latestManifest = _manifestFor('1.0.1', v2Data);
        final releaseService = ContentReleaseService(
          source: source,
          cacheFile: () async => cacheFile,
          bundledCatalog: () async => v1Catalog,
        );
        await releaseService.load();
        final databaseContent = DatabaseContentService(prefs: prefs);

        final app = AppController(
          v1Catalog,
          contentSync: releaseService,
          databaseContent: databaseContent,
          database: db,
        );
        app.lastScriptureId = 'swasthani_brata_katha';
        app.currentId = 'swasthani_001';

        await releaseService.checkForUpdates();
        expect(releaseService.status, ScriptureSyncStatus.ready);

        app.applyScriptureUpdate();
        // Allow async reconcile & Drift transaction to finish
        await Future<void>.delayed(const Duration(milliseconds: 120));

        // 1. In-memory catalog updated and selection recovered
        expect(app.catalog.scriptures.map((s) => s.id).toList(), ['isha']);
        expect(app.lastScriptureId, 'isha');
        expect(app.currentId, 'isha_001');

        // 2. Legacy duplicated SQLite corpus tables are cleared cleanly (single
        // source of truth is LocalCatalog/release cache), while user data stays intact.
        expect(await db.getAllScriptures(), isEmpty);
        expect(
          await db.getChaptersForScripture('swasthani_brata_katha'),
          isEmpty,
        );
        expect(
          await db.getVersesForScripture('swasthani_brata_katha'),
          isEmpty,
        );

        // 3. Direct DatabaseSeeder delta sync still handles updates & deletions
        final directDb = AppDatabase(NativeDatabase.memory());
        await DatabaseSeeder(directDb).syncCatalogToDatabase(
          v1Catalog,
          contentVersion: '1.0.0',
          force: true,
        );
        await DatabaseSeeder(directDb).syncCatalogToDatabase(
          app.catalog as LocalCatalog,
          contentVersion: '1.0.1',
          force: true,
        );
        expect(
          (await directDb.getAllScriptures()).map((s) => s.id).toList(),
          ['isha'],
        );
        final updatedDirectIsha = await directDb.getVerseById('isha_001');
        expect(updatedDirectIsha?.asItIsMeaning, 'Updated meaning');
        await directDb.close();

        // 4. User bookmarks & reflections preserved
        expect(await db.isVerseBookmarked('isha_001'), isTrue);
        final reflection = await db.getReflectionForVerse('isha_001');
        expect(reflection?.noteText, 'Personal reflection stays safe');

        // 5. SharedPreferences live cache no longer resurrects Swasthani
        final rebootCatalog = LocalCatalog.fromJson(v2Data);
        await databaseContent.restoreCachedContent(rebootCatalog);
        expect(
          rebootCatalog.scriptures.map((s) => s.id).toList(),
          ['isha'],
        );

        app.dispose();
        await db.close();
      },
    );

    test(
      'LocalCatalog boots fast from split catalog_index.json.gz and lazily hydrates per-scripture files offline',
      () async {
        final fullData = _corpusWithTwoScriptures();
        final cacheRoot = await Directory.systemTemp.createTemp('split-cache-');
        final contentDir = Directory('${cacheRoot.path}/assets/content');
        final scripturesDir = Directory('${contentDir.path}/scriptures');
        await scripturesDir.create(recursive: true);

        final indexJson = {
          'schemaVersion': 2,
          'scriptures': fullData['scriptures'],
          'chapters': fullData['chapters'],
          'dictionary': const <Json>[],
          'concepts': const <Json>[],
          'faqs': const <Json>[],
          'canon': const <Json>[],
        };
        await File('${contentDir.path}/catalog_index.json.gz').writeAsBytes(
          gzip.encode(utf8.encode(jsonEncode(indexJson))),
        );

        for (final scId in ['isha', 'swasthani_brata_katha']) {
          final scVerses = (fullData['verses'] as List)
              .where((v) => v['scriptureId'] == scId)
              .toList();
          final scPayload = {
            'scriptureId': scId,
            'verses': scVerses,
            'reading_blocks': const <Json>[],
            'vidhi_steps': const <Json>[],
          };
          await File('${scripturesDir.path}/$scId.json.gz').writeAsBytes(
            gzip.encode(utf8.encode(jsonEncode(scPayload))),
          );
        }

        CloudAssetManager.instance.resetForTesting(
          cacheDirPath: cacheRoot.path,
          ignoreWorkspace: true,
        );
        try {
          expect(CloudAssetManager.instance.hasScriptureCorpusCached, isTrue);

          final catalog = await LocalCatalog.load(hydrateAllForTests: false);
          expect(catalog.isSplitCatalog, isTrue);
          expect(catalog.scriptures.length, 2);
          // Only first scripture hydrated on cold boot (instant boot, minimal RAM)
          expect(catalog.isScriptureHydrated('isha'), isTrue);
          expect(
            catalog.isScriptureHydrated('swasthani_brata_katha'),
            isFalse,
          );
          expect(catalog.versesFor('isha').length, 2);
          expect(catalog.versesFor('swasthani_brata_katha'), isEmpty);

          // Lazy hydrate remaining scripture on demand or background warmup
          await catalog.hydrateRemainingSplitScriptures();
          expect(
            catalog.isScriptureHydrated('swasthani_brata_katha'),
            isTrue,
          );
          expect(catalog.versesFor('swasthani_brata_katha').length, 2);
        } finally {
          CloudAssetManager.instance.resetForTesting();
          await cacheRoot.delete(recursive: true);
        }
      },
    );
  });
}
