import 'dart:io';
import 'dart:ui' as ui;

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/quiz/daily_quiz_service.dart';
import 'package:atmadeepa/services/acharya_service.dart';
import 'package:atmadeepa/services/atma_ai_config.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/cloud_sync_service.dart';
import 'package:atmadeepa/services/daily_streak.dart';
import 'package:atmadeepa/services/dipti_credit_service.dart';
import 'package:atmadeepa/widgets/dipa_widgets.dart';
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
    for (final family in ['Mulish', 'GoogleSans']) {
      await (FontLoader(
        family,
      )..addFont(rootBundle.load('assets/fonts/$family-Variable.ttf'))).load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  group('200-User Dipa Economy Costs & Awards', () {
    test('all AI Dipa offering actions have calibrated costs', () {
      expect(DiptiAction.shlokaRecitation.cost, 12);
      expect(DiptiAction.acharyaChat.cost, 10);
      expect(DiptiAction.innerGuidance.cost, 8);
      expect(DiptiAction.verseCommentaryLong.cost, 7);
      expect(DiptiAction.conceptDissection.cost, 5);
      expect(DiptiAction.verseCommentary.cost, 4);
      expect(DiptiAction.nididhyasana.cost, 4);
      expect(DiptiAction.quizFollowUp.cost, 4);
      expect(DiptiAction.verseCommentaryShort.cost, 2);
      expect(DiptiAction.quickBreakdown.cost, 2);

      expect(
        DiptiAction.forCommentaryLength(CommentaryLength.short),
        DiptiAction.verseCommentaryShort,
      );
      expect(
        DiptiAction.forCommentaryLength(CommentaryLength.medium),
        DiptiAction.verseCommentary,
      );
      expect(
        DiptiAction.forCommentaryLength(CommentaryLength.long),
        DiptiAction.verseCommentaryLong,
      );
    });

    test('free Dipa awards are calibrated for 200-user Gemini API capacity', () {
      expect(AtmaAiConfig.initialDipaGift, 30);
      expect(DiptiCreditService.defaultInitialBalance, 30);
      expect(DiptiCreditService.dailyGiftAmount, 4);
      expect(DiptiCreditService.rewardedAdAmount, 12);
      expect(DiptiCreditService.referralRewardAmount, 25);
      expect(DailyQuizService.perfectReward, 6);
      expect(DailyStreak.firstWeekStartReward, 4);
      expect(DailyStreak.repeatWeekStartReward, 2);
      expect(DailyStreak.dailyStepReward, 1);
      expect(DailyStreak.weeklyMilestoneReward, 20);
      expect(DailyStreak.monthlyMilestoneReward, 60);
      expect(SankalpaState.triadCompletionBonus, 10);
    });
  });

  group('Dipa Offering Bottom Panel', () {
    testWidgets(
      'displays all 7 AI offering cases with live dynamic costs and no overflow',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final auth = AuthService(identity: TestIdentity());
        await auth.signUp(
          email: 'panel@test.org',
          password: 'password123',
          displayName: 'Seeker',
        );
        final app = AppController(
          catalog,
          auth: auth,
          syncService: CloudSyncService(store: TestStore()),
        )..enterPreview();
        addTearDown(app.dispose);

        final boundaryKey = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: boundaryKey,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: atmaTheme(Brightness.light),
              home: Scaffold(
                appBar: AppBar(
                  actions: [DipaBalancePill(app: app, showCount: true)],
                ),
                body: const SizedBox.shrink(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('dipa-balance-pill')));
        await tester.pumpAndSettle();

        expect(find.text('Dipa Offering'), findsOneWidget);
        expect(find.text('Divine AI Chanting'), findsOneWidget);
        expect(find.text('Acharya Dialogue'), findsOneWidget);
        expect(find.text('Inner-State Guidance'), findsOneWidget);
        expect(find.text('Vedantic Commentary'), findsOneWidget);
        expect(find.text('Concept Dissection'), findsOneWidget);
        expect(find.text('Guided Nididhyasana'), findsOneWidget);
        expect(find.text('Quiz AI Explanation'), findsOneWidget);
        expect(find.text('12'), findsOneWidget);
        expect(find.text('10'), findsOneWidget);
        expect(find.text('8'), findsOneWidget);
        expect(find.text('2–7'), findsOneWidget);
        expect(find.text('5'), findsOneWidget);
        expect(find.text('4'), findsNWidgets(2));
        expect(tester.takeException(), isNull);

        await tester.runAsync(() async {
          await precacheImage(
            const AssetImage(DipaIcon.lampAssetPath),
            tester.element(find.text('Dipa Offering')),
          );
        });
        await tester.pumpAndSettle();

        await tester.runAsync(() async {
          final boundary =
              boundaryKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 2);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          final dir = Directory('artifacts/dipa_panel')
            ..createSync(recursive: true);
          await File('${dir.path}/bottom_panel_light.png')
              .writeAsBytes(data!.buffer.asUint8List());
          image.dispose();
        });

        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  });
}
