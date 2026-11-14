import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/sangha/sangha_models.dart';
import 'package:atmadeepa/screens/sangha_screens.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'backend_fakes.dart';
import 'sangha_fake.dart';

void registerSanghaRefinementJourney({
  Future<void> Function(String, WidgetTester)? capture,
  Future<void> Function(WidgetTester)? prepare,
}) {
  late LocalCatalog catalog;
  setUpAll(() async => catalog = await LocalCatalog.load());
  testWidgets(
    'verse popup, profile-name consent, nested mentions and global discovery',
    (tester) async {
      if (prepare != null) await prepare(tester);
      final identity = TestIdentity();
      await identity.signUp(
        'refinement@example.com',
        'test-password',
        'Ananya Sharma',
        avatarUrl: 'preset:om',
      );
      final repo = TestSanghaRepository();
      final app = AppController(
        catalog,
        auth: AuthService(identity: identity),
        sanghaRepository: repo,
      )..enterPreview();
      app.setTheme(ThemeMode.dark);
      await repo.saveNickname(
        'maitri',
        'Maitri',
        'Rohan Mehta',
        'preset:lotus',
      );
      await repo.saveNickname('viveka', 'Viveka', 'Kiran Rai', 'preset:om');
      final now = DateTime.now();
      repo.posts['verse_thread'] = SanghaPost(
        id: 'verse_thread',
        circleId: 'gita',
        authorId: 'maitri',
        nickname: 'Maitri',
        title: 'Where does care become attachment?',
        body: 'How can we act wholeheartedly while loosening our hold on the result?',
        kind: 'question',
        createdAt: now,
        verseId: 'gita_2_47',
        verseReference: 'Bhagavad Gita 2.47',
      );
      repo.posts['general_thread'] = SanghaPost(
        id: 'general_thread',
        circleId: 'sadhana',
        authorId: 'viveka',
        nickname: 'Viveka',
        title: 'A small pause before the day begins',
        body: 'A reflection on daily practice and attentive listening.',
        kind: 'reflection',
        createdAt: now.subtract(const Duration(minutes: 1)),
      );
      repo.replies['verse_thread'] = [
        SanghaReply(
          id: 'root',
          authorId: 'viveka',
          nickname: 'Viveka',
          body: 'Perhaps care is attention to the action, while attachment is a demand on the result.',
          createdAt: now,
        ),
        SanghaReply(
          id: 'child',
          authorId: 'maitri',
          nickname: 'Maitri',
          body: 'That distinction helps. How do you notice the demand arising?',
          createdAt: now.add(const Duration(seconds: 1)),
          parentReplyId: 'root',
          replyToId: 'root',
          replyToNickname: 'Viveka',
        ),
      ];
      app.openPassage('gita_2_47');
      await tester.pumpWidget(
        RepaintBoundary(
          key: const ValueKey('sangha-refinement-canvas'),
          child: AtmadipaApp(controller: app),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> reveal(Finder finder, {Finder? scrollable}) async {
        if (finder.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            finder,
            260,
            maxScrolls: 60,
            scrollable:
                scrollable ??
                find
                    .byWidgetPredicate(
                      (w) =>
                          w is Scrollable &&
                          w.axisDirection == AxisDirection.down &&
                          w.physics is! NeverScrollableScrollPhysics,
                    )
                    .last,
          );
        } else {
          await tester.ensureVisible(finder);
        }
        await tester.pumpAndSettle();
      }

      Future<void> shot(String name) async {
        debugPrint('Sangha review: $name');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: name);
        if (capture != null) await capture('sangha_refined_$name', tester);
      }

      Future<void> hideKeyboard() async {
        FocusManager.instance.primaryFocus?.unfocus();
        await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
        await tester.pumpAndSettle();
      }

      Future<void> searchFor(String value) async {
        final field = find.byKey(const ValueKey('sangha-global-search'));
        await reveal(field);
        await tester.enterText(field, value);
        await hideKeyboard();
        for (
          var attempt = 0;
          attempt < 30 && repo.lastDiscoverySearch != value;
          attempt++
        ) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        debugPrint(
          'Sangha search: input=${tester.widget<TextField>(field).controller!.text}, query=${repo.lastDiscoverySearch}',
        );
        expect(repo.lastDiscoverySearch, value);
        await tester.pumpAndSettle();
      }

      final button = find.byKey(const ValueKey('verse-discussion-button'));
      final readerScroll = find
          .descendant(
            of: find.byKey(const ValueKey('reader_content_list_gita_2_47')),
            matching: find.byType(Scrollable),
          )
          .first;
      await reveal(button, scrollable: readerScroll);
      expect(find.byType(SanghaDiscussionFeed), findsNothing);
      await shot('01_verse_button');
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('sangha-identity-preview')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<TextField>(
              find.descendant(
                of: find.byKey(const ValueKey('sangha-nickname-input')),
                matching: find.byType(TextField),
              ),
            )
            .controller!
            .text,
        isEmpty,
      );
      await shot('02_identity_prompt');
      await reveal(find.byType(CheckboxListTile));
      await tester.tap(find.byType(CheckboxListTile));
      await reveal(find.text('Confirm community name'));
      await tester.tap(find.text('Confirm community name'));
      await tester.pumpAndSettle();
      expect(app.sangha.member!.nickname, 'Ananya Sharma');
      expect(app.sangha.member!.usesProfileName, isTrue);
      expect(find.byType(SanghaDiscussionFeed), findsOneWidget);
      expect(find.text('A small pause before the day begins'), findsNothing);
      await reveal(find.text('Where does care become attachment?'));
      await shot('03_verse_popup');
      await tester.tap(find.text('Where does care become attachment?'));
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.sanghaThread);
      expect(find.byType(SanghaDiscussionFeed), findsNothing);
      await reveal(find.byKey(const ValueKey('reply-to-child')));
      await shot('04_nested_thread');
      await tester.tap(find.byTooltip('Reply options').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Report contribution'));
      await tester.pumpAndSettle();
      await shot('04b_report_options');
      await reveal(find.text('Off-topic'));
      await tester.tap(find.text('Off-topic'));
      await tester.pumpAndSettle();
      expect(repo.reports.values.single.reason, 'Off-topic');
      await reveal(find.byKey(const ValueKey('reply-to-child')));
      await tester.tap(find.byKey(const ValueKey('reply-to-child')));
      await tester.pumpAndSettle();
      final input = find.byKey(const ValueKey('sangha-reply-input'));
      await tester.enterText(input, '@');
      await tester.pumpAndSettle();
      await reveal(find.byKey(const ValueKey('mention-viveka')));
      await shot('05_mention_picker');
      await tester.tap(find.byKey(const ValueKey('mention-viveka')));
      await tester.pumpAndSettle();
      await tester.enterText(
        input,
        '@Viveka A pause makes space to notice the demand.',
      );
      await hideKeyboard();
      await shot('06_reply_composer');
      await reveal(find.text('Share reply'));
      await tester.tap(find.text('Share reply'));
      await tester.pumpAndSettle();
      final reply = repo.replies['verse_thread']!.last;
      expect(reply.parentReplyId, 'root');
      expect(reply.replyToId, 'child');
      expect(reply.mentions.single.uid, 'viveka');
      await reveal(find.byKey(ValueKey('reply-to-${reply.id}')));
      await shot('07_second_level_reply');
      app.go(Destination.sangha);
      await tester.pumpAndSettle();
      await reveal(find.byKey(const ValueKey('sangha-global-search')));
      await shot('08_discovery_dark');
      await searchFor('Gita 2.47');
      await reveal(find.text('Where does care become attachment?'));
      expect(find.text('A small pause before the day begins'), findsNothing);
      await reveal(find.byKey(const ValueKey('sangha-global-search')));
      await shot('09_verse_search');
      await searchFor('daily');
      await reveal(find.text('A small pause before the day begins'));
      expect(find.text('Where does care become attachment?'), findsNothing);
      await reveal(find.byKey(const ValueKey('sangha-global-search')));
      await shot('10_general_search');
      app.setTheme(ThemeMode.light);
      await shot('11_discovery_light');
      for (final language in [AppLanguage.hindi, AppLanguage.nepali]) {
        app.setUiLanguage(language);
        await shot('12_discovery_${language.name}');
      }
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
      await repo.close();
    },
  );
}
