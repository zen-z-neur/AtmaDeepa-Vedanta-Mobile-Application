import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/screens/acharya_screen.dart';
import 'package:atmadeepa/screens/daily_quiz_screen.dart';
import 'package:atmadeepa/screens/dipa_hub_screen.dart';
import 'package:atmadeepa/screens/home_screen.dart';
import 'package:atmadeepa/screens/inner_state_guidance_screen.dart';
import 'package:atmadeepa/screens/library_screens.dart';
import 'package:atmadeepa/screens/reader_screen.dart';
import 'package:atmadeepa/screens/sadhana_screen.dart';
import 'package:atmadeepa/screens/sangha_screens.dart';
import 'package:atmadeepa/screens/sankalpa_screen.dart';
import 'package:atmadeepa/screens/streak_screen.dart';
import 'package:atmadeepa/screens/study_screens.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/cloud_sync_service.dart';
import 'package:atmadeepa/services/connectivity_service.dart';
import 'package:atmadeepa/widgets/access_notice.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/backend_fakes.dart';
import 'helpers/sangha_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  Future<AppController> createApp({
    required bool online,
    required bool signedIn,
  }) async {
    final auth = AuthService(identity: TestIdentity());
    await auth.init();
    if (signedIn) {
      await auth.signUp(
        email: 'seeker@vedanta.org',
        password: 'password123',
        displayName: 'Atma Seeker',
      );
    }
    final connectivity = ConnectivityService(
      initialOnline: online,
      autoStart: false,
    );
    final app = AppController(
      catalog,
      auth: auth,
      syncService: CloudSyncService(store: TestStore()),
      connectivity: connectivity,
      sanghaRepository: TestSanghaRepository(),
    );
    if (signedIn && auth.currentUser != null) {
      app.completeAuth(auth.currentUser!);
    }
    app.enterPreview();
    return app;
  }

  group('Offline & Guest Mode State', () {
    test(
      'online guest is not falsely marked offline by SyncResult.guest',
      () async {
        final app = await createApp(online: true, signedIn: false);
        addTearDown(app.dispose);

        expect(app.isGuest, isTrue);
        expect(app.isOffline, isFalse);
        expect(app.isOnline, isTrue);
        expect(app.isLimitedAccessMode, isTrue);
      },
    );

    test(
      'offline signed-in user reports isOffline=true and aiReady=false',
      () async {
        final app = await createApp(online: false, signedIn: true);
        addTearDown(app.dispose);

        expect(app.isGuest, isFalse);
        expect(app.isOffline, isTrue);
        expect(app.aiReady, isFalse);
        expect(app.isLimitedAccessMode, isTrue);
      },
    );

    testWidgets(
      'first-time launch offline is restricted on SplashScreen, while subsequent offline launches allow Guest Mode',
      (tester) async {
        // 1. Fresh install offline: blocked on SplashScreen
        final offlineFirstLaunch = AppController(
          catalog,
          connectivity: ConnectivityService(
            initialOnline: false,
            autoStart: false,
          ),
        );
        addTearDown(offlineFirstLaunch.dispose);

        await tester.pumpWidget(
          AtmadipaApp(controller: offlineFirstLaunch, autoAdvanceSplash: false),
        );
        offlineFirstLaunch.finishSplash();
        await tester.pump();

        expect(offlineFirstLaunch.isFirstTimeLaunch, isTrue);
        expect(offlineFirstLaunch.firstLaunchOfflineBlocked, isTrue);
        expect(offlineFirstLaunch.stage, StartupStage.splash);
        expect(find.text('Internet Required for First Setup'), findsOneWidget);
        expect(find.text('Retry Connection'), findsOneWidget);
        expect(find.byType(HomeScreen), findsNothing);

        // 2. Once online, first setup completes and persists firstLaunchCompleted
        offlineFirstLaunch.connectivity.setOnline();
        offlineFirstLaunch.finishSplash();
        await tester.pump();
        expect(offlineFirstLaunch.firstLaunchOfflineBlocked, isFalse);
        expect(offlineFirstLaunch.stage, StartupStage.language);

        offlineFirstLaunch.completeLanguageSelection(AppLanguage.english);
        expect(offlineFirstLaunch.firstLaunchCompleted, isTrue);

        // 3. Subsequent launch while offline: Splash advances and Guest Mode / Home works offline
        final subsequentOffline = AppController(
          catalog,
          connectivity: ConnectivityService(
            initialOnline: false,
            autoStart: false,
          ),
          preferences: {
            'firstLaunchCompleted': true,
            'languageSelected': true,
            'onboarding': true,
            'welcome': true,
            'authSkipped': true,
          },
        );
        addTearDown(subsequentOffline.dispose);

        expect(subsequentOffline.isFirstTimeLaunch, isFalse);
        subsequentOffline.finishSplash();
        expect(subsequentOffline.firstLaunchOfflineBlocked, isFalse);
        expect(subsequentOffline.stage, StartupStage.ready);
        expect(subsequentOffline.isGuest, isTrue);
        expect(subsequentOffline.isOffline, isTrue);
      },
    );
  });

  group('Home Screen Limited Mode & Notifications', () {
    testWidgets(
      'Home shows Offline & Guest notification and keeps restricted features on Home via sheet',
      (tester) async {
        tester.view.physicalSize = const Size(420, 920);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final app = await createApp(online: false, signedIn: false);
        addTearDown(app.dispose);

        await tester.pumpWidget(AtmadipaApp(controller: app));
        await tester.pumpAndSettle();

        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.text('Offline & Guest Mode'), findsOneWidget);

        // Tapping Milestones pill notifies on Home without navigating away
        await tester.tap(find.byKey(const ValueKey('streak-balance-pill')));
        await tester.pumpAndSettle();
        expect(find.text('Milestones'), findsOneWidget);
        expect(find.text('Retry Connection'), findsOneWidget);
        expect(app.route.destination, Destination.home);
        await tester.tap(find.text('Stay Here'));
        await tester.pumpAndSettle();

        // Tapping Dipa pill notifies on Home without navigating away
        await tester.tap(find.byKey(const ValueKey('dipa-balance-pill')));
        await tester.pumpAndSettle();
        expect(find.text('Dipa Offerings'), findsOneWidget);
        expect(app.route.destination, Destination.home);
        await tester.tap(find.text('Stay Here'));
        await tester.pumpAndSettle();

        // Tapping AI Acharya dock medallion notifies without opening AcharyaScreen
        await tester.tap(find.byKey(const ValueKey('dock-hit-AI Acharya')));
        await tester.pumpAndSettle();
        expect(find.text('AI Acharya'), findsWidgets);
        expect(app.route.destination, Destination.home);
        await tester.tap(find.text('Stay Here'));
        await tester.pumpAndSettle();

        // Tapping Inner State Sanctuary button on Home notifies without opening dedicated screen
        final sanctuaryBtn = find.byTooltip('Open Sanctuary View');
        await tester.scrollUntilVisible(
          sanctuaryBtn,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(sanctuaryBtn.first);
        await tester.pumpAndSettle();
        expect(find.text('Inner State Guidance'), findsOneWidget);
        expect(app.route.destination, Destination.home);
        await tester.tap(find.text('Stay Here'));
        await tester.pumpAndSettle();

        // Tapping Concepts Explore on Home notifies without opening ConceptsScreen
        final exploreConcepts = find.text('Explore');
        await tester.scrollUntilVisible(
          exploreConcepts,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(exploreConcepts.first);
        await tester.pumpAndSettle();
        expect(find.text('Concepts & Analogies'), findsOneWidget);
        expect(app.route.destination, Destination.home);
        await tester.tap(find.text('Stay Here'));
        await tester.pumpAndSettle();

        // Tapping Begin Practice on Home notifies without opening SadhanaScreen
        // (HomeSadhanaSection sits above Explore, so scroll upward to reveal it).
        final beginPractice = find.byKey(
          const ValueKey('home-practice-begin-btn'),
        );
        await tester.scrollUntilVisible(
          beginPractice,
          -250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(beginPractice);
        await tester.pumpAndSettle();
        expect(find.text('Daily Sadhana'), findsOneWidget);
        expect(app.route.destination, Destination.home);
        await tester.tap(find.text('Stay Here'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'Home shows Guest Mode notification with Sign In CTA when online guest',
      (tester) async {
        tester.view.physicalSize = const Size(420, 920);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final app = await createApp(online: true, signedIn: false);
        addTearDown(app.dispose);

        await tester.pumpWidget(AtmadipaApp(controller: app));
        await tester.pumpAndSettle();

        expect(find.text('Guest Mode'), findsOneWidget);
        expect(find.text('Sign In'), findsWidgets);
      },
    );

    testWidgets('Home shows Offline Mode Active when signed in and offline', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(420, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final app = await createApp(online: false, signedIn: true);
      addTearDown(app.dispose);

      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      expect(find.text('Offline Mode Active'), findsOneWidget);
    });
  });

  group('Restricted Pages Show Proper Offline/Guest Gate', () {
    Future<void> expectGated(
      WidgetTester tester,
      AppController app,
      Widget page,
      String expectedTitle,
    ) async {
      await tester.pumpWidget(MaterialApp(home: page));
      await tester.pumpAndSettle();
      expect(find.byType(FeatureUnavailableView), findsOneWidget);
      expect(find.text(expectedTitle), findsWidgets);
    }

    testWidgets('all restricted pages notify properly in Offline Mode', (
      tester,
    ) async {
      final app = await createApp(online: false, signedIn: true);
      addTearDown(app.dispose);

      await expectGated(
        tester,
        app,
        AcharyaScreen(app: app),
        'Unavailable Offline',
      );
      await expectGated(
        tester,
        app,
        DipaHubScreen(app: app),
        'Unavailable Offline',
      );
      await expectGated(
        tester,
        app,
        StreakScreen(app: app),
        'Unavailable Offline',
      );
      await expectGated(
        tester,
        app,
        SadhanaScreen(app: app),
        'Unavailable Offline',
      );
      await expectGated(
        tester,
        app,
        ConceptsScreen(app: app),
        'Unavailable Offline',
      );
      await expectGated(
        tester,
        app,
        DailyQuizScreen(app: app),
        'Unavailable Offline',
      );
      await expectGated(
        tester,
        app,
        SankalpaScreen(app: app),
        'Unavailable Offline',
      );
      await expectGated(
        tester,
        app,
        InnerStateGuidanceScreen(app: app),
        'Unavailable Offline',
      );
    });

    testWidgets('all restricted pages notify properly in Guest Mode', (
      tester,
    ) async {
      final app = await createApp(online: true, signedIn: false);
      addTearDown(app.dispose);

      await expectGated(
        tester,
        app,
        AcharyaScreen(app: app),
        'Sign In Required',
      );
      await expectGated(
        tester,
        app,
        DipaHubScreen(app: app),
        'Sign In Required',
      );
      await expectGated(
        tester,
        app,
        StreakScreen(app: app),
        'Sign In Required',
      );
      await expectGated(
        tester,
        app,
        SadhanaScreen(app: app),
        'Sign In Required',
      );
      await expectGated(
        tester,
        app,
        ConceptsScreen(app: app),
        'Sign In Required',
      );
      await expectGated(
        tester,
        app,
        DailyQuizScreen(app: app),
        'Sign In Required',
      );
      await expectGated(
        tester,
        app,
        SankalpaScreen(app: app),
        'Sign In Required',
      );
      await expectGated(tester, app, SavedScreen(app: app), 'Sign In Required');
    });

    testWidgets('SanghaScreen notifies cleanly in Offline & Guest Mode', (
      tester,
    ) async {
      final app = await createApp(online: false, signedIn: false);
      addTearDown(app.dispose);

      await tester.pumpWidget(MaterialApp(home: SanghaScreen(app: app)));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('sangha-offline-state')),
        findsOneWidget,
      );
      expect(find.text('Not connected to internet'), findsOneWidget);
    });
  });

  group('Scripture Reading Works Offline and in Guest Mode', () {
    testWidgets(
      'Darshanam -> Scripture -> Reader works offline without loading block',
      (tester) async {
        tester.view.physicalSize = const Size(420, 920);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final app = await createApp(online: false, signedIn: false);
        addTearDown(app.dispose);

        await tester.pumpWidget(AtmadipaApp(controller: app));
        await tester.pumpAndSettle();

        // Tap Scriptures dock tab
        await tester.tap(find.byKey(const ValueKey('dock-hit-Scriptures')));
        await tester.pumpAndSettle();
        expect(find.byType(DarshanamScreen), findsOneWidget);

        // Open a scripture and start reading offline
        app.openScripture('gita');
        await tester.pumpAndSettle();
        expect(find.byType(ReaderScreen), findsOneWidget);
        expect(
          find.byKey(const ValueKey('canonical_sanskrit_verse')),
          findsWidgets,
        );

        // Switching reading language offline remains non-blocking
        app.setReadingLanguage(AppLanguage.hindi);
        await tester.pumpAndSettle();
        expect(find.byType(ReaderScreen), findsOneWidget);

        // Next verse works offline
        app.adjacent(1);
        await tester.pumpAndSettle();
        expect(find.byType(ReaderScreen), findsOneWidget);

        // Tapping bookmark in Guest Mode shows notification instead of silent fail
        await tester.tap(find.byTooltip('Bookmark verse').first);
        await tester.pumpAndSettle();
        expect(find.text('Saved Verses & Notes'), findsOneWidget);
      },
    );

    testWidgets('Dictionary & Search remain available offline', (tester) async {
      final app = await createApp(online: false, signedIn: false);
      addTearDown(app.dispose);

      app.go(Destination.dictionary);
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();
      expect(find.byType(DictionaryScreen), findsOneWidget);

      app.go(Destination.search, id: 'Brahman');
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);

      // Word detail loads offline and blocks AI Acharya inquiry cleanly via sheet
      final firstWordId = catalog.dictionary.first['id'] as String;
      app.go(Destination.wordDetail, id: firstWordId);
      await tester.pumpAndSettle();
      expect(find.byType(WordDetailScreen), findsOneWidget);
      final inquireBtn = find.text('Inquire with Acharya');
      await tester.ensureVisible(inquireBtn);
      await tester.pumpAndSettle();
      await tester.tap(inquireBtn);
      await tester.pumpAndSettle();
      expect(find.text('AI Acharya'), findsOneWidget);
      expect(app.route.destination, Destination.wordDetail);
    });

    testWidgets(
      'Reconnecting online automatically unlocks gated screen for signed-in seeker',
      (tester) async {
        final app = await createApp(online: false, signedIn: true);
        addTearDown(app.dispose);

        app.go(Destination.concepts);
        await tester.pumpWidget(AtmadipaApp(controller: app));
        await tester.pumpAndSettle();

        expect(find.byType(FeatureUnavailableScaffold), findsOneWidget);
        expect(find.text('Unavailable Offline'), findsOneWidget);

        app.connectivity.setOnline();
        await tester.pumpAndSettle();

        expect(find.byType(FeatureUnavailableScaffold), findsNothing);
        expect(find.text('All Concepts'), findsOneWidget);
      },
    );
  });
}
