import 'dart:convert';
import 'dart:io';

import 'package:atmadeepa/services/cloud_asset_manager.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'syncAssetsFromManifest handles add, update, delete, and unchanged assets',
    () async {
      final tempDir = await Directory.systemTemp.createTemp('atmadeepa_sync_');
      addTearDown(() async {
        CloudAssetManager.instance.resetForTesting();
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      });

      final unchangedBytes = utf8.encode('unchanged-cover-v1');
      final updatedBytesV1 = utf8.encode('swasthani-cover-v1');
      final updatedBytesV2 = utf8.encode('swasthani-cover-v2-new');
      final addedBytes = utf8.encode('new-scripture-cover-png');
      final deletedBytes = utf8.encode('old-removed-cover');

      String shaOf(List<int> b) => sha256.convert(b).toString();

      var phase = 1;
      final downloadedUrls = <String>[];

      final client = MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/manifest.json')) {
          final assets = phase == 1
              ? [
                  {
                    'key': 'assets/covers/unchanged.jpg',
                    'bytes': unchangedBytes.length,
                    'sha256': shaOf(unchangedBytes),
                  },
                  {
                    'key': 'assets/covers/swasthani_brata_katha.jpg',
                    'bytes': updatedBytesV1.length,
                    'sha256': shaOf(updatedBytesV1),
                  },
                  {
                    'key': 'assets/covers/old_cover.jpg',
                    'bytes': deletedBytes.length,
                    'sha256': shaOf(deletedBytes),
                  },
                ]
              : [
                  {
                    'key': 'assets/covers/unchanged.jpg',
                    'bytes': unchangedBytes.length,
                    'sha256': shaOf(unchangedBytes),
                  },
                  {
                    'key': 'assets/covers/swasthani_brata_katha.jpg',
                    'bytes': updatedBytesV2.length,
                    'sha256': shaOf(updatedBytesV2),
                  },
                  {
                    'key': 'assets/covers/new_purana.png',
                    'bytes': addedBytes.length,
                    'sha256': shaOf(addedBytes),
                  },
                ];
          return http.Response(jsonEncode({'requiredAssets': assets}), 200);
        }

        downloadedUrls.add(request.url.toString());
        if (path.endsWith('/covers/unchanged.jpg')) {
          return http.Response.bytes(unchangedBytes, 200);
        }
        if (path.endsWith('/covers/swasthani_brata_katha.jpg')) {
          return http.Response.bytes(
            phase == 1 ? updatedBytesV1 : updatedBytesV2,
            200,
          );
        }
        if (path.endsWith('/covers/old_cover.jpg')) {
          return http.Response.bytes(deletedBytes, 200);
        }
        if (path.endsWith('/covers/new_purana.png')) {
          return http.Response.bytes(addedBytes, 200);
        }
        return http.Response('Not found', 404);
      });

      final mgr = CloudAssetManager.instance;
      mgr.resetForTesting(
        httpClient: client,
        cacheDirPath: tempDir.path,
        ignoreWorkspace: true,
      );
      await mgr.initialize();

      // Phase 1: Initial sync adds all 3 covers
      final res1 = await mgr.syncAssetsFromManifest();
      expect(res1.added, 3);
      expect(res1.updated, 0);
      expect(res1.deleted, 0);
      expect(
        mgr.getCachedFile('assets/covers/swasthani_brata_katha.jpg')!.readAsBytesSync(),
        updatedBytesV1,
      );
      expect(mgr.getCachedFile('assets/covers/old_cover.jpg'), isNotNull);

      // Phase 2: Update swasthani, add new_purana.png, delete old_cover.jpg, keep unchanged.jpg
      phase = 2;
      downloadedUrls.clear();
      var changedCallbackCount = 0;

      final res2 = await mgr.syncAssetsFromManifest(
        onAssetsChanged: () => changedCallbackCount++,
      );

      expect(res2.added, 1);
      expect(res2.updated, 1);
      expect(res2.deleted, 1);
      expect(res2.unchanged, 1);
      expect(changedCallbackCount, 1);

      // Unchanged file must NOT have been re-downloaded
      expect(
        downloadedUrls.any((u) => u.contains('unchanged.jpg')),
        isFalse,
      );
      // Updated file has new v2 bytes
      expect(
        mgr.getCachedFile('assets/covers/swasthani_brata_katha.jpg')!.readAsBytesSync(),
        updatedBytesV2,
      );
      // Added PNG cover is resolved even if queried as .jpg
      expect(
        mgr.getCachedFile('assets/covers/new_purana.jpg')!.readAsBytesSync(),
        addedBytes,
      );
      // Deleted cover was removed from disk cache
      expect(mgr.getCachedFile('assets/covers/old_cover.jpg'), isNull);
      expect(mgr.assetRevision.value, greaterThanOrEqualTo(2));

      // Phase 3: Simulate pre-existing stale file on disk with NO local index
      final indexFile = File('${tempDir.path}/asset_manifest_index.json');
      if (indexFile.existsSync()) indexFile.deleteSync();
      final staleFile = File('${tempDir.path}/assets/covers/swasthani_brata_katha.jpg');
      staleFile.writeAsBytesSync(updatedBytesV1);
      final revBefore = mgr.assetRevision.value;

      final res3 = await mgr.syncAssetsFromManifest();
      expect(res3.updated, 1);
      expect(staleFile.readAsBytesSync(), updatedBytesV2);
      expect(mgr.assetRevision.value, revBefore + 1);
    },
  );

  test(
    'cached-only manifest sync leaves uncached assets for on-demand loading',
    () async {
      final tempDir = await Directory.systemTemp.createTemp(
        'atmadeepa_cached_sync_',
      );
      addTearDown(() async {
        CloudAssetManager.instance.resetForTesting();
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      });

      final cachedBytes = utf8.encode('cached-cover');
      final missingBytes = utf8.encode('not-yet-cached');
      String shaOf(List<int> bytes) => sha256.convert(bytes).toString();
      final cachedFile = File(
        '${tempDir.path}/assets/covers/cached.jpg',
      )..createSync(recursive: true);
      cachedFile.writeAsBytesSync(cachedBytes);
      final downloadedUrls = <String>[];

      final client = MockClient((request) async {
        if (request.url.path.endsWith('/manifest.json')) {
          return http.Response(
            jsonEncode({
              'requiredAssets': [
                {
                  'key': 'assets/covers/cached.jpg',
                  'sha256': shaOf(cachedBytes),
                },
                {
                  'key': 'assets/covers/missing.jpg',
                  'sha256': shaOf(missingBytes),
                },
              ],
            }),
            200,
          );
        }
        downloadedUrls.add(request.url.toString());
        return http.Response.bytes(missingBytes, 200);
      });

      final manager = CloudAssetManager.instance;
      manager.resetForTesting(
        httpClient: client,
        cacheDirPath: tempDir.path,
        ignoreWorkspace: true,
      );
      await manager.initialize();

      final result = await manager.syncAssetsFromManifest(
        cachedAssetsOnly: true,
      );

      expect(result.added, 0);
      expect(result.unchanged, 1);
      expect(downloadedUrls, isEmpty);
      expect(manager.getCachedFile('assets/covers/missing.jpg'), isNull);
    },
  );

  test(
    'downloadAsset caches external cloud URLs directly into App Data and reuses disk cache',
    () async {
      final tempDir = await Directory.systemTemp.createTemp('atmadeepa_url_');
      addTearDown(() async {
        CloudAssetManager.instance.resetForTesting();
        if (tempDir.existsSync()) await tempDir.delete(recursive: true);
      });

      final imgBytes = utf8.encode('fake-jpg-cover-bytes');
      var hits = 0;
      final client = MockClient((request) async {
        if (request.url.toString() == 'https://cdn.example.org/covers/custom_katha.jpg') {
          hits++;
          return http.Response.bytes(imgBytes, 200);
        }
        return http.Response('Not found', 404);
      });

      final mgr = CloudAssetManager.instance;
      mgr.resetForTesting(
        httpClient: client,
        cacheDirPath: tempDir.path,
        ignoreWorkspace: true,
      );
      await mgr.initialize();

      const remoteUrl = 'https://cdn.example.org/covers/custom_katha.jpg';
      expect(mgr.getCachedFile(remoteUrl), isNull);

      final revBefore = mgr.assetRevision.value;
      final file = await mgr.downloadAsset(remoteUrl);
      expect(file, isNotNull);
      expect(file!.readAsBytesSync(), imgBytes);
      expect(hits, 1);
      expect(mgr.assetRevision.value, revBefore + 1);

      // Second lookup hits App Data cache immediately with 0 additional HTTP requests
      final cached = mgr.getCachedFile(remoteUrl);
      expect(cached, isNotNull);
      final secondCall = await mgr.downloadAsset(remoteUrl);
      expect(secondCall!.path, cached!.path);
      expect(hits, 1);
    },
  );

  test(
    'failed mid-sync preserves existing cached assets and skips stale deletions',
    () async {
      final tempDir = await Directory.systemTemp.createTemp('atmadeepa_fail_');
      addTearDown(() async {
        CloudAssetManager.instance.resetForTesting();
        if (tempDir.existsSync()) await tempDir.delete(recursive: true);
      });

      final coverA = utf8.encode('cover-a-v1');
      final coverB = utf8.encode('cover-b-v1');
      String shaOf(List<int> b) => sha256.convert(b).toString();
      var failPhase = false;

      final client = MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/manifest.json')) {
          final assets = !failPhase
              ? [
                  {
                    'key': 'assets/covers/a.jpg',
                    'bytes': coverA.length,
                    'sha256': shaOf(coverA),
                  },
                  {
                    'key': 'assets/covers/b.jpg',
                    'bytes': coverB.length,
                    'sha256': shaOf(coverB),
                  },
                ]
              : [
                  {
                    'key': 'assets/covers/c_missing.jpg',
                    'bytes': 10,
                    'sha256': 'deadbeef',
                  },
                ];
          return http.Response(jsonEncode({'requiredAssets': assets}), 200);
        }
        if (path.endsWith('/covers/a.jpg')) {
          return http.Response.bytes(coverA, 200);
        }
        if (path.endsWith('/covers/b.jpg')) {
          return http.Response.bytes(coverB, 200);
        }
        return http.Response('Server Error', 500);
      });

      final mgr = CloudAssetManager.instance;
      mgr.resetForTesting(
        httpClient: client,
        cacheDirPath: tempDir.path,
        ignoreWorkspace: true,
      );
      await mgr.initialize();

      final initial = await mgr.syncAssetsFromManifest();
      expect(initial.added, 2);

      // Phase 2 fails to download c_missing.jpg -> must NOT delete a.jpg or b.jpg!
      failPhase = true;
      final failed = await mgr.syncAssetsFromManifest();
      expect(failed.deleted, 0);
      expect(mgr.getCachedFile('assets/covers/a.jpg')!.readAsBytesSync(), coverA);
      expect(mgr.getCachedFile('assets/covers/b.jpg')!.readAsBytesSync(), coverB);
    },
  );
}
