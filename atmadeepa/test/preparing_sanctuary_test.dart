import 'dart:io';

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/preparing_sanctuary_screen.dart';
import 'package:atmadeepa/services/cloud_asset_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  setUp(() {
    CloudAssetManager.instance.isAssetsCachedOverride = null;
    CloudAssetManager.instance.ignoreWorkspaceFiles = false;
  });

  tearDown(() {
    CloudAssetManager.instance.isAssetsCachedOverride = null;
    CloudAssetManager.instance.ignoreWorkspaceFiles = false;
  });

  Widget buildTestScreen(AppController app) {
    return MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: MaterialApp(
        home: AtmaLocaleScope(
          language: app.uiLanguage,
          child: PreparingSanctuaryScreen(app: app),
        ),
      ),
    );
  }

  testWidgets(
    'PreparingSanctuaryScreen renders invocation, title, progress bar, and MB counter',
    (tester) async {
      final app = AppController(catalog);
      CloudAssetManager.instance.isAssetsCachedOverride = false;

      await tester.pumpWidget(buildTestScreen(app));
      await tester.pump();

      // Invocation & Title
      expect(find.text('तपोवनं सज्जीक्रियते'), findsOneWidget);
      expect(find.text('Preparing your sanctuary...'), findsOneWidget);
      expect(
        find.text('Storing scriptures and art for offline contemplation...'),
        findsOneWidget,
      );

      // Progress bar & 2-decimal MB progress readout are rendered
      expect(find.byType(FractionallySizedBox), findsOneWidget);
      final mbFinder = find.byKey(const ValueKey('sanctuary-mb-progress'));
      expect(mbFinder, findsOneWidget);
      final mbText = tester.widget<Text>(mbFinder).data ?? '';
      expect(
        RegExp(r'^\d+\.\d{2} MB / \d+\.\d{2} MB$').hasMatch(mbText),
        isTrue,
      );
      expect(find.text('0%'), findsNothing);

      app.dispose();
    },
  );

  testWidgets(
    'PreparingSanctuaryScreen auto-completes when assets are cached',
    (tester) async {
      final app = AppController(catalog);
      app.stage = StartupStage.preparingSanctuary;
      CloudAssetManager.instance.isAssetsCachedOverride = true;

      await tester.pumpWidget(buildTestScreen(app));
      await tester.pump();
      await tester.pump();

      expect(find.byType(FractionallySizedBox), findsOneWidget);
      expect(find.text('Your sanctuary is ready'), findsOneWidget);

      // Advance past completion delay
      await tester.pump(const Duration(milliseconds: 400));
      expect(app.stage, StartupStage.ready);

      app.dispose();
    },
  );

  testWidgets('AppController routes to preparingSanctuary if not cached', (
    tester,
  ) async {
    final app = AppController(catalog);
    CloudAssetManager.instance.isAssetsCachedOverride = false;

    app.stage = StartupStage.auth;
    app.skipAuth();

    expect(app.stage, StartupStage.preparingSanctuary);

    // Completing sanctuary preparation transitions to ready
    app.completeSanctuaryPreparation();
    expect(app.stage, StartupStage.ready);

    app.dispose();
  });

  testWidgets('AppController routes directly to ready if already cached', (
    tester,
  ) async {
    final app = AppController(catalog);
    CloudAssetManager.instance.isAssetsCachedOverride = true;

    app.stage = StartupStage.auth;
    app.skipAuth();

    expect(app.stage, StartupStage.ready);

    app.dispose();
  });

  testWidgets(
    'PreparingSanctuaryScreen allows Continue Offline on error when scriptures are cached',
    (tester) async {
      final app = AppController(catalog);
      app.stage = StartupStage.preparingSanctuary;
      CloudAssetManager.instance.isAssetsCachedOverride = false;
      CloudAssetManager.instance.ignoreWorkspaceFiles = true;

      // Provide a failing HTTP client to simulate network loss
      final failingClient = MockClient(
        (request) async => throw http.ClientException('Network down'),
      );
      await CloudAssetManager.instance.initialize(
        client: failingClient,
        customCacheDirPath: Directory.systemTemp
            .createTempSync('empty_sanctuary_test_')
            .path,
      );

      await tester.pumpWidget(buildTestScreen(app));
      await tester.pumpAndSettle();

      // When catalog is already loaded, offline fallback allows Continue Offline
      expect(find.text('Continue Offline'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Continue Offline'));
      await tester.pump();

      expect(app.stage, StartupStage.ready);

      app.dispose();
    },
  );

  testWidgets(
    'PreparingSanctuaryScreen requires Retry on fresh install offline with empty catalog',
    (tester) async {
      final app = AppController(LocalCatalog.empty());
      app.stage = StartupStage.preparingSanctuary;
      app.connectivity.setOffline();
      CloudAssetManager.instance.isAssetsCachedOverride = false;
      CloudAssetManager.instance.ignoreWorkspaceFiles = true;
      await CloudAssetManager.instance.initialize(
        customCacheDirPath: Directory.systemTemp
            .createTempSync('fresh_offline_sanctuary_test_')
            .path,
      );

      await tester.pumpWidget(buildTestScreen(app));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Internet connection is required on first launch to download the sacred scripture library to your device.',
        ),
        findsOneWidget,
      );
      expect(find.text('Continue Offline'), findsNothing);
      expect(find.text('Retry'), findsOneWidget);

      app.dispose();
    },
  );
}
