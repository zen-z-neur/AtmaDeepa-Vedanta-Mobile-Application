import 'package:atmadeepa/services/cloud_sync_service.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/dipti_credit_service.dart';
import 'package:atmadeepa/widgets/dipa_reward_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/backend_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;
  setUpAll(() async {
    catalog = await LocalCatalog.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    for (final family in ['Mulish', 'GoogleSans']) {
      await (FontLoader(
        family,
      )..addFont(rootBundle.load('assets/fonts/$family-Variable.ttf'))).load();
    }
  });

  test(
    'all positive awards emit feedback; spending and restored history do not',
    () {
      var now = DateTime(2026, 11, 1);
      final wallet = DiptiCreditService(clock: () => now);
      addTearDown(wallet.dispose);
      expect(wallet.takeEarnedReward(), 0);
      for (var day = 1; day <= 7; day++) {
        now = DateTime(2026, 11, day);
        final reward = wallet.claimDailyCheckIn();
        expect(wallet.takeEarnedReward(), reward);
        if (day == 7) {
          expect(reward, 10); // day-7 daily reward (weekly milestone claimed via streak badge)
        }
        expect(wallet.claimDailyCheckIn(), 0);
        expect(wallet.takeEarnedReward(), 0);
      }
      expect(wallet.completeChallenge('gita_contemplation'), isTrue);
      expect(wallet.takeEarnedReward(), 9);
      expect(wallet.completeChallenge('gita_contemplation'), isFalse);
      expect(wallet.takeEarnedReward(), 0);
      expect(wallet.redeemInviteCode('VEDANTA'), isTrue);
      expect(wallet.takeEarnedReward(), 25);
      wallet.purchasePack(DipaPack.standardPacks[1]);
      expect(wallet.takeEarnedReward(), 175);
      wallet.replenish(DiptiCreditService.rewardedAdAmount, reason: 'Rewarded ad');
      expect(wallet.takeEarnedReward(), 12);
      wallet.quiz.startToday();
      for (var i = 0; i < 3; i++) {
        wallet.quiz.answer(0);
        wallet.quiz.next();
      }
      expect(wallet.takeEarnedReward(), 0);
      expect(wallet.claimQuizReward(), 6);
      expect(wallet.takeEarnedReward(), 6);
      wallet.quiz.startToday();
      expect(wallet.takeEarnedReward(), 0);
      wallet.consume(DiptiAction.acharyaChat);
      expect(wallet.takeEarnedReward(), 0);
      final saved = wallet.toJson();
      wallet.replenish(10);
      wallet.loadFromJson(saved);
      expect(wallet.takeEarnedReward(), 0);
      wallet.resetTo(wallet.balance + 100, reason: 'Restored from cloud');
      expect(wallet.takeEarnedReward(), 0);
      wallet.resetTo(
        wallet.balance + 48,
        reason: 'Initial Welcome Gift',
        celebrate: true,
      );
      expect(wallet.takeEarnedReward(), 48);
    },
  );

  testWidgets(
    'quiz reward floats above result, disappears and does not replay',
    (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final identity = TestIdentity();
      await identity.signUp('reward@example.test', 'password123', 'Seeker');
      final auth = AuthService(identity: identity);
      await auth.init();
      final app = AppController(catalog, auth: auth)..enterPreview();
      app.themeMode = ThemeMode.dark;
      app.go(Destination.dailyQuiz);
      final boundary = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: AtmadipaApp(controller: app),
        ),
      );
      await tester.pumpAndSettle();
      final before = app.dipti.balance;
      for (var i = 0; i < 3; i++) {
        app.dipti.quiz.answer(0);
        app.dipti.quiz.next();
      }
      await tester.pump();
      expect(find.byType(DipaRewardOverlay), findsNothing);
      expect(app.dipti.balance, before);
      expect(find.byKey(const ValueKey('quiz-claim-reward')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('quiz-claim-reward')));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(DipaRewardOverlay), findsOneWidget);
      expect(find.text('+6 Dipas'), findsOneWidget);
      expect(find.text('Perfect'), findsOneWidget);
      expect(app.dipti.balance, before + 6);
      await tester.runAsync(() async {
        final render =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await render.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File('artifacts/dipa_reward_quiz_preview.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
      await tester.pumpAndSettle();
      expect(find.byType(DipaRewardOverlay), findsNothing);
      expect(find.text('Perfect'), findsOneWidget);
      app.back();
      app.go(Destination.dailyQuiz);
      await tester.pumpAndSettle();
      expect(find.byType(DipaRewardOverlay), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  testWidgets(
    'global overlay covers pushed routes, queues rewards and dismisses safely',
    (tester) async {
      final auth = AuthService(identity: TestIdentity());
      await auth.signUp(
        email: 'overlay@test.org',
        password: 'password123',
        displayName: 'Seeker',
      );
      final app = AppController(
        catalog,
        auth: auth,
        syncService: CloudSyncService(store: TestStore()),
      )..enterPreview();
      await app.recordDailyAppOpen();
      app.dipti.takeEarnedReward();
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();
      var taps = 0;
      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).first,
      );
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => taps++,
                child: const Text('Underlying page'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      app.dipti.replenish(20, reason: 'Rewarded ad');
      await tester.pump();
      expect(find.byType(DipaRewardOverlay), findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('+20 Dipas'), findsOneWidget);
      app.dipti.replenish(50, reason: 'Referral');
      await tester.pump();
      await tester.tapAt(tester.getCenter(find.text('Underlying page')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(taps, 0);
      expect(find.text('+50 Dipas'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byType(DipaRewardOverlay), findsNothing);
      await tester.tap(find.text('Underlying page'));
      expect(taps, 1);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  testWidgets(
    'pending startup rewards wait for ready; owner switch clears celebration',
    (tester) async {
      final wallet = DiptiCreditService();
      wallet.replenish(15);
      Future<void> open({required String owner, required bool enabled}) =>
          tester.pumpWidget(
            MaterialApp(
              home: AtmaLocaleScope(
                language: AppLanguage.nepali,
                child: DipaRewardHost(
                  wallet: wallet,
                  owner: owner,
                  enabled: enabled,
                  child: const Scaffold(),
                ),
              ),
            ),
          );
      await open(owner: 'first', enabled: false);
      expect(find.byType(DipaRewardOverlay), findsNothing);
      await open(owner: 'first', enabled: true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('+१५ दीप'), findsOneWidget);
      wallet.replenish(50);
      await tester.pump();
      wallet.loadFromJson({'balance': 5});
      await open(owner: 'second', enabled: true);
      await tester.pumpAndSettle();
      expect(find.byType(DipaRewardOverlay), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      wallet.dispose();
    },
  );

  test('dipa_bonus.mp3 is bundled in APK assets', () {
    expect(
      File('assets/audio/dipa_bonus.mp3').lengthSync(),
      greaterThan(10000),
    );
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('assets/audio/dipa_bonus.mp3'),
    );
  });
}
