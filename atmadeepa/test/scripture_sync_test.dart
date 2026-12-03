import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/home_screen.dart';
import 'package:atmadeepa/services/cloud_asset_manager.dart';
import 'package:atmadeepa/services/connectivity_service.dart';
import 'package:atmadeepa/services/content_release_service.dart';
import 'package:atmadeepa/services/notification_service.dart';
import 'package:atmadeepa/widgets/scripture_sync_card.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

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

    test(
      'watch stream emitting active version during download or when up-to-date does not restart sync',
      () async {
        await service.load();
        service.start();
        // Wait for initial start() check to complete
        await Future<void>.delayed(const Duration(milliseconds: 30));
        service.markApplied();
        final checksAfterInitial = source.checks;
        expect(checksAfterInitial, 1);

        // Emit same version while up-to-date -> zero extra checks
        source.events.add('1.0.0');
        await Future<void>.delayed(const Duration(milliseconds: 30));
        expect(source.checks, checksAfterInitial);

        // Resume while already up-to-date -> zero extra checks
        service.didChangeAppLifecycleState(AppLifecycleState.paused);
        service.didChangeAppLifecycleState(AppLifecycleState.resumed);
        await Future<void>.delayed(const Duration(milliseconds: 30));
        expect(source.checks, checksAfterInitial);

        // Now publish 1.0.1 and emit 1.0.1 while 1.0.1 is already downloading
        source.data = corpus(original: 'शिव');
        source.current = manifest('1.0.1', source.data);
        source.gate = Completer<void>();
        final checking = service.checkForUpdates();
        source.events.add('1.0.1');
        source.events.add('1.0.1');
        source.gate!.complete();
        await checking;
        await Future<void>.delayed(const Duration(milliseconds: 30));
        // Must NOT loop and re-check 1.0.1 after it already downloaded!
        expect(source.checks, checksAfterInitial + 1);
        expect(service.downloadedVersion, '1.0.1');
        expect(service.status, ScriptureSyncStatus.ready);
      },
    );

    test(
      'corrupt primary cache falls back to previous .bak backup without losing synced edition',
      () async {
        await service.load();
        await service.checkForUpdates();
        expect(service.downloadedVersion, '1.0.0');
        service.markApplied();

        // Publish 1.0.1 so 1.0.0 rotates to .bak
        source.data = corpus(original: 'तत्त्वमसि');
        source.current = manifest('1.0.1', source.data);
        await service.checkForUpdates();
        expect(service.downloadedVersion, '1.0.1');
        final backup = File('${cache.path}.bak');
        expect(await backup.exists(), isTrue);

        // Corrupt primary cache file (simulating mid-write crash/corruption)
        await cache.writeAsString('{corrupt-json');

        final restarted = ContentReleaseService(
          cacheFile: () async => cache,
          bundledCatalog: () async =>
              LocalCatalog.fromJson(corpus(original: 'ब्रह्म')),
        );
        final restored = await restarted.load();
        expect(restarted.installedVersion, '1.0.0');
        expect(restored.passages.single.original, 'ॐ');
        // Primary cache is also healed from the verified backup
        expect(await cache.readAsString(), await backup.readAsString());
        restarted.dispose();
      },
    );

    test(
      'already-synced launch checks silently without showing checking state and stops on quota/format error',
      () async {
        // Seed verified 1.0.0 cache first
        await service.load();
        await service.checkForUpdates();
        expect(service.downloadedVersion, '1.0.0');
        service.markApplied();

        // Simulate next launch with cached 1.0.0 already on disk
        final nextSource = Source(corpus());
        final nextLaunch = ContentReleaseService(
          source: nextSource,
          cacheFile: () async => cache,
          bundledCatalog: () async =>
              LocalCatalog.fromJson(corpus(original: 'ब्रह्म')),
        );
        await nextLaunch.load();
        expect(nextLaunch.status, ScriptureSyncStatus.upToDate);

        final emittedStatuses = <ScriptureSyncStatus>[];
        nextLaunch.addListener(() => emittedStatuses.add(nextLaunch.status));
        nextLaunch.start();
        await Future<void>.delayed(const Duration(milliseconds: 40));
        expect(emittedStatuses, isNot(contains(ScriptureSyncStatus.checking)));
        expect(nextLaunch.status, ScriptureSyncStatus.upToDate);
        expect(nextSource.checks, 1);

        // Quota error on silent startup check preserves upToDate without error banner
        nextSource.error = FirebaseException(
          plugin: 'cloud_firestore',
          code: 'resource-exhausted',
        );
        await nextLaunch.checkForUpdates(silent: true);
        expect(nextLaunch.status, ScriptureSyncStatus.upToDate);

        // Explicit check that fails with FormatException blocks repeated background retries for same version
        nextSource.error = null;
        nextSource.current = manifest('1.0.1', nextSource.data);
        nextSource.data = corpus(original: 'tampered');
        await nextLaunch.checkForUpdates();
        expect(nextLaunch.status, ScriptureSyncStatus.error);
        expect(nextLaunch.isRetryBlocked, isTrue);
        final checksAfterFail = nextSource.checks;

        nextSource.events.add('1.0.1');
        nextLaunch.didChangeAppLifecycleState(AppLifecycleState.paused);
        nextLaunch.didChangeAppLifecycleState(AppLifecycleState.resumed);
        await Future<void>.delayed(const Duration(milliseconds: 40));
        expect(nextSource.checks, checksAfterFail);

        // Newer version 1.0.2 unblocks and updates once
        nextSource.data = corpus(original: 'शान्ति');
        nextSource.current = manifest('1.0.2', nextSource.data);
        nextSource.events.add('1.0.2');
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(nextLaunch.downloadedVersion, '1.0.2');
        expect(nextLaunch.status, ScriptureSyncStatus.ready);
        expect(nextSource.checks, checksAfterFail + 1);

        nextLaunch.dispose();
        await nextSource.events.close();
      },
    );
  });

  test(
    'steady-state connectivity polling does not re-trigger scripture sync when already online',
    () async {
      await setup();
      CloudAssetManager.instance.resetForTesting(
        httpClient: MockClient(
          (_) async => http.Response('{"requiredAssets":[]}', 200),
        ),
        cacheDirPath: directory.path,
        ignoreWorkspace: true,
      );
      final catalog = await service.load();
      final connectivity = ConnectivityService(
        initialOnline: true,
        autoStart: false,
        probe: () async => true,
      );
      final app = AppController(
        catalog,
        connectivity: connectivity,
        contentSync: service,
        notifications: _NoopNotifications(),
      );
      app.triggerStartupSync();
      TestWidgetsFlutterBinding.instance.handleBeginFrame(Duration.zero);
      TestWidgetsFlutterBinding.instance.handleDrawFrame();
      await Future<void>.delayed(const Duration(milliseconds: 80));
      final checksAfterStartup = source.checks;
      expect(checksAfterStartup, 1);

      // Background and foreground steady-state checks while online must not restart sync
      await connectivity.checkConnection(notifyWhileChecking: false);
      await connectivity.checkConnection(notifyWhileChecking: true);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(source.checks, checksAfterStartup);

      // Transition offline -> online when status is offline DOES resume sync
      source.error = const SocketException('lost');
      await service.checkForUpdates();
      expect(service.status, ScriptureSyncStatus.offline);
      final checksBeforeReconnect = source.checks;
      source.error = null;
      connectivity.setOffline();
      connectivity.setOnline();
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(source.checks, checksBeforeReconnect + 1);
      expect(service.status, ScriptureSyncStatus.ready);

      app.dispose();
      await source.events.close();
      CloudAssetManager.instance.resetForTesting();
      await directory.delete(recursive: true);
    },
  );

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
      expect(find.text('Applying scripture update'), findsOneWidget);
      expect(find.text('Updating your offline library...'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Scriptures are up to date'), findsOneWidget);
      expect(find.text('Scripture edition updated and ready.'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
      await tester.runAsync(() async {
        await source.events.close();
        CloudAssetManager.instance.resetForTesting();
        await directory.delete(recursive: true);
      });
    },
  );

  testWidgets(
    'home shows minimal update banner before greeting when update is ready and opens bottom sheet',
    (tester) async {
      late AppController app;
      await tester.runAsync(() async {
        await setup();
        app = AppController(
          await service.load(),
          contentSync: service,
          notifications: _NoopNotifications(),
        );
      });
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(home: HomeScreen(app: app)),
      );
      await tester.pump();

      // Hidden when no update is available and not placed at bottom of Home
      expect(find.text('Scripture update available'), findsNothing);
      expect(find.byType(ScriptureSyncCard), findsNothing);

      // Download an update so pendingCatalog becomes non-null
      await tester.runAsync(() => service.checkForUpdates());
      await tester.pump();

      final bannerFinder = find.text('Scripture update available');
      final updateButtonFinder = find.text('Update');
      final greetingFinder = find.textContaining('Seeker');
      expect(bannerFinder, findsOneWidget);
      expect(updateButtonFinder, findsOneWidget);
      expect(greetingFinder, findsOneWidget);

      // Banner appears at the top before the greeting
      expect(
        tester.getTopLeft(bannerFinder).dy,
        lessThan(tester.getTopLeft(greetingFinder.first).dy),
      );

      // Tapping Update opens the bottom settings popup sheet
      await tester.tap(updateButtonFinder);
      await tester.pumpAndSettle();
      expect(find.text('Offline Scriptures'), findsOneWidget);
      expect(find.byType(ScriptureSyncCard), findsOneWidget);
      expect(find.text('Apply update'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
      await tester.runAsync(() async {
        await source.events.close();
        CloudAssetManager.instance.resetForTesting();
        await directory.delete(recursive: true);
      });
    },
  );
}

class _NoopNotifications implements AppNotificationGateway {
  @override
  bool get isSupported => false;

  @override
  Future<bool?> areNotificationsEnabled() async => false;

  @override
  Future<void> cancelAllScheduled() async {}

  @override
  Future<void> initialize({
    required void Function(NotificationPayload payload) onTap,
  }) async {}

  @override
  Future<NotificationDeliveryStatus> inspectDelivery() async =>
      const NotificationDeliveryStatus();

  @override
  Future<void> openBackgroundSettings() async {}

  @override
  Future<void> openSystemNotificationSettings() async {}

  @override
  Future<bool> requestPermissions() async => false;

  @override
  Future<void> scheduleTest(PlannedNotification notification) async {}

  @override
  Future<void> showNow(PlannedNotification notification) async {}

  @override
  Future<void> syncSchedule(
    List<PlannedNotification> notifications, {
    Set<int> retainDueIds = const {},
  }) async {}

  @override
  NotificationPayload? takeInitialLaunchPayload() => null;
}
