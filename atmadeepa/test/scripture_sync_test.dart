import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/services/content_release_service.dart';
import 'package:atmadeepa/widgets/scripture_sync_card.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Json corpus({int verses = 1, String original = 'ॐ'}) => {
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
        'sanskritVerse': original,
      },
  ],
};

Json manifest(String version, Json data) => {
  'version': version,
  'status': 'published',
  'schemaVersion': 1,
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

class Source implements ContentReleaseSource {
  Source(this.data, {String version = '1.0.0'})
    : current = manifest(version, data);
  Json data;
  Json? current;
  Object? error;
  Completer<void>? gate;
  int checks = 0, pages = 0;
  int? failOnPage;
  final events = StreamController<String?>.broadcast();
  @override
  Future<Json?> latest() async {
    checks++;
    if (gate != null) await gate!.future;
    if (error != null) throw error!;
    return current;
  }

  @override
  Future<List<Json>> page(
    String version,
    String collection,
    String? after,
  ) async {
    pages++;
    if (pages == failOnPage) throw const SocketException('connection lost');
    if (error != null) throw error!;
    return List<Json>.from(
      (data[collection] as List)
          .where(
            (row) =>
                after == null || (row['id'] as String).compareTo(after) > 0,
          )
          .take(250),
    );
  }

  @override
  Stream<String?> watchVersions() => events.stream;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  late File cache;
  late Source source;
  late ContentReleaseService service;
  Future<void> setup() async {
    directory = await Directory.systemTemp.createTemp(
      'atmadeepa-content-test-',
    );
    cache = File('${directory.path}/content.json');
    source = Source(corpus());
    service = ContentReleaseService(
      source: source,
      cacheFile: () async => cache,
      bundledCatalog: () async =>
          LocalCatalog.fromJson(corpus(original: 'ब्रह्म')),
    );
  }

  Future<void> cleanup() async {
    service.dispose();
    await source.events.close();
    await directory.delete(recursive: true);
  }

  group('verified scripture delivery', () {
    setUp(setup);
    tearDown(cleanup);

    test('first opening is immediately readable offline; published download persists for next launch', () async {
      final initial = await service.load();
      expect(initial.passages.single.original, 'ब्रह्म');
      expect(source.checks, 0);
      final states = <ScriptureSyncStatus>[];
      service.addListener(() => states.add(service.status));
      await service.checkForUpdates();
      expect(
        states,
        containsAllInOrder([
          ScriptureSyncStatus.checking,
          ScriptureSyncStatus.downloading,
          ScriptureSyncStatus.ready,
        ]),
      );
      expect(initial.passages.single.original, 'ब्रह्म');
      expect(service.pendingCatalog!.passages.single.original, 'ॐ');
      expect(service.progress, 1);
      expect(service.lastSyncedAt, isNotNull);
      final restart = ContentReleaseService(
        cacheFile: () async => cache,
        bundledCatalog: () async => initial,
      );
      expect((await restart.load()).passages.single.original, 'ॐ');
      expect(restart.installedVersion, '1.0.0');
      expect(restart.lastSyncedAt, isNotNull);
      restart.dispose();
    });

    test(
      'offline startup and reconnect preserve content and permit retry',
      () async {
        await service.load();
        source.error = const SocketException('offline');
        await service.checkForUpdates();
        expect(service.status, ScriptureSyncStatus.offline);
        expect(await cache.exists(), false);
        source.error = null;
        await service.checkForUpdates();
        expect(service.status, ScriptureSyncStatus.ready);
      },
    );

    test(
      'same version avoids downloading; overlapping checks share one operation',
      () async {
        await service.load();
        source.gate = Completer<void>();
        final first = service.checkForUpdates();
        final second = service.checkForUpdates();
        source.gate!.complete();
        await Future.wait([first, second]);
        expect(source.checks, 1);
        service.markApplied();
        final pages = source.pages;
        await service.checkForUpdates();
        expect(source.pages, pages);
        expect(service.status, ScriptureSyncStatus.upToDate);
      },
    );

    test('tampered download leaves prior verified disk cache and pending edition intact', () async {
      await service.load();
      await service.checkForUpdates();
      final saved = await cache.readAsString();
      source.current = manifest('1.0.1', source.data);
      source.data = corpus(original: 'बदलाव');
      await service.checkForUpdates();
      expect(service.status, ScriptureSyncStatus.error);
      expect(await cache.readAsString(), saved);
      expect(service.downloadedVersion, '1.0.0');
      expect(service.pendingCatalog!.passages.single.original, 'ॐ');
    });

    test(
      'interrupted replacement download retains the entire previous cache',
      () async {
        await service.load();
        await service.checkForUpdates();
        service.markApplied();
        final saved = await cache.readAsString();
        source.data = corpus(verses: 251);
        source.current = manifest('1.0.1', source.data);
        source.failOnPage = source.pages + 2;
        await service.checkForUpdates();
        expect(service.status, ScriptureSyncStatus.offline);
        expect(service.downloadedVersion, '1.0.0');
        expect(await cache.readAsString(), saved);
        source.failOnPage = null;
        await service.checkForUpdates();
        expect(service.pendingCatalog!.passages.length, 251);
      },
    );

    test('corrupt disk cache falls back to the bundled edition', () async {
      await cache.writeAsString('{broken');
      final initial = await service.load();
      expect(initial.passages.single.original, 'ब्रह्म');
      expect(service.installedVersion, isNull);
      await service.checkForUpdates();
      expect(service.status, ScriptureSyncStatus.ready);
    });

    test(
      'pagination handles complete pages and rollback replaces a newer edition',
      () async {
        source.data = corpus(verses: 251);
        source.current = manifest('2.0.0', source.data);
        await service.load();
        await service.checkForUpdates();
        expect(service.pendingCatalog!.passages.length, 251);
        expect(source.pages, 8);
        service.markApplied();
        source.data = corpus();
        source.current = manifest('1.0.0', source.data);
        await service.checkForUpdates();
        expect(service.pendingCatalog!.passages.length, 1);
        expect(service.downloadedVersion, '1.0.0');
      },
    );

    test(
      'manifest listener downloads later publications and resume rechecks',
      () async {
        await service.load();
        service.start();
        await service.checkForUpdates();
        service.markApplied();
        source.current = manifest('1.0.1', source.data);
        final ready = Completer<void>();
        service.addListener(() {
          if (service.downloadedVersion == '1.0.1' && !ready.isCompleted) {
            ready.complete();
          }
        });
        source.events.add('1.0.1');
        await ready.future.timeout(const Duration(seconds: 5));
        expect(service.status, ScriptureSyncStatus.ready);
        final checks = source.checks;
        service.didChangeAppLifecycleState(AppLifecycleState.paused);
        service.didChangeAppLifecycleState(AppLifecycleState.resumed);
        await service.checkForUpdates();
        expect(source.checks, greaterThan(checks));
      },
    );

    test(
      'no published release never reports current or discards the bundle',
      () async {
        await service.load();
        source.current = null;
        await service.checkForUpdates();
        expect(service.status, ScriptureSyncStatus.noRelease);
        expect(service.lastSyncedAt, isNull);
      },
    );

    test('applying from Home preserves verse and bookmarks; active reader defers application', () async {
      final catalog = await service.load();
      final app = AppController(catalog, contentSync: service);
      app.savedIds.add('isha_001');
      app.go(Destination.reader);
      await service.checkForUpdates();
      app.applyScriptureUpdate();
      expect(app.current.original, 'ब्रह्म');
      app.go(Destination.home);
      app.applyScriptureUpdate();
      expect(app.current.original, 'ॐ');
      expect(app.current.id, 'isha_001');
      expect(app.savedIds, {'isha_001'});
      expect(service.installedVersion, '1.0.0');
      // AppController owns the service; leave teardown a fresh disposable service.
      app.dispose();
      service = ContentReleaseService();
    });
  });

  testWidgets(
    'sync card shows download state, ready action, current edition and narrow layout',
    (tester) async {
      late AppController app;
      await tester.runAsync(() async {
        await setup();
        app = AppController(await service.load(), contentSync: service);
      });
      tester.view.physicalSize = const Size(360, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ScriptureSyncCard(app: app, detailed: true),
            ),
          ),
        ),
      );
      expect(find.text('Scriptures available offline'), findsOneWidget);
      late Future<void> checking;
      await tester.runAsync(() async {
        source.gate = Completer<void>();
        checking = service.checkForUpdates();
      });
      await tester.pump();
      expect(find.text('Checking scripture updates'), findsOneWidget);
      await tester.runAsync(() async {
        source.gate!.complete();
        await checking;
      });
      await tester.pump();
      expect(find.text('Scripture update ready'), findsOneWidget);
      await tester.tap(find.text('Apply update'));
      await tester.pump();
      expect(find.text('Scriptures are up to date'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
      await tester.runAsync(() async {
        await source.events.close();
        await directory.delete(recursive: true);
      });
    },
  );
}
