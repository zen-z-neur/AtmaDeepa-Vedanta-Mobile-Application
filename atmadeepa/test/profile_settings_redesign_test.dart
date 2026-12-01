import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/profile_screen.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/cloud_sync_service.dart';
import 'package:atmadeepa/widgets/ai_settings_panel.dart';
import 'package:atmadeepa/widgets/voice_engine_settings.dart';

import 'helpers/backend_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  group('Minimal Profile & Bottom-Sheet Settings Redesign', () {
    testWidgets(
      'renders minimal categorized headings and opens all bottom-up sheets without overflow on narrow 360px screen',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final app = AppController(
          catalog,
          auth: AuthService(identity: TestIdentity()),
          syncService: CloudSyncService(store: TestStore()),
        )..enterPreview();
        addTearDown(app.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: atmaTheme(Brightness.light, AppLanguage.english),
            home: ProfileScreen(app: app),
          ),
        );
        await tester.pumpAndSettle();

        // Main Profile hub stays minimal — no inline VoiceEngine or AiSettingsPanel
        expect(find.text('PROFILE SETTINGS'), findsOneWidget);
        expect(find.text('APP & DEVICE SETTINGS'), findsOneWidget);
        expect(find.text('DEVELOPER OPTIONS'), findsOneWidget);
        expect(find.byType(VoiceEngineSettingsPanel), findsNothing);
        expect(find.byType(AiSettingsPanel), findsNothing);

        Future<void> openAndCloseSheet(
          Key optionKey,
          List<Finder> expectedInside,
        ) async {
          final target = find.byKey(optionKey);
          await tester.ensureVisible(target);
          await tester.tap(target);
          await tester.pumpAndSettle();
          for (final finder in expectedInside) {
            expect(finder, findsWidgets);
          }
          // Close sheet
          await tester.tap(find.byIcon(Icons.close_rounded).last);
          await tester.pumpAndSettle();
        }

        // 1. Reading & Study (Profile / Synced)
        await openAndCloseSheet(const ValueKey('profile_reading_option'), [
          find.text('Synced with your account'),
          find.text('Verse Study Language'),
          find.text('Sanskrit Verse Font'),
          find.text('Verse Layout'),
        ]);

        // 2. Chanting & Audio (Profile / Synced)
        await openAndCloseSheet(const ValueKey('profile_chanting_option'), [
          find.text('Synced with your account'),
          find.byType(VoiceEngineSettingsPanel),
        ]);

        // 3. Study Data & Privacy (Profile / Synced)
        await openAndCloseSheet(const ValueKey('profile_study_data_option'), [
          find.text('Synced with your account'),
          find.text('Saved Verses'),
          find.text('Reset Profile Details'),
        ]);

        // 4. Appearance & Language (Device Only)
        await openAndCloseSheet(const ValueKey('device_appearance_option'), [
          find.text('Native to this device'),
          find.text('Color Theme'),
          find.text('App language'),
          find.text('Date & Calendar System'),
          find.text('Keep Screen Awake'),
        ]);

        // 5. Offline Scriptures (Device Only)
        await openAndCloseSheet(
          const ValueKey('device_offline_scriptures_option'),
          [find.text('Native to this device')],
        );

        // 6. About & Legal
        await openAndCloseSheet(const ValueKey('device_about_option'), [
          find.text('Mission & Heritage'),
          find.text('Privacy Policy'),
          find.text('Terms of Use & Disclaimer'),
        ]);

        // 7. Developer Options & AI (Clearly separated)
        await openAndCloseSheet(const ValueKey('developer_options_option'), [
          find.text('Developer · This device only'),
          find.byType(AiSettingsPanel),
        ]);

        // 8. Edit Seeker Profile sheet on narrow 360px screen (no overflow)
        await tester.ensureVisible(
          find.byKey(const ValueKey('edit_profile_button')),
        );
        await tester.tap(find.byKey(const ValueKey('edit_profile_button')));
        await tester.pumpAndSettle();
        expect(find.text('Edit Seeker Profile'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close_rounded).last);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );

    test(
      'cloud sync persists profile study settings and keeps device-native settings local',
      () async {
        final store = TestStore();
        final auth = AuthService(identity: TestIdentity());
        await auth.init();
        await auth.signUp(
          email: 'sadhaka@vedanta.org',
          password: 'password123',
          displayName: 'Sadhaka',
          age: '30',
          occupation: 'Educator',
        );

        final app = AppController(
          catalog,
          auth: auth,
          syncService: CloudSyncService(store: store),
        );
        addTearDown(app.dispose);
        app.completeAuth(auth.currentUser!);

        // Modify both profile-scoped and device-scoped settings
        app.setReadingLanguage(AppLanguage.nepali);
        app.setSanskritFont('Yatra One');
        app.setTheme(ThemeMode.dark);
        app.setUiLanguage(AppLanguage.hindi);
        app.setKeepAwake(true);

        await app.triggerCloudSync();

        final syncedDoc = store.records[auth.currentUser!.id]!;
        final syncedSettings = syncedDoc['settings'] as Map<String, dynamic>;

        // Profile settings ARE synced
        expect(syncedSettings['readingLanguage'], 'ne');
        expect(syncedSettings['sanskritFont'], 'Yatra One');
        expect(syncedSettings['age'], '30');
        expect(syncedSettings['occupation'], 'Educator');

        // Device-native & developer settings are NOT synced
        expect(syncedSettings.containsKey('theme'), isFalse);
        expect(syncedSettings.containsKey('uiLanguage'), isFalse);
        expect(syncedSettings.containsKey('keepAwake'), isFalse);
        expect(syncedSettings.containsKey('vagdhenuBaseUrl'), isFalse);
        expect(syncedSettings.containsKey('useVagdhenuCloudflareUrl'), isFalse);
      },
    );
  });
}
