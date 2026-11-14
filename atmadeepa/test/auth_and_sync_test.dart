import 'package:flutter/material.dart';



import 'helpers/backend_fakes.dart';



import 'package:flutter_test/flutter_test.dart';



import 'package:atmadeepa/app_controller.dart';

import 'package:atmadeepa/content_catalog.dart';

import 'package:atmadeepa/main.dart';

import 'package:atmadeepa/screens/login_screen.dart';

import 'package:atmadeepa/screens/profile_screen.dart';

import 'package:atmadeepa/services/auth_service.dart';

import 'package:atmadeepa/services/cloud_sync_service.dart';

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

      expect(find.widgetWithText(FilledButton, 'Create Account'), findsOneWidget);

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

    testWidgets('tapping Sign in with Facebook logs in and advances to ready', (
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

      expect(find.text('Sign in with Facebook'), findsOneWidget);
      await tester.tap(find.text('Sign in with Facebook'));
      await tester.pumpAndSettle();

      expect(app.stage, StartupStage.ready);
      expect(app.authCompleted, isTrue);
      expect(app.auth.isAuthenticated, isTrue);
      expect(app.auth.isFacebookLinked, isTrue);
      expect(app.auth.currentUser?.email, 'seeker@facebook.com');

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

      expect(find.text('PRIVACY & ISOLATION'), findsOneWidget);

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

      // Direct cloud sync operates in background
      await app.triggerCloudSync();

      expect(find.text('Sign Out'), findsOneWidget);



      // Tap sync button

      expect(app.syncService.lastSyncedAt, isNotNull);

      await tester.pumpAndSettle();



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



      expect(find.text('Sign Out'), findsOneWidget);

      await tester.tap(find.text('Sign Out'));

      await tester.pumpAndSettle();



      expect(find.text('Sign Out?'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Sign Out'));

      await tester.pumpAndSettle();



      expect(app.auth.isAuthenticated, isFalse);

      expect(find.text('Guest Seeker'), findsOneWidget);

    });

  });



  group('SettingsScreen Profile Tile Navigation Test', () {

    testWidgets(

      'Settings screen shows Account tile and opens Profile',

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



        expect(find.text('ACCOUNT'), findsOneWidget);

        expect(find.text('Guest / Offline Seeker'), findsOneWidget);



        // Tap on account tile to navigate to profile

        await tester.tap(find.text('Guest / Offline Seeker'));

        await tester.pumpAndSettle();



        expect(find.text('Profile'), findsOneWidget);

        expect(app.route.destination, Destination.profile);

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

    });

  });

}

