import 'dart:io';
import 'dart:ui' as ui;

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/sangha/sangha_models.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/backend_fakes.dart';
import 'helpers/sangha_fake.dart';

class _ReadFailureRepository extends TestSanghaRepository {
  @override
  Future<SanghaReply?> getReply(String postId, String replyId) async {
    throw StateError('A follow-up read failed.');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const capture = bool.fromEnvironment('CAPTURE_SANGHA_POLISH');
  late LocalCatalog catalog;
  setUpAll(() async {
    catalog = await LocalCatalog.load();
    if (!capture) return;
    for (final entry in {
      'Mulish': 'assets/fonts/Mulish-Variable.ttf',
      'GoogleSans': 'assets/fonts/GoogleSans-Variable.ttf',
      'NotoSerifDevanagari': 'assets/fonts/NotoSerifDevanagari-Variable.ttf',
      'MaterialIcons': 'build/unit_test_assets/fonts/MaterialIcons-Regular.otf',
    }.entries) {
      final bytes = await File(entry.value).readAsBytes();
      await (FontLoader(
        entry.key,
      )..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
    }
  });

  Future<(AppController, TestSanghaRepository)> fixture({
    TestSanghaRepository? repository,
  }) async {
    final identity = TestIdentity();
    final user = await identity.signUp(
      'polish@example.com',
      'password',
      'Ananya Sharma',
      avatarUrl: 'preset:om',
    );
    final repo = repository ?? TestSanghaRepository();
    await repo.saveNickname(user.id, 'Jijnasu', 'Ananya Sharma', 'preset:om');
    await repo.changeList(user.id, 'joined', 'gita', true);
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
    app.sangha.start();
    return (app, repo);
  }

  Future<void> mount(WidgetTester tester, AppController app) async {
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('polish-canvas'),
        child: AtmadipaApp(controller: app),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> close(
    WidgetTester tester,
    AppController app,
    TestSanghaRepository repo,
  ) async {
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
    await repo.close();
  }

  Future<void> shot(WidgetTester tester, String name) async {
    expect(tester.takeException(), isNull, reason: name);
    if (!capture) return;
    final canvas = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('polish-canvas')),
    );
    await tester.runAsync(() async {
      final image = await canvas.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      final file = File('artifacts/sangha_polish/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
    });
  }

  test('multilingual writing is rejected intact instead of silently truncated', () {
    expect(
      validateSanghaWriting('ज्ञान ' * 1000, maxCharacters: 4000),
      isNotNull,
    );
    expect(validateSanghaWriting('ज्ञान ' * 500, maxCharacters: 4000), isNull);
    expect(validateSanghaWriting('शान्ति', maxCharacters: 120), isNull);
    final message =
        'A thoughtful inquiry that is longer than the generated preview title. ' *
        4;
    expect(
      isSameSanghaTitleAndBody(formatSanghaMessageTitle(message), message),
      isTrue,
    );
    expect(isSameSanghaTitleAndBody('A different title', message), isFalse);
  });

  testWidgets(
    'a circle reply stays in its discussion and a failed follow-up read never republishes it',
    (tester) async {
      final (app, repo) = await fixture(repository: _ReadFailureRepository());
      app.go(Destination.sanghaCircle, id: 'gita');
      await mount(tester, app);
      app.go(Destination.sanghaThread, id: 'inquiry');
      await tester.pumpAndSettle();
      expect(app.route.destination, Destination.sanghaThread);
      await tester.enterText(
        find.byKey(const ValueKey('sangha-reply-input')),
        'Perhaps care is attention, without a demand on the result.',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('sangha-reply')));
      await tester.pumpAndSettle();
      expect(repo.posts, hasLength(1));
      expect(repo.replies['inquiry'], hasLength(1));
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('sangha-reply-input')))
            .controller!
            .text,
        isEmpty,
      );
      expect(
        tester
            .widget<IconButton>(find.byKey(const ValueKey('sangha-reply')))
            .onPressed,
        isNull,
      );
      expect(app.sangha.draft('thread-inquiry'), isNull);
      expect(find.text('A follow-up read failed.'), findsNothing);
      await close(tester, app, repo);
    },
  );

  testWidgets(
    'failed circle sharing posts optimistically with Not sent and retries with the same id',
    (tester) async {
      final (app, repo) = await fixture();
      app.go(Destination.sanghaCircle, id: 'gita');
      await mount(tester, app);
      final input = find.byKey(const ValueKey('sangha-chat-input'));
      await tester.enterText(input, 'A quiet pause before action.');
      await tester.pump();
      final draftId = app.sangha.draft('circle-gita')!.id;
      repo.fail = true;
      await tester.tap(find.byKey(const ValueKey('sangha-chat-send')));
      await tester.pumpAndSettle();
      expect(repo.circleMessages['gita'] ?? const [], isEmpty);
      expect(find.byType(SnackBar), findsNothing);
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
      expect(find.text('A quiet pause before action.'), findsOneWidget);
      expect(find.text('Not sent'), findsOneWidget);
      expect(
        find.byKey(ValueKey('chat-failed-icon-$draftId')),
        findsOneWidget,
      );
      expect(find.byKey(ValueKey('chat-retry-$draftId')), findsOneWidget);
      repo.fail = false;
      await tester.tap(find.byKey(ValueKey('chat-retry-$draftId')));
      await tester.pumpAndSettle();
      expect(repo.circleMessages['gita'], hasLength(1));
      final sent = repo.circleMessages['gita']!.single;
      expect(sent.id, draftId);
      expect(sent.body, 'A quiet pause before action.');
      expect(find.text('Not sent'), findsNothing);
      expect(
        find.byKey(ValueKey('chat-status-sent-$draftId')),
        findsOneWidget,
      );
      await close(tester, app, repo);
    },
  );

  testWidgets(
    'circle and reply drafts survive navigation and clear at an account change',
    (tester) async {
      final (app, repo) = await fixture();
      app.go(Destination.sanghaCircle, id: 'gita');
      await mount(tester, app);
      await tester.enterText(
        find.byKey(const ValueKey('sangha-chat-input')),
        'An unfinished question about practice.',
      );
      final field = find.byKey(const ValueKey('sangha-chat-input'));
      expect(tester.widget<TextField>(field).minLines, 1);
      expect(tester.widget<TextField>(field).maxLines, 5);
      tester.view.viewInsets = FakeViewPadding(
        bottom: 200 * tester.view.devicePixelRatio,
      );
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(
        tester.getBottomLeft(field).dy,
        lessThanOrEqualTo(
          tester.view.physicalSize.height / tester.view.devicePixelRatio - 200,
        ),
      );
      tester.view.resetViewInsets();
      final circleId = app.sangha.draft('circle-gita')!.id;
      app.go(Destination.sanghaThread, id: 'inquiry');
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('sangha-reply-input')),
        'An unfinished reply.',
      );
      app.go(Destination.sanghaCircle, id: 'gita');
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('sangha-chat-input')))
            .controller!
            .text,
        'An unfinished question about practice.',
      );
      expect(app.sangha.draft('circle-gita')!.id, circleId);
      app.go(Destination.sanghaThread, id: 'inquiry');
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('sangha-reply-input')))
            .controller!
            .text,
        'An unfinished reply.',
      );
      await app.auth.signOut();
      await tester.pumpAndSettle();
      expect(app.sangha.draft('circle-gita'), isNull);
      expect(app.sangha.draft('thread-inquiry'), isNull);
      expect(find.text('An unfinished reply.'), findsNothing);
      expect(find.text('Where does care become attachment?'), findsNothing);
      await close(tester, app, repo);
    },
  );

  testWidgets(
    'clearing a circle search clears the visible text and restores circles',
    (tester) async {
      final (app, repo) = await fixture();
      app.go(Destination.sangha);
      await mount(tester, app);
      await tester.tap(find.byKey(const ValueKey('sangha-tab-circles')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('sangha-circles-search-toggle')),
      );
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('sangha-circle-search'));
      await tester.enterText(field, 'not-a-circle');
      await tester.pumpAndSettle();
      expect(find.text('No circles found'), findsOneWidget);
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('sangha-circle-gita')),
        220,
        scrollable: find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .last,
      );
      expect(find.byKey(const ValueKey('sangha-circle-gita')), findsOneWidget);
      await close(tester, app, repo);
    },
  );

  testWidgets(
    'Sangha remains readable in both themes, translated UI and large text',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final (app, repo) = await fixture();
      for (final theme in [ThemeMode.dark, ThemeMode.light]) {
        app.setTheme(theme);
        for (final language in AppLanguage.values) {
          app.setUiLanguage(language);
          app.go(Destination.sangha);
          await mount(tester, app);
          await shot(tester, 'hub_${theme.name}_${language.name}');
          app.go(Destination.sanghaCircle, id: 'gita');
          await tester.pumpAndSettle();
          await shot(tester, 'circle_${theme.name}_${language.name}');
          expect(
            find.byKey(const ValueKey('sangha-share-options')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('sangha-chat-send')),
            findsOneWidget,
          );
        }
      }
      tester.view.physicalSize = const Size(320, 844);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      app.go(Destination.sangha);
      await tester.pumpAndSettle();
      await shot(tester, 'hub_narrow_large_nepali');
      app.go(Destination.sanghaCircle, id: 'gita');
      await tester.pumpAndSettle();
      await shot(tester, 'circle_narrow_large_nepali');
      await tester.tap(find.byKey(const ValueKey('sangha-share-options')));
      await tester.pumpAndSettle();
      await shot(tester, 'share_menu_narrow_large_nepali');
      await close(tester, app, repo);
    },
  );
}
