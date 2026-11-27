import 'dart:async';

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/sangha/private_rooms.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/connectivity_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/backend_fakes.dart';
import 'helpers/sangha_fake.dart';

class _ControlledSendRepository extends TestSanghaRepository {
  final pendingSends = <String, Completer<void>>{};
  bool holdSends = false;

  @override
  Future<void> sendCircleMessage(
    String uid,
    String circleId, {
    required String nickname,
    required String body,
    String quote = '',
    String verseId = '',
    String verseReference = '',
    String? draftId,
  }) async {
    if (holdSends) {
      final key = draftId ?? 'c_${pendingSends.length}';
      final gate = Completer<void>();
      pendingSends[key] = gate;
      await gate.future;
    }
    return super.sendCircleMessage(
      uid,
      circleId,
      nickname: nickname,
      body: body,
      quote: quote,
      verseId: verseId,
      verseReference: verseReference,
      draftId: draftId,
    );
  }

  @override
  Future<void> sendRoomMessage(
    String uid,
    String roomId, {
    required String nickname,
    required String body,
    String quote = '',
    String verseId = '',
    String verseReference = '',
    String? draftId,
  }) async {
    if (holdSends) {
      final key = draftId ?? 'r_${pendingSends.length}';
      final gate = Completer<void>();
      pendingSends[key] = gate;
      await gate.future;
    }
    return super.sendRoomMessage(
      uid,
      roomId,
      nickname: nickname,
      body: body,
      quote: quote,
      verseId: verseId,
      verseReference: verseReference,
      draftId: draftId,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  Future<(AppController, _ControlledSendRepository, ConnectivityService)>
  createFixture() async {
    final identity = TestIdentity();
    final user = await identity.signUp(
      'messenger@example.com',
      'password',
      'Ananya Sharma',
      avatarUrl: 'preset:om',
    );
    final repo = _ControlledSendRepository();
    await repo.savePublicIdentity(user.id, 'Ananya Sharma', 'preset:om');
    await repo.changeList(user.id, 'joined', 'gita', true);
    final connectivity = ConnectivityService(initialOnline: true);
    final app = AppController(
      catalog,
      auth: AuthService(identity: identity),
      connectivity: connectivity,
      sanghaRepository: repo,
    )..enterPreview();
    app.sangha.start();
    return (app, repo, connectivity);
  }

  Future<void> teardown(
    WidgetTester tester,
    AppController app,
    _ControlledSendRepository repo,
  ) async {
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
    await repo.close();
  }

  testWidgets(
    'circle chat posts immediately with Messenger sending mark, allows rapid sending, and updates to sent mark',
    (tester) async {
      final (app, repo, _) = await createFixture();
      repo.holdSends = true;
      app.go(Destination.sanghaCircle, id: 'gita');
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      final input = find.byKey(const ValueKey('sangha-chat-input'));
      final sendBtn = find.byKey(const ValueKey('sangha-chat-send'));

      // Send first message while network write is held in-flight.
      await tester.enterText(input, 'Hari Om everyone!');
      await tester.pump();
      final firstId = app.sangha.draft('circle-gita')!.id;
      await tester.tap(sendBtn);
      await tester.pump();

      // Posted immediately to chat, composer cleared immediately, sending mark shown.
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
      expect(find.text('Hari Om everyone!'), findsOneWidget);
      expect(repo.circleMessages['gita'] ?? const [], isEmpty);
      final sendingIcon = tester.widget<Icon>(
        find.byKey(ValueKey('chat-status-sending-$firstId')),
      );
      expect(sendingIcon.icon, Icons.radio_button_unchecked_rounded);
      expect(find.byKey(ValueKey('chat-status-sent-$firstId')), findsNothing);

      // Composer remains active so a second message can be sent immediately.
      await tester.enterText(input, 'Reading chapter 2 today.');
      await tester.pump();
      final secondId = app.sangha.draft('circle-gita')!.id;
      await tester.tap(sendBtn);
      await tester.pump();

      expect(find.text('Reading chapter 2 today.'), findsOneWidget);
      expect(
        find.byKey(ValueKey('chat-status-sending-$secondId')),
        findsOneWidget,
      );

      // Complete first send -> transitions to Messenger sent checkmark circle.
      repo.pendingSends[firstId]!.complete();
      await tester.pumpAndSettle();
      final sentIcon = tester.widget<Icon>(
        find.byKey(ValueKey('chat-status-sent-$firstId')),
      );
      expect(sentIcon.icon, Icons.check_circle_rounded);
      expect(find.byKey(ValueKey('chat-status-sending-$firstId')), findsNothing);
      // Second is still sending.
      expect(
        find.byKey(ValueKey('chat-status-sending-$secondId')),
        findsOneWidget,
      );

      // Complete second send -> also transitions to sent checkmark circle.
      repo.pendingSends[secondId]!.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(ValueKey('chat-status-sent-$secondId')), findsOneWidget);
      expect(repo.circleMessages['gita'], hasLength(2));

      await teardown(tester, app, repo);
    },
  );

  testWidgets(
    'offline circle message posts immediately, shows red exclamation with Not sent and Retry, and delivers on retry',
    (tester) async {
      final (app, repo, connectivity) = await createFixture();
      app.go(Destination.sanghaCircle, id: 'gita');
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      // Simulate losing internet while already in the chat.
      connectivity.setOffline();
      await tester.pump();

      final input = find.byKey(const ValueKey('sangha-chat-input'));
      await tester.enterText(input, 'Offline reflection on stillness');
      await tester.pump();
      final msgId = app.sangha.draft('circle-gita')!.id;

      await tester.tap(find.byKey(const ValueKey('sangha-chat-send')));
      // Immediately posted as sending even without internet!
      await tester.pump();
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
      expect(find.text('Offline reflection on stillness'), findsOneWidget);
      expect(
        find.byKey(ValueKey('chat-status-sending-$msgId')),
        findsOneWidget,
      );

      // Background delivery fails due to offline -> shows red exclamation, Not sent, Retry below bubble.
      await tester.pumpAndSettle();
      expect(repo.circleMessages['gita'] ?? const [], isEmpty);
      final bubbleRect = tester.getRect(
        find.byKey(ValueKey('chat-bubble-$msgId')),
      );
      final retryFinder = find.byKey(ValueKey('chat-retry-$msgId'));
      final retryRect = tester.getRect(retryFinder);
      expect(retryRect.top, greaterThanOrEqualTo(bubbleRect.bottom - 1));

      final failedIcon = tester.widget<Icon>(
        find.byKey(ValueKey('chat-failed-icon-$msgId')),
      );
      expect(failedIcon.icon, Icons.error_rounded);
      final ctx = tester.element(retryFinder);
      expect(failedIcon.color, Theme.of(ctx).colorScheme.error);
      expect(find.text('Not sent'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      // Reconnect and retry -> transitions back to sending, then sent with same ID.
      connectivity.setOnline();
      repo.holdSends = true;
      await tester.tap(retryFinder);
      await tester.pump();

      expect(find.text('Not sent'), findsNothing);
      expect(
        find.byKey(ValueKey('chat-status-sending-$msgId')),
        findsOneWidget,
      );

      repo.pendingSends[msgId]!.complete();
      await tester.pumpAndSettle();

      expect(find.byKey(ValueKey('chat-status-sent-$msgId')), findsOneWidget);
      expect(repo.circleMessages['gita'], hasLength(1));
      expect(repo.circleMessages['gita']!.single.id, msgId);

      await teardown(tester, app, repo);
    },
  );

  testWidgets(
    'failed local message can be deleted directly from chat without server call',
    (tester) async {
      final (app, repo, connectivity) = await createFixture();
      app.go(Destination.sanghaCircle, id: 'gita');
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      connectivity.setOffline();
      await tester.enterText(
        find.byKey(const ValueKey('sangha-chat-input')),
        'Discard me',
      );
      await tester.pump();
      final msgId = app.sangha.draft('circle-gita')!.id;
      await tester.tap(find.byKey(const ValueKey('sangha-chat-send')));
      await tester.pumpAndSettle();

      expect(find.text('Discard me'), findsOneWidget);
      expect(find.text('Not sent'), findsOneWidget);

      await tester.tap(find.byKey(ValueKey('sangha-msg-options-$msgId')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete message'));
      await tester.pumpAndSettle();

      expect(find.text('Discard me'), findsNothing);
      expect(find.text('Not sent'), findsNothing);

      await teardown(tester, app, repo);
    },
  );

  testWidgets(
    'private room chat supports immediate optimistic posting, offline Not sent + Retry, and dark/Nepali large text',
    (tester) async {
      final (app, repo, connectivity) = await createFixture();
      final uid = app.auth.currentUser!.id;
      final room = await repo.createPrivateRoom(
        uid,
        name: 'Upanishad Circle',
        kind: 'circle',
      );

      await tester.pumpWidget(
        AtmadipaApp(controller: app),
      );
      await tester.pumpAndSettle();

      // Open private circle chat screen directly.
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: AtmaLocaleScope(
            language: AppLanguage.english,
            child: PrivateCircleChatScreen(app: app, roomId: room.id),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1) Offline send -> immediate post -> fails with red ! + Not sent + Retry.
      connectivity.setOffline();
      await tester.enterText(
        find.byKey(const ValueKey('sangha-chat-input')),
        'Private offline note',
      );
      await tester.pump();
      final msgId = app.sangha.draft('room-${room.id}')!.id;
      await tester.tap(find.byKey(const ValueKey('sangha-chat-send')));
      await tester.pump();

      expect(find.text('Private offline note'), findsOneWidget);
      expect(
        find.byKey(ValueKey('chat-status-sending-$msgId')),
        findsOneWidget,
      );

      await tester.pumpAndSettle();
      expect(find.text('Not sent'), findsOneWidget);
      expect(find.byKey(ValueKey('chat-failed-icon-$msgId')), findsOneWidget);
      expect(find.byKey(ValueKey('chat-retry-$msgId')), findsOneWidget);
      expect(repo.roomMessages[room.id] ?? const [], isEmpty);

      // 2) Verify Nepali localization at 2x text scale renders without overflow.
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: AtmaLocaleScope(
            language: AppLanguage.nepali,
            child: PrivateCircleChatScreen(app: app, roomId: room.id),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('पठाउन सकिएन'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 3) Reconnect and tap Retry -> delivers and shows sent check mark.
      connectivity.setOnline();
      await tester.tap(find.byKey(ValueKey('chat-retry-$msgId')));
      await tester.pumpAndSettle();
      expect(find.byKey(ValueKey('chat-status-sent-$msgId')), findsOneWidget);
      expect(repo.roomMessages[room.id], hasLength(1));
      expect(repo.roomMessages[room.id]!.single.id, msgId);

      await teardown(tester, app, repo);
    },
  );
}
