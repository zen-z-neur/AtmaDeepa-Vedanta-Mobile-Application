import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/sangha/sangha_models.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/helpers/backend_fakes.dart';
import '../test/helpers/sangha_fake.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Sangha circle sharing, retained drafts and correctly threaded replies on Android',
    (tester) async {
      final catalog = await LocalCatalog.load();
      final identity = TestIdentity();
      final user = await identity.signUp(
        'native-polish@example.com',
        'password',
        'Ananya Sharma',
        avatarUrl: 'preset:om',
      );
      final repo = TestSanghaRepository();
      await repo.saveNickname(user.id, 'Jijnasu', 'Ananya Sharma', 'preset:om');
      await repo.saveNickname('other', 'Maitri', 'Rohan Mehta', 'preset:lotus');
      repo.posts['inquiry'] = SanghaPost(
        id: 'inquiry',
        circleId: 'gita',
        authorId: 'other',
        nickname: 'Maitri',
        title: 'Where does care become attachment?',
        body: 'How can we act wholeheartedly while loosening our hold on the result?',
        kind: 'question',
        createdAt: DateTime.now(),
        verseId: 'gita_2_47',
        verseReference: 'Bhagavad Gita 2.47',
      );
      final app = AppController(
        catalog,
        auth: AuthService(identity: identity),
        sanghaRepository: repo,
      )..enterPreview();
      app.setTheme(ThemeMode.dark);
      app.go(Destination.sanghaCircle, id: 'gita');
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();
      await binding.convertFlutterSurfaceToImage();
      Future<void> shot(String name) async {
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: name);
        await binding.takeScreenshot('sangha_polish_device_$name');
      }

      await shot('01_circle_dark');
      final input = find.byKey(const ValueKey('sangha-chat-input'));
      await tester.enterText(
        input,
        'A quiet pause helps me notice my expectations.',
      );
      await tester.pumpAndSettle();
      repo.fail = true;
      await tester.tap(find.byKey(const ValueKey('sangha-chat-send')));
      await tester.pumpAndSettle();
      expect(repo.posts, hasLength(1));
      expect(
        tester.widget<TextField>(input).controller!.text,
        contains('A quiet pause'),
      );
      repo.fail = false;
      await tester.tap(find.byKey(const ValueKey('sangha-chat-send')));
      await tester.pumpAndSettle();
      expect(repo.posts, hasLength(2));
      expect(repo.members[user.id]!.joined, contains('gita'));
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
      await shot('02_shared_thought');
      final reply = find.byKey(const ValueKey('open-replies-inquiry'));
      await tester.ensureVisible(reply);
      await tester.pumpAndSettle();
      await tester.tap(reply);
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.sanghaThread);
      await tester.enterText(
        find.byKey(const ValueKey('sangha-reply-input')),
        'Perhaps care is attention without demanding a result.',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sangha-reply')));
      await tester.pumpAndSettle();
      expect(repo.posts, hasLength(2));
      expect(repo.replies['inquiry'], hasLength(1));
      await shot('03_thread');
      app.go(Destination.sanghaCircle, id: 'gita');
      await tester.pumpAndSettle();
      await tester.enterText(input, 'A draft to return to after reading.');
      await tester.pumpAndSettle();
      app.go(Destination.sangha);
      await tester.pumpAndSettle();
      await shot('04_hub');
      app.go(Destination.sanghaCircle, id: 'gita');
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(input).controller!.text,
        'A draft to return to after reading.',
      );
      await tester.enterText(input, '');
      await tester.pumpAndSettle();
      for (final language in [AppLanguage.hindi, AppLanguage.nepali]) {
        app.setUiLanguage(language);
        app.setTheme(ThemeMode.light);
        await shot('05_circle_${language.name}');
      }
      await tester.tap(find.byKey(const ValueKey('sangha-share-options')));
      await tester.pumpAndSettle();
      await shot('06_share_menu');
      await tester.tap(find.byKey(const ValueKey('sangha-compose')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('sangha-kind-reflection')),
        findsOneWidget,
      );
      await shot('07_composer');
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
      await repo.close();
    },
  );
}
