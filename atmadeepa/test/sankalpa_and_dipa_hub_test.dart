import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/dipa_hub_screen.dart';
import 'package:atmadeepa/screens/sankalpa_screen.dart';
import 'package:atmadeepa/screens/streak_screen.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/cloud_sync_service.dart';
import 'package:atmadeepa/services/dipti_credit_service.dart';
import 'package:atmadeepa/widgets/daily_check_in_card.dart';
import 'package:atmadeepa/widgets/dipa_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/backend_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  group('Dipa Lamp PNG & Animated Streak Flame GIF Assets', () {
    test(
      'dipa_lamp.png and streak_flame.gif exist in bundle with valid headers',
      () async {
        final dipaBytes = await rootBundle.load(DipaIcon.lampAssetPath);
        final streakBytes = await rootBundle.load(StreakFlame.gifAssetPath);
        expect(dipaBytes.lengthInBytes, greaterThan(1000));
        expect(streakBytes.lengthInBytes, greaterThan(1000));
        // Verify PNG signature (0x89 'P' 'N' 'G')
        final dipaSig = dipaBytes.buffer.asUint8List(0, 4);
        expect(dipaSig, [0x89, 0x50, 0x4E, 0x47]);
        // Verify GIF89a signature
        final streakHeader = String.fromCharCodes(
          streakBytes.buffer.asUint8List(0, 6),
        );
        expect(streakHeader, 'GIF89a');
      },
    );
  });

  group(
    'Sankalpa Pool, Easy/Medium/Hard Triad, Locked Pool & Auto-Tracking',
    () {
      test(
        'pool contains Easy, Medium, and Hard challenges with scaled rewards and Triad bonus',
        () {
          expect(SankalpaChallenge.dailyPool.length, greaterThanOrEqualTo(60));
          expect(
            SankalpaChallenge.parayanaPool.length,
            greaterThanOrEqualTo(16),
          );
          expect(SankalpaChallenge.sadhanaAndInnerPool, isNotEmpty);
          expect(SankalpaChallenge.easyPool, isNotEmpty);
          expect(SankalpaChallenge.mediumPool, isNotEmpty);
          expect(SankalpaChallenge.hardPool, isNotEmpty);
          expect(
            SankalpaChallenge.byId('read_any_20')?.title,
            'Read 20 Verses',
          );
          expect(
            SankalpaChallenge.byId('ai_chant_10')?.title,
            '10 AI Shloka Chants',
          );
          expect(SankalpaChallenge.byId('sadhana_1')?.categoryTag, 'Sadhana');
          expect(
            SankalpaChallenge.byId('parayana_nirvana_shatkam')?.isParayana,
            isTrue,
          );
          expect(SankalpaState.triadCompletionBonus, 10);
        },
      );

      test('each day provides 1 Easy, 1 Medium, and 1 Hard challenge with distinct categories, awards bonus on triad completion, and rotates daily', () {
        var now = DateTime(2026, 11, 4, 10, 0);
        final wallet = DiptiCreditService(initialBalance: 50, clock: () => now);
        addTearDown(wallet.dispose);

        final day1Triad = wallet.sankalpa.todayChallenges;
        expect(day1Triad, hasLength(3));
        expect(day1Triad[0].difficulty, SankalpaDifficulty.easy);
        expect(day1Triad[1].difficulty, SankalpaDifficulty.medium);
        expect(day1Triad[2].difficulty, SankalpaDifficulty.hard);
        expect(
          day1Triad.map((c) => c.categoryTag).toSet().length,
          3,
        );
        expect(wallet.sankalpa.isOnCooldownToday, isFalse);

        final expectedReward = wallet.sankalpa.todayTriadReward;
        expect(
          expectedReward,
          wallet.sankalpa.todayTriadBaseReward +
              SankalpaState.triadCompletionBonus,
        );

        // Satisfy every requirement for today's 3 active challenges
        for (final challenge in day1Triad) {
          for (final req in challenge.requirements) {
            switch (req.type) {
              case SankalpaMetricType.versesReadAny:
                for (var i = 0; i < req.target; i++) {
                  wallet.recordVerseRead(
                    verseId: 'any_v_$i',
                    scriptureId: 'gita',
                    categoryName: 'gita',
                  );
                }
              case SankalpaMetricType.versesReadScripture:
                final sid = req.targetId ?? 'gita';
                for (var i = 0; i < req.target; i++) {
                  wallet.recordVerseRead(
                    verseId: '${sid}_v_$i',
                    scriptureId: sid,
                  );
                }
              case SankalpaMetricType.versesReadCategory:
                final cat = req.targetId ?? 'upanishads';
                for (var i = 0; i < req.target; i++) {
                  wallet.recordVerseRead(
                    verseId: '${cat}_v_$i',
                    scriptureId: 'isha',
                    categoryName: cat,
                  );
                }
              case SankalpaMetricType.distinctScripturesReadToday:
                for (var i = 0; i < req.target; i++) {
                  wallet.recordVerseRead(
                    verseId: 'multi_s_${i}_v',
                    scriptureId: 'scripture_$i',
                  );
                }
              case SankalpaMetricType.aiChantsPlayed:
                for (var i = 0; i < req.target; i++) {
                  wallet.recordAiChantPlayed();
                }
              case SankalpaMetricType.nididhyasanaCompleted:
                for (var i = 0; i < req.target; i++) {
                  wallet.recordNididhyasana();
                }
              case SankalpaMetricType.acharyaStudyCompleted:
                for (var i = 0; i < req.target; i++) {
                  wallet.recordAcharyaStudy();
                }
              case SankalpaMetricType.sadhanaCompleted:
                for (var i = 0; i < req.target; i++) {
                  wallet.recordSadhanaCompleted();
                }
              case SankalpaMetricType.innerGuidanceCompleted:
                for (var i = 0; i < req.target; i++) {
                  wallet.recordInnerGuidancePractice('state_$i');
                }
              case SankalpaMetricType.reflectionsWritten:
                for (var i = 0; i < req.target; i++) {
                  wallet.recordReflectionWritten('refl_v_$i');
                }
              case SankalpaMetricType.dailyQuizCompleted:
                wallet.quiz.startToday();
                wallet.quiz.answer(0);
                wallet.quiz.next();
                wallet.quiz.answer(0);
                wallet.quiz.next();
                wallet.quiz.answer(0);
              case SankalpaMetricType.sanghaDiscussionsCreated:
                for (var i = 0; i < req.target; i++) {
                  wallet.recordSanghaDiscussionCreated();
                }
              case SankalpaMetricType.sanghaRepliesCreated:
                for (var i = 0; i < req.target; i++) {
                  wallet.recordSanghaReplyCreated();
                }
              case SankalpaMetricType.sanghaInteractionsTotal:
                for (var i = 0; i < req.target; i++) {
                  wallet.recordSanghaReplyCreated();
                }
              case SankalpaMetricType.wholeScriptureCompleted:
                break;
            }
          }
        }

        // Verify all 3 challenges are completed, award + bonus are granted, and cooldown is active for today
        expect(wallet.sankalpa.isOnCooldownToday, isTrue);
        final collectionRewards = wallet.history
            .where((tx) => tx.id.startsWith('milestone_'))
            .fold<int>(0, (sum, tx) => sum + tx.amount);
        expect(wallet.balance, 50 + expectedReward + collectionRewards);
        expect(
          wallet.history.any((tx) => tx.actionName == 'Daily Sankalpa Triad'),
          isTrue,
        );
        expect(wallet.claimDailySankalpaTriad(), 0);

        // Advance to next day: cooldown ends and newest 3 challenges appear
        now = DateTime(2026, 11, 5, 9, 0);
        expect(wallet.sankalpa.isOnCooldownToday, isFalse);
        final day2Triad = wallet.sankalpa.todayChallenges;
        expect(day2Triad, hasLength(3));
        expect(day2Triad[0].difficulty, SankalpaDifficulty.easy);
        expect(day2Triad[1].difficulty, SankalpaDifficulty.medium);
        expect(day2Triad[2].difficulty, SankalpaDifficulty.hard);
        expect(
          day2Triad.map((c) => c.id).toList(),
          isNot(equals(day1Triad.map((c) => c.id).toList())),
        );
        expect(
          wallet.sankalpa.completedTodayCount(wallet.completedChallenges),
          0,
        );
      });

      test('Whole-scripture Parayana tracks cumulative opened verses across days and awards Dipas on completion', () {
        var now = DateTime(2026, 11, 4);
        final wallet = DiptiCreditService(initialBalance: 10, clock: () => now);
        addTearDown(wallet.dispose);

        // Open 3 verses of Nirvana Shatkam (total 6 verses) on Day 1
        for (var i = 1; i <= 3; i++) {
          wallet.recordVerseRead(
            verseId: 'nirvana_shatkam_$i',
            scriptureId: 'nirvana_shatkam',
            categoryName: 'prakarana',
            totalScriptureVerses: 6,
          );
        }
        expect(
          wallet.sankalpa.readVersesCountForScripture('nirvana_shatkam'),
          3,
        );
        expect(
          wallet.sankalpa.isScriptureCompleted('nirvana_shatkam'),
          isFalse,
        );
        expect(wallet.balance, 10);
        expect(wallet.badgeDates['shloka_1'], isNotNull);
        expect(wallet.badgeDates['shloka_3'], isNotNull);

        // Open remaining 3 verses on Day 2
        now = DateTime(2026, 11, 5);
        for (var i = 4; i <= 6; i++) {
          wallet.recordVerseRead(
            verseId: 'nirvana_shatkam_$i',
            scriptureId: 'nirvana_shatkam',
            categoryName: 'prakarana',
            totalScriptureVerses: 6,
          );
        }
        expect(
          wallet.sankalpa.readVersesCountForScripture('nirvana_shatkam'),
          6,
        );
        expect(wallet.sankalpa.isScriptureCompleted('nirvana_shatkam'), isTrue);
        expect(
          wallet.badgeDates['parayana_nirvana_shatkam'],
          isNotNull,
        );
        // Claim earned milestones -> Nirvana Shatkam Parayana awards +12 Dipas
        for (final id in wallet.badgeDates.keys.toList()) {
          wallet.claimMilestone(id);
        }
        expect(wallet.balance, 10 + 2 + 3 + 4 + 12);
        expect(
          wallet.completedChallenges.contains('parayana_nirvana_shatkam'),
          isTrue,
        );
      });

      test('Opening a passage in AppController does not mark the verse as read until completed', () {
        final auth = AuthService(identity: TestIdentity());
        final app = AppController(
          catalog,
          auth: auth,
          syncService: CloudSyncService(store: TestStore()),
        )..enterPreview();
        addTearDown(app.dispose);

        final firstPassage = catalog.passages.first;
        app.openPassage(firstPassage.id);
        expect(
          app.dipti.sankalpa.readVersesCountForScripture(
            firstPassage.scriptureId,
          ),
          0,
        );
        app.markVerseRead(firstPassage);
        expect(
          app.dipti.sankalpa.readVersesCountForScripture(
            firstPassage.scriptureId,
          ),
          greaterThanOrEqualTo(1),
        );
      });
    },
  );

  group('Independent Streak, Slidable Daily Check-in & Locked Sankalpa UI', () {
    testWidgets(
      'Streak activates on online app open without claiming check-in; Daily Check-in slides -7/+7 days and claims manually; Pool & Whole Scriptures stay locked',
      (tester) async {
        tester.view.physicalSize = const Size(420, 920);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final auth = AuthService(identity: TestIdentity());
        await auth.signUp(
          email: 'manualcheckin@test.org',
          password: 'password123',
          displayName: 'Seeker',
        );
        final app = AppController(
          catalog,
          auth: auth,
          syncService: CloudSyncService(store: TestStore()),
        )..enterPreview();
        addTearDown(app.dispose);

        await app.recordDailyAppOpen();
        // Streak is active immediately on app open, while Daily Check-in Dipa remains unclaimed
        expect(app.dipti.streak.count, 1);
        expect(app.dipti.canClaimDailyCheckIn, isTrue);
        final beforeBalance = app.dipti.balance;

        await tester.pumpWidget(
          MaterialApp(
            theme: atmaTheme(Brightness.light),
            home: DipaHubScreen(app: app),
          ),
        );
        await tester.pumpAndSettle();

        // Streak summary banner is removed from DipaHubScreen
        expect(find.byKey(const ValueKey('streak-summary')), findsNothing);

        // Verify slidable DailyCheckInCard renders current 5-day window and slides to past/future
        expect(find.byType(DailyCheckInCard), findsOneWidget);
        expect(
          find.byKey(const ValueKey('daily-checkin-slider')),
          findsOneWidget,
        );
        for (var d = 1; d <= 5; d++) {
          expect(find.byKey(ValueKey('daily-checkin-day-$d')), findsOneWidget);
        }

        // Slide to previous week (-7..-3) and back
        await tester.tap(find.byKey(const ValueKey('daily-checkin-prev')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('daily-checkin-next')));
        await tester.pumpAndSettle();

        // Verify manual Claim button is present and claims +4 Dipas on Day 1 when tapped
        final claimBtn = find.byKey(const ValueKey('daily-check-in-claim'));
        expect(claimBtn, findsOneWidget);
        await tester.tap(claimBtn);
        await tester.pumpAndSettle();

        expect(app.dipti.canClaimDailyCheckIn, isFalse);
        expect(app.dipti.balance, beforeBalance + 4);
        expect(
          find.byKey(const ValueKey('daily-check-in-claimed-badge')),
          findsOneWidget,
        );

        // Verify Streaks & Milestones entry is present on DipaHubScreen Rewards tab
        final openStreaksBtn = find.byKey(
          const ValueKey('open-streaks-milestones'),
        );
        await tester.ensureVisible(openStreaksBtn);
        await tester.pumpAndSettle();
        expect(openStreaksBtn, findsOneWidget);

        // Open dedicated SankalpaScreen from DipaHubScreen
        final openSankalpaBtn = find.byKey(
          const ValueKey('open-sankalpa-screen'),
        );
        await tester.ensureVisible(openSankalpaBtn);
        await tester.pumpAndSettle();
        await tester.tap(openSankalpaBtn);
        await tester.pumpAndSettle();

        expect(find.byType(SankalpaScreen), findsOneWidget);
        expect(find.text("Today's Sankalpa"), findsOneWidget);
        expect(
          find.byKey(const ValueKey('sankalpa-daily-card-0')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('sankalpa-daily-card-1')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('sankalpa-daily-card-2')),
          findsOneWidget,
        );

        // Pool, Whole Scriptures (Milestones), and Tomorrow preview are NOT shown in SankalpaScreen
        expect(find.text('Whole Scriptures'), findsNothing);
        expect(find.text('Challenge Pool'), findsNothing);
        expect(find.text('Tomorrow'), findsNothing);

        // Return to DipaHubScreen and tap Streaks & milestones to open StreakScreen
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        expect(find.byType(DipaHubScreen), findsOneWidget);

        await tester.ensureVisible(openStreaksBtn);
        await tester.pumpAndSettle();
        await tester.tap(openStreaksBtn);
        await tester.pumpAndSettle();
        expect(find.byType(StreakScreen), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  });
}
