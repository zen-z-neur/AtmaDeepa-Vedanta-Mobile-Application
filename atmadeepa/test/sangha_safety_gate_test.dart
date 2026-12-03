import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/sangha/private_rooms.dart';
import 'package:atmadeepa/sangha/sangha_models.dart';
import 'package:atmadeepa/sangha/sangha_widgets.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/connectivity_service.dart';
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
  });

  testWidgets('Sangha blocks UGC until user checks and accepts Community Guidelines', (tester) async {
    final identity = TestIdentity();
    final user = await identity.signUp(
      'newcomer@example.com',
      'password',
      'Kiran Patel',
      avatarUrl: 'preset:om',
    );
    final repo = TestSanghaRepository();
    final app = AppController(
      catalog,
      auth: AuthService(identity: identity),
      connectivity: ConnectivityService(initialOnline: true),
      sanghaRepository: repo,
    )..enterPreview();
    app.go(Destination.sangha);

    await tester.pumpWidget(AtmadipaApp(controller: app));
    await tester.pumpAndSettle();

    // Must NOT silently auto-provision agreementVersion = 1.
    expect(repo.members[user.id], isNull);
    expect(find.byKey(const ValueKey('sangha-guidelines-gate')), findsOneWidget);
    expect(find.byKey(const ValueKey('sangha-tab-discussions')), findsNothing);

    // Accept button is disabled while checkbox is unchecked.
    final acceptBtn = tester.widget<AtmaFilledButton>(
      find.byKey(const ValueKey('sangha-gate-accept')),
    );
    expect(acceptBtn.onPressed, isNull);

    // Check agreement box and accept.
    await tester.tap(find.byKey(const ValueKey('sangha-gate-checkbox')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('sangha-gate-accept')));
    await tester.pumpAndSettle();

    expect(repo.members[user.id]?.agreementVersion, sanghaAgreementVersion);
    expect(find.byKey(const ValueKey('sangha-tab-discussions')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
    await repo.close();
  });

  testWidgets('ensureSanghaMember requires explicit consent and rejects on Decline', (tester) async {
    final identity = TestIdentity();
    final user = await identity.signUp(
      'decliner@example.com',
      'password',
      'Meera Joshi',
      avatarUrl: 'preset:om',
    );
    final repo = TestSanghaRepository();
    final app = AppController(
      catalog,
      auth: AuthService(identity: identity),
      connectivity: ConnectivityService(initialOnline: true),
      sanghaRepository: repo,
    )..enterPreview();
    app.sangha.start();

    bool? gateResult;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  gateResult = await ensureSanghaMember(context, app);
                },
                child: const Text('Open Gate'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open Gate'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('sangha-guidelines-gate-sheet')),
      findsOneWidget,
    );

    // Decline leaves member unprovisioned.
    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();
    expect(gateResult, isFalse);
    expect(repo.members[user.id], isNull);

    // Re-open, check box, and accept.
    await tester.tap(find.text('Open Gate'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sangha-guidelines-checkbox')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('sangha-guidelines-accept')));
    await tester.pumpAndSettle();

    expect(gateResult, isTrue);
    expect(repo.members[user.id]?.agreementVersion, sanghaAgreementVersion);

    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
    await repo.close();
  });

  testWidgets('Public Circle Chat supports Report message, moderation removal, and Block seeker', (tester) async {
    final identity = TestIdentity();
    final user = await identity.signUp(
      'circleuser@example.com',
      'password',
      'Ananya Sharma',
      avatarUrl: 'preset:om',
    );
    final repo = TestSanghaRepository()..moderator = true;
    await repo.savePublicIdentity(user.id, 'Ananya Sharma', 'preset:om');
    await repo.changeList(user.id, 'joined', 'gita', true);
    await repo.saveNickname('other_uid', 'Rohan', 'Rohan Mehta', 'preset:lotus');
    repo.circleMessages['gita'] = [
      SanghaChatMessage(
        id: 'c_msg_1',
        uid: 'other_uid',
        nickname: 'Rohan',
        body: 'Inappropriate message in circle chat',
        createdAt: DateTime.now(),
      ),
    ];

    final app = AppController(
      catalog,
      auth: AuthService(identity: identity),
      connectivity: ConnectivityService(initialOnline: true),
      sanghaRepository: repo,
    )..enterPreview();
    app.go(Destination.sanghaCircle, id: 'gita');

    await tester.pumpWidget(AtmadipaApp(controller: app));
    await tester.pumpAndSettle();

    expect(find.text('Inappropriate message in circle chat'), findsOneWidget);

    // Report message
    await tester.tap(find.byKey(const ValueKey('sangha-msg-options-c_msg_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Report message'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('sangha-report-reason-Unkind or abusive')),
    );
    await tester.pumpAndSettle();

    expect(repo.reports.values, hasLength(1));
    final report = repo.reports.values.single;
    expect(report.circleId, 'gita');
    expect(report.messageId, 'c_msg_1');
    expect(report.authorId, 'other_uid');

    // Block seeker immediately hides their chat message
    await tester.tap(find.byKey(const ValueKey('sangha-msg-options-c_msg_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block seeker'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block'));
    await tester.pumpAndSettle();

    expect(repo.members[user.id]!.blocked, contains('other_uid'));
    expect(find.text('Inappropriate message in circle chat'), findsNothing);

    // Moderator queue displays reported circle chat message and removes it
    app.go(Destination.sanghaModeration);
    await tester.pumpAndSettle();
    expect(find.text('Reported circle chat message'), findsOneWidget);
    expect(find.text('Inappropriate message in circle chat'), findsOneWidget);
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(repo.circleMessages['gita'], isEmpty);
    expect(repo.reports, isEmpty);

    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
    await repo.close();
  });

  testWidgets('Private Room Chat supports Report message and Block seeker', (tester) async {
    final identity = TestIdentity();
    final user = await identity.signUp(
      'privuser@example.com',
      'password',
      'Sita Devi',
      avatarUrl: 'preset:om',
    );
    final repo = TestSanghaRepository();
    await repo.savePublicIdentity(user.id, 'Sita Devi', 'preset:om');
    await repo.saveNickname('peer_uid', 'Vikram', 'Vikram Rao', 'preset:lotus');
    final room = await repo.createPrivateRoom(
      user.id,
      name: 'Study Group',
      kind: 'circle',
    );
    repo.privateRooms[room.id] = SanghaPrivateRoom(
      id: room.id,
      name: room.name,
      kind: room.kind,
      adminId: room.adminId,
      members: [user.id, 'peer_uid'],
      inviteCode: room.inviteCode,
      createdAt: room.createdAt,
      updatedAt: room.updatedAt,
    );
    repo.roomMessages[room.id] = [
      SanghaChatMessage(
        id: 'r_msg_1',
        uid: 'peer_uid',
        nickname: 'Vikram',
        body: 'Spam link in private room',
        createdAt: DateTime.now(),
      ),
    ];

    final app = AppController(
      catalog,
      auth: AuthService(identity: identity),
      connectivity: ConnectivityService(initialOnline: true),
      sanghaRepository: repo,
    )..enterPreview();
    app.sangha.start();

    await tester.pumpWidget(
      MaterialApp(
        home: PrivateCircleChatScreen(app: app, roomId: room.id),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Spam link in private room'), findsOneWidget);

    // Report message in private room
    await tester.tap(find.byKey(const ValueKey('sangha-msg-options-r_msg_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Report message'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('sangha-report-reason-Spam or promotion')),
    );
    await tester.pumpAndSettle();

    expect(repo.reports.values, hasLength(1));
    final report = repo.reports.values.single;
    expect(report.roomId, room.id);
    expect(report.messageId, 'r_msg_1');
    expect(report.authorId, 'peer_uid');

    // Block seeker in private room immediately hides message
    await tester.tap(find.byKey(const ValueKey('sangha-msg-options-r_msg_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block seeker'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block'));
    await tester.pumpAndSettle();

    expect(repo.members[user.id]!.blocked, contains('peer_uid'));
    expect(find.text('Spam link in private room'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
    await repo.close();
  });
}
