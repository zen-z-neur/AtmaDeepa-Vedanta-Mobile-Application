import 'package:flutter/material.dart';

import 'helpers/backend_fakes.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';

import 'package:atmadeepa/content_catalog.dart';

import 'package:atmadeepa/main.dart';

import 'package:atmadeepa/screens/login_screen.dart';

import 'package:atmadeepa/screens/profile_screen.dart';

import 'package:atmadeepa/services/auth_service.dart';

import 'package:atmadeepa/services/atma_calendar_repository.dart';

import 'package:atmadeepa/services/cloud_sync_service.dart';

import 'package:atmadeepa/services/sadhana_music.dart';

import 'package:atmadeepa/widgets/seeker_avatar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  group('AuthService Unit Tests', () {
    test('starts as guest / unauthenticated before login', () {
      final auth = AuthService(identity: TestIdentity());

      expect(auth.isAuthenticated, isFalse);

      expect(auth.isGuest, isTrue);

      expect(auth.currentUser, isNull);
    });

    test('validates email and password on sign in and sign up', () async {
      final auth = AuthService(identity: TestIdentity());

      final invalidEmail = await auth.signIn(
        email: 'notanemail',

        password: 'password123',
      );

      expect(invalidEmail.success, isFalse);

      expect(invalidEmail.errorMessage, contains('valid email'));

      final shortPass = await auth.signIn(
        email: 'seeker@vedanta.org',

        password: '123',
      );

      expect(shortPass.success, isFalse);

      expect(shortPass.errorMessage, contains('6 characters'));

      final missingName = await auth.signUp(
        email: 'seeker@vedanta.org',

        password: 'password123',

        displayName: '   ',
      );

      expect(missingName.success, isFalse);

      expect(missingName.errorMessage, contains('enter your name'));
    });

    test('successful sign up and sign in flow', () async {
      final auth = AuthService(identity: TestIdentity());

      final signUpResult = await auth.signUp(
        email: 'shankara@advaita.org',

        password: 'brahman_atman',

        displayName: 'Adi Shankara',
      );

      expect(signUpResult.success, isTrue);

      expect(signUpResult.user, isNotNull);

      expect(signUpResult.user!.displayName, 'Adi Shankara');

      expect(signUpResult.user!.email, 'shankara@advaita.org');

      expect(auth.isAuthenticated, isTrue);

      expect(auth.isGuest, isFalse);

      // Duplicate sign up should be rejected

      final duplicate = await auth.signUp(
        email: 'shankara@advaita.org',

        password: 'other_password',

        displayName: 'Shankara',
      );

      expect(duplicate.success, isFalse);

      expect(duplicate.errorMessage, contains('already exists'));

      // Sign out

      await auth.signOut();

      expect(auth.isAuthenticated, isFalse);

      expect(auth.isGuest, isTrue);

      // Sign in with wrong password

      final wrongPass = await auth.signIn(
        email: 'shankara@advaita.org',

        password: 'wrong_password',
      );

      expect(wrongPass.success, isFalse);

      expect(wrongPass.errorMessage, contains('Sign-in failed'));

      // Sign in with correct password

      final correctPass = await auth.signIn(
        email: 'shankara@advaita.org',

        password: 'brahman_atman',
      );

      expect(correctPass.success, isTrue);

      expect(auth.isAuthenticated, isTrue);

      expect(auth.currentUser?.displayName, 'Adi Shankara');
    });

    test('continueAsGuest sets guest seeker user', () async {
      final auth = AuthService(identity: TestIdentity());

      await auth.continueAsGuest();

      expect(auth.currentUser, isNotNull);

      expect(auth.currentUser!.isAnonymous, isTrue);

      expect(auth.isGuest, isTrue);

      expect(auth.isAuthenticated, isFalse);
    });

    test('signInWithGoogle creates and persists Google user', () async {
      final auth = AuthService(identity: TestIdentity());

      final result = await auth.signInWithGoogle(
        googleEmail: 'swami@gmail.com',

        googleDisplayName: 'Swami Vivekananda',
      );

      expect(result.success, isTrue);

      expect(auth.isAuthenticated, isTrue);

      expect(auth.currentUser?.email, 'seeker@gmail.com');

      expect(auth.currentUser?.displayName, 'Google Seeker');
    });

    test('signInWithFacebook creates and persists Facebook user', () async {
      final auth = AuthService(identity: TestIdentity());

      final result = await auth.signInWithFacebook(
        facebookEmail: 'seeker@facebook.com',
        facebookDisplayName: 'Facebook Seeker',
      );

      expect(result.success, isTrue);
      expect(auth.isAuthenticated, isTrue);
      expect(auth.isFacebookLinked, isTrue);
      expect(auth.currentUser?.email, 'seeker@facebook.com');
      expect(auth.currentUser?.displayName, 'Facebook Seeker');
    });

    test(
      'signUp persists avatar, seeker title, and spiritual intent',

      () async {
        final auth = AuthService(identity: TestIdentity());

        final res = await auth.signUp(
          email: 'ramana@arunachala.org',

          password: 'who_am_i_123',

          displayName: 'Ramana Maharshi',

          avatarUrl: 'preset:dipa',

          seekerTitle: 'Jnana Yogi',

          spiritualIntent:
              'Abiding as pure awareness through self-enquiry (Atma-Vichara).',
        );

        expect(res.success, isTrue);

        expect(res.user?.avatarUrl, 'preset:dipa');

        expect(res.user?.seekerTitle, 'Jnana Yogi');

        expect(res.user?.spiritualIntent, contains('self-enquiry'));

        expect(auth.currentUser?.avatarUrl, 'preset:dipa');

        expect(auth.currentUser?.seekerTitle, 'Jnana Yogi');

        expect(auth.currentUser?.spiritualIntent, contains('self-enquiry'));
      },
    );

    test(
      'updateProfile updates profile fields and notifies listeners',

      () async {
        final auth = AuthService(identity: TestIdentity());

        await auth.signUp(
          email: 'totaka@advaita.org',

          password: 'totakashtakam',

          displayName: 'Giri',
        );

        var notified = 0;

        auth.addListener(() => notified++);

        await auth.updateProfile(
          displayName: 'Totakacharya',

          avatarUrl: 'preset:lotus',

          seekerTitle: 'Advaita Acharya',

          spiritualIntent: 'Devotion to Guru and Brahman.',
        );

        expect(notified, greaterThanOrEqualTo(1));

        expect(auth.currentUser?.displayName, 'Totakacharya');

        expect(auth.currentUser?.avatarUrl, 'preset:lotus');

        expect(auth.currentUser?.seekerTitle, 'Advaita Acharya');

        expect(
          auth.currentUser?.spiritualIntent,

          'Devotion to Guru and Brahman.',
        );
      },
    );

    test(
      'guest seeker can customize profile and sacred avatar offline',

      () async {
        final auth = AuthService(identity: TestIdentity());

        await auth.continueAsGuest();

        expect(auth.isGuest, isTrue);

        expect(auth.currentUser?.displayName, 'Guest Seeker');

        await auth.updateProfile(
          displayName: 'Inquiring Sadhaka',

          avatarUrl: 'preset:yogi',

          seekerTitle: 'Mumukshu',

          spiritualIntent: 'Seeking Truth through Vivekachudamani.',
        );

        expect(auth.isGuest, isTrue);

        expect(auth.currentUser?.displayName, 'Inquiring Sadhaka');

        expect(auth.currentUser?.avatarUrl, 'preset:yogi');

        expect(auth.currentUser?.seekerTitle, 'Mumukshu');

        expect(auth.currentUser?.spiritualIntent, contains('Vivekachudamani'));
      },
    );
  });

  group('CloudSyncService Unit Tests', () {
    test(
      'guest sync returns offline status without attempting cloud write',

      () async {
        final auth = AuthService(identity: TestIdentity());

        final sync = CloudSyncService(store: TestStore());

        final result = await sync.syncUserData(
          auth: auth,

          savedIds: {'gita_2_47'},

          positions: {'gita': 'gita_2_47'},

          settingsSnapshot: {'theme': 'dark'},
        );

        expect(result.success, isTrue);

        expect(result.status, SyncStatus.offline);

        expect(sync.status, SyncStatus.offline);
      },
    );

    test('authenticated sync updates status, sets lastSyncedAt and persists record', () async {
      final auth = AuthService(identity: TestIdentity());

      await auth.signUp(
        email: 'gargi@vedanta.org',

        password: 'brahmavidya',

        displayName: 'Gargi Vachaknavi',
      );

      final sync = CloudSyncService(store: TestStore());

      final result = await sync.syncUserData(
        auth: auth,

        savedIds: {'isha_1', 'gita_2_47'},

        positions: {'isha': 'isha_1'},

        settingsSnapshot: {'theme': 'dark', 'fontScale': 1.2},
      );

      expect(result.success, isTrue);

      expect(result.status, SyncStatus.synced);

      expect(sync.status, SyncStatus.synced);

      expect(sync.lastSyncedAt, isNotNull);

      expect(result.itemsSynced, 3); // 2 bookmarks + 1 position
    });
  });

  group('LoginScreen Widget Tests', () {
    testWidgets('renders sign in form with continue without login option', (
      tester,
    ) async {
      final app = AppController(
        catalog,

        auth: AuthService(identity: TestIdentity()),

        syncService: CloudSyncService(store: TestStore()),
      );

      app.stage = StartupStage.auth;

      await tester.pumpWidget(MaterialApp(home: LoginScreen(app: app)));

      await tester.pumpAndSettle();

      expect(find.text('Vedanta · ĀtmaDīpa'), findsOneWidget);

      expect(find.text('Sign In'), findsWidgets);

      expect(find.text('Create Account'), findsOneWidget);

      expect(find.text('Email Address'), findsOneWidget);

      expect(find.text('Password'), findsOneWidget);

      expect(find.text('Continue without login'), findsOneWidget);

      expect(find.byType(TextFormField), findsNWidgets(2)); // email & password
    });

    testWidgets('toggles between Sign In and Create Account modes', (
      tester,
    ) async {
      final app = AppController(
        catalog,

        auth: AuthService(identity: TestIdentity()),

        syncService: CloudSyncService(store: TestStore()),
      );

      app.stage = StartupStage.auth;

      await tester.pumpWidget(MaterialApp(home: LoginScreen(app: app)));

      await tester.pumpAndSettle();

      expect(find.text('Display Name'), findsNothing);

      // Tap Create Account

      await tester.tap(find.text('Create Account'));

      await tester.pumpAndSettle();

      expect(find.text('Display Name'), findsOneWidget);

      // Optional profile fields may be added without changing the auth flow.

      expect(find.text('Email Address'), findsOneWidget);

      expect(find.text('Password'), findsOneWidget);

      expect(
        find.widgetWithText(FilledButton, 'Create Account'),
        findsOneWidget,
      );
    });

    testWidgets('tapping Continue without login advances stage to ready', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 1920);

      tester.view.devicePixelRatio = 1.0;

      addTearDown(tester.view.resetPhysicalSize);

      final app = AppController(
        catalog,

        auth: AuthService(identity: TestIdentity()),

        syncService: CloudSyncService(store: TestStore()),
      );

      app.stage = StartupStage.auth;

      await tester.pumpWidget(MaterialApp(home: LoginScreen(app: app)));

      await tester.pumpAndSettle();

      await tester.tap(find.text('Continue without login'));

      await tester.pumpAndSettle();

      expect(app.stage, StartupStage.ready);

      expect(app.authSkipped, isTrue);

      expect(app.auth.isGuest, isTrue);
    });

    testWidgets(
      'successful login advances app stage to ready and authenticates',

      (tester) async {
        tester.view.physicalSize = const Size(1080, 1920);

        tester.view.devicePixelRatio = 1.0;

        addTearDown(tester.view.resetPhysicalSize);

        final app = AppController(
          catalog,

          auth: AuthService(identity: TestIdentity()),

          syncService: CloudSyncService(store: TestStore()),
        );

        await app.auth.signUp(
          email: 'nachiketa@vedanta.org',

          password: 'yama_boons123',

          displayName: 'Nachiketa',
        );

        await app.auth.signOut();

        app.stage = StartupStage.auth;

        await tester.pumpWidget(MaterialApp(home: LoginScreen(app: app)));

        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextFormField, 'seeker@vedanta.org'),

          'nachiketa@vedanta.org',
        );

        await tester.enterText(
          find.widgetWithText(TextFormField, '••••••••'),

          'yama_boons123',
        );

        // Tap Sign In

        await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));

        await tester.pumpAndSettle();

        expect(app.stage, StartupStage.ready);

        expect(app.authCompleted, isTrue);

        expect(app.auth.isAuthenticated, isTrue);

        expect(app.auth.currentUser?.email, 'nachiketa@vedanta.org');
      },
    );

    testWidgets('tapping Sign in with Google logs in and advances to ready', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 1920);

      tester.view.devicePixelRatio = 1.0;

      addTearDown(tester.view.resetPhysicalSize);

      final app = AppController(
        catalog,

        auth: AuthService(identity: TestIdentity()),

        syncService: CloudSyncService(store: TestStore()),
      );

      app.stage = StartupStage.auth;

      await tester.pumpWidget(MaterialApp(home: LoginScreen(app: app)));

      await tester.pumpAndSettle();

      expect(find.text('Sign in with Google'), findsOneWidget);

      await tester.tap(find.text('Sign in with Google'));

      await tester.pumpAndSettle();

      expect(app.stage, StartupStage.ready);

      expect(app.authCompleted, isTrue);

      expect(app.auth.isAuthenticated, isTrue);

      expect(app.auth.currentUser?.email, 'seeker@gmail.com');
    });

    testWidgets('hides Facebook sign-in option on LoginScreen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final app = AppController(
        catalog,
        auth: AuthService(identity: TestIdentity()),
        syncService: CloudSyncService(store: TestStore()),
      );
      app.stage = StartupStage.auth;

      await tester.pumpWidget(MaterialApp(home: LoginScreen(app: app)));
      await tester.pumpAndSettle();

      expect(find.text('Sign in with Facebook'), findsNothing);
      expect(find.text('Sign in with Google'), findsOneWidget);
    });
  });

  group('ProfileScreen Widget Tests', () {
    testWidgets('displays guest mode information and login prompt when guest', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 1920);

      tester.view.devicePixelRatio = 1.0;

      addTearDown(tester.view.resetPhysicalSize);

      final app = AppController(
        catalog,

        auth: AuthService(identity: TestIdentity()),

        syncService: CloudSyncService(store: TestStore()),
      )..enterPreview();

      await tester.pumpWidget(MaterialApp(home: ProfileScreen(app: app)));

      await tester.pumpAndSettle();

      expect(find.text('Profile'), findsOneWidget);

      expect(find.text('Guest Seeker'), findsOneWidget);

      expect(find.text('Guest / Offline Only'), findsOneWidget);

      expect(find.text('Sign In'), findsOneWidget);

      expect(find.text('PROFILE SETTINGS'), findsOneWidget);

      expect(find.text('APP & DEVICE SETTINGS'), findsOneWidget);

      expect(find.text('Study Data & Privacy'), findsOneWidget);
    });

    testWidgets('displays user profile and cloud sync when authenticated', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 1920);

      tester.view.devicePixelRatio = 1.0;

      addTearDown(tester.view.resetPhysicalSize);

      final app = AppController(
        catalog,

        auth: AuthService(identity: TestIdentity()),

        syncService: CloudSyncService(store: TestStore()),
      )..enterPreview();

      await app.auth.signUp(
        email: 'janaka@vedanta.org',

        password: 'videha_mukti',

        displayName: 'King Janaka',
      );

      app.completeAuth(app.auth.currentUser!);

      await tester.pumpWidget(MaterialApp(home: ProfileScreen(app: app)));

      await tester.pumpAndSettle();

      expect(find.text('King Janaka'), findsOneWidget);

      expect(find.text('janaka@vedanta.org'), findsOneWidget);

      expect(find.text('Signed-in Account'), findsOneWidget);

      // Direct cloud sync operates silently in background without manual sync UI
      expect(
        find.byKey(const ValueKey('profile_check_connection_button')),
        findsNothing,
      );

      await app.triggerCloudSync();

      expect(find.text('Sign Out'), findsNothing);

      expect(app.syncService.lastSyncedAt, isNotNull);

      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.cloud_done_rounded), findsAtLeast(1));
    });

    testWidgets('sign out prompts confirmation and resets to guest', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 1920);

      tester.view.devicePixelRatio = 1.0;

      addTearDown(tester.view.resetPhysicalSize);

      final app = AppController(
        catalog,

        auth: AuthService(identity: TestIdentity()),

        syncService: CloudSyncService(store: TestStore()),
      )..enterPreview();

      await app.auth.signUp(
        email: 'yajnavalkya@vedanta.org',

        password: 'neti_neti_123',

        displayName: 'Yajnavalkya',
      );

      app.completeAuth(app.auth.currentUser!);

      await tester.pumpWidget(MaterialApp(home: ProfileScreen(app: app)));

      await tester.pumpAndSettle();

      final opt = find.byKey(const ValueKey('profile_study_data_option'));
      await tester.ensureVisible(opt);
      await tester.tap(opt);
      await tester.pumpAndSettle();
      final disc = find.byKey(const ValueKey('account_session_disclosure'));
      await tester.ensureVisible(disc);
      await tester.tap(disc);
      await tester.pumpAndSettle();
      final so = find.byKey(const ValueKey('profile_sign_out_button'));
      await tester.ensureVisible(so);
      await tester.tap(so);
      await tester.pumpAndSettle();

      expect(find.text('Stay in your sanctuary?'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('confirm_sign_out_button')));

      await tester.pumpAndSettle();

      expect(app.auth.isAuthenticated, isFalse);

      expect(find.text('Guest Seeker'), findsOneWidget);
    });
  });

  group('SettingsScreen Unified Hub Test', () {
    testWidgets(
      'Settings screen renders unified minimal hub with Profile & Device sections',
      (tester) async {
        final app = AppController(
          catalog,
          auth: AuthService(identity: TestIdentity()),
          syncService: CloudSyncService(store: TestStore()),
        )..enterPreview();

        await tester.pumpWidget(AtmadipaApp(controller: app));
        await tester.pumpAndSettle();

        // Navigate to Settings
        app.go(Destination.settings);
        await tester.pumpAndSettle();

        expect(find.text('Settings'), findsOneWidget);
        expect(find.text('ACCOUNT'), findsOneWidget);
        expect(find.text('PROFILE SETTINGS'), findsOneWidget);
        expect(find.text('APP & DEVICE SETTINGS'), findsOneWidget);
        expect(find.text('Guest / Offline Only'), findsOneWidget);

        // Tap Appearance & Language heading to open bottom-up slider overlay
        final appearanceRow = find.byKey(
          const ValueKey('device_appearance_option'),
        );
        await tester.ensureVisible(appearanceRow);
        await tester.tap(appearanceRow);
        await tester.pumpAndSettle();

        expect(find.text('Native to this device'), findsOneWidget);
        expect(find.text('Color Theme'), findsOneWidget);
      },
    );
  });

  group('SeekerAvatar Widget Tests', () {
    testWidgets('renders sacred emblem symbol from preset', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SeekerAvatar(
              avatarUrl: 'preset:om',

              displayName: 'Om Seeker',

              size: 64,
            ),
          ),
        ),
      );

      expect(find.text('ॐ'), findsOneWidget);
    });

    testWidgets(
      'renders universal meditation image fallback when avatarUrl is null',

      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SeekerAvatar(displayName: 'Swami Vivekananda', size: 64),
            ),
          ),
        );

        expect(find.text('🧘'), findsOneWidget);
      },
    );

    testWidgets('renders male meditation image fallback when gender is male', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SeekerAvatar(
              displayName: 'Swami Vivekananda',

              gender: 'male',

              size: 64,
            ),
          ),
        ),
      );

      expect(find.text('🧘‍♂️'), findsOneWidget);
    });

    testWidgets(
      'renders female meditation image fallback when gender is female',

      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SeekerAvatar(
                displayName: 'Mata Amritanandamayi',

                gender: 'female',

                size: 64,
              ),
            ),
          ),
        );

        expect(find.text('🧘‍♀️'), findsOneWidget);
      },
    );

    testWidgets('renders edit badge and triggers onTap callback', (
      tester,
    ) async {
      var tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SeekerAvatar(
              avatarUrl: 'preset:lotus',

              displayName: 'Padma',

              size: 64,

              showEditBadge: true,

              onTap: () => tapped = true,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.camera_alt_rounded), findsOneWidget);

      await tester.tap(find.byType(SeekerAvatar));

      expect(tapped, isTrue);
    });
  });

  group('ProfileScreen Profile Customization & Editing Widget Tests', () {
    testWidgets(
      'displays seeker title and contemplative aspiration in profile',

      (tester) async {
        tester.view.physicalSize = const Size(1080, 1920);

        tester.view.devicePixelRatio = 1.0;

        addTearDown(tester.view.resetPhysicalSize);

        final app = AppController(
          catalog,

          auth: AuthService(identity: TestIdentity()),

          syncService: CloudSyncService(store: TestStore()),
        )..enterPreview();

        await app.auth.signUp(
          email: 'vasistha@vedanta.org',

          password: 'yoga_vasistha_123',

          displayName: 'Rishi Vasistha',

          avatarUrl: 'preset:yogi',

          seekerTitle: 'Jnana Yoga Master',

          spiritualIntent:
              'The world is as the mind sees it. Abide in pure consciousness.',
        );

        app.completeAuth(app.auth.currentUser!);

        await tester.pumpWidget(MaterialApp(home: ProfileScreen(app: app)));

        await tester.pumpAndSettle();

        expect(find.text('Rishi Vasistha'), findsOneWidget);

        // Spiritual title and aspiration details are managed via the Edit Profile button

        await tester.tap(find.byKey(const ValueKey('edit_profile_button')));

        await tester.pumpAndSettle();

        expect(find.text('Jnana Yoga Master'), findsAtLeast(1));

        expect(find.textContaining('Sankalpa'), findsOneWidget);

        expect(find.textContaining('pure consciousness'), findsAtLeast(1));
      },
    );

    testWidgets('opens edit profile bottom sheet and saves changes', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 1920);

      tester.view.devicePixelRatio = 1.0;

      addTearDown(tester.view.resetPhysicalSize);

      final app = AppController(
        catalog,

        auth: AuthService(identity: TestIdentity()),

        syncService: CloudSyncService(store: TestStore()),
      )..enterPreview();

      await app.auth.continueAsGuest();

      await tester.pumpWidget(MaterialApp(home: ProfileScreen(app: app)));

      await tester.pumpAndSettle();

      // Tap Edit Profile icon button

      await tester.tap(find.byKey(const ValueKey('edit_profile_button')));

      await tester.pumpAndSettle();

      expect(find.text('Edit Seeker Profile'), findsOneWidget);

      expect(find.text('Save Profile Changes'), findsOneWidget);

      // Tap a suggestion chip for title

      await tester.tap(find.text('Advaita Sadhaka'));

      await tester.pumpAndSettle();

      // Enter a new name

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Guest Seeker'),

        'Ananda',
      );

      await tester.pumpAndSettle();

      // Save changes

      await tester.tap(find.text('Save Profile Changes'));

      await tester.pumpAndSettle();

      // Verify profile screen updated

      expect(find.text('Ananda'), findsOneWidget);

      expect(find.text('Profile updated successfully.'), findsOneWidget);

      // Verify updated title is stored in the edit sheet

      await tester.tap(find.byKey(const ValueKey('edit_profile_button')));

      await tester.pumpAndSettle();

      expect(find.textContaining('Advaita Sadhaka'), findsWidgets);
    });
  });

  group('CloudSync Settings with Profile Metadata', () {
    test('settings snapshot includes profile fields when set', () async {
      final auth = AuthService(identity: TestIdentity());

      await auth.signUp(
        email: 'vyasa@vedanta.org',

        password: 'badarayana_sutra',

        displayName: 'Veda Vyasa',

        avatarUrl: 'data:image/jpeg;base64,/9j/4AAQSkZJRg==',

        seekerTitle: 'Brahma Sutra Author',

        spiritualIntent: 'Athato Brahma Jijnasa.',

        gender: 'male',

        occupation: 'Philosopher / Rishi',
      );

      final app = AppController(
        catalog,

        auth: auth,

        syncService: CloudSyncService(store: TestStore()),
      );

      await app.triggerCloudSync();

      expect(app.auth.currentUser?.seekerTitle, 'Brahma Sutra Author');

      expect(app.auth.currentUser?.spiritualIntent, 'Athato Brahma Jijnasa.');

      expect(
        app.auth.currentUser?.avatarUrl,

        'data:image/jpeg;base64,/9j/4AAQSkZJRg==',
      );

      expect(app.auth.currentUser?.gender, 'male');

      expect(app.auth.currentUser?.occupation, 'Philosopher / Rishi');
      app.dispose();
    });

    test(
      'full cloud restore after app delete, reinstall, and re-login preserves dipas, milestones, streak, saved verses, sadhana, calendar events, sound, profile, and settings',
      () async {
        final cloudStore = TestStore();
        final sharedIdentity = TestIdentity();
        addTearDown(
          () => AtmaCalendarRepository.instance.replaceUserEvents(const [], null),
        );

        // ── Session 1: User signs up, practices, customizes profile & settings ──
        final auth1 = AuthService(identity: sharedIdentity);
        await auth1.signUp(
          email: 'kapil@vedanta.org',
          password: 'advaita_password',
          displayName: 'Kapil Rijal',
          seekerTitle: 'Advaita Sadhaka',
          spiritualIntent: 'Self-realization',
          gender: 'male',
          age: '31',
          occupation: 'Developer',
        );
        await auth1.updateProfile(avatarUrl: 'preset:lotus');
        final app1 = AppController(
          catalog,
          auth: auth1,
          syncService: CloudSyncService(store: cloudStore),
        );
        await app1.triggerCloudSync();

        // Earn Dipas, streak, milestones, saved verses, favorite scripture, note, sadhana, chat
        app1.dipti.replenish(120, reason: 'Test offering');
        app1.dipti.recordStreakPresence();
        app1.dipti.recordVerseRead(verseId: 'bg_2_47', scriptureId: 'gita');
        app1.savedIds.add('bg_2_47');
        app1.favoriteScriptureIds.add('gita');
        app1.verseNotes['bg_2_47'] = 'Karmanye vadhikaraste';
        app1.positions['gita'] = 'bg_2_47';
        app1.positionTimestamps['gita'] = 1796132000000;
        app1.recordSadhanaCompleted('pranayama_nadi');
        app1.chatHistoryRecords.add({
          'id': 'chat_1',
          'timestamp': '2026-12-01T10:00:00.000Z',
          'question': 'What is Atman?',
          'answer': 'Pure awareness.',
        });

        // Personal Calendar Events
        await AtmaCalendarRepository.instance.saveUserEvent(
          const AtmaUserCalendarEvent(
            id: 'ev_gita_parayana',
            title: 'Gita Parayana',
            notes: 'Chapter 2 daily',
            eventType: 'PARAYANA',
            startDate: '2026-12-05',
            endDate: '2026-12-11',
            linkedScriptureId: 'gita',
            reminderEnabled: true,
            earlyReminderDays: 2,
          ),
          null,
        );
        await AtmaCalendarRepository.instance.saveUserEvent(
          const AtmaUserCalendarEvent(
            id: 'ev_ekadashi_vrata',
            title: 'Ekadashi Vrata',
            eventType: 'VRATA',
            startDate: '2026-12-15',
            endDate: '2026-12-15',
          ),
          null,
        );
        await app1.onUserCalendarEventsChanged();

        // Customize app, study, AI, notification & sound settings
        app1.setTheme(ThemeMode.dark);
        app1.setUiLanguage(AppLanguage.nepali);
        app1.setReadingLanguage(AppLanguage.hindi);
        app1.setDateScript(AppDateScript.english);
        app1.setCulturalRegion(CulturalRegion.india);
        app1.setKeepAwake(true);
        app1.setAutoOfferDipa(true);
        app1.setFontScale(1.25);
        app1.setGranthaVaaniShowMeaning(false);
        app1.setGranthaVaaniPauseSeconds(5);
        app1.setAiAccessMode(AiAccessMode.customKey);
        app1.language = 'Nepali';
        app1.tanpuraEnabled = false;
        app1.notificationSettings = app1.notificationSettings.copyWith(
          enabled: false,
          dawnMinute: 330,
          quietStartHour: 22,
        );
        app1.setSadhanaSoundSettings(
          const SadhanaSoundSettings(
            track: SadhanaMusicTrack.moonlight,
            music: false,
            bells: true,
            volume: 0.35,
          ),
        );

        await app1.triggerCloudSync();
        final expectedBalance = app1.dipti.balance;
        final expectedHistoryCount = app1.dipti.history.length;
        final expectedBadges = Map<String, String>.from(app1.dipti.badgeDates);
        final expectedStreak = app1.dipti.streak.count;
        app1.dispose();

        // Simulate local storage wipe upon app uninstall
        await AtmaCalendarRepository.instance.replaceUserEvents(const [], null);

        // ── Session 2: App deleted & reinstalled (fresh AuthService, CloudSyncService, AppController) ──
        await sharedIdentity.signOut();
        final auth2 = AuthService(identity: sharedIdentity);
        final signInResult = await auth2.signIn(
          email: 'kapil@vedanta.org',
          password: 'advaita_password',
        );
        expect(signInResult.success, isTrue);

        final app2 = AppController(
          catalog,
          auth: auth2,
          syncService: CloudSyncService(store: cloudStore),
        );
        app2.completeAuth(signInResult.user!);
        await app2.triggerCloudSync();
        await Future<void>.delayed(Duration.zero);

        // Verify ALL user data restored from cloud
        expect(app2.dipti.balance, expectedBalance);
        expect(app2.dipti.history.length, expectedHistoryCount);
        expect(app2.dipti.badgeDates, expectedBadges);
        expect(app2.dipti.streak.count, expectedStreak);
        expect(app2.savedIds, contains('bg_2_47'));
        expect(app2.favoriteScriptureIds, contains('gita'));
        expect(app2.verseNotes['bg_2_47'], 'Karmanye vadhikaraste');
        expect(app2.positions['gita'], 'bg_2_47');
        expect(app2.positionTimestamps['gita'], 1796132000000);
        expect(app2.sadhanaPracticeCounts['pranayama_nadi'], 1);
        expect(app2.chatHistoryRecords.length, 1);
        expect(app2.chatHistoryRecords.first['id'], 'chat_1');

        // Verify personal calendar events restored
        expect(AtmaCalendarRepository.instance.userEvents.length, 2);
        expect(
          AtmaCalendarRepository.instance.userEvents.map((e) => e.id),
          containsAll(['ev_gita_parayana', 'ev_ekadashi_vrata']),
        );

        // Verify ALL settings & sadhana sound restored from cloud
        expect(app2.themeMode, ThemeMode.dark);
        expect(app2.uiLanguage, AppLanguage.nepali);
        expect(app2.readingLanguage, AppLanguage.hindi);
        expect(app2.dateScript, AppDateScript.english);
        expect(app2.culturalRegion, CulturalRegion.india);
        expect(app2.keepAwake, isTrue);
        expect(app2.autoOfferDipa, isTrue);
        expect(app2.fontScale, 1.25);
        expect(app2.granthaVaaniShowMeaning, isFalse);
        expect(app2.granthaVaaniPauseSeconds, 5);
        expect(app2.aiAccessMode, AiAccessMode.customKey);
        expect(app2.language, 'Nepali');
        expect(app2.tanpuraEnabled, isFalse);
        expect(app2.notificationSettings.enabled, isFalse);
        expect(app2.notificationSettings.dawnMinute, 330);
        expect(app2.notificationSettings.quietStartHour, 22);
        expect(app2.sadhanaSoundSettings.track, SadhanaMusicTrack.moonlight);
        expect(app2.sadhanaSoundSettings.music, isFalse);
        expect(app2.sadhanaSoundSettings.bells, isTrue);
        expect(app2.sadhanaSoundSettings.volume, 0.35);

        // Verify profile metadata & emblem restored from cloud
        expect(app2.auth.currentUser?.displayName, 'Kapil Rijal');
        expect(app2.auth.currentUser?.seekerTitle, 'Advaita Sadhaka');
        expect(app2.auth.currentUser?.spiritualIntent, 'Self-realization');
        expect(app2.auth.currentUser?.gender, 'male');
        expect(app2.auth.currentUser?.age, '31');
        expect(app2.auth.currentUser?.occupation, 'Developer');
        expect(app2.auth.currentUser?.avatarUrl, 'preset:lotus');

        // Delete one calendar event and sync so deletions also replicate
        await AtmaCalendarRepository.instance.deleteUserEvent(
          'ev_ekadashi_vrata',
          null,
        );
        await app2.onUserCalendarEventsChanged();
        await app2.triggerCloudSync(force: true);
        app2.dispose();
        await AtmaCalendarRepository.instance.replaceUserEvents(const [], null);

        await sharedIdentity.signOut();
        final auth3 = AuthService(identity: sharedIdentity);
        final signIn3 = await auth3.signIn(
          email: 'kapil@vedanta.org',
          password: 'advaita_password',
        );
        final app3 = AppController(
          catalog,
          auth: auth3,
          syncService: CloudSyncService(store: cloudStore),
        );
        app3.completeAuth(signIn3.user!);
        await app3.triggerCloudSync();
        await Future<void>.delayed(Duration.zero);
        expect(
          AtmaCalendarRepository.instance.userEvents.map((e) => e.id).toList(),
          ['ev_gita_parayana'],
        );
        app3.dispose();
      },
    );

    test(
      'concurrent triggerCloudSync and recordDailyAppOpen on fresh login never overwrite cloud dipas or milestones',
      () async {
        final cloudStore = TestStore();
        final sharedIdentity = TestIdentity();

        // Seed Session 1 in cloud with >1000 Dipas, streak, and milestones
        final auth1 = AuthService(identity: sharedIdentity);
        await auth1.signUp(
          email: 'kapil_race@vedanta.org',
          password: 'advaita_password',
          displayName: 'Kapil Rijal',
        );
        final app1 = AppController(
          catalog,
          auth: auth1,
          syncService: CloudSyncService(store: cloudStore),
        );
        await app1.triggerCloudSync();
        app1.dipti.replenish(1100, reason: 'Akhanda Dipa');
        app1.dipti.recordVerseRead(verseId: 'bg_2_47', scriptureId: 'gita');
        app1.dipti.recordStreakPresence();
        await app1.triggerCloudSync();
        final expectedBalance = app1.dipti.balance;
        final expectedBadges = Map<String, String>.from(app1.dipti.badgeDates);
        expect(expectedBalance, greaterThan(1000));
        expect(expectedBadges, isNotEmpty);
        app1.dispose();

        // Session 2: Fresh install login firing recordDailyAppOpen + multiple
        // overlapping triggerCloudSync calls concurrently.
        await sharedIdentity.signOut();
        final auth2 = AuthService(identity: sharedIdentity);
        final signIn = await auth2.signIn(
          email: 'kapil_race@vedanta.org',
          password: 'advaita_password',
        );
        expect(signIn.success, isTrue);

        final app2 = AppController(
          catalog,
          auth: auth2,
          syncService: CloudSyncService(store: cloudStore),
        );
        app2.completeAuth(signIn.user!);
        await Future.wait([
          app2.recordDailyAppOpen(),
          app2.triggerCloudSync(force: true),
          app2.triggerCloudSync(force: true),
        ]);

        // Must preserve >1000 Dipas and all badges both locally and in cloudStore
        expect(app2.dipti.balance, expectedBalance);
        expect(app2.dipti.badgeDates, expectedBadges);
        final remoteDipa =
            (cloudStore.records[signIn.user!.id]!['settings'] as Map)['dipa']
                as Map;
        expect(remoteDipa['balance'], expectedBalance);
        expect(remoteDipa['practiceBadges'], expectedBadges);

        app2.dispose();
      },
    );

    test(
      'verse and chapter notes save to cloud user data, not device prefs, and restore on fresh login',
      () async {
        final cloudStore = TestStore();
        final sharedIdentity = TestIdentity();
        Map<String, dynamic>? lastPrefsWritten;

        final auth1 = AuthService(identity: sharedIdentity);
        await auth1.signUp(
          email: 'notes_seeker@vedanta.org',
          password: 'advaita_password',
          displayName: 'Notes Seeker',
        );
        final app1 = AppController(
          catalog,
          auth: auth1,
          syncService: CloudSyncService(store: cloudStore),
          writePreferences: (prefs) async {
            lastPrefsWritten = prefs;
          },
        );

        final savedVerse = await app1.saveVerseNote(
          'gita_2_47',
          'Action without attachment.',
        );
        expect(
          savedVerse,
          isTrue,
          reason:
              'syncStatus=${app1.syncService.status}, msg=${app1.syncService.lastMessage}',
        );
        final savedChapter = await app1.saveVerseNote(
          'book:tattvabodha:ch1',
          'Viveka and Vairagya reflection.',
        );
        expect(savedChapter, isTrue);

        // Wait for debounced preference write
        await Future<void>.delayed(const Duration(milliseconds: 220));
        expect(lastPrefsWritten, isNotNull);
        expect(lastPrefsWritten!.containsKey('notes'), isFalse);
        final accountsMap = lastPrefsWritten!['privateAccounts'] as Map?;
        final ownerMap = accountsMap?[auth1.currentUser!.id] as Map?;
        expect(ownerMap?.containsKey('notes') ?? false, isFalse);

        // Cloud store has both notes
        final cloudNotes =
            (cloudStore.records[auth1.currentUser!.id]!['settings']
                    as Map)['verseNotes']
                as Map;
        expect(cloudNotes['gita_2_47'], 'Action without attachment.');
        expect(
          cloudNotes['book:tattvabodha:ch1'],
          'Viveka and Vairagya reflection.',
        );
        app1.dispose();

        // Fresh device login
        await sharedIdentity.signOut();
        final auth2 = AuthService(identity: sharedIdentity);
        final signIn = await auth2.signIn(
          email: 'notes_seeker@vedanta.org',
          password: 'advaita_password',
        );
        expect(signIn.success, isTrue);

        final app2 = AppController(
          catalog,
          auth: auth2,
          syncService: CloudSyncService(store: cloudStore),
        );
        app2.completeAuth(signIn.user!);
        await app2.triggerCloudSync(force: true);

        expect(app2.getVerseNote('gita_2_47'), 'Action without attachment.');
        expect(
          app2.getVerseNote('book:tattvabodha:ch1'),
          'Viveka and Vairagya reflection.',
        );

        // Delete chapter note and verify cloud deletion
        final deleted = await app2.deleteVerseNote('book:tattvabodha:ch1');
        expect(deleted, isTrue);
        expect(app2.hasVerseNote('book:tattvabodha:ch1'), isFalse);
        final updatedCloudNotes =
            (cloudStore.records[signIn.user!.id]!['settings']
                    as Map)['verseNotes']
                as Map;
        expect(updatedCloudNotes.containsKey('book:tattvabodha:ch1'), isFalse);

        app2.dispose();
      },
    );
  });
}
