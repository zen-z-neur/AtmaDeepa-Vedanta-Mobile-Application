import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/sangha/sangha_models.dart';
import 'package:atmadeepa/sangha/sangha_service.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/backend_fakes.dart';
import 'helpers/sangha_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;
  setUpAll(() async => catalog = await LocalCatalog.load());

  test('nickname validation supports Sanskrit and IAST; invitation and UTC week keys are stable', () {
    for (final name in [
      'जिज्ञासु',
      'Jijnasu',
      'Ānanda',
      'Mumukṣu',
      'शान्ति 108',
    ]) {
      expect(validateSanghaNickname(name), isNull);
    }
    for (final name in ['', 'a', '1234', '<script>', 'x' * 33]) {
      expect(validateSanghaNickname(name), isNotNull);
    }
    expect(SanghaCircle.fromInvitation('  sangha-gita '), SanghaCircle.all[1]);
    expect(SanghaCircle.fromInvitation('https://fake.example'), isNull);
    expect(
      SanghaPrompt.at(DateTime.parse('2026-11-02T00:00:00Z')).key,
      '2026-11-02',
    );
    expect(
      SanghaPrompt.at(DateTime.parse('2026-11-02T05:45:00+05:45')).key,
      '2026-11-02',
    );
    expect(
      SanghaPrompt.at(DateTime.parse('2026-11-01T23:59:00Z')).key,
      '2026-10-26',
    );
    for (final lang in [AppLanguage.hindi, AppLanguage.nepali]) {
      expect(UiCopy.translate('Sangha', lang), 'Sangha');
      expect(
        SanghaPrompt.at(DateTime.utc(2026, 11, 1)).text(lang),
        isNot(SanghaPrompt.prompts[0]),
      );
    }
  });

  test(
    'service isolates accounts and never reports failed writes as member state',
    () async {
      final identity = TestIdentity();
      await identity.signUp(
        'one@example.com',
        'password',
        'First Seeker',
        avatarUrl: 'preset:om',
      );
      final auth = AuthService(identity: identity);
      final repository = TestSanghaRepository();
      final service = SanghaService(auth, repository)..start();
      await Future<void>.delayed(Duration.zero);
      await service.saveNickname('Viveka');
      await Future<void>.delayed(Duration.zero);
      expect(service.ready, isTrue);
      expect(repository.profiles[service.uid]!.displayName, 'First Seeker');
      expect(repository.profiles[service.uid]!.avatarUrl, 'preset:om');
      await service.changeList('joined', 'gita', true);
      await Future<void>.delayed(Duration.zero);
      repository.fail = true;
      await expectLater(
        service.changeList('saved', 'unconfirmed', true),
        throwsStateError,
      );
      expect(service.member!.saved, isEmpty);
      repository.fail = false;
      await auth.signOut();
      expect(service.member, isNull);
      expect(service.moderator, isFalse);
      await auth.signUp(
        email: 'two@example.com',
        password: 'password',
        displayName: 'Second Seeker',
      );
      await Future<void>.delayed(Duration.zero);
      expect(service.member, isNull);
      await service.saveNickname('Maitri');
      await Future<void>.delayed(Duration.zero);
      expect(service.member!.joined, isEmpty);
      expect(service.member!.nickname, 'Maitri');
      service.dispose();
      auth.dispose();
      await repository.close();
    },
  );

  Future<(AppController, TestSanghaRepository)> signedApp() async {
    final identity = TestIdentity();
    await identity.signUp(
      'seeker@example.com',
      'password',
      'Ananya Sharma',
      avatarUrl: 'preset:om',
    );
    final repo = TestSanghaRepository();
    final app = AppController(
      catalog,
      auth: AuthService(identity: identity),
      sanghaRepository: repo,
    )..enterPreview();
    return (app, repo);
  }

  Future<void> reveal(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        220,
        scrollable: find.byType(Scrollable).last,
      );
    } else {
      await tester.ensureVisible(finder);
    }
    await tester.pumpAndSettle();
  }

  testWidgets(
    'nickname setup, join, publish, reply, gratitude and save form one working journey',
    (tester) async {
      final (app, repo) = await signedApp();
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('dock-destination-4')));
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.sangha);
      expect(find.text(sanghaName), findsOneWidget);
      final gita = find.byKey(const ValueKey('sangha-circle-gita'));
      await reveal(tester, gita);
      await tester.tap(gita);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('sangha-nickname-input')),
        findsOneWidget,
      );
      await tester.tap(find.text('Jijnasu'));
      await tester.pumpAndSettle();
      await reveal(tester, find.byType(CheckboxListTile));
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await reveal(tester, find.text('Save nickname'));
      await tester.tap(find.text('Save nickname'));
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.sanghaCircle);
      await tester.tap(find.text('Join circle'));
      await tester.pumpAndSettle();
      expect(repo.members[app.sangha.uid]!.joined, contains('gita'));
      await tester.tap(find.byKey(const ValueKey('sangha-compose')));
      await tester.pumpAndSettle();
      await reveal(tester, find.byKey(const ValueKey('sangha-publish')));
      await tester.tap(find.byKey(const ValueKey('sangha-publish')));
      await tester.pumpAndSettle();
      expect(
        find.text('Add a title with at least 3 characters.'),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const ValueKey('sangha-post-title')),
        'How do we practise without attachment?',
      );
      await tester.enterText(
        find.byKey(const ValueKey('sangha-post-body')),
        'I am reflecting on effort and the wish for a particular result. How do you approach this in daily life?',
      );
      await reveal(tester, find.byKey(const ValueKey('sangha-publish')));
      await tester.tap(find.byKey(const ValueKey('sangha-publish')));
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.sanghaThread);
      expect(find.text('Ananya Sharma'), findsOneWidget);
      expect(find.text('Jijnasu'), findsOneWidget);
      expect(find.text('seeker@example.com'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('sangha-reply')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('sangha-reply-input')),
        'A pause before action helps me notice expectation.',
      );
      await reveal(tester, find.text('Share reply'));
      await tester.tap(find.text('Share reply'));
      await tester.pumpAndSettle();
      expect(repo.replies.values.single.single.body, contains('A pause'));
      await reveal(tester, find.text('Offer gratitude'));
      await tester.tap(find.text('Offer gratitude'));
      await tester.pumpAndSettle();
      expect(find.text('Gratitude offered'), findsOneWidget);
      await tester.tap(find.byTooltip('Save discussion'));
      await tester.pumpAndSettle();
      expect(
        repo.members[app.sangha.uid]!.saved,
        contains(repo.posts.keys.single),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
      await repo.close();
    },
  );

  testWidgets(
    'verse attachment filters references through searchable scripture and verse comboboxes',
    (tester) async {
      final (app, repo) = await signedApp();
      final uid = app.auth.currentUser!.id;
      await repo.saveNickname(uid, 'Jijnasu', 'Ananya Sharma', 'preset:om');
      await repo.changeList(uid, 'joined', 'gita', true);
      app.sangha.start();
      app.go(Destination.sanghaCircle, id: 'gita');
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sangha-compose')));
      await tester.pumpAndSettle();
      await reveal(tester, find.text('Attach a verse'));
      await tester.tap(find.text('Attach a verse'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('sangha-scripture-combo')),
        'Gita',
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('sangha-scripture-option-gita')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('sangha-scripture-option-gita')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('sangha-verse-reference-combo')),
        '2.47',
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('sangha-verse-option-gita_2_47')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('sangha-verse-option-gita_2_47')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('sangha-attach-selected-verse')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Bhagavad Gita 2.47'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
      await repo.close();
    },
  );

  testWidgets(
    'public name stays below nickname in both themes and all locales at large text',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final (app, repo) = await signedApp();
      final uid = app.auth.currentUser!.id;
      await repo.saveNickname(uid, 'जिज्ञासु', 'Ananya Sharma', 'preset:om');
      await repo.changeList(uid, 'joined', 'gita', true);
      await repo.publish(
        uid,
        SanghaPost(
          id: '',
          circleId: 'gita',
          authorId: uid,
          nickname: 'जिज्ञासु',
          title: 'A thoughtful question',
          body: 'A reflection from today’s study.',
          kind: 'question',
          createdAt: DateTime.now(),
        ),
      );
      for (final theme in [ThemeMode.light, ThemeMode.dark]) {
        for (final lang in AppLanguage.values) {
          app.setTheme(theme);
          app.setUiLanguage(lang);
          app.go(Destination.sangha);
          await tester.pumpWidget(AtmadipaApp(controller: app));
          await tester.pumpAndSettle();
          expect(find.text('Sangha'), findsWidgets);
          expect(tester.takeException(), isNull, reason: 'hub $theme $lang');
          app.go(Destination.sanghaCircle, id: 'gita');
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: 'circle $theme $lang');
          app.go(Destination.sanghaThread, id: repo.posts.keys.single);
          await tester.pumpAndSettle();
          expect(find.text('जिज्ञासु'), findsOneWidget);
          expect(find.text('Ananya Sharma'), findsOneWidget);
          final nickname = tester.getRect(find.text('जिज्ञासु'));
          final name = tester.getRect(find.text('Ananya Sharma'));
          expect(name.top, greaterThan(nickname.top));
          expect(
            tester.widget<Text>(find.text('Ananya Sharma')).style!.fontSize,
            lessThan(
              tester.widget<Text>(find.text('जिज्ञासु')).style!.fontSize!,
            ),
          );
          expect(tester.takeException(), isNull, reason: '$theme $lang');
        }
      }
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
      await repo.close();
    },
  );
  testWidgets(
    'report, block, unblock, moderation and private reply inbox are actionable',
    (tester) async {
      final (app, repo) = await signedApp();
      final uid = app.auth.currentUser!.id;
      await repo.saveNickname(uid, 'Jijnasu', 'Ananya Sharma', 'preset:om');
      await repo.changeList(uid, 'joined', 'gita', true);
      await repo.saveNickname('other', 'Maitri', 'Rohan Mehta', 'preset:lotus');
      final id = await repo.publish(
        'other',
        SanghaPost(
          id: '',
          circleId: 'gita',
          authorId: 'other',
          nickname: 'Maitri',
          title: 'A shared question',
          body: 'A thoughtful conversation about daily practice.',
          kind: 'question',
          createdAt: DateTime.now(),
        ),
      );
      app.sangha.start();
      app.go(Destination.sanghaThread, id: id);
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Discussion options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Report contribution'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Spam or promotion'));
      await tester.pumpAndSettle();
      expect(repo.reports.values.single.reason, 'Spam or promotion');
      await tester.tap(find.byTooltip('Discussion options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Block seeker'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('This seeker is blocked'), findsOneWidget);
      app.go(Destination.sangha);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Sangha options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Blocked seekers'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Unblock'));
      await tester.pumpAndSettle();
      expect(app.sangha.visible('other'), isTrue);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      repo.moderator = true;
      app.sangha.retry();
      await tester.pumpAndSettle();
      app.go(Destination.sanghaModeration);
      await tester.pumpAndSettle();
      expect(find.text('Spam or promotion'), findsOneWidget);
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(repo.posts[id]!.removed, isTrue);
      expect(repo.reports, isEmpty);
      final ownId = await repo.publish(
        uid,
        SanghaPost(
          id: '',
          circleId: 'gita',
          authorId: uid,
          nickname: 'Jijnasu',
          title: 'My reflection',
          body: 'A reflection on the morning study.',
          kind: 'reflection',
          createdAt: DateTime.now(),
        ),
      );
      await repo.reply(
        'other',
        ownId,
        'Maitri',
        'Thank you for sharing your reflection.',
      );
      app.go(Destination.sanghaActivity);
      await tester.pumpAndSettle();
      expect(find.text('Replied to your discussion'), findsOneWidget);
      await tester.tap(find.text('Replied to your discussion'));
      await tester.pumpAndSettle();
      expect(app.route.id, ownId);
      expect(repo.activity[uid]!.single.seen, isTrue);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
      await repo.close();
    },
  );

  testWidgets(
    'a failed publish retains the draft and succeeds after reconnecting',
    (tester) async {
      final (app, repo) = await signedApp();
      final uid = app.auth.currentUser!.id;
      await repo.saveNickname(uid, 'Viveka', 'Ananya Sharma', 'preset:om');
      await repo.changeList(uid, 'joined', 'gita', true);
      app.sangha.start();
      app.go(Destination.sanghaCircle, id: 'gita');
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sangha-compose')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('sangha-post-title')),
        'A draft worth keeping',
      );
      await tester.enterText(
        find.byKey(const ValueKey('sangha-post-body')),
        'This writing should remain when the connection fails.',
      );
      repo.fail = true;
      await reveal(tester, find.byKey(const ValueKey('sangha-publish')));
      await tester.tap(find.byKey(const ValueKey('sangha-publish')));
      await tester.pumpAndSettle();
      expect(repo.posts, isEmpty);
      expect(find.text('A draft worth keeping'), findsOneWidget);
      expect(
        find.text(
          'Sangha could not connect. Check your connection and try again.',
        ),
        findsOneWidget,
      );
      repo.fail = false;
      await reveal(tester, find.byKey(const ValueKey('sangha-publish')));
      await tester.tap(find.byKey(const ValueKey('sangha-publish')));
      await tester.pumpAndSettle();
      expect(repo.posts.length, 1);
      expect(app.route.destination, Destination.sanghaThread);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
      await repo.close();
    },
  );
  testWidgets(
    'an older pinned discussion is visible without skipping the next timeline page',
    (tester) async {
      final (app, repo) = await signedApp();
      final uid = app.auth.currentUser!.id;
      await repo.saveNickname(uid, 'Jijnasu', 'Ananya Sharma', 'preset:om');
      await repo.changeList(uid, 'joined', 'gita', true);
      final ids = <String>[];
      for (var i = 0; i < 25; i++) {
        ids.add(
          await repo.publish(
            uid,
            SanghaPost(
              id: '',
              circleId: 'gita',
              authorId: uid,
              nickname: 'Jijnasu',
              title: 'Study question $i',
              body: 'A question from a careful reading of the teaching.',
              kind: 'question',
              createdAt: DateTime.now(),
            ),
          ),
        );
      }
      await repo.moderate(ids.first, 'pinned');
      app.sangha.start();
      app.go(Destination.sanghaCircle, id: 'gita');
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();
      expect(find.text('Study question 0'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Earlier discussions'),
        500,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 60,
      );
      await tester.tap(find.text('Earlier discussions'));
      await tester.pumpAndSettle();
      expect(repo.lastPostCursor, ids[5]);
      expect(find.text('Earlier discussions'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
      await repo.close();
    },
  );
}
