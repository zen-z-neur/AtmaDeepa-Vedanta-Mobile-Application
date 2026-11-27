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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;
  setUpAll(() async {
    if (!const bool.fromEnvironment('CAPTURE_SANGHA_REVIEW')) return;
    catalog = await LocalCatalog.load();
    for (final font in {
      'Mulish': 'Mulish-Variable.ttf',
      'GoogleSans': 'GoogleSans-Variable.ttf',
      'NotoSerifDevanagari': 'NotoSerifDevanagari-Variable.ttf',
    }.entries) {
      final bytes = await File('assets/fonts/${font.value}').readAsBytes();
      final loader = FontLoader(font.key)
        ..addFont(Future.value(ByteData.view(bytes.buffer)));
      await loader.load();
    }
    final materialBytes = await File(
      'build/unit_test_assets/fonts/MaterialIcons-Regular.otf',
    ).readAsBytes();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(Future.value(ByteData.view(materialBytes.buffer)))).load();
  });
  testWidgets('render Sangha review screens with bundled fonts', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final identity = TestIdentity();
    await identity.signUp(
      'review@example.com',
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
    app.go(Destination.sangha);
    const captureKey = ValueKey('sangha-review-canvas');
    await tester.pumpWidget(
      RepaintBoundary(
        key: captureKey,
        child: AtmadipaApp(controller: app),
      ),
    );
    Future<void> capture(String name) async {
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: name);
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(captureKey),
      );
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        final file = File('artifacts/ui_review/sangha_render_$name.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(data!.buffer.asUint8List());
      });
    }

    Future<void> close() async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    await capture('01_hub_dark');
    final uid = app.auth.currentUser!.id;
    await repo.saveNickname(uid, 'Jijnasu', 'Ananya Sharma', 'preset:om');
    await tester.pumpAndSettle();
    await repo.changeList(uid, 'joined', 'gita', true);
    await repo.saveNickname('other', 'Maitri', 'Rohan Mehta', 'preset:lotus');
    final id = await repo.publish(
      'other',
      SanghaPost(
        id: '',
        circleId: 'gita',
        authorId: 'other',
        nickname: 'Maitri',
        title: 'Acting with care, without holding the result',
        body: 'I have been sitting with the teaching on action in the Gita.\n\nHow do you give your full attention to a task while loosening your grip on the outcome? I would love to hear what this looks like in ordinary life.',
        kind: 'question',
        createdAt: DateTime.now(),
        verseId: 'gita_2_47',
        verseReference: 'Bhagavad Gita 2.47',
      ),
    );
    await repo.reply(
      uid,
      id,
      'Jijnasu',
      'For me, a brief pause before beginning helps separate care from expectation.',
    );
    await repo.publish(
      uid,
      SanghaPost(
        id: 'visual-outgoing',
        circleId: 'gita',
        authorId: uid,
        nickname: 'Ananya Sharma',
        title: 'Thank you. I will carry this into today’s work.',
        body: 'Thank you. I will carry this into today’s work.',
        kind: 'reflection',
        createdAt: DateTime.now().add(const Duration(minutes: 1)),
      ),
    );
    app.go(Destination.sanghaCircle, id: 'gita');
    await capture('03_circle_dark');
    await tester.tap(find.byTooltip('Circle options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Invite a seeker'));
    await capture('04_invitation');
    await close();
    app.go(Destination.sanghaThread, id: id);
    await capture('05_thread_dark');
    await tester.tap(find.byKey(const ValueKey('sangha-reply-input')));
    await capture('06_reply');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Discussion options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Report contribution'));
    await capture('07_report');
    await close();
    app.go(Destination.sanghaCircle, id: 'gita');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sangha-share-options')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sangha-compose')));
    await capture('08_compose');
    await close();
    app.go(Destination.sangha);
    app.setTheme(ThemeMode.light);
    await capture('09_hub_light');
    app.go(Destination.sanghaCircle, id: 'gita');
    await capture('10_circle_light');
    app.go(Destination.sanghaThread, id: id);
    await capture('11_thread_light');
    app.go(Destination.sangha);
    app.setUiLanguage(AppLanguage.hindi);
    await capture('12_hindi');
    app.setUiLanguage(AppLanguage.nepali);
    await capture('13_nepali');
    app.setUiLanguage(AppLanguage.english);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await capture('14_large_text');
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    app.go(Destination.profile);
    await capture('15_profile');
    final ownPost = await repo.publish(
      uid,
      SanghaPost(
        id: '',
        circleId: 'gita',
        authorId: uid,
        nickname: 'Jijnasu',
        title: 'A small insight from today',
        body: 'A pause helped me listen before answering.',
        kind: 'reflection',
        createdAt: DateTime.now(),
      ),
    );
    await repo.reply(
      'other',
      ownPost,
      'Maitri',
      'Thank you for this reminder.',
    );
    app.go(Destination.sanghaActivity);
    await capture('16_replies');
    repo.moderator = true;
    app.sangha.retry();
    await tester.pumpAndSettle();
    await repo.report(uid, id, '', 'other', 'Misleading attribution');
    app.go(Destination.sanghaModeration);
    await capture('17_moderation');
    app.go(Destination.sanghaCircle, id: 'contemplation');
    await capture('18_contemplation');
    app.go(Destination.sangha);
    tester.platformDispatcher.textScaleFactorTestValue = 1.15;
    app.setUiLanguage(AppLanguage.hindi);
    await capture('19_hindi_115');
    app.setUiLanguage(AppLanguage.nepali);
    await capture('20_nepali_115');
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
    await repo.close();
  }, skip: !const bool.fromEnvironment('CAPTURE_SANGHA_REVIEW'));
}
