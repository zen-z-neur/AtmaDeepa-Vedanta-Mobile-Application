import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/profile_screen.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/cloud_sync_service.dart';
import 'package:atmadeepa/services/connectivity_service.dart';
import 'package:atmadeepa/widgets/seeker_avatar.dart';

import 'helpers/backend_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  group('Offline Profile & Persistence Tests', () {
    test('UserModel supports age and serializes to/from JSON', () {
      final user = UserModel(
        id: 'u1',
        email: 'mumukshu@vedanta.org',
        displayName: 'Sadhaka Anand',
        createdAt: DateTime.utc(2026, 1, 1),
        avatarUrl: 'preset:om',
        seekerTitle: 'Advaita Seeker',
        spiritualIntent: 'Moksha through Self-inquiry',
        gender: 'male',
        age: '29',
        occupation: 'Philosopher',
      );

      final json = user.toJson();
      expect(json['age'], '29');
      expect(json['gender'], 'male');
      expect(json['occupation'], 'Philosopher');

      final restored = UserModel.fromJson(json);
      expect(restored.age, '29');
      expect(restored.gender, 'male');
      expect(restored.displayName, 'Sadhaka Anand');
    });

    test('AuthService saves and retains age and gender in profile', () async {
      final auth = AuthService(identity: TestIdentity());
      await auth.init();

      final result = await auth.signUp(
        email: 'anand@vedanta.org',
        password: 'password123',
        displayName: 'Anand',
        gender: 'male',
        age: '32',
        seekerTitle: 'Mumukshu',
        occupation: 'Educator',
      );

      expect(result.success, isTrue);
      expect(auth.currentUser?.age, '32');
      expect(auth.currentUser?.gender, 'male');
      expect(auth.currentUser?.occupation, 'Educator');

      // Update age offline
      await auth.updateProfile(age: '33');
      expect(auth.currentUser?.age, '33');
    });

    test(
      'Google account connection retains picture and links Google identity',
      () async {
        final auth = AuthService(identity: TestIdentity());
        await auth.init();

        final result = await auth.signInWithGoogle(
          googleEmail: 'google.seeker@gmail.com',
          googleDisplayName: 'Google Seeker',
          googlePhotoUrl: 'https://lh3.googleusercontent.com/test_photo=s96-c',
        );

        expect(result.success, isTrue);
        expect(auth.isGoogleLinked, isTrue);
        expect(auth.currentUser?.email, 'seeker@gmail.com');
        expect(auth.currentUser?.displayName, 'Google Seeker');
        expect(auth.currentUser?.avatarUrl, contains('test_photo'));
      },
    );

    testWidgets('ProfileScreen shows Offline icon on avatar when offline', (
      tester,
    ) async {
      final testIdentity = TestIdentity();
      final auth = AuthService(identity: testIdentity);
      await auth.init();

      await auth.signUp(
        email: 'mumukshu@vedanta.org',
        password: 'password123',
        displayName: 'Mumukshu',
      );

      final connectivity = ConnectivityService(
        initialOnline: false,
        autoStart: false,
      );

      final app = AppController(
        catalog,
        auth: auth,
        connectivity: connectivity,
        syncService: CloudSyncService(store: TestStore()),
      );
      app.completeAuth(auth.currentUser!);

      await tester.pumpWidget(MaterialApp(home: ProfileScreen(app: app)));
      await tester.pumpAndSettle();

      // Check Offline status icon on avatar and account section
      expect(find.byIcon(Icons.cloud_off_rounded), findsAtLeast(1));

      // Switch to online and sync
      connectivity.setOnline();
      await app.syncService.syncUserData(
        auth: auth,
        savedIds: {},
        positions: {},
        settingsSnapshot: {},
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.cloud_done_rounded), findsAtLeast(1));
    });

    testWidgets(
      'SeekerAvatar displays offline indicator when isOffline is true',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SeekerAvatar(
                displayName: 'Sadhaka',
                avatarUrl: 'preset:om',
                isOffline: true,
              ),
            ),
          ),
        );

        expect(find.byIcon(Icons.cloud_off_rounded), findsOneWidget);
      },
    );

    testWidgets(
      'Edit profile bottom sheet displays Age field and saves properly',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final testIdentity = TestIdentity();
        final auth = AuthService(identity: testIdentity);
        await auth.init();

        await auth.signUp(
          email: 'test@vedanta.org',
          password: 'password123',
          displayName: 'Test Seeker',
          age: '25',
        );

        final app = AppController(
          catalog,
          auth: auth,
          syncService: CloudSyncService(),
        );
        app.setUiLanguage(AppLanguage.english);
        app.completeAuth(auth.currentUser!);

        await tester.pumpWidget(MaterialApp(home: ProfileScreen(app: app)));
        await tester.pumpAndSettle();

        // Open Edit Profile Sheet
        await tester.tap(find.byKey(const ValueKey('edit_profile_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('profile_age_field')), findsOneWidget);

        // Edit age and verify save
        await tester.enterText(
          find.byKey(const ValueKey('profile_age_field')),
          '26',
        );
        await tester.ensureVisible(find.text('Save Profile Changes'));
        await tester.tap(find.text('Save Profile Changes'));
        await tester.pumpAndSettle();

        expect(auth.currentUser?.age, '26');
      },
    );

    testWidgets(
      'ProfileScreen keeps signed-in account view clean without error or offline icons when online with background sync error',
      (tester) async {
        final testIdentity = TestIdentity();
        final auth = AuthService(identity: testIdentity);
        await auth.init();

        await auth.signUp(
          email: 'online@vedanta.org',
          password: 'password123',
          displayName: 'Online Seeker',
        );

        final connectivity = ConnectivityService(
          initialOnline: true,
          autoStart: false,
        );
        final failingStore = TestStore()..fail = true;
        final syncService = CloudSyncService(store: failingStore);

        final app = AppController(
          catalog,
          auth: auth,
          connectivity: connectivity,
          syncService: syncService,
        );
        app.setUiLanguage(AppLanguage.english);
        app.completeAuth(auth.currentUser!);

        await syncService.syncUserData(
          auth: auth,
          savedIds: {'a'},
          positions: {},
          settingsSnapshot: {},
        );
        expect(syncService.status, SyncStatus.error);

        await tester.pumpWidget(MaterialApp(home: ProfileScreen(app: app)));
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.cloud_off_rounded), findsNothing);
        expect(find.byIcon(Icons.sync_problem_rounded), findsNothing);
        expect(find.byIcon(Icons.refresh_rounded), findsNothing);
        expect(find.byIcon(Icons.cloud_done_rounded), findsOneWidget);
      },
    );

    test(
      'mergePrivateSettings treats dipa maps with reordered keys as equal',
      () {
        final merged = mergePrivateSettings(
          {
            'dipa': {'balance': 1276, 'streak': 3},
          },
          {
            'dipa': {'streak': 4, 'balance': 1280},
            '_walletBaseline': {'streak': 3, 'balance': 1276},
          },
          false,
        );
        expect(merged['dipa'], {'streak': 4, 'balance': 1280});
      },
    );
  });
}
