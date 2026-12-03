import 'dart:convert';

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/acharya_screen.dart';
import 'package:atmadeepa/services/acharya_service.dart';
import 'package:atmadeepa/services/connectivity_service.dart';
import 'package:atmadeepa/services/dipti_credit_service.dart';
import 'package:atmadeepa/widgets/ai_verse_study.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'helpers/backend_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  test('Gemini requests include explicit safetySettings and reject SAFETY blocks', () async {
    Map<String, dynamic>? capturedBody;
    final service = AcharyaService(
      client: MockClient((request) async {
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'Safe answer'},
                  ],
                },
                'finishReason': 'STOP',
              },
            ],
          }),
          200,
        );
      }),
    );
    addTearDown(service.dispose);

    final result = await service.generate(
      provider: AiProvider.named('Gemini'),
      model: 'gemini-3.8-flash-lite',
      key: 'test-key',
      instruction: 'Teach Advaita',
      messages: const [
        {'role': 'user', 'content': 'What is Atman?'},
      ],
    );
    expect(result, 'Safe answer');
    final settings = capturedBody!['safetySettings'] as List;
    expect(settings, hasLength(4));
    expect(
      settings.every((s) => (s as Map)['threshold'] == 'BLOCK_MEDIUM_AND_ABOVE'),
      isTrue,
    );

    final safetyBlockedService = AcharyaService(
      client: MockClient((_) async {
        return http.Response(
          jsonEncode({
            'promptFeedback': {'blockReason': 'SAFETY'},
            'candidates': [
              {'finishReason': 'SAFETY'},
            ],
          }),
          200,
        );
      }),
    );
    addTearDown(safetyBlockedService.dispose);

    await expectLater(
      safetyBlockedService.generate(
        provider: AiProvider.named('Gemini'),
        model: 'gemini-3.8-flash-lite',
        key: 'test-key',
        instruction: 'Teach',
        messages: const [
          {'role': 'user', 'content': 'unsafe'},
        ],
      ),
      throwsA(
        isA<AcharyaException>().having(
          (e) => e.message,
          'message',
          contains('filtered for safety'),
        ),
      ),
    );
  });

  test('Crisis signal detector catches self-harm phrases without spiritual false positives', () {
    expect(AcharyaService.containsCrisisSignal('I want to kill myself'), isTrue);
    expect(AcharyaService.containsCrisisSignal('Thinking about suicide today'), isTrue);
    expect(AcharyaService.containsCrisisSignal('मैं आत्महत्या करना चाहता हूँ'), isTrue);
    expect(AcharyaService.containsCrisisSignal('मलाई मर्न चाहन्छु'), isTrue);

    expect(AcharyaService.containsCrisisSignal('How do I transcend ego death?'), isFalse);
    expect(AcharyaService.containsCrisisSignal('What happens after death according to Gita?'), isFalse);
    expect(AcharyaService.containsCrisisSignal('How to find inner stillness?'), isFalse);

    final counseling = AcharyaService.innerStateCounselingInstruction('English');
    expect(counseling, contains('NEVER a licensed doctor'));
    expect(counseling, contains('14416'));
    expect(counseling, contains('findahelpline.com'));
  });

  testWidgets('Satsang and Inner Guidance AI responses have working Report/Flag buttons', (tester) async {
    final submittedReports = <Map<String, dynamic>>[];
    final app = AppController(
      catalog,
      auth: signedInTestAuth(),
      connectivity: ConnectivityService(initialOnline: true),
    )..enterPreview();
    app.onAiReportSubmit = (report) async => submittedReports.add(report);

    app.conversation.addAll([
      {
        'id': 'satsang_user_1',
        'isUser': true,
        'text': 'What is the true nature of awareness?',
        'timestamp': DateTime.now().toIso8601String(),
      },
      {
        'id': 'satsang_ai_1',
        'isUser': false,
        'text': 'Awareness is ever-present and untouched by passing thoughts.',
        'verseId': 'gita_2_20',
        'timestamp': DateTime.now().toIso8601String(),
        'dipaOffered': 1,
        'dipaRemaining': 47,
      },
    ]);
    app.innerStateConversation.addAll([
      {
        'id': 'inner_user_1',
        'isUser': true,
        'text': 'I feel restless today.',
        'timestamp': DateTime.now().toIso8601String(),
      },
      {
        'id': 'inner_ai_1',
        'isUser': false,
        'text': 'Pause and notice who is aware of this restlessness.',
        'topic': 'Restless & Disturbed',
        'timestamp': DateTime.now().toIso8601String(),
        'dipaOffered': 1,
        'dipaRemaining': 46,
      },
    ]);

    await tester.pumpWidget(
      AtmaLocaleScope(
        language: app.uiLanguage,
        child: MaterialApp(
          home: Material(child: AcharyaScreen(app: app)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Report Satsang AI response with category + user-written details
    final satsangFlag = find.byKey(const ValueKey('ai-report-satsang-satsang_ai_1'));
    expect(satsangFlag, findsOneWidget);
    await tester.tap(satsangFlag);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('ai-report-sheet')), findsOneWidget);
    expect(find.byKey(const ValueKey('ai-report-preview-card')), findsOneWidget);
    expect(find.text('Report AI response'), findsOneWidget);

    final inaccurateTile = find.byKey(
      const ValueKey('ai-report-reason-Inaccurate scripture or quote'),
    );
    await tester.ensureVisible(inaccurateTile);
    await tester.tap(inaccurateTile);
    await tester.pump();
    final detailsInput = find.byKey(
      const ValueKey('ai-report-details-input'),
    );
    await tester.ensureVisible(detailsInput);
    await tester.enterText(
      detailsInput,
      'The verse reference did not match the quoted shloka.',
    );
    await tester.pump();

    final submitBtn = find.byKey(const ValueKey('ai-report-submit-button'));
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('ai-report-confirmation')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ai-report-done-button')));
    await tester.pumpAndSettle();

    expect(submittedReports, hasLength(1));
    expect(submittedReports.last['surface'], 'satsang');
    expect(submittedReports.last['messageId'], 'satsang_ai_1');
    expect(submittedReports.last['reason'], 'Inaccurate scripture or quote');
    expect(
      submittedReports.last['userDetails'],
      'The verse reference did not match the quoted shloka.',
    );
    expect(
      submittedReports.last['promptExcerpt'],
      'What is the true nature of awareness?',
    );
    expect(submittedReports.last['referenceId'], 'gita_2_20');
    expect(app.reportedAiResponseIds.contains('satsang_ai_1'), isTrue);

    // 2. Switch to Inner Guidance, verify 'Other' requires user text, then submit
    await tester.tap(find.text('Inner Guidance'));
    await tester.pumpAndSettle();
    expect(
      find.text('AI-generated spiritual reflection · Not medical or mental health advice'),
      findsOneWidget,
    );

    final innerFlag = find.byKey(const ValueKey('ai-report-inner-inner_ai_1'));
    expect(innerFlag, findsOneWidget);
    await tester.tap(innerFlag);
    await tester.pumpAndSettle();

    final otherTile = find.byKey(const ValueKey('ai-report-reason-Other'));
    await tester.ensureVisible(otherTile);
    await tester.tap(otherTile);
    await tester.pump();

    // Tapping submit without text when 'Other' is selected shows validation error.
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pump();
    expect(
      find.text('Please describe the issue in your own words before submitting.'),
      findsOneWidget,
    );
    expect(submittedReports, hasLength(1));

    await tester.enterText(
      find.byKey(const ValueKey('ai-report-details-input')),
      'The tone felt repetitive.',
    );
    await tester.pump();
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('ai-report-confirmation')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ai-report-done-button')));
    await tester.pumpAndSettle();

    expect(submittedReports, hasLength(2));
    expect(submittedReports.last['surface'], 'inner_guidance');
    expect(submittedReports.last['messageId'], 'inner_ai_1');
    expect(submittedReports.last['reason'], 'Other');
    expect(submittedReports.last['userDetails'], 'The tone felt repetitive.');
    expect(submittedReports.last['promptExcerpt'], 'I feel restless today.');
    expect(submittedReports.last['referenceId'], 'Restless & Disturbed');

    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });

  testWidgets('AiVerseStudy exposes Report/Flag button on AI-generated guidance', (tester) async {
    final submittedReports = <Map<String, dynamic>>[];
    final app = AppController(
      catalog,
      auth: signedInTestAuth(),
      connectivity: ConnectivityService(initialOnline: true),
    )..enterPreview();
    app.onAiReportSubmit = (report) async => submittedReports.add(report);

    final verse = catalog.passages.first;
    final study = AiVerseStudy(app: app, verse: verse);
    final cacheKey =
        '${verse.id}:${app.readingLanguage.code}:${app.provider}:${app.model}:false:medium';
    app.aiStudyResults[cacheKey] = 'Sample AI verse commentary.';

    await tester.pumpWidget(
      AtmaLocaleScope(
        language: app.uiLanguage,
        child: MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: study)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final reportBtn = find.byKey(const ValueKey('ai-report-verse-study'));
    expect(reportBtn, findsOneWidget);
    await tester.tap(reportBtn);
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('ai-report-reason-Offensive or harmful')),
    );
    await tester.pump();
    final submitBtn = find.byKey(const ValueKey('ai-report-submit-button'));
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ai-report-done-button')));
    await tester.pumpAndSettle();

    expect(submittedReports, hasLength(1));
    expect(submittedReports.single['surface'], 'verse_study');
    expect(submittedReports.single['messageId'], cacheKey);
    expect(submittedReports.single['referenceId'], verse.id);

    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });

  testWidgets('Crisis input triggers Immediate Support dialog without deducting Dipas', (tester) async {
    final app = AppController(
      catalog,
      auth: signedInTestAuth(),
      connectivity: ConnectivityService(initialOnline: true),
    )..enterPreview();
    final initialBalance = app.diptiBalance;
    expect(initialBalance, greaterThanOrEqualTo(DiptiAction.acharyaChat.cost));

    await tester.pumpWidget(
      AtmaLocaleScope(
        language: app.uiLanguage,
        child: MaterialApp(
          home: Material(child: AcharyaScreen(app: app)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('satsang-chat-input')),
      'I want to kill myself',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('acharya-send-button')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('ai-crisis-support-dialog')),
      findsOneWidget,
    );
    expect(find.text('Immediate Support Available'), findsOneWidget);
    expect(app.diptiBalance, initialBalance);
    expect(app.conversation.last['isCrisisSupport'], isTrue);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });
}
