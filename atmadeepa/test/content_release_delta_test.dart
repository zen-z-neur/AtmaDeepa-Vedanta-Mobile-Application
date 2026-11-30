import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/services/cloud_asset_manager.dart';
import 'package:atmadeepa/services/content_release_service.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

Json _corpus({int verses = 10, String prefix = 'ॐ'}) => {
  for (final name in contentCollections) name: <Json>[],
  'scriptures': [
    <String, dynamic>{
      'id': 'isha',
      'titleEnglish': 'Isha',
      'titleSanskrit': 'ईशा',
      'category': 'UPANISHADS',
    },
  ],
  'chapters': [
    <String, dynamic>{
      'id': 'isha_ch_1',
      'scriptureId': 'isha',
      'chapterNumber': 1,
    },
  ],
  'verses': [
    for (var i = 1; i <= verses; i++)
      <String, dynamic>{
        'id': 'isha_${i.toString().padLeft(3, '0')}',
        'scriptureId': 'isha',
        'chapterNumber': 1,
        'verseNumber': i,
        'sanskritVerse': '$prefix $i',
      },
  ],
};

Json _manifest(
  String version,
  Json data, {
  String releaseMode = 'full',
  String? baseVersion,
  String? fullSnapshotVersion,
  String? bundleUrl,
  String? bundleSha256,
}) => {
  'version': version,
  'status': 'published',
  'schemaVersion': 1,
  'releaseMode': releaseMode,
  'baseVersion': ?baseVersion,
  'fullSnapshotVersion': ?fullSnapshotVersion,
  'bundleUrl': ?bundleUrl,
  'bundleSha256': ?bundleSha256,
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

class IncrementalFakeSource implements IncrementalContentReleaseSource {
  final Map<String, Json> snapshots = {};
  final Map<String, Json> manifests = {};
  final Map<String, List<Json>> deltas = {};
  final Map<String, Uint8List> bundles = {};
  late Json latestManifest;

  int fullCollectionPageCalls = 0;
  int deltaPageCalls = 0;
  int bundleDownloads = 0;
  bool failBundles = false;

  @override
  Future<Json?> latest() async => latestManifest;

  @override
  Future<Json?> releaseManifest(String version) async => manifests[version];

  @override
  Future<Uint8List> downloadBundleBytes(String url) async {
    bundleDownloads++;
    if (failBundles) throw const SocketException('bundle offline');
    return bundles[url]!;
  }

  @override
  Future<List<Json>> page(
    String version,
    String collection,
    String? after,
  ) async {
    if (collection == 'delta') {
      deltaPageCalls++;
      final ops = deltas[version] ?? const <Json>[];
      return List<Json>.from(
        ops
            .where(
              (row) =>
                  after == null || (row['id'] as String).compareTo(after) > 0,
            )
            .take(250),
      );
    }
    fullCollectionPageCalls++;
    final snap = snapshots[version]!;
    return List<Json>.from(
      (snap[collection] as List)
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

  test(
    'delta release chain patches cached corpus with minimal reads and verifies SHA-256',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'atmadeepa-delta-release-test-',
      );
      final cache = File('${dir.path}/content.json');
      final source = IncrementalFakeSource();

      final c100 = _corpus(verses: 10, prefix: 'ॐ');
      final m100 = _manifest('1.0.0', c100);
      source.snapshots['1.0.0'] = c100;
      source.manifests['1.0.0'] = m100;
      source.latestManifest = m100;

      final service = ContentReleaseService(
        source: source,
        cacheFile: () async => cache,
        bundledCatalog: () async => LocalCatalog.fromJson(_corpus(verses: 1)),
      );

      try {
        await service.load();
        await service.checkForUpdates();
        expect(service.status, ScriptureSyncStatus.ready);
        expect(service.pendingCatalog!.passages.length, 10);
        service.markApplied();

        final baselinePageCalls = source.fullCollectionPageCalls;
        expect(baselinePageCalls, greaterThan(0));

        // Publish v1.0.1 (edit 1 verse + delete 1 verse)
        final c101 = _corpus(verses: 10, prefix: 'ॐ');
        (c101['verses'] as List)[1] = <String, dynamic>{
          'id': 'isha_002',
          'scriptureId': 'isha',
          'chapterNumber': 1,
          'verseNumber': 2,
          'sanskritVerse': 'ॐ संशोधित २',
        };
        (c101['verses'] as List).removeAt(9); // remove isha_010
        final m101 = _manifest(
          '1.0.1',
          c101,
          releaseMode: 'delta',
          baseVersion: '1.0.0',
          fullSnapshotVersion: '1.0.0',
        );
        source.manifests['1.0.1'] = m101;
        source.deltas['1.0.1'] = [
          {
            'id': 'verses__isha_002',
            'collection': 'verses',
            'docId': 'isha_002',
            'op': 'upsert',
            'data': (c101['verses'] as List)[1],
          },
          {
            'id': 'verses__isha_010',
            'collection': 'verses',
            'docId': 'isha_010',
            'op': 'delete',
          },
        ];

        // Publish v1.0.2 (add 1 new verse isha_011)
        final c102 = _corpus(verses: 10, prefix: 'ॐ');
        (c102['verses'] as List)[1] = (c101['verses'] as List)[1];
        (c102['verses'] as List).removeAt(9);
        final v11 = <String, dynamic>{
          'id': 'isha_011',
          'scriptureId': 'isha',
          'chapterNumber': 1,
          'verseNumber': 11,
          'sanskritVerse': 'ॐ नव श्लोक ११',
        };
        (c102['verses'] as List).add(v11);
        final m102 = _manifest(
          '1.0.2',
          c102,
          releaseMode: 'delta',
          baseVersion: '1.0.1',
          fullSnapshotVersion: '1.0.0',
        );
        source.manifests['1.0.2'] = m102;
        source.deltas['1.0.2'] = [
          {
            'id': 'verses__isha_011',
            'collection': 'verses',
            'docId': 'isha_011',
            'op': 'upsert',
            'data': v11,
          },
        ];
        source.latestManifest = m102;

        // Client jumps from 1.0.0 -> 1.0.2 via 2 tiny delta pages, 0 full-collection calls!
        await service.checkForUpdates();
        expect(service.status, ScriptureSyncStatus.ready);
        expect(source.fullCollectionPageCalls, baselinePageCalls);
        expect(source.deltaPageCalls, 2);
        expect(service.downloadedVersion, '1.0.2');
        expect(service.pendingCatalog!.passages.length, 10);
        expect(
          service.pendingCatalog!.findPassage('isha_002')!.original,
          'ॐ संशोधित २',
        );
        expect(service.pendingCatalog!.findPassage('isha_010'), isNull);
        expect(
          service.pendingCatalog!.findPassage('isha_011')!.original,
          'ॐ नव श्लोक ११',
        );
      } finally {
        service.dispose();
        await dir.delete(recursive: true);
      }
    },
  );

  test(
    'fresh install downloads verified gzip bundle in 1 HTTP call (0 Firestore collection pages)',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'atmadeepa-bundle-release-test-',
      );
      final cache = File('${dir.path}/content.json');
      final source = IncrementalFakeSource();

      final c105 = _corpus(verses: 12, prefix: 'बण्डल');
      final gzBytes = Uint8List.fromList(gzip.encode(utf8.encode(jsonEncode(c105))));
      final gzSha = sha256.convert(gzBytes).toString();
      const url = 'https://example.test/ui_fixture.json.gz';
      source.bundles[url] = gzBytes;
      source.latestManifest = _manifest(
        '1.0.5',
        c105,
        releaseMode: 'delta',
        baseVersion: '1.0.4',
        fullSnapshotVersion: '1.0.0',
        bundleUrl: url,
        bundleSha256: gzSha,
      );

      final service = ContentReleaseService(
        source: source,
        cacheFile: () async => cache,
        bundledCatalog: () async => LocalCatalog.fromJson(_corpus(verses: 1)),
      );

      await service.load();
      await service.checkForUpdates();

      expect(service.status, ScriptureSyncStatus.ready);
      expect(source.bundleDownloads, 1);
      expect(source.fullCollectionPageCalls, 0);
      expect(service.pendingCatalog!.passages.length, 12);
      expect(
        service.pendingCatalog!.findPassage('isha_012')!.original,
        'बण्डल 12',
      );

      service.dispose();
      await dir.delete(recursive: true);
    },
  );

  test(
    'fresh install with App Data bundle at fullSnapshotVersion patches multi-hop deltas with 0 full-collection reads',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'atmadeepa-appdata-delta-test-',
      );
      final assetDir = await Directory.systemTemp.createTemp(
        'atmadeepa-appdata-assets-',
      );
      final cache = File('${dir.path}/content.json');
      final source = IncrementalFakeSource();

      final c100 = _corpus(verses: 10, prefix: 'ॐ');
      final appBundleFile = File(
        '${assetDir.path}/${CloudAssetManager.scriptureCorpusAssetKey}',
      );
      appBundleFile.parent.createSync(recursive: true);
      appBundleFile.writeAsBytesSync(gzip.encode(utf8.encode(jsonEncode(c100))));

      CloudAssetManager.instance.resetForTesting(
        cacheDirPath: assetDir.path,
        ignoreWorkspace: true,
      );

      final c101 = _corpus(verses: 10, prefix: 'ॐ');
      (c101['verses'] as List)[0] = <String, dynamic>{
        'id': 'isha_001',
        'scriptureId': 'isha',
        'chapterNumber': 1,
        'verseNumber': 1,
        'sanskritVerse': 'ॐ १ नव',
      };
      final m101 = _manifest(
        '1.0.1',
        c101,
        releaseMode: 'delta',
        baseVersion: '1.0.0',
        fullSnapshotVersion: '1.0.0',
      );

      final c102 = _corpus(verses: 11, prefix: 'ॐ');
      (c102['verses'] as List)[0] = (c101['verses'] as List)[0];
      final m102 = _manifest(
        '1.0.2',
        c102,
        releaseMode: 'delta',
        baseVersion: '1.0.1',
        fullSnapshotVersion: '1.0.0',
      );

      source.manifests['1.0.1'] = m101;
      source.manifests['1.0.2'] = m102;
      source.deltas['1.0.1'] = [
        {
          'id': 'verses__isha_001',
          'collection': 'verses',
          'docId': 'isha_001',
          'op': 'upsert',
          'data': (c101['verses'] as List)[0],
        },
      ];
      source.deltas['1.0.2'] = [
        {
          'id': 'verses__isha_011',
          'collection': 'verses',
          'docId': 'isha_011',
          'op': 'upsert',
          'data': (c102['verses'] as List)[10],
        },
      ];
      source.latestManifest = m102;

      final service = ContentReleaseService(
        source: source,
        cacheFile: () async => cache,
        bundledCatalog: () async => LocalCatalog.fromJson(_corpus(verses: 1)),
      );

      try {
        await service.load();
        await service.checkForUpdates();

        expect(service.status, ScriptureSyncStatus.ready);
        expect(source.fullCollectionPageCalls, 0);
        expect(source.deltaPageCalls, 3);
        expect(service.downloadedVersion, '1.0.2');
        expect(service.pendingCatalog!.passages.length, 11);
        expect(
          service.pendingCatalog!.findPassage('isha_001')!.original,
          'ॐ १ नव',
        );
      } finally {
        service.dispose();
        CloudAssetManager.instance.resetForTesting();
        await dir.delete(recursive: true);
        await assetDir.delete(recursive: true);
      }
    },
  );
}
