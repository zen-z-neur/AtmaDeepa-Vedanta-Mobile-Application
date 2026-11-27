import 'dart:io';
import 'dart:ui' as ui;

import 'package:atmadeepa/screens/streak_screen.dart';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/cloud_sync_service.dart';
import 'package:atmadeepa/services/dipti_credit_service.dart';
import 'package:atmadeepa/services/practice_milestone.dart';
import 'package:atmadeepa/widgets/practice_badges.dart';
import 'package:atmadeepa/ui_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/backend_fakes.dart';
import 'helpers/sangha_fake.dart';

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
  test('distinct readings, reflections and full texts retain a single dated reward after restore', () {
    final wallet = DiptiCreditService(
      initialBalance: 0,
      clock: () => DateTime(2026, 11, 17),
    );
    addTearDown(wallet.dispose);
    for (var i = 1; i <= 6; i++) {
      for (var revisit = 0; revisit < 2; revisit++) {
        wallet.recordVerseRead(
          verseId: 'nirvana_$i',
          scriptureId: 'nirvana_shatkam',
          totalScriptureVerses: 6,
        );
      }
    }
    expect(wallet.balance, 0);
    expect(wallet.unclaimedMilestoneCount, 4);
    for (final id in wallet.badgeDates.keys) {
      wallet.claimMilestone(id);
    }
    expect(wallet.claimMilestone('shloka_1'), 0);
    expect(wallet.balance, 5 + 8 + 10 + 30);
    expect(wallet.badgeDates['parayana_nirvana_shatkam'], '2026-11-17');
    for (final count in [1, 1, 0, 1]) {
      wallet.recordReflectionCount(count);
    }
    wallet.claimMilestone('reflection_1');
    expect(wallet.balance, 58);
    final restored = DiptiCreditService()..loadFromJson(wallet.toJson());
    addTearDown(restored.dispose);
    expect(restored.balance, 58);
    expect(restored.badgeDates, wallet.badgeDates);
    expect(restored.takeEarnedReward(), 0);
    expect(
      PracticeMilestone.all.map((b) => b.id).toSet(),
      hasLength(PracticeMilestone.all.length),
    );
    final legacy = wallet.toJson()..remove('practiceBadges');
    legacy['balance'] = 30;
    legacy['history'] = [];
    restored.loadFromJson(legacy);
    expect(restored.balance, 30);
    expect(restored.takeEarnedReward(), 0);
    restored.loadFromJson(restored.toJson());
    expect(restored.balance, 30);
    restored.loadFromJson({'balance': 0});
    expect(restored.badgeDates, isEmpty);
  });

  test('chanting, Acharya depth and Inner Guidance progress persist and pay only when claimed', () {
    final wallet = DiptiCreditService(
      initialBalance: 0,
      clock: () => DateTime(2026, 11, 18),
    );
    addTearDown(wallet.dispose);

    for (var i = 0; i < 3; i++) {
      wallet.recordAiChantPlayed();
    }
    for (var depth = 1; depth <= 7; depth++) {
      wallet.recordAcharyaStudy(dialogueDepth: depth.clamp(1, 5));
    }
    for (var i = 0; i < 3; i++) {
      wallet.recordAcharyaStudy(innerGuidance: true);
    }
    for (final state in ['restless', 'sorrow', 'fear']) {
      wallet.recordInnerGuidancePractice(state);
      wallet.recordInnerGuidancePractice(state);
    }
    for (var i = 0; i < 3; i++) {
      wallet.recordSadhanaCompleted();
    }

    expect(wallet.balance, 0);
    expect(wallet.unclaimedMilestoneCount, 13);
    expect(wallet.badgeDates['chanting_3'], '2026-11-18');
    expect(wallet.badgeDates['acharya_depth_5'], '2026-11-18');
    expect(wallet.badgeDates['inner_practice_3'], '2026-11-18');
    expect(wallet.badgeDates['sadhana_1'], '2026-11-18');
    expect(wallet.badgeDates['sadhana_3'], '2026-11-18');
    expect(
      wallet.practiceProgress(PracticeMilestone.byId['acharya_depth_8']!),
      5,
    );

    final restored = DiptiCreditService(initialBalance: 999)
      ..loadFromJson(wallet.toJson());
    addTearDown(restored.dispose);
    expect(restored.balance, 0);
    expect(restored.unclaimedMilestoneCount, 13);
    expect(
      restored.practiceProgress(PracticeMilestone.byId['inner_practice_9']!),
      3,
    );
    expect(
      restored.practiceProgress(PracticeMilestone.byId['sadhana_7']!),
      3,
    );

    for (final id in restored.badgeDates.keys.toList()) {
      restored.claimMilestone(id);
    }
    expect(restored.balance, 173);
    expect(restored.unclaimedMilestoneCount, 0);
    expect(restored.claimMilestone('chanting_1'), 0);
    expect(PracticeMilestone.all, hasLength(103));
  });

  testWidgets(
    'earned medals have a luminous rim and legible symbols on every path',
    (tester) async {
      final badges = [
        for (final path in PracticePath.values)
          PracticeMilestone.all.firstWhere((badge) => badge.path == path),
      ];
      for (final brightness in Brightness.values) {
        await tester.pumpWidget(
          MaterialApp(
            theme: atmaTheme(brightness, AppLanguage.english),
            home: Scaffold(
              body: Wrap(
                children: [
                  for (final badge in badges)
                    PracticeMedallion(badge, earned: true),
                  PracticeMedallion(badges.first, earned: false),
                ],
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));
        final medals = find.byType(PracticeMedallion);
        expect(medals, findsNWidgets(badges.length + 1));
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'a reader earns a card, shares to a joined circle, and a locked card cannot be shared',
    (tester) async {
      final identity = TestIdentity();
      await identity.signUp('practice@example.test', 'password', 'Seeker');
      final auth = AuthService(identity: identity);
      await auth.init();
      final repo = TestSanghaRepository();
      final uid = auth.currentUser!.id;
      await repo.saveNickname(uid, 'Viveka', 'Seeker', 'preset:om');
      await repo.changeList(uid, 'joined', 'gita', true);
      final app = AppController(
        catalog,
        auth: auth,
        sanghaRepository: repo,
        syncService: CloudSyncService(store: TestStore()),
      );
      app.sangha.start();
      final before = app.dipti.balance;
      tester.view.physicalSize = const Size(390, 840);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final frame = GlobalKey();
      Future<void> savePreview(String path) async {
        if (path.isEmpty) return;
        await tester.runAsync(() async {
          final boundary =
              frame.currentContext!.findRenderObject() as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 2);
          try {
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await File(path).writeAsBytes(bytes!.buffer.asUint8List());
          } finally {
            image.dispose();
          }
        });
      }

      await tester.pumpWidget(
        RepaintBoundary(
          key: frame,
          child: MaterialApp(
            theme: atmaTheme(Brightness.light, AppLanguage.english),
            darkTheme: atmaTheme(Brightness.dark, AppLanguage.english),
            debugShowCheckedModeBanner: false,
            builder: (_, child) => AtmaBackdrop(child: child!),
            home: StreakScreen(app: app),
          ),
        ),
      );
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      final first = find.byKey(const ValueKey('badge-shloka_1'));
      final third = find.byKey(const ValueKey('badge-shloka_3'));
      bool isEarned(Finder tile) => tester
          .widget<PracticeMedallion>(
            find.descendant(of: tile, matching: find.byType(PracticeMedallion)),
          )
          .earned;
      expect(isEarned(first), false);
      await tester.ensureVisible(first);
      await tester.tap(first);
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      final dialog = find.byType(Dialog);
      expect(tester.widget<Dialog>(dialog).backgroundColor?.a, 1);
      expect(
        find.descendant(of: dialog, matching: find.text('Locked')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dialog, matching: find.text('0 / 1')),
        findsOneWidget,
      );
      expect(find.text('Read your first shloka.'), findsOneWidget);
      expect(
        find.textContaining('5 Dipas', findRichText: true),
        findsOneWidget,
      );
      expect(find.byType(AchievementCard), findsNothing);
      expect(find.text('Share image'), findsNothing);
      await savePreview(const String.fromEnvironment('LOCKED_POPUP_PREVIEW'));
      app.openPassage('gita_2_47');
      // Just opening the passage should not count toward milestone progress.
      expect(app.dipti.unclaimedMilestoneCount, 0);
      app.markVerseRead(app.catalog.findPassage('gita_2_47')!);
      app.markVerseRead(app.catalog.findPassage('gita_2_47')!);
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(app.dipti.balance, before);
      expect(app.dipti.unclaimedMilestoneCount, 1);
      expect(find.text('Share image'), findsOneWidget);
      expect(
        find.descendant(of: dialog, matching: find.text('Ready to claim')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(AchievementCard),
          matching: find.textContaining('Claim reward'),
        ),
        findsNothing,
      );
      await tester.tap(find.byType(AtmaFilledButton));
      await tester.pump();
      expect(app.dipti.balance, before + 5);
      expect(app.dipti.unclaimedMilestoneCount, 0);
      expect(find.text('Reward claimed'), findsOneWidget);
      await savePreview(const String.fromEnvironment('EARNED_POPUP_PREVIEW'));
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(
        tester.widget<Dialog>(dialog).backgroundColor,
        AtmaColors.elevatedLight,
      );
      await savePreview(const String.fromEnvironment('LIGHT_POPUP_PREVIEW'));
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.byType(CloseButton));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(isEarned(first), true);
      expect(isEarned(third), false);
      expect(
        find.descendant(of: first, matching: find.text('Share')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: third, matching: find.text('1 / 3')),
        findsOneWidget,
      );
      Scrollable.of(tester.element(first)).position.jumpTo(0);
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await Scrollable.ensureVisible(
        tester.element(
          find.byWidgetPredicate(
            (w) => w is AtmaText && w.data == 'Your collection',
          ),
        ),
        alignment: .05,
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.widgetWithText(ChoiceChip, 'Earned'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(first, findsOneWidget);
      expect(third, findsNothing);
      await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await Scrollable.ensureVisible(
        tester.element(
          find.byWidgetPredicate(
            (w) => w is AtmaText && w.data == 'Your collection',
          ),
        ),
        alignment: .05,
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await savePreview(const String.fromEnvironment('BADGE_GALLERY_PREVIEW'));
      const newPathsPreview = String.fromEnvironment('NEW_MILESTONE_PREVIEW');
      if (newPathsPreview.isNotEmpty) {
        final chantingChip = find.widgetWithText(ChoiceChip, 'Chanting');
        await tester.ensureVisible(chantingChip);
        await tester.pump();
        await tester.tap(chantingChip);
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));
        await savePreview(newPathsPreview);
        final allChip = find.widgetWithText(ChoiceChip, 'All');
        await tester.ensureVisible(allChip);
        await tester.pump();
        await tester.tap(allChip);
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));
        await Scrollable.ensureVisible(tester.element(first), alignment: .5);
        await tester.pump();
      }
      await tester.tap(first);
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find
            .ancestor(
              of: find.byType(AchievementCard),
              matching: find.byType(RepaintBoundary),
            )
            .first,
      );
      await tester.runAsync(() async {
        final params = await achievementImageShare(
          boundary,
          PracticeMilestone.byId['shloka_1']!,
          'First shloka',
        );
        final file = params.files!.single;
        final bytes = await file.readAsBytes();
        expect(file.mimeType, 'image/png');
        expect(bytes.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
        expect(params.fileNameOverrides, ['AtmaDeepa-shloka_1.png']);
        const preview = String.fromEnvironment('PRACTICE_CARD_PREVIEW');
        if (preview.isNotEmpty) await File(preview).writeAsBytes(bytes);
      });
      await tester.tap(find.text('Share to Sangha'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.byType(SimpleDialogOption).first);
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      final published = repo.practice['gita']![uid]!;
      expect((published['shared'] as Map).keys, ['shloka_1']);
      expect(app.dipti.balance, before + 5);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
      auth.dispose();
      await repo.close();
    },
  );
}
