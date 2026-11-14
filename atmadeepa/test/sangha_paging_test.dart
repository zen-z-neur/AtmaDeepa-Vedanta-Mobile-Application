import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/sangha/sangha_models.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/backend_fakes.dart';
import 'helpers/sangha_fake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;
  setUpAll(() async => catalog = await LocalCatalog.load());
  testWidgets(
    'posting past the live reply window never skips intervening comments',
    (tester) async {
      final identity = TestIdentity();
      final user = await identity.signUp(
        'paging@example.com',
        'password',
        'Ananya Sharma',
      );
      final repo = TestSanghaRepository();
      await repo.saveNickname(user.id, 'Jijnasu', 'Ananya Sharma', 'preset:om');
      await repo.changeList(user.id, 'joined', 'gita', true);
      await repo.saveNickname('other', 'Maitri', 'Rohan Mehta', 'preset:lotus');
      repo.posts['long_thread'] = SanghaPost(
        id: 'long_thread',
        circleId: 'gita',
        authorId: 'other',
        nickname: 'Maitri',
        title: 'Learning to listen',
        body: 'What helps you listen with care?',
        kind: 'question',
        createdAt: DateTime.utc(2026),
      );
      repo.replies['long_thread'] = List.generate(
        45,
        (i) => SanghaReply(
          id: 'r$i',
          authorId: 'other',
          nickname: 'Maitri',
          body: 'Reflection $i',
          createdAt: DateTime.utc(2026).add(Duration(seconds: i)),
        ),
      );
      final app = AppController(
        catalog,
        auth: AuthService(identity: identity),
        sanghaRepository: repo,
      )..enterPreview();
      app.go(Destination.sanghaThread, id: 'long_thread');
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sangha-reply')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('sangha-reply-input')),
        'A new thought at the end of this conversation.',
      );
      await tester.tap(find.text('Share reply'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('More replies'),
        400,
        maxScrolls: 60,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('More replies'));
      await tester.pumpAndSettle();
      expect(repo.lastReplyCursor, 'r29');
      expect(find.text('More replies'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
      await repo.close();
    },
  );
}
