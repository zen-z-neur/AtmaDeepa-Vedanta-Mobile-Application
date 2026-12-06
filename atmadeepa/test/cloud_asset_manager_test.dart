import 'dart:convert';
import 'dart:io';

import 'package:atmadeepa/services/cloud_asset_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('cloud_asset_test_');
    CloudAssetManager.instance.isAssetsCachedOverride = null;
    CloudAssetManager.instance.ignoreWorkspaceFiles = false;
  });

  tearDown(() {
    CloudAssetManager.instance.isAssetsCachedOverride = null;
    CloudAssetManager.instance.ignoreWorkspaceFiles = false;
    try {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    } catch (_) {}
  });

  group('CloudAssetManager Unit Tests', () {
    test('normalizes relative asset paths correctly', () {
      final manager = CloudAssetManager.instance;
      expect(
        manager.normalizeKey('assets/covers/gita.jpg'),
        'assets/covers/gita.jpg',
      );
      expect(
        manager.normalizeKey('/assets/covers/gita.jpg'),
        'assets/covers/gita.jpg',
      );
      expect(
        manager.normalizeKey('atmadeepa/assets/covers/gita.jpg'),
        'assets/covers/gita.jpg',
      );
      expect(
        manager.normalizeKey('audio/tanpura_chant_bg.mp3'),
        'assets/audio/tanpura_chant_bg.mp3',
      );
      expect(
        manager.normalizeKey(
          'https://raw.githubusercontent.com/zen-z-neur/AtmaDeepa-Vedanta-Mobile-Application/main/cloud_data/covers/gita.jpg',
        ),
        'assets/covers/gita.jpg',
      );
    });

    test('generates raw GitHub cloud_data URLs correctly', () {
      final manager = CloudAssetManager.instance;
      expect(
        manager.getCloudUrl('assets/covers/gita.jpg'),
        'https://raw.githubusercontent.com/zen-z-neur/AtmaDeepa-Vedanta-Mobile-Application/main/cloud_data/covers/gita.jpg',
      );
      expect(
        manager.getCloudUrl('audio/tanpura_chant_bg.mp3'),
        'https://raw.githubusercontent.com/zen-z-neur/AtmaDeepa-Vedanta-Mobile-Application/main/cloud_data/audio/tanpura_chant_bg.mp3',
      );
      expect(
        manager.getCloudUrl(
          'https://raw.githubusercontent.com/zen-z-neur/AtmaDeepa-Vedanta-Mobile-Application/main/cloud_data/covers/gita.jpg',
        ),
        'https://raw.githubusercontent.com/zen-z-neur/AtmaDeepa-Vedanta-Mobile-Application/main/cloud_data/covers/gita.jpg',
      );
    });

    test('isKnownAsset correctly identifies cloud assets', () {
      expect(CloudAssetManager.isKnownAsset('assets/covers/gita.jpg'), isTrue);
      expect(
        CloudAssetManager.isKnownAsset('assets/concepts/concept_adhyasa.jpg'),
        isTrue,
      );
      expect(
        CloudAssetManager.isKnownAsset('assets/inner_states/state_peace.jpg'),
        isTrue,
      );
      expect(
        CloudAssetManager.isKnownAsset('assets/content/ui_fixture.json.gz'),
        isTrue,
      );
      expect(
        CloudAssetManager.isKnownAsset(
          'assets/audio/sadhana/music/classical_indian/raag_bhairav.mp3',
        ),
        isTrue,
      );
      expect(
        CloudAssetManager.isKnownAsset(
          'audio/sadhana/music/modern_instrumental/moonlight.mp3',
        ),
        isTrue,
      );
      expect(
        CloudAssetManager.isKnownAsset('assets/covers/unknown_fake.jpg'),
        isFalse,
      );
    });

    test('streams download to App Data and reports received bytes', () async {
      final mockClient = MockClient((request) async {
        return http.Response.bytes(List<int>.generate(256, (i) => i % 256), 200);
      });

      final manager = CloudAssetManager.instance;
      manager.ignoreWorkspaceFiles = true;
      await manager.initialize(
        client: mockClient,
        customCacheDirPath: tempDir.path,
      );

      var receivedBytes = 0;
      final downloaded = await manager.downloadAsset(
        'assets/covers/test_download.jpg',
        onBytesReceived: (delta) => receivedBytes += delta,
      );
      expect(downloaded, isNotNull);
      expect(downloaded!.existsSync(), isTrue);
      expect(downloaded.lengthSync(), 256);
      expect(receivedBytes, 256);

      // Verify that getCachedFile now finds it
      final cached = manager.getCachedFile('assets/covers/test_download.jpg');
      expect(cached, isNotNull);
      expect(cached!.path, downloaded.path);
    });

    test('decompresses .json.gz from App Data via loadTextAsset', () async {
      final payload = jsonEncode({'hello': 'vedanta'});
      final gzBytes = gzip.encode(utf8.encode(payload));
      final gzFile = File('${tempDir.path}/assets/content/sample.json.gz');
      gzFile.parent.createSync(recursive: true);
      gzFile.writeAsBytesSync(gzBytes);

      final manager = CloudAssetManager.instance;
      manager.ignoreWorkspaceFiles = true;
      await manager.initialize(customCacheDirPath: tempDir.path);

      final text = await manager.loadTextAsset('assets/content/sample.json.gz');
      expect(text, payload);
    });

    test(
      'startup prefetch caches only the essential scripture assets',
      () async {
        final requested = <String>[];
        final manager = CloudAssetManager.instance;
        manager.ignoreWorkspaceFiles = true;
        await manager.initialize(
          client: MockClient((request) async {
            requested.add(request.url.toString());
            return http.Response.bytes([1, 2, 3], 200);
          }),
          customCacheDirPath: tempDir.path,
        );

        final ready = await manager.prefetchAllAssets(
          assets: CloudAssetManager.startupAssets,
        );

        expect(ready, isTrue);
        expect(requested, hasLength(CloudAssetManager.startupAssets.length));
        expect(manager.isStartupContentCached, isTrue);
        expect(manager.isAssetsCached, isFalse);
      },
    );

    test(
      'startup readiness requires both the split index and initial text',
      () async {
        final manager = CloudAssetManager.instance;
        manager.ignoreWorkspaceFiles = true;
        await manager.initialize(customCacheDirPath: tempDir.path);
        final indexFile = File(
          '${tempDir.path}/${CloudAssetManager.splitCatalogIndexAssetKey}',
        )..createSync(recursive: true);
        indexFile.writeAsBytesSync([1]);

        expect(manager.isStartupContentCached, isFalse);

        manager.resetForTesting(
          cacheDirPath: tempDir.path,
          ignoreWorkspace: true,
        );
        await manager.initialize(customCacheDirPath: tempDir.path);
        final scriptureFile = File(
          '${tempDir.path}/assets/content/scriptures/tattvabodha.json.gz',
        )..createSync(recursive: true);
        scriptureFile.writeAsBytesSync([1]);

        expect(manager.isStartupContentCached, isTrue);
      },
    );

    test('CloudDownloadProgress formats MB to 2 decimal places', () {
      const progress = CloudDownloadProgress(
        downloadedBytes: 12 * 1024 * 1024 + 471859,
        totalBytes: 64 * 1024 * 1024 + 283115,
        completedFiles: 10,
        totalFiles: 72,
        currentAssetLabel: 'gita',
      );
      expect(progress.formattedMbProgress, '12.45 MB / 64.27 MB');
      expect(progress.fraction, closeTo(12.45 / 64.27, 0.002));
    });

    test('ensureAudioFile downloads on-demand audio into App Data', () async {
      final mockClient = MockClient((request) async {
        expect(
          request.url.toString(),
          'https://raw.githubusercontent.com/zen-z-neur/AtmaDeepa-Vedanta-Mobile-Application/main/cloud_data/audio/sadhana/music/modern_instrumental/moonlight.mp3',
        );
        return http.Response.bytes(List<int>.filled(64, 7), 200);
      });

      final manager = CloudAssetManager.instance;
      manager.ignoreWorkspaceFiles = true;
      await manager.initialize(
        client: mockClient,
        customCacheDirPath: tempDir.path,
      );

      final audioFile = await manager.ensureAudioFile(
        'audio/sadhana/music/modern_instrumental/moonlight.mp3',
      );
      expect(audioFile, isNotNull);
      expect(audioFile!.existsSync(), isTrue);
      expect(audioFile.lengthSync(), 64);
    });
  });

  group('CloudAssetImage Widget Tests', () {
    testWidgets('renders local cached file when available', (tester) async {
      final dummyFile = File('${tempDir.path}/assets/covers/gita.jpg');
      dummyFile.parent.createSync(recursive: true);
      // Minimal valid 1x1 GIF bytes so Image.file decodes cleanly in tests
      dummyFile.writeAsBytesSync([
        0x47,
        0x49,
        0x46,
        0x38,
        0x39,
        0x61,
        0x01,
        0x00,
        0x01,
        0x00,
        0x80,
        0x00,
        0x00,
        0x00,
        0x00,
        0x00,
        0xff,
        0xff,
        0xff,
        0x21,
        0xf9,
        0x04,
        0x01,
        0x00,
        0x00,
        0x00,
        0x00,
        0x2c,
        0x00,
        0x00,
        0x00,
        0x00,
        0x01,
        0x00,
        0x01,
        0x00,
        0x00,
        0x02,
        0x02,
        0x44,
        0x01,
        0x00,
        0x3b,
      ]);

      final manager = CloudAssetManager.instance;
      await manager.initialize(customCacheDirPath: tempDir.path);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CloudAssetImage(
              assetPath: 'assets/covers/gita.jpg',
              width: 100,
              height: 150,
            ),
          ),
        ),
      );

      expect(find.byType(CloudAssetImage), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
    });
  });
}
