import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/helpers/backend_fakes.dart';
import '../test/helpers/sangha_fake.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Sangha device review: identity, study circles, discussions and controls',
    (tester) async {
      final identity = TestIdentity();
      await identity.signUp(
        'review@example.com',
        'test-password',
        'Ananya Sharma',
        avatarUrl: 'preset:om',
      );
      final repo = TestSanghaRepository();
      final app = AppController(
        await LocalCatalog.load(),
        auth: AuthService(identity: identity),
        sanghaRepository: repo,
      )..enterPreview();
      app.setTheme(ThemeMode.dark);
      app.go(Destination.sangha);
      Future<void> capture(String name) async {
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull, reason: name);
        await binding.takeScreenshot('sangha_$name');
      }

      Future<void> reveal(Finder finder) async {
        if (finder.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            finder,
            240,
            scrollable: find.byType(Scrollable).last,
          );
        } else {
          await tester.ensureVisible(finder);
        }
        await tester.pumpAndSettle();
      }

      Future<void> close() async {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(AtmadipaApp(controller: app));
      await binding.convertFlutterSurfaceToImage();
      await capture('01_hub_dark');
      await reveal(find.byKey(const ValueKey('sangha-circle-gita')));
      await tester.tap(find.byKey(const ValueKey('sangha-circle-gita')));
      await tester.pumpAndSettle();
      await capture('02_nickname');
      await tester.tap(find.text('Jijnasu'));
      await tester.pumpAndSettle();
      await reveal(find.byType(CheckboxListTile));
      await tester.tap(find.byType(CheckboxListTile));
      await reveal(find.text('Save nickname'));
      await tester.tap(find.text('Save nickname'));
      await tester.pumpAndSettle();
      await capture('03_circle_empty');
      await tester.tap(find.text('Join circle'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sangha-compose')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('sangha-post-title')),
        'Acting with care, without holding the result',
      );
      await tester.enterText(
        find.byKey(const ValueKey('sangha-post-body')),
        'I have been sitting with the teaching on action in the Gita.\n\nHow do you give your full attention to a task while loosening your grip on the outcome? I would love to hear what this looks like in ordinary life.',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
      await tester.pumpAndSettle();
      await capture('04_composer');
      await reveal(find.text('Attach a verse'));
      await tester.tap(find.text('Attach a verse'));
      await tester.pumpAndSettle();
      await capture('05_verse_picker');
      await tester.tap(
        find.byKey(const ValueKey('sangha-scripture-option-gita')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('sangha-verse-option-gita_2_47')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('sangha-attach-selected-verse')),
      );
      await tester.pumpAndSettle();
      await reveal(find.byKey(const ValueKey('sangha-publish')));
      await tester.tap(find.byKey(const ValueKey('sangha-publish')));
      await tester.pumpAndSettle();
      final postId = repo.posts.keys.single;
      await capture('06_discussion');
      await tester.tap(find.byKey(const ValueKey('sangha-reply')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('sangha-reply-input')),
        'For me, a brief pause before beginning helps separate care from expectation.',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
      await tester.pumpAndSettle();
      await capture('07_reply');
      await reveal(find.text('Share reply'));
      await tester.tap(find.text('Share reply'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Save discussion'));
      await tester.pumpAndSettle();
      app.back();
      await tester.pumpAndSettle();
      await capture('08_circle_active');
      await tester.tap(find.byTooltip('Circle options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Invite a seeker'));
      await tester.pumpAndSettle();
      await capture('09_invitation');
      await close();
      app.go(Destination.sanghaSaved);
      await capture('10_saved');
      app.go(Destination.sanghaThread, id: postId);
      await tester.pumpAndSettle();
      repo.fail = true;
      await tester.tap(find.byTooltip('Unsave discussion'));
      await tester.pumpAndSettle();
      await capture('11_failed_write');
      repo.fail = false;
      app.go(Destination.sangha);
      app.setTheme(ThemeMode.light);
      await capture('12_hub_light');
      app.go(Destination.sanghaCircle, id: 'gita');
      await capture('13_circle_light');
      app.go(Destination.sanghaThread, id: postId);
      await capture('14_discussion_light');
      app.go(Destination.profile);
      await capture('15_profile_nickname');
      app.go(Destination.sangha);
      app.setUiLanguage(AppLanguage.hindi);
      await capture('16_hub_hindi');
      app.setUiLanguage(AppLanguage.nepali);
      await capture('17_hub_nepali');
      app.setUiLanguage(AppLanguage.english);
      app.setTheme(ThemeMode.dark);
      repo.moderator = true;
      app.sangha.retry();
      await tester.pumpAndSettle();
      await repo.report(
        'reviewer',
        postId,
        '',
        app.sangha.uid!,
        'Misleading attribution',
      );
      app.go(Destination.sanghaModeration);
      await capture('18_moderation');
      app.go(Destination.sangha);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Sangha options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Community guidelines'));
      await tester.pumpAndSettle();
      await capture('19_guidelines');
      await close();
      expect(repo.members[app.sangha.uid]!.saved, contains(postId));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
      await repo.close();
    },
  );
}
