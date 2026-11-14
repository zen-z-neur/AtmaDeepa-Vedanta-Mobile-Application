import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/widgets/daily_quiz_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/helpers/backend_fakes.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('daily quiz device review', (tester) async {
    final catalog = await LocalCatalog.load();
    final identity = TestIdentity();
    await identity.signUp(
      'quiz-review@example.test',
      'test-only-password',
      'Seeker',
    );
    final auth = AuthService(identity: identity);
    await auth.init();
    var app = AppController(catalog, auth: auth)..enterPreview();
    app.readingLanguage = AppLanguage.nepali;
    await tester.pumpWidget(AtmadipaApp(controller: app));
    await tester.pumpAndSettle();
    await binding.convertFlutterSurfaceToImage();

    Future<void> capture(String name) async {
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await binding.takeScreenshot(name);
    }

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tester.scrollUntilVisible(
      find.byType(DailyQuizCard),
      250,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await capture('quiz_01_home');
    await tap(find.byKey(const ValueKey('daily-quiz-entry')));
    await capture('quiz_02_question_light');
    await tap(find.byKey(const ValueKey('quiz-option-1')));
    await capture('quiz_03_wrong_answer');
    await tap(find.byKey(const ValueKey('quiz-ask-ai')));
    expect(app.route.destination, Destination.acharya);
    expect(app.conversation, isEmpty);
    app.back();
    await tester.pumpAndSettle();
    expect(app.dipti.quiz.answers, [1]);
    await tap(find.byKey(const ValueKey('quiz-next')));
    for (var i = 1; i < 3; i++) {
      await tap(find.byKey(const ValueKey('quiz-option-0')));
      await tap(find.byKey(const ValueKey('quiz-next')));
    }
    await capture('quiz_04_score');
    expect(app.dipti.quiz.score, 2);
    expect(app.dipti.quiz.rewardClaimed, isFalse);
    await tap(find.byKey(const PageStorageKey('quiz-review')));
    await capture('quiz_05_review');
    app.home();
    app.openDipaHub();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byType(DailyQuizCard),
      250,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await capture('quiz_06_rewards_entry');

    // Disposable test account/controller: no device preferences or real cloud
    // wallet are changed by this visual review.
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
    app = AppController(catalog, auth: auth)..enterPreview();
    app.go(Destination.dailyQuiz);
    final before = app.dipti.balance;
    await tester.pumpWidget(AtmadipaApp(controller: app));
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tap(find.byKey(const ValueKey('quiz-option-0')));
      if (i == 0) await capture('quiz_07_correct_answer');
      await tap(find.byKey(const ValueKey('quiz-next')));
    }
    expect(app.dipti.balance, before + 15);
    await capture('quiz_08_perfect');
    app.home();
    app.go(Destination.dailyQuiz);
    await tester.pumpAndSettle();
    expect(app.dipti.balance, before + 15);

    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
    app = AppController(catalog, auth: auth)..enterPreview();
    app.themeMode = ThemeMode.dark;
    app.go(Destination.dailyQuiz);
    await tester.pumpWidget(AtmadipaApp(controller: app));
    await capture('quiz_09_question_dark');
    app.uiLanguage = AppLanguage.hindi;
    app.readingLanguage = AppLanguage.hindi;
    app.changed();
    await capture('quiz_10_question_hindi');
    app.uiLanguage = AppLanguage.nepali;
    app.readingLanguage = AppLanguage.nepali;
    app.changed();
    await capture('quiz_11_question_nepali');
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
    auth.dispose();
  });
}
