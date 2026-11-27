import 'package:atmadeepa/services/cloud_sync_service.dart';

import 'dart:convert';

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/quiz/daily_quiz_service.dart';
import 'package:atmadeepa/quiz/quiz_ai_context.dart';
import 'package:atmadeepa/quiz/quiz_bank.dart';
import 'package:atmadeepa/quiz/quiz_references.dart';
import 'package:atmadeepa/services/acharya_service.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;

import 'acharya_test.dart' show MemoryKeys;

import 'package:atmadeepa/screens/daily_quiz_screen.dart';
import 'package:atmadeepa/screens/dipa_hub_screen.dart';
import 'package:atmadeepa/screens/home_screen.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/dipti_credit_service.dart';
import 'package:atmadeepa/ui_components.dart';
import 'package:atmadeepa/widgets/daily_quiz_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/backend_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;
  late QuizReferences references;
  setUpAll(() async {
    catalog = await LocalCatalog.load();
    references = await QuizReferences.load();
  });

  void finish(DailyQuizService quiz, {int? wrongAt}) {
    for (var i = 0; i < 3; i++) {
      expect(quiz.answer(i == wrongAt ? 1 : 0), isTrue);
      quiz.next();
    }
  }

  test('200 complete trilingual questions cover every app scripture', () {
    expect(QuizBank.questions, hasLength(200));
    expect(QuizBank.byId, hasLength(200));
    expect(
      QuizBank.questions.map((q) => q.scriptureId).toSet(),
      catalog.scriptures.map((s) => s.id).toSet(),
    );
    for (final language in AppLanguage.values) {
      final questions = <String>{};
      for (final question in QuizBank.questions) {
        final text = question.textFor(language);
        expect(
          questions.add(text.question),
          isTrue,
          reason: '${question.id}: duplicate prompt',
        );
        expect(text.options, hasLength(4));
        expect(
          text.options.toSet(),
          hasLength(4),
          reason: '${question.id}: duplicate options',
        );
        expect(text.explanation.trim(), isNotEmpty);
        expect(question.location.trim(), isNotEmpty);
        expect(QuizBank.sourceFor(question).scheme, 'https');
        if (language != AppLanguage.english) {
          expect(RegExp(r'[\u0900-\u097f]').hasMatch(text.question), isTrue);
          expect(text.question, isNot(question.english.question));
        }
      }
    }
    expect(QuizBank.sourceFor(QuizBank.questions[5]).path, '/SBG/2.47');
    expect(QuizBank.byId['vedanta_131']!.location, '10');
    expect(QuizBank.byId['vedanta_168']!.location, '5');
  });

  test('daily shuffle is stable, covers the whole pool and varies answer positions', () {
    var now = DateTime(2026);
    final quiz = DailyQuizService(clock: () => now);
    final seen = <String>[];
    final positions = <int>{};
    for (var day = 0; day < 67; day++) {
      now = DateTime(2026, 1, 1 + day);
      quiz.startToday();
      final ids = quiz.questions.map((q) => q.id).toList();
      final orders = List.generate(3, quiz.orderFor);
      expect(ids.toSet(), hasLength(3));
      seen.addAll(ids);
      for (final order in orders) {
        expect(order.toSet(), {0, 1, 2, 3});
        positions.add(order.indexOf(0));
      }
      final fresh = DailyQuizService(clock: () => now)..startToday();
      expect(fresh.questions.map((q) => q.id), ids);
      expect(List.generate(3, fresh.orderFor), orders);
      fresh.dispose();
    }
    expect(seen.take(200).toSet(), hasLength(200));
    expect(positions, {0, 1, 2, 3});
    quiz.dispose();
  });

  test('first answers lock, next requires an answer and invalid choices are rejected', () {
    final quiz = DailyQuizService()..startToday();
    quiz.next();
    expect(quiz.index, 0);
    expect(quiz.answer(-1), isFalse);
    expect(quiz.answer(4), isFalse);
    expect(quiz.answer(1), isTrue);
    expect(quiz.answer(0), isFalse);
    expect(quiz.score, 0);
    quiz.next();
    expect(quiz.index, 1);
    expect(quiz.answer(0), isTrue);
    quiz.next();
    expect(quiz.answer(0), isTrue);
    expect(quiz.complete, isTrue);
    expect(quiz.score, 2);
    quiz.next();
    expect(quiz.showingResult, isTrue);
    expect(quiz.answer(0), isFalse);
    expect(quiz.takePerfectReward(), isFalse);
    quiz.dispose();
  });

    test(
      'resume restores choices, score, order and the last feedback screen',
      () {
        final quiz = DailyQuizService()..startToday();
        quiz.answer(2);
        final snapshot = quiz.toJson();
        // Firestore rejects directly nested arrays (`List<List<int>>`); verify
        // `toJson()` serializes `orders` as a Firestore-safe Map while still
        // restoring legacy List-based snapshots cleanly.
        final attempts = snapshot['attempts'] as Map<String, dynamic>;
        final dayAttempt = attempts.values.single as Map<String, dynamic>;
        expect(dayAttempt['orders'], isA<Map<String, List<int>>>());
        quiz.next();
        quiz.answer(0);
        // A pending snapshot must not be mutated by later taps.
        final restored = DailyQuizService()
          ..loadFromJson(snapshot)
          ..startToday();
        expect(restored.answers, [2]);
        expect(restored.index, 0);
        expect(restored.orderFor(0), quiz.orderFor(0));
        expect(restored.answer(0), isFalse);
        expect(restored.score, 0);
        quiz.dispose();
        restored.dispose();
      },
    );

  test('midnight expires an open attempt; returning to a saved day cannot reroll it', () {
    var now = DateTime(2026, 11, 3, 23, 59);
    final quiz = DailyQuizService(clock: () => now)..startToday();
    final yesterday = quiz.questions.map((q) => q.id).toList();
    quiz.answer(1);
    now = DateTime(2026, 11, 4);
    expect(quiz.isExpired, isTrue);
    expect(quiz.answer(0), isFalse);
    quiz.next();
    expect(quiz.index, 0);
    quiz.startToday();
    expect(quiz.answers, isEmpty);
    expect(quiz.questions.map((q) => q.id), isNot(yesterday));
    now = DateTime(2026, 11, 3);
    quiz.startToday();
    expect(quiz.questions.map((q) => q.id), yesterday);
    expect(quiz.answers, [1]);
    quiz.dispose();
  });

  test(
    'malformed saved attempts are ignored without exposing broken questions',
    () {
      final quiz = DailyQuizService()..startToday();
      final base = quiz.toJson();
      final mutations = <void Function(Map<String, dynamic>)>[
        (a) => a['ids'] = ['missing', 'missing', 'missing'],
        (a) => a['orders'] = [
          [0, 0, 0, 0],
        ],
        (a) => a['answers'] = [4],
        (a) => a['index'] = 7,
        (a) => a['index'] = 1,
        (a) => a['showingResult'] = true,
        (a) => a['rewardClaimed'] = true,
      ];
      for (final mutate in mutations) {
        final data = jsonDecode(jsonEncode(base)) as Map<String, dynamic>;
        final attempts = data['attempts'] as Map<String, dynamic>;
        mutate(attempts.values.first as Map<String, dynamic>);
        final restored = DailyQuizService()..loadFromJson(data);
        expect(restored.hasToday, isFalse);
        restored.startToday();
        expect(restored.questions, hasLength(3));
        restored.dispose();
      }
      quiz.dispose();
    },
  );

  test('3/3 awards exactly 15 Dipas once when manually claimed, including after restore and reopen', () {
    final wallet = DiptiCreditService(initialBalance: 20);
    wallet.quiz.startToday();
    finish(wallet.quiz);
    // Not immediately auto-claimed upon completion
    expect(wallet.balance, 20);
    expect(wallet.quiz.rewardClaimed, isFalse);
    expect(wallet.claimQuizReward(), 15);
    expect(wallet.balance, 35);
    expect(wallet.claimQuizReward(), 0);
    expect(
      wallet.history.where((t) => t.actionName == 'Daily quiz'),
      hasLength(1),
    );
    expect(wallet.quiz.rewardClaimed, isTrue);
    wallet.quiz.startToday();
    wallet.quiz.next();
    expect(wallet.balance, 35);
    final restored = DiptiCreditService()..loadFromJson(wallet.toJson());
    restored.quiz.startToday();
    expect(restored.balance, 35);
    expect(restored.quiz.showingResult, isTrue);
    expect(restored.quiz.takePerfectReward(), isFalse);
    expect(restored.claimQuizReward(), 0);
    wallet.dispose();
    restored.dispose();
  });

  test('partial scores and guest practice do not mint wallet rewards', () {
    final wallet = DiptiCreditService(initialBalance: 20);
    wallet.quiz.startToday();
    finish(wallet.quiz, wrongAt: 1);
    expect(wallet.balance, 20);
    expect(wallet.quiz.score, 2);
    final guest = DiptiCreditService(
      initialBalance: 0,
      quizRewardsEnabled: false,
    );
    guest.quiz.startToday();
    finish(guest.quiz);
    expect(guest.balance, 0);
    expect(guest.quiz.rewardClaimed, isFalse);
    wallet.dispose();
    guest.dispose();
  });

  test('attempts and wallet receipts remain isolated per account and persist together', () async {
    Map<String, dynamic>? saved;
    final app = AppController(catalog, writePreferences: (p) async => saved = p)
      ..enterPreview();
    app.dipti.quiz.startToday();
    app.dipti.quiz.answer(1);
    app.switchPrivateOwnerForTesting('seeker-a');
    app.dipti.quiz.startToday();
    final balance = app.dipti.balance;
    finish(app.dipti.quiz);
    expect(app.dipti.claimQuizReward(), 15);
    expect(app.dipti.balance, balance + 15);
    app.switchPrivateOwnerForTesting('seeker-b');
    app.dipti.quiz.startToday();
    expect(app.dipti.quiz.answers, isEmpty);
    app.switchPrivateOwnerForTesting('seeker-a');
    app.dipti.quiz.startToday();
    expect(app.dipti.quiz.rewardClaimed, isTrue);
    expect(app.dipti.balance, balance + 15);
    app.switchPrivateOwnerForTesting('guest');
    app.dipti.quiz.startToday();
    expect(app.dipti.quiz.answers, isEmpty);
    expect(app.dipti.balance, 0);
    await app.flushPreferences();
    final restored = AppController(catalog, preferences: saved)..enterPreview();
    restored.dipti.quiz.startToday();
    expect(restored.dipti.quiz.answers, isEmpty);
    restored.switchPrivateOwnerForTesting('seeker-a');
    restored.dipti.quiz.startToday();
    expect(restored.dipti.balance, balance + 15);
    expect(restored.dipti.quiz.rewardClaimed, isTrue);
    app.dispose();
    restored.dispose();
  });

  test('AI follow-up carries the chosen answer, correct answer and exact reference', () {
    final question = QuizBank.questions.first;
    final prompt = quizAiPrompt('quiz:${question.id}:2', AppLanguage.nepali)!;
    expect(prompt, contains(question.nepali.question));
    expect(prompt, contains(question.nepali.options[2]));
    expect(prompt, contains(question.nepali.options[0]));
    expect(prompt, contains(question.location));
    expect(prompt.split('\n'), hasLength(4));
    expect(prompt, isNot(contains('https://')));
    expect(prompt, isNot(contains(question.nepali.explanation)));
    expect(
      quizAiPrompt('quiz:${question.id}:0', AppLanguage.english),
      contains('(Correct)'),
    );
    expect(quizAiPrompt('quiz:${question.id}:-1', AppLanguage.english), isNull);
    expect(quizAiPrompt('quiz:missing:1', AppLanguage.english), isNull);
  });

  Future<void> pumpScreen(
    WidgetTester tester,
    AppController app, {
    Brightness brightness = Brightness.light,
    double scale = 1,
    Widget? screen,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: atmaTheme(brightness, app.uiLanguage),
        home: AtmaLocaleScope(
          language: app.uiLanguage,
          child: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: screen ?? DailyQuizScreen(app: app),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('Home and Dipa Rewards expose the same quiz entry', (
    tester,
  ) async {
    final auth = AuthService(identity: TestIdentity());
    await auth.signUp(
      email: 'quizentry@test.org',
      password: 'password123',
      displayName: 'Seeker',
    );
    final app = AppController(
      catalog,
      auth: auth,
      syncService: CloudSyncService(store: TestStore()),
    )..enterPreview();
    await pumpScreen(tester, app, screen: HomeScreen(app: app));
    await tester.scrollUntilVisible(
      find.byType(DailyQuizCard),
      350,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    expect(find.byType(DailyQuizCard), findsOneWidget);
    await tapVisible(tester, find.byKey(const ValueKey('daily-quiz-entry')));
    expect(app.route.destination, Destination.dailyQuiz);
    await pumpScreen(tester, app, screen: DipaHubScreen(app: app));
    await tester.scrollUntilVisible(
      find.byType(DailyQuizCard),
      350,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    expect(find.byType(DailyQuizCard), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });

  testWidgets(
    'wrong answer reveals explanation and AI option, then resumes unchanged',
    (tester) async {
      final app = AppController(catalog, auth: signedInTestAuth())
        ..enterPreview();
      final initialBalance = app.dipti.balance;
      await pumpScreen(tester, app);
      final q = app.dipti.quiz.questions.first;
      expect(find.text(q.english.question), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('quiz-option-1')));
      expect(app.dipti.quiz.answers, [1]);
      expect(find.text(q.english.explanation), findsOneWidget);
      expect(find.byKey(const ValueKey('quiz-ask-ai')), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('quiz-ask-ai')));
      expect(app.route.id, 'quiz:${q.id}:1');
      expect(app.dipti.balance, initialBalance);
      await tester.pumpWidget(const SizedBox.shrink());
      await pumpScreen(tester, app);
      expect(app.dipti.quiz.answers, [1]);
      expect(find.text(q.english.explanation), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  testWidgets('correct full run shows score, awards once and supports review', (
    tester,
  ) async {
    final identity = TestIdentity();
    await identity.signUp('quiz@example.test', 'password123', 'Seeker');
    final auth = AuthService(identity: identity);
    await auth.init();
    final app = AppController(catalog, auth: auth)..enterPreview();
    await pumpScreen(tester, app);
    final before = app.dipti.balance;
    for (var i = 0; i < 3; i++) {
      await tapVisible(tester, find.byKey(const ValueKey('quiz-option-0')));
      expect(find.byKey(const ValueKey('quiz-ask-ai')), findsNothing);
      await tapVisible(tester, find.byKey(const ValueKey('quiz-next')));
    }
    expect(find.text('3 / 3'), findsOneWidget);
    // Reward is not auto-claimed; claim button is shown on completion page
    expect(app.dipti.balance, before);
    expect(find.byKey(const ValueKey('quiz-claim-reward')), findsOneWidget);
    await tapVisible(tester, find.byKey(const ValueKey('quiz-claim-reward')));
    expect(find.byKey(const ValueKey('quiz-reward')), findsOneWidget);
    expect(app.dipti.balance, before + 15);
    await tapVisible(tester, find.byKey(const PageStorageKey('quiz-review')));
    expect(
      find.textContaining(app.dipti.quiz.questions.first.english.question),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });

  for (final language in AppLanguage.values) {
    for (final brightness in Brightness.values) {
      testWidgets(
        '${language.name} ${brightness.name}: narrow screen, large text and feedback remain usable',
        (tester) async {
          tester.view.physicalSize = const Size(320, 720);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final app = AppController(catalog, auth: signedInTestAuth())
            ..enterPreview();
          app.uiLanguage = language;
          app.readingLanguage = language == AppLanguage.english
              ? AppLanguage.nepali
              : AppLanguage.english;
          await pumpScreen(tester, app, brightness: brightness, scale: 1.8);
          expect(
            find.text(
              app.dipti.quiz.questions.first.textFor(language).question,
            ),
            findsOneWidget,
          );
          await tapVisible(tester, find.byKey(const ValueKey('quiz-option-1')));
          expect(tester.takeException(), isNull);
          await tapVisible(tester, find.byKey(const ValueKey('quiz-next')));
          expect(app.dipti.quiz.index, 1);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
          app.dispose();
        },
      );
    }
  }

  testWidgets(
    'quiz route hides the dock, AI is prefilled and back preserves the answer',
    (tester) async {
      final app = AppController(catalog, auth: signedInTestAuth())
        ..enterPreview();
      app.readingLanguage = AppLanguage.nepali;
      app.go(Destination.dailyQuiz);
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();
      expect(find.byType(AtmaNavigationDock), findsNothing);
      await tapVisible(tester, find.byKey(const ValueKey('quiz-option-1')));
      await tapVisible(tester, find.byKey(const ValueKey('quiz-ask-ai')));
      expect(app.route.destination, Destination.acharya);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              (w.controller?.text.contains('Correct answer:') ?? false),
        ),
        findsOneWidget,
      );
      expect(app.conversation, isEmpty);
      app.back();
      await tester.pumpAndSettle();
      expect(app.dipti.quiz.answers, [1]);
      expect(app.dipti.quiz.index, 0);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );
  test(
    'all 200 references resolve to real app passages, including offline gaps',
    () async {
      final local = await LocalCatalog.load();
      final app = AppController(local)..enterPreview();
      addTearDown(app.dispose);
      expect(references.references.length, 200);
      for (final question in QuizBank.questions) {
        final passage = references.resolve(question, local);
        expect(passage.scriptureId, question.scriptureId, reason: question.id);
        expect(passage.original.trim(), isNotEmpty, reason: question.id);
        app.openReferencedPassage(passage);
        expect(app.route.destination, Destination.reader);
        expect(app.current.id, passage.id);
        expect(app.current.original, passage.original);
        app.back();
      }
      expect(
        references.resolve(QuizBank.byId['vedanta_113']!, local).id,
        'aitareya_1_21',
      );
      expect(
        references.resolve(QuizBank.byId['vedanta_139']!, local).original,
        contains('तदनन्यत्व'),
      );
      expect(
        references.resolve(QuizBank.byId['vedanta_157']!, local).original,
        contains('कारणशरीरं किम्'),
      );
      expect(
        references.resolve(QuizBank.byId['vedanta_166']!, local).original,
        contains('स्वकण्ठाभरणं'),
      );
    },
  );

  test('quiz AI transport sends only compact context, without history or retrieval', () async {
    final requests = <Json>[];
    final app = AppController(
      catalog,
      aiKeyStore: MemoryKeys(),
      acharya: AcharyaService(
        client: MockClient((request) async {
          requests.add(jsonDecode(request.body) as Json);
          return http.Response(
            jsonEncode({
              'choices': [
                {
                  'message': {'content': 'Brief explanation'},
                  'finish_reason': 'stop',
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    )..enterPreview();
    addTearDown(app.dispose);
    await app.saveAiConfiguration('Groq', 'test', 'key');
    app.readingLanguage = AppLanguage.nepali;
    app.conversation.add({'isUser': true, 'text': 'UNRELATED_HISTORY_MARKER'});
    final question = QuizBank.questions.first;
    final prompt = quizAiPrompt(
      'quiz:${question.id}:1',
      AppLanguage.english,
      catalog: catalog,
    )!;
    expect(
      await app.sendInquiry(
        prompt,
        quizFollowUp: true,
        responseLanguage: AppLanguage.english,
      ),
      isTrue,
    );
    final messages = requests.single['messages'] as List;
    expect(messages, hasLength(2));
    expect(messages.last, {'role': 'user', 'content': prompt});
    expect(
      messages.first['content'],
      'Briefly explain the selected quiz answer in english using the supplied scripture reference.',
    );
    expect(jsonEncode(requests), isNot(contains('UNRELATED_HISTORY_MARKER')));
    expect(jsonEncode(requests), isNot(contains(question.english.explanation)));
    expect(prompt.split('\n'), hasLength(4));
    expect(prompt, contains('(Wrong)'));
    expect(
      prompt,
      contains(
        catalog.scripture(question.scriptureId).titleFor(AppLanguage.english),
      ),
    );
  });

  testWidgets(
    'feedback and result references open in-app Reader and preserve quiz',
    (tester) async {
      final local = await tester.runAsync(LocalCatalog.load);
      final app = AppController(local!, auth: signedInTestAuth())
        ..enterPreview();
      app.uiLanguage = AppLanguage.english;
      app.readingLanguage = AppLanguage.nepali;
      app.go(Destination.dailyQuiz);
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();
      final question = app.dipti.quiz.questions.first;
      expect(find.text(question.english.question), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('quiz-option-1')));
      expect(find.text(question.english.explanation), findsOneWidget);
      expect(find.text(question.nepali.explanation), findsNothing);
      final source = find.byKey(ValueKey('quiz-reference-${question.id}'));
      await tester.ensureVisible(source);
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(source);
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      // Reader has ambient animations; wait for the route without settling them.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(app.route.destination, Destination.reader);
      expect(
        app.current.original,
        references.resolve(question, local).original,
      );
      app.back();
      await tester.pumpAndSettle();
      expect(app.dipti.quiz.answers, [1]);
      expect(find.text(question.english.question), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('quiz-next')));
      for (var i = 1; i < 3; i++) {
        await tapVisible(tester, find.byKey(const ValueKey('quiz-option-0')));
        await tapVisible(tester, find.byKey(const ValueKey('quiz-next')));
      }
      await tapVisible(tester, find.byKey(const PageStorageKey('quiz-review')));
      expect(find.textContaining(question.english.question), findsOneWidget);
      await tester.ensureVisible(source);
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(source);
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      // Reader has ambient animations; wait for the route without settling them.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(app.route.destination, Destination.reader);
      app.back();
      await tester.pumpAndSettle();
      expect(app.dipti.quiz.showingResult, isTrue);
      expect(app.dipti.quiz.score, 2);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );
}
