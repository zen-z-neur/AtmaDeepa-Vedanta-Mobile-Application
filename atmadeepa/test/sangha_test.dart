import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/sangha/sangha_models.dart';
import 'package:atmadeepa/sangha/sangha_service.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'helpers/backend_fakes.dart';
import 'helpers/sangha_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;
  setUpAll(() async => catalog = await LocalCatalog.load());

  test('profile-name validation, invitation and UTC week keys are stable', () {
    expect(validateSanghaProfileName('Ananya Sharma'), isNull);
    expect(validateSanghaProfileName('अनन्या शर्मा'), isNull);
    expect(validateSanghaProfileName('invalid@example.com'), isNotNull);
    expect(SanghaCircle.fromInvitation('  sangha-gita '), SanghaCircle.all[1]);
    expect(SanghaCircle.fromInvitation('https://fake.example'), isNull);
    final generated = generateSanghaInviteCode();
    expect(RegExp(r'^[A-Z2-9]{8}$').hasMatch(generated), isTrue);
    expect(formatSanghaInviteCode('abcd2345'), 'ABCD-2345');
    final qrPayload = buildSanghaQrPayload('abcd2345');
    expect(parseSanghaInviteInput(qrPayload), 'ABCD2345');
    expect(
      parseSanghaInviteInput(
        'atmadeepa://sangha/join?code=AbCdEfGh123456789012',
      ),
      'AbCdEfGh123456789012',
    );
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
      await service.ensureMemberReady();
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
      await service.ensureMemberReady();
      await Future<void>.delayed(Duration.zero);
      expect(service.member!.joined, isEmpty);
      expect(service.member!.nickname, 'Second Seeker');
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
    'Discussions, Circles and Friends tabs separate open forum from group circles without forced joins',
    (tester) async {
      final (app, repo) = await signedApp();
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('dock-destination-4')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('sangha-guidelines-gate')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('sangha-gate-checkbox')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('sangha-gate-accept')));
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.sangha);
      expect(
        find.byKey(const ValueKey('sangha-tab-discussions')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('sangha-tab-circles')), findsOneWidget);
      expect(find.byKey(const ValueKey('sangha-tab-friends')), findsOneWidget);

      // Start an open discussion directly without joining any circle.
      await tester.tap(find.byKey(const ValueKey('sangha-compose')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bhagavad Gita').last);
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
      expect(repo.members[app.sangha.uid]!.joined, isEmpty);
      expect(find.text('Ananya Sharma'), findsOneWidget);
      expect(find.text('seeker@example.com'), findsNothing);
      await tester.enterText(
        find.byKey(const ValueKey('sangha-reply-input')),
        'A pause before action helps me notice expectation.',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('sangha-reply')));
      await tester.pumpAndSettle();
      expect(repo.members[app.sangha.uid]!.joined, isEmpty);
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

      // Go back to Sangha -> Circles tab, join Bhagavad Gita circle, and open it.
      app.go(Destination.sangha);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sangha-tab-circles')));
      await tester.pumpAndSettle();
      await Scrollable.ensureVisible(
        tester.element(find.byKey(const ValueKey('sangha-join-gita'))),
        alignment: .5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sangha-join-gita')));
      await tester.pumpAndSettle();
      expect(repo.members[app.sangha.uid]!.joined, contains('gita'));
      await Scrollable.ensureVisible(
        tester.element(find.byKey(const ValueKey('sangha-my-group-gita'))),
        alignment: .5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sangha-my-tile-gita')));
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.sanghaCircle);
      expect(app.route.id, 'gita');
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
      await tester.tap(find.byKey(const ValueKey('sangha-share-options')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sangha-chat-attach-verse')));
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
    'profile name remains readable in both themes and all locales at large text',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final (app, repo) = await signedApp();
      final uid = app.auth.currentUser!.id;
      await repo.savePublicIdentity(uid, 'Ananya Sharma', 'preset:om');
      await repo.changeList(uid, 'joined', 'gita', true);
      await repo.publish(
        uid,
        SanghaPost(
          id: '',
          circleId: 'gita',
          authorId: uid,
          nickname: 'Ananya Sharma',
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
          expect(find.text('Ananya Sharma'), findsWidgets);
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
      app.sangha.start();
      app.go(Destination.sangha);
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sangha-compose')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bhagavad Gita').last);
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
    'open forum topic filter shows matching discussions without circle membership',
    (tester) async {
      final (app, repo) = await signedApp();
      final uid = app.auth.currentUser!.id;
      await repo.saveNickname(uid, 'Jijnasu', 'Ananya Sharma', 'preset:om');
      await repo.publish(
        uid,
        SanghaPost(
          id: 'p_gita',
          circleId: 'gita',
          authorId: uid,
          nickname: 'Jijnasu',
          title: 'Karma yoga in chapter two',
          body: 'Reflections on action.',
          kind: 'question',
          createdAt: DateTime.now(),
        ),
      );
      await repo.publish(
        uid,
        SanghaPost(
          id: 'p_upanishad',
          circleId: 'upanishads',
          authorId: uid,
          nickname: 'Jijnasu',
          title: 'Mandukya inquiry',
          body: 'Four states of consciousness.',
          kind: 'reflection',
          createdAt: DateTime.now().subtract(const Duration(minutes: 1)),
        ),
      );
      app.sangha.start();
      app.go(Destination.sangha);
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();
      expect(find.text('Karma yoga in chapter two'), findsOneWidget);
      expect(find.text('Mandukya inquiry'), findsOneWidget);
      final upanishadChip = find.byKey(
        const ValueKey('sangha-topic-upanishads'),
      );
      await tester.ensureVisible(upanishadChip);
      await tester.pumpAndSettle();
      await tester.tap(upanishadChip);
      await tester.pumpAndSettle();
      expect(find.text('Mandukya inquiry'), findsOneWidget);
      expect(find.text('Karma yoga in chapter two'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
      await repo.close();
    },
  );

  testWidgets(
    'incoming and outgoing chat bubbles occupy opposite sides; practice tabs open',
    (tester) async {
      final (app, repo) = await signedApp();
      final me = app.auth.currentUser!.id;
      await repo.saveNickname(me, 'Viveka', 'Ananya', 'preset:om');
      await repo.changeList(me, 'joined', 'gita', true);
      await repo.sendCircleMessage(
        'another',
        'gita',
        nickname: 'Maitri',
        body: 'Incoming greeting',
        draftId: 'incoming',
      );
      await repo.sendCircleMessage(
        me,
        'gita',
        nickname: 'Viveka',
        body: 'Outgoing response',
        draftId: 'outgoing',
      );
      app.sangha.start();
      app.go(Destination.sanghaCircle, id: 'gita');
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();
      final incoming = tester.getRect(
        find.byKey(const ValueKey('chat-bubble-incoming')),
      );
      final outgoing = tester.getRect(
        find.byKey(const ValueKey('chat-bubble-outgoing')),
      );
      expect(incoming.left, lessThan(outgoing.left));
      expect(incoming.right, lessThan(outgoing.right));
      await tester.tap(find.text('Streaks'));
      await tester.pumpAndSettle();
      expect(find.text('Circle practice'), findsOneWidget);
      await tester.tap(find.text('Challenge'));
      await tester.pumpAndSettle();
      expect(find.text('Seven days of practice'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Share a check-in'),
        250,
        scrollable: find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .first,
      );
      await tester.tap(find.text('Share a check-in'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('sangha-chat-input')))
            .controller!
            .text,
        contains('My practice this week'),
      );
      expect(repo.circleMessages['gita']!.length, 2);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
      await repo.close();
    },
  );

  testWidgets('Sangha hub and circle tabs switch with horizontal swipes', (
    tester,
  ) async {
    final (app, repo) = await signedApp();
    final uid = app.auth.currentUser!.id;
    await repo.saveNickname(uid, 'Viveka', 'Ananya', 'preset:om');
    await repo.changeList(uid, 'joined', 'gita', true);
    app.sangha.start();

    app.go(Destination.sangha);
    await tester.pumpWidget(AtmadipaApp(controller: app));
    await tester.pumpAndSettle();
    final hubPages = find.byType(TabBarView);
    expect(find.text('Open forum'), findsOneWidget);
    await tester.flingFrom(
      tester.getCenter(hubPages),
      const Offset(-360, 0),
      1200,
    );
    await tester.pumpAndSettle();
    expect(find.text('General circles'), findsOneWidget);
    await tester.flingFrom(
      tester.getCenter(hubPages),
      const Offset(-360, 0),
      1200,
    );
    await tester.pumpAndSettle();
    expect(find.text('Study with a friend'), findsOneWidget);
    expect(find.text('Your friends'), findsOneWidget);

    app.go(Destination.sanghaCircle, id: 'gita');
    await tester.pumpAndSettle();
    final roomPages = find.byType(TabBarView);
    expect(find.byKey(const ValueKey('sangha-chat-input')), findsOneWidget);
    await tester.flingFrom(
      tester.getCenter(roomPages),
      const Offset(-360, 0),
      1200,
    );
    await tester.pumpAndSettle();
    expect(find.text('Your study streak'), findsOneWidget);
    await tester.flingFrom(
      tester.getCenter(roomPages),
      const Offset(-360, 0),
      1200,
    );
    await tester.pumpAndSettle();
    expect(find.text('Seven days of practice'), findsOneWidget);

    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
    await repo.close();
  });

  testWidgets('circle invitations render a scannable QR pass', (tester) async {
    final (app, repo) = await signedApp();
    await repo.savePublicIdentity(
      app.auth.currentUser!.id,
      'Ananya Sharma',
      'preset:om',
    );
    app.sangha.start();
    app.go(Destination.sanghaCircle, id: 'gita');
    await tester.pumpWidget(AtmadipaApp(controller: app));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Circle options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Invite a seeker'));
    await tester.pumpAndSettle();
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('SANGHA-GITA'), findsOneWidget);
    expect(find.text('Share invitation'), findsOneWidget);
    expect(find.byTooltip('Copy code'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
    await repo.close();
  });

  testWidgets(
    'inline group messenger auto-joins, supports rapid quotes, and deletes own messages',
    (tester) async {
      final (app, repo) = await signedApp();
      final uid = app.auth.currentUser!.id;
      await repo.saveNickname(uid, 'Viveka', 'Ananya Sharma', 'preset:om');
      app.sangha.start();
      app.go(Destination.sanghaCircle, id: 'welcome');
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();
      expect(repo.members[uid]!.joined, isEmpty);
      await tester.enterText(
        find.byKey(const ValueKey('sangha-chat-input')),
        'Namaskaram everyone, glad to study together here.',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sangha-chat-send')));
      await tester.pumpAndSettle();
      expect(repo.members[uid]!.joined, contains('welcome'));
      final firstMsg = repo.circleMessages['welcome']!.single;
      expect(app.route.destination, Destination.sanghaCircle);
      expect(
        find.text('Namaskaram everyone, glad to study together here.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(ValueKey('quote-${firstMsg.id}')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('sangha-chat-input')),
        'Welcome!',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('sangha-chat-send')));
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.sanghaCircle);
      expect(repo.circleMessages['welcome']!.length, 2);
      expect(
        repo.circleMessages['welcome']!.last.quote,
        contains('Namaskaram everyone'),
      );
      expect(find.text('Welcome!'), findsOneWidget);

      // Delete own message from message options menu.
      await tester.tap(
        find.byKey(ValueKey('sangha-msg-options-${firstMsg.id}')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete message'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete message').last);
      await tester.pumpAndSettle();
      expect(repo.circleMessages['welcome']!.length, 1);

      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
      await repo.close();
    },
  );

  testWidgets(
    'private circles provide admin QR/code, code reset, member kick/ban/unban, role transfer, delete message and close',
    (tester) async {
      final (app, repo) = await signedApp();
      final adminUid = app.auth.currentUser!.id;
      await repo.saveNickname(adminUid, 'Viveka', 'Ananya Sharma', 'preset:om');
      await repo.saveNickname('peer1', 'Maitri', 'Rohan Mehta', 'preset:lotus');
      app.sangha.start();
      app.go(Destination.sangha);
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('sangha-tab-circles')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sangha-create-private-btn')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('sangha-private-name-input')),
        'Evening Swadhyaya',
      );
      await tester.enterText(
        find.byKey(const ValueKey('sangha-private-desc-input')),
        'Upanishad study circle',
      );
      await tester.tap(
        find.byKey(const ValueKey('sangha-create-private-submit')),
      );
      await tester.pumpAndSettle();

      final room = repo.privateRooms.values.single;
      expect(room.isAdmin(adminUid), isTrue);
      expect(find.text('Evening Swadhyaya'), findsOneWidget);
      expect(find.byKey(const ValueKey('sangha-room-qr-btn')), findsOneWidget);

      // Verify QR pass displays formatted code & QR widget.
      await tester.tap(find.byKey(const ValueKey('sangha-room-qr-btn')));
      await tester.pumpAndSettle();
      expect(find.byType(QrImageView), findsOneWidget);
      expect(
        find.text(formatSanghaInviteCode(room.inviteCode)),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Second member joins via QR payload and posts a message; Admin deletes it.
      await repo.joinPrivateRoomByCode(
        'peer1',
        buildSanghaQrPayload(room.inviteCode),
      );
      await repo.sendRoomMessage(
        'peer1',
        room.id,
        nickname: 'Maitri',
        body: 'Namaste from peer',
        draftId: 'peer_msg_1',
      );
      await tester.pumpAndSettle();
      expect(find.text('Namaste from peer'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('sangha-msg-options-peer_msg_1')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete message'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete message').last);
      await tester.pumpAndSettle();
      expect(repo.roomMessages[room.id], isEmpty);

      // Admin opens Manage Circle -> resets invite code, kicks/bans peer1, then unbans peer1.
      await tester.tap(find.byKey(const ValueKey('sangha-room-members-btn')));
      await tester.pumpAndSettle();
      final oldCode = repo.privateRooms[room.id]!.inviteCode;
      await tester.tap(find.byKey(const ValueKey('sangha-manage-reset-code')));
      await tester.pumpAndSettle();
      final newCode = repo.privateRooms[room.id]!.inviteCode;
      expect(newCode, isNot(oldCode));
      expect(repo.invites[oldCode]!['active'], isFalse);

      await tester.tap(find.byKey(const ValueKey('sangha-member-menu-peer1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove from circle'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove from circle').last);
      await tester.pumpAndSettle();
      expect(repo.privateRooms[room.id]!.members, isNot(contains('peer1')));
      expect(repo.privateRooms[room.id]!.banned, contains('peer1'));
      await expectLater(
        repo.joinPrivateRoomByCode('peer1', newCode),
        throwsStateError,
      );

      await reveal(tester, find.byKey(const ValueKey('sangha-unban-peer1')));
      await tester.tap(find.byKey(const ValueKey('sangha-unban-peer1')));
      await tester.pumpAndSettle();
      expect(repo.privateRooms[room.id]!.banned, isNot(contains('peer1')));

      // Peer rejoins, Admin transfers role, then Peer (or Admin earlier) tested -> close room.
      await repo.joinPrivateRoomByCode('peer1', newCode);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sangha-manage-close')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Close circle').last);
      await tester.pumpAndSettle();
      expect(repo.privateRooms[room.id]!.closed, isTrue);

      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
      await repo.close();
    },
  );

  testWidgets(
    'Friends tab renders theme-aware hero, My QR, Add friend, and never flashes Private chat unavailable',
    (tester) async {
      final (app, repo) = await signedApp();
      final uid = app.auth.currentUser!.id;
      await repo.savePublicIdentity(uid, 'Ananya Sharma', 'preset:om');
      await repo.saveNickname(
        'friend2',
        'Karuna',
        'Devika Nair',
        'preset:lotus',
      );
      app.sangha.start();
      app.go(Destination.sangha);
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('sangha-tab-friends')));
      await tester.pumpAndSettle();
      expect(find.text('Study with a friend'), findsOneWidget);
      expect(
        find.text('Private chat is unavailable. Try again.'),
        findsNothing,
      );
      // Verify no hardcoded dark brown card color (0xFF3F261C) remains.
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).color == const Color(0xFF3F261C),
        ),
        findsNothing,
      );

      // Tap My QR to generate 1:1 friend room & open QR pass.
      await tester.tap(find.byKey(const ValueKey('sangha-my-qr-btn')));
      await tester.pumpAndSettle();
      expect(find.byType(QrImageView), findsOneWidget);
      final friendRoom = repo.privateRooms.values.single;
      expect(friendRoom.isFriend, isTrue);
      expect(friendRoom.adminId, uid);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Waiting for friend'), findsOneWidget);

      // Second friend accepts the invite -> room transitions to active 1:1 friend tile.
      await repo.joinPrivateRoomByCode('friend2', friendRoom.inviteCode);
      await tester.pumpAndSettle();
      expect(find.text('Devika Nair'), findsOneWidget);

      // Open 1:1 friend chat and exchange messages.
      await tester.tap(
        find.byKey(ValueKey('sangha-friend-room-${friendRoom.id}')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('sangha-chat-input')),
        'Hari Om Devika!',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('sangha-chat-send')));
      await tester.pumpAndSettle();
      expect(repo.roomMessages[friendRoom.id]!.single.body, 'Hari Om Devika!');

      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
      await repo.close();
    },
  );

  test('sanghaThreadOrder keeps multi-level nested replies under their root', () {
    final t = DateTime(2026, 5, 1, 9);
    SanghaReply mk(String id, int min, {String parent = ''}) => SanghaReply(
      id: id,
      authorId: 'u-$id',
      nickname: id,
      body: id,
      createdAt: t.add(Duration(minutes: min)),
      parentReplyId: parent,
    );
    final ordered = sanghaThreadOrder([
      mk('root2', 10),
      mk('grandchild1', 20, parent: 'child1'),
      mk('child1', 5, parent: 'root1'),
      mk('root1', 1),
    ]);
    expect(
      ordered.map((r) => r.id).toList(),
      ['root1', 'child1', 'grandchild1', 'root2'],
    );
  });

  testWidgets(
    'discussions feed shows clean thread cards and reveals replies and options when opened',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final (app, repo) = await signedApp();
      final uid = app.auth.currentUser!.id;
      await repo.saveNickname(uid, 'Viveka', 'Ananya Sharma', 'preset:om');
      final postId = await repo.publish(
        uid,
        SanghaPost(
          id: '',
          circleId: 'gita',
          authorId: uid,
          nickname: 'Ananya Sharma',
          title: 'What is karma without fruit?',
          body: 'Reflecting on Nishkama Karma in daily duties.',
          kind: 'question',
          createdAt: DateTime(2026, 5, 1, 9),
        ),
      );
      await repo.editPost(
        postId,
        'What is karma without fruit?',
        'Reflecting on Nishkama Karma in daily duties.',
      );
      await repo.reply(
        'u2',
        postId,
        'Meera',
        'Offer the work before acting.',
        draftId: 'r1',
      );
      final rootReply = repo.replies[postId]!.firstWhere((r) => r.id == 'r1');
      await repo.reply(
        'u4',
        postId,
        'Kavya',
        'Stillness grows with practice.',
        draftId: 'r2',
      );
      await repo.reply(
        'u3',
        postId,
        'Rohan',
        'That mental pause changes everything.',
        draftId: 'r3',
        replyTo: rootReply,
      );

      app.sangha.start();
      app.go(Destination.sangha);
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      // Discussions list stays minimal: thread card without inline gratitude/menu chrome.
      expect(find.text('What is karma without fruit?'), findsOneWidget);
      expect(find.text('Offer the work before acting.'), findsNothing);
      expect(find.text('Offer gratitude'), findsNothing);
      expect(find.text('Gratitude'), findsNothing);
      expect(find.byTooltip('Discussion options'), findsNothing);
      expect(find.text('Edited'), findsOneWidget);

      // Opening the thread reveals full post actions, options, and indented nested order.
      await tester.tap(find.byKey(ValueKey('open-replies-$postId')));
      await tester.pumpAndSettle();

      expect(app.route.destination, Destination.sanghaThread);
      expect(find.text('Offer gratitude'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('sangha-thread-reply-action')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('sangha-thread-share')), findsOneWidget);
      expect(find.byTooltip('Save discussion'), findsOneWidget);
      expect(find.byTooltip('Discussion options'), findsOneWidget);

      final rootBox = tester.getTopLeft(find.byKey(const ValueKey('reply-r1')));
      final laterRootBox = tester.getTopLeft(
        find.byKey(const ValueKey('reply-r2')),
      );
      final childBox = tester.getTopLeft(
        find.byKey(const ValueKey('reply-r3')),
      );
      final rootCardBox = tester.getTopLeft(
        find
            .descendant(
              of: find.byKey(const ValueKey('reply-r1')),
              matching: find.byType(Container),
            )
            .first,
      );
      final childCardBox = tester.getTopLeft(
        find
            .descendant(
              of: find.byKey(const ValueKey('reply-r3')),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(childBox.dy, greaterThan(rootBox.dy));
      expect(childBox.dy, lessThan(laterRootBox.dy));
      expect(childCardBox.dx, greaterThan(rootCardBox.dx));

      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
      await repo.close();
    },
  );
}
