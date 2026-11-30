import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/daily_quiz_screen.dart';
import 'package:atmadeepa/screens/dipa_hub_screen.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/cloud_sync_service.dart';
import 'package:atmadeepa/services/dipti_credit_service.dart';
import 'package:atmadeepa/widgets/daily_check_in_card.dart';
import 'package:atmadeepa/widgets/daily_quiz_card.dart';
import 'package:atmadeepa/widgets/dipa_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/backend_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async => catalog = await LocalCatalog.load());

  Future<AppController> buildAuthedApp() async {
    final auth = AuthService(identity: TestIdentity());
    await auth.signUp(
      email: 'dipahub@test.org',
      password: 'password123',
      displayName: 'Seeker',
    );
    return AppController(
      catalog,
      auth: auth,
      syncService: CloudSyncService(store: TestStore()),
    )..enterPreview();
  }

  Widget buildPageStorageShell(AppController app) {
    final bucket = PageStorageBucket();
    return MaterialApp(
      theme: atmaTheme(Brightness.dark),
      home: ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          final route = app.route;
          final page = switch (route.destination) {
            Destination.dipaHub => DipaHubScreen(app: app),
            Destination.dailyQuiz => DailyQuizScreen(app: app),
            _ => Scaffold(
              appBar: AppBar(
                actions: [
                  DipaBalancePill(
                    app: app,
                    compact: true,
                    onTap: () =>
                        showDipaOfferingsSheet(context: context, app: app),
                  ),
                ],
              ),
              body: const SizedBox.shrink(),
            ),
          };
          return PageStorage(
            bucket: bucket,
            key: PageStorageKey<String>(route.routeKey),
            child: KeyedSubtree(key: ValueKey(route), child: page),
          );
        },
      ),
    );
  }

  testWidgets(
    'Always shows Rewards by default and when returning back from other pages; Shop & Offer loads only when redirected from buying options or explicitly tapped',
    (tester) async {
      tester.view.physicalSize = const Size(420, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final app = await buildAuthedApp();
      addTearDown(app.dispose);

      await tester.pumpWidget(buildPageStorageShell(app));
      await tester.pumpAndSettle();

      // 1. Open Dipa Offerings from the top bar Dipa pill -> sheet -> Dipa Offerings
      await tester.tap(find.byKey(const ValueKey('dipa-balance-pill')).first);
      await tester.pumpAndSettle();
      expect(find.text('Dipa Offering'), findsOneWidget);
      await tester.tap(find.text('Dipa Offerings'));
      await tester.pumpAndSettle();

      expect(app.route.destination, Destination.dipaHub);
      // Rewards tab is shown; Shop & Offer widgets are NOT loaded
      expect(find.byType(DailyCheckInCard), findsOneWidget);
      expect(find.byType(DailyQuizCard), findsOneWidget);
      expect(
        find.byKey(const ValueKey('dipa_pack_pack_pradipa')),
        findsNothing,
      );

      // 2. Switch manually to Shop & Offer, then leave and return -> must open Rewards, NOT Shop & Offer
      await tester.tap(find.text('Shop & Offer'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('dipa_pack_pack_pradipa')),
        findsOneWidget,
      );
      expect(find.byType(DailyCheckInCard), findsNothing);

      // Go back home and reopen Dipa Hub -> must show Rewards (PageStorage must not restore Shop)
      app.back();
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.home);

      app.openDipaHub();
      await tester.pumpAndSettle();
      expect(find.byType(DailyCheckInCard), findsOneWidget);
      expect(
        find.byKey(const ValueKey('dipa_pack_pack_pradipa')),
        findsNothing,
      );

      // 3. Navigate from Rewards to Daily Quiz, then press back -> must show Rewards
      await tester.tap(find.byKey(const ValueKey('daily-quiz-entry')));
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.dailyQuiz);

      app.back();
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.dipaHub);
      expect(find.byType(DailyCheckInCard), findsOneWidget);
      expect(
        find.byKey(const ValueKey('dipa_pack_pack_pradipa')),
        findsNothing,
      );

      // 4. Redirect from "Buy Dipas" in InsufficientDipaDialog -> opens Shop & Offer
      app.home();
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        MaterialApp(
          theme: atmaTheme(Brightness.dark),
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => showInsufficientDipaDialog(
                  context: ctx,
                  app: app,
                  action: DiptiAction.shlokaRecitation,
                ),
                child: const Text('Trigger Buy'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Trigger Buy'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buy Dipas'));
      await tester.pumpAndSettle();
      expect(app.dipaHubInitialTab, 1);

      // Render DipaHubScreen after Buy Dipas redirect -> Shop & Offer is shown, Rewards is NOT loaded
      await tester.pumpWidget(
        MaterialApp(
          theme: atmaTheme(Brightness.dark),
          home: DipaHubScreen(app: app),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('dipa_pack_pack_pradipa')),
        findsOneWidget,
      );
      expect(find.byType(DailyCheckInCard), findsNothing);
      expect(app.dipaHubInitialTab, 0);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Rewards page is minimal without descriptions; Shop & Offer uses borderless gradient price-tag cards and contrasting Gold card',
    (tester) async {
      tester.view.physicalSize = const Size(420, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final app = await buildAuthedApp();
      addTearDown(app.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: atmaTheme(Brightness.dark),
          home: DipaHubScreen(app: app),
        ),
      );
      await tester.pumpAndSettle();

      // Minimal Rewards header & cards without verbose descriptions
      expect(find.text('Sacred Dipti Offering Balance'), findsNothing);
      expect(find.text('3 Sacred Daily Vows · Steady the Mind'), findsNothing);
      expect(
        find.text('Receive 20 Dipas for watching a contemplative offering'),
        findsNothing,
      );
      expect(
        find.text('Share AtmaDeepa with fellow seekers for +50 Dipas'),
        findsNothing,
      );
      expect(
        find.text('Redeem a referral code for 50 welcome Dipas'),
        findsNothing,
      );
      expect(find.text('Sankalpa'), findsOneWidget);
      expect(find.text('Streaks & milestones'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Have an invite code?'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Watch an ad'), findsOneWidget);
      expect(find.text('Invite Friends'), findsOneWidget);
      expect(find.text('Have an invite code?'), findsOneWidget);

      // Verify Rewards cards use borderless gradient decorations
      final checkInBox = tester.widget<Container>(
        find.byKey(const ValueKey('daily-check-in-entry')),
      );
      final checkInDec = checkInBox.decoration as BoxDecoration;
      expect(checkInDec.border, isNull);
      expect(checkInDec.gradient, isNotNull);

      final sankalpaBox = tester.widget<Container>(
        find.byKey(const ValueKey('sankalpa-hub-entry')),
      );
      final sankalpaDec = sankalpaBox.decoration as BoxDecoration;
      expect(sankalpaDec.border, isNull);
      expect(sankalpaDec.gradient, isNotNull);

      final streaksBox = tester.widget<Container>(
        find.byKey(const ValueKey('streaks-milestones-entry')),
      );
      final streaksDec = streaksBox.decoration as BoxDecoration;
      expect(streaksDec.border, isNull);
      expect(streaksDec.gradient, isNotNull);

      // Switch to Shop & Offer and verify 2x2 borderless gradient price-tag cards & Gold card
      await tester.tap(find.text('Shop & Offer'));
      await tester.pumpAndSettle();

      expect(find.text('Pradīpa Offering'), findsOneWidget);
      expect(find.text('Sādhana Light'), findsOneWidget);
      expect(find.text('Mahā Jñāna Jyoti'), findsOneWidget);
      expect(find.text('Akhaṇḍa Dīpa Patron'), findsOneWidget);
      expect(find.text('Popular'), findsOneWidget);
      expect(find.text('AtmaDeepa Gold'), findsOneWidget);
      expect(find.text('Coming soon'), findsOneWidget);

      final goldBox = tester.widget<Container>(
        find.byKey(const ValueKey('atmadeepa-gold-card')),
      );
      final goldDec = goldBox.decoration as BoxDecoration;
      expect(goldDec.border, isNull);
      expect(goldDec.gradient, isNotNull);

      final pradipaRect = tester.getRect(
        find.byKey(const ValueKey('dipa_pack_pack_pradipa')),
      );
      final sadhanaRect = tester.getRect(
        find.byKey(const ValueKey('dipa_pack_pack_sadhana')),
      );
      expect(pradipaRect.top, closeTo(sadhanaRect.top, 1.0));
      expect(sadhanaRect.left, greaterThan(pradipaRect.right));

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Shop & Offer grid and Gold card render cleanly at 360px width with 1.5x text scale in light mode',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final app = await buildAuthedApp();
      addTearDown(app.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: atmaTheme(Brightness.light),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!,
          ),
          home: DipaHubScreen(app: app, initialTab: 1),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('atmadeepa-gold-card')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('AtmaDeepa Gold'), findsOneWidget);
      expect(find.text('Coming soon'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
