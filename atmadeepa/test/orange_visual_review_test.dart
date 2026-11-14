import 'dart:io';
import 'dart:ui' as ui;

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/sangha/sangha_models.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/cloud_sync_service.dart';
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
    if (!const bool.fromEnvironment('CAPTURE_ORANGE_REVIEW')) return;
    for (final font in {
      'Mulish': 'assets/fonts/Mulish-Variable.ttf',
      'GoogleSans': 'assets/fonts/GoogleSans-Variable.ttf',
      'NotoSerifDevanagari': 'assets/fonts/NotoSerifDevanagari-Variable.ttf',
      'MaterialIcons': 'build/unit_test_assets/fonts/MaterialIcons-Regular.otf',
    }.entries) {
      final bytes = await File(font.value).readAsBytes();
      await (FontLoader(
        font.key,
      )..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
    }
    catalog = await LocalCatalog.load();
  });
  testWidgets('review orange accents across page families in both themes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final identity = TestIdentity();
    await identity.signUp('review@example.com', 'test-password', 'Ananya');
    final repo = TestSanghaRepository();
    final app = AppController(
      catalog,
      auth: AuthService(identity: identity),
      syncService: CloudSyncService(store: TestStore()),
      sanghaRepository: repo,
    )..enterPreview();
    final uid = app.auth.currentUser!.id;
    await repo.saveNickname(uid, 'Jijnasu', 'Ananya', 'preset:om');
    await repo.changeList(uid, 'joined', 'gita', true);
    final thread = await repo.publish(
      uid,
      SanghaPost(
        id: '',
        circleId: 'gita',
        authorId: uid,
        nickname: 'Jijnasu',
        title: 'Act with care, without holding the result',
        body: 'How do you practise this teaching in daily life?',
        kind: 'question',
        createdAt: DateTime(2026, 11, 1),
        verseId: 'gita_2_47',
        verseReference: 'Bhagavad Gita 2.47',
      ),
    );
    const canvas = ValueKey('orange-review-canvas');
    await tester.pumpWidget(
      RepaintBoundary(
        key: canvas,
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
        find.byKey(canvas),
      );
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        final file = File('artifacts/ui_review/orange_$name.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(data!.buffer.asUint8List());
      });
    }

    for (final mode in [ThemeMode.dark, ThemeMode.light]) {
      app.setTheme(mode);
      for (final page in [
        (Destination.home, null),
        (Destination.dictionary, null),
        (Destination.wordDetail, catalog.dictionary.first['id'] as String),
        (Destination.sangha, null),
        (Destination.sanghaCircle, 'gita'),
        (Destination.sanghaThread, thread),
        (Destination.sanghaSaved, null),
        (Destination.darshanam, null),
        (Destination.scripture, 'isha'),
        (Destination.acharya, null),
        (Destination.concepts, null),
        (Destination.saved, null),
        (Destination.search, null),
        (Destination.profile, null),
        (Destination.settings, 'appearance'),
        (Destination.dipaHub, null),
      ]) {
        app.home();
        app.go(page.$1, id: page.$2);
        await capture('${mode.name}_${page.$1.name}');
      }
      app.home();
      app.openPassage('gita_2_47');
      await capture('${mode.name}_reader');
    }
    await tester.pumpWidget(const SizedBox());
    app.dispose();
    await repo.changes.close();
  }, skip: !const bool.fromEnvironment('CAPTURE_ORANGE_REVIEW'));
}
