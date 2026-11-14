import 'dart:io';
import 'dart:ui' as ui;

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/widgets/daily_quiz_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/backend_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;
  late AuthService auth;
  setUpAll(() async {
    for (final family in ['Mulish', 'GoogleSans', 'NotoSerifDevanagari']) {
      final loader = FontLoader(family)
        ..addFont(rootBundle.load('assets/fonts/$family-Variable.ttf'));
      await loader.load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    catalog = await LocalCatalog.load();
    final identity = TestIdentity();
    await identity.signUp(
      'quiz-visual@example.test',
      'test-password',
      'Seeker',
    );
    auth = AuthService(identity: identity);
    await auth.init();
  });
  testWidgets('render daily quiz with bundled fonts for visual review', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    AppController? app;
    final boundaryKey = GlobalKey();

    Future<void> open({bool dark = false}) async {
      await tester.pumpWidget(const SizedBox.shrink());
      app?.dispose();
      app = AppController(catalog, auth: auth)..enterPreview();
      app!.readingLanguage = AppLanguage.nepali;
      app!.themeMode = dark ? ThemeMode.dark : ThemeMode.light;
      app!.go(Destination.dailyQuiz);
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: AtmadipaApp(controller: app),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> capture(String name) async {
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.runAsync(() async {
        final boundary =
            boundaryKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final directory = Directory('artifacts/quiz_revision_preview')
          ..createSync(recursive: true);
        await File('${directory.path}/$name.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    Future<void> tap(String key) async {
      final finder = find.byKey(ValueKey(key));
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await open();
    await capture('01_question_light');
    await tap('quiz-option-1');
    await capture('02_wrong_answer');
    await open();
    for (var i = 0; i < 3; i++) {
      await tap('quiz-option-0');
      if (i == 0) await capture('03_correct_answer');
      await tap('quiz-next');
    }
    await capture('04_perfect_score');
    expect(app!.dipti.quiz.rewardClaimed, isTrue);
    await open(dark: true);
    await capture('05_question_dark');
    app!.uiLanguage = AppLanguage.hindi;
    app!.readingLanguage = AppLanguage.english;
    app!.changed();
    await capture('06_question_hindi');
    app!.uiLanguage = AppLanguage.nepali;
    app!.readingLanguage = AppLanguage.english;
    app!.changed();
    await capture('07_question_nepali');
    app!.themeMode = ThemeMode.light;
    app!.uiLanguage = AppLanguage.english;
    app!.readingLanguage = AppLanguage.english;
    app!.home();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byType(DailyQuizCard),
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await capture('08_home_entry');
    app!.openDipaHub();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byType(DailyQuizCard),
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await capture('09_rewards_entry');
    await tester.pumpWidget(const SizedBox.shrink());
    app!.dispose();
    auth.dispose();
  });
}
