import 'dart:async';
import 'dart:convert';

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/services/acharya_service.dart';
import 'package:atmadeepa/services/gemini_key_pool.dart';
import 'package:atmadeepa/screens/acharya_screen.dart';
import 'package:atmadeepa/widgets/ai_request_feedback.dart';
import 'package:atmadeepa/widgets/ai_verse_study.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class MemoryKeys implements AiKeyStore {
  final values = <String, String>{};
  bool fail = false;
  @override
  Future<String?> read(String provider) async => values[provider];
  @override
  Future<void> write(String provider, String key) async {
    if (fail) throw StateError('unavailable');
    values[provider] = key;
  }
}

http.Response jsonResponse(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;
  setUpAll(() async => catalog = await LocalCatalog.load());

  final cases = <String, (String, Json)>{
    'Gemini': (
      '/v1beta/models/test:generateContent',
      {
        'candidates': [
          {
            'content': {
              'parts': [
                {'thought': true, 'text': 'private reasoning'},
                {'text': 'Clear answer'},
              ],
            },
            'finishReason': 'STOP',
          },
        ],
      },
    ),
    'Anthropic': (
      '/v1/messages',
      {
        'content': [
          {'type': 'thinking', 'thinking': 'private reasoning'},
          {'type': 'text', 'text': 'Clear answer'},
        ],
        'stop_reason': 'end_turn',
      },
    ),
    'OpenAI': (
      '/v1/responses',
      {
        'status': 'completed',
        'output': [
          {'type': 'reasoning', 'summary': []},
          {
            'type': 'message',
            'content': [
              {'type': 'output_text', 'text': 'Clear answer'},
            ],
          },
        ],
      },
    ),
    'Groq': (
      '/openai/v1/chat/completions',
      {
        'choices': [
          {
            'message': {'content': 'Clear answer'},
            'finish_reason': 'stop',
          },
        ],
      },
    ),
  };
  for (final entry in cases.entries) {
    test(
      '${entry.key}: correct endpoint, headers, prompt, history, visible text',
      () async {
        final service = AcharyaService(
          client: MockClient((request) async {
            expect(request.url.path, entry.value.$1);
            expect(request.url.query, isNot(contains('secret')));
            final payload = jsonDecode(request.body) as Json;
            final encoded = jsonEncode(payload);
            expect(encoded, contains('Nepali'));
            expect(encoded, contains('earlier answer'));
            expect(encoded, contains('follow-up'));
            expect(encoded, isNot(contains('secret')));
            if (entry.key == 'Gemini') {
              expect(request.headers['x-goog-api-key'], 'secret');
              expect(payload['contents'][1]['role'], 'model');
            } else if (entry.key == 'Anthropic') {
              expect(request.headers['x-api-key'], 'secret');
              expect(request.headers['anthropic-version'], '2023-06-01');
            } else {
              expect(request.headers['Authorization'], 'Bearer secret');
            }
            if (entry.key == 'OpenAI') expect(payload['store'], false);
            return jsonResponse(entry.value.$2);
          }),
        );
        addTearDown(service.dispose);
        expect(
          await service.generate(
            provider: AiProvider.named(entry.key),
            model: 'test',
            key: 'secret',
            instruction: AcharyaService.teacherInstruction('Nepali'),
            messages: [
              {'role': 'user', 'content': 'first question'},
              {'role': 'assistant', 'content': 'earlier answer'},
              {'role': 'user', 'content': 'follow-up'},
            ],
          ),
          'Clear answer',
        );
      },
    );
  }

  for (final code in [400, 401, 402, 403, 404, 410, 429, 500, 504]) {
    test('HTTP $code: actionable error without raw provider data', () async {
      final service = AcharyaService(
        client: MockClient(
          (_) async =>
              jsonResponse({'error': 'secret-key and private verse'}, code),
        ),
      );
      addTearDown(service.dispose);
      await expectLater(
        service.generate(
          provider: AiProvider.named('Groq'),
          model: 'test',
          key: 'secret-key',
          instruction: 'teacher',
          messages: [
            {'role': 'user', 'content': 'hello'},
          ],
        ),
        throwsA(
          isA<AcharyaException>().having(
            (e) => e.message,
            'sanitized',
            isNot(contains('secret-key')),
          ),
        ),
      );
    });
  }

  test(
    'network and malformed/empty/truncated responses never appear as answers',
    () async {
      for (final response in [
        http.Response('not json', 200),
        jsonResponse('wrong shape'),
        jsonResponse({'choices': []}),
        jsonResponse({
          'choices': [
            {
              'message': {'content': 'unfinished'},
              'finish_reason': 'length',
            },
          ],
        }),
      ]) {
        final service = AcharyaService(
          client: MockClient((_) async => response),
        );
        await expectLater(
          service.generate(
            provider: AiProvider.named('Groq'),
            model: 'test',
            key: 'key',
            instruction: '',
            messages: [],
          ),
          throwsA(isA<AcharyaException>()),
        );
        service.dispose();
      }
      final service = AcharyaService(
        client: MockClient((_) => throw http.ClientException('offline')),
      );
      await expectLater(
        service.generate(
          provider: AiProvider.named('Groq'),
          model: 'test',
          key: 'key',
          instruction: '',
          messages: [],
        ),
        throwsA(isA<AcharyaException>()),
      );
      service.dispose();
    },
  );

  test('network failures are classified for the recovery UI', () async {
    final offlineService = AcharyaService(
      client: MockClient((_) => throw http.ClientException('offline')),
    );
    final request = offlineService.generate(
      provider: AiProvider.named('Groq'),
      model: 'test',
      key: 'key',
      instruction: '',
      messages: const [],
    );
    await expectLater(
      request,
      throwsA(
        isA<AcharyaException>().having(
          (e) => e.kind,
          'kind',
          AcharyaFailureKind.offline,
        ),
      ),
    );
    offlineService.dispose();

    final timeoutService = AcharyaService(
      client: MockClient((_) async => jsonResponse({}, 504)),
    );
    await expectLater(
      timeoutService.generate(
        provider: AiProvider.named('Groq'),
        model: 'test',
        key: 'key',
        instruction: '',
        messages: const [],
      ),
      throwsA(
        isA<AcharyaException>().having(
          (e) => e.kind,
          'kind',
          AcharyaFailureKind.timeout,
        ),
      ),
    );
    timeoutService.dispose();
  });

  test(
    'catalog paginates Gemini, filters deprecated and nontext models',
    () async {
      var calls = 0;
      final service = AcharyaService(
        client: MockClient((request) async {
          calls++;
          expect(request.headers['x-goog-api-key'], 'key');
          if (calls == 1) {
            return jsonResponse({
              'models': [
                {
                  'name': 'models/gemini-3.8-flash',
                  'supportedGenerationMethods': ['generateContent'],
                },
                {
                  'name': 'models/gemini-2.0-flash',
                  'supportedGenerationMethods': ['generateContent'],
                },
                {
                  'name': 'models/gemini-embedding-2',
                  'supportedGenerationMethods': ['embedContent'],
                },
              ],
              'nextPageToken': 'next',
            });
          }
          expect(request.url.queryParameters['pageToken'], 'next');
          return jsonResponse({
            'models': [
              {
                'name': 'models/gemini-3.5-flash-lite',
                'outputTokenLimit': 4096,
                'supportedGenerationMethods': ['generateContent'],
              },
              {
                'name': 'models/gemini-3.8-flash-tts',
                'supportedGenerationMethods': ['generateContent'],
              },
            ],
          });
        }),
      );
      addTearDown(service.dispose);
      final models = await service.listModels(
        AiProvider.named('Gemini'),
        'key',
      );
      expect(calls, 2);
      expect(models.map((m) => m.id), [
        'gemini-3.5-flash-lite',
        'gemini-3.8-flash',
      ]);
      expect(models.first.maxOutputTokens, 4096);
    },
  );

  test('OpenRouter includes free/paid models and excludes retired cross-provider IDs', () async {
    final service = AcharyaService(
      client: MockClient((request) async {
        expect(request.headers.containsKey('Authorization'), false);
        return jsonResponse({
          'data': [
            {
              'id': 'example/instruct',
              'name': 'Free chat',
              'pricing': {'prompt': '0', 'completion': '0'},
            },
            {
              'id': 'example/paid',
              'pricing': {'prompt': '0.01', 'completion': '0.02'},
            },
            {'id': 'google/gemini-2.0-flash'},
            {'id': 'anthropic/claude-sonnet-4-5'},
            {'id': 'old', 'deprecated': true},
            {'id': 'expired', 'expiration_date': '2020-01-01'},
            {
              'id': 'images-only',
              'architecture': {
                'output_modalities': ['image'],
              },
            },
          ],
        });
      }),
    );
    addTearDown(service.dispose);
    final list = await service.listModels(AiProvider.named('OpenRouter'), '');
    expect(list.map((m) => m.id), ['example/instruct', 'example/paid']);
    expect(list.map((m) => m.cost), ['Free', 'Paid']);
  });

  test('secure provider keys survive restore, stay isolated, and never enter preferences', () async {
    final store = MemoryKeys();
    Json? prefs;
    final app = AppController(
      catalog,
      aiKeyStore: store,
      writePreferences: (value) async => prefs = value,
    );
    await app.saveAiConfiguration('Groq', 'test', 'groq-secret');
    await app.saveAiConfiguration(
      'Gemini',
      'gemini-3.8-flash',
      'gemini-secret',
    );
    await app.flushPreferences();
    expect(jsonEncode(prefs), isNot(contains('secret')));
    expect(await app.aiKeyFor('Groq'), 'groq-secret');
    final restored = AppController(
      catalog,
      preferences: prefs,
      aiKeyStore: store,
    );
    await restored.restoreAiKey();
    expect(restored.apiKeyDraft, 'gemini-secret');
    expect(restored.aiReady, true);
    store.fail = true;
    await expectLater(
      restored.saveAiConfiguration('OpenAI', 'test', 'wrong'),
      throwsA(isA<AcharyaException>()),
    );
    expect(restored.provider, 'Gemini');
    app.dispose();
    restored.dispose();
  });

  test('chat sends full history, accepts broad questions, preserves failed question for retry', () async {
    final requests = <Json>[];
    var fail = false;
    final service = AcharyaService(
      client: MockClient((request) async {
        requests.add(jsonDecode(request.body) as Json);
        return fail ? jsonResponse({}, 429) : jsonResponse(cases['Groq']!.$2);
      }),
    );
    final app = AppController(
      catalog,
      acharya: service,
      aiKeyStore: MemoryKeys(),
    );
    addTearDown(app.dispose);
    await app.saveAiConfiguration('Groq', 'test', 'key');
    app.uiLanguage = AppLanguage.english;
    app.readingLanguage = AppLanguage.nepali;
    final verse = catalog.passages.first;
    expect(
      await app.sendInquiry(
        'How can I approach conflict at work?',
        verse: verse,
      ),
      true,
    );
    expect(requests.last['messages'][0]['content'], contains('nepali'));
    expect(
      requests.last['messages'][0]['content'],
      contains(jsonEncode(verse.original)),
    );
    expect(await app.sendInquiry('What about science?', verse: verse), true);
    expect((requests.last['messages'] as List).length, 4); // system + 3 turns
    fail = true;
    expect(
      await app.sendInquiry('Help me understand doubt', verse: verse),
      false,
    );
    expect(app.conversation.length, 4);
    expect(app.aiChatError, contains('quota'));
    expect(app.aiSending, false);
  });

  test(
    'Satsang rejects invented citations and uses canonical verse content',
    () {
      final verse = catalog.passages.first;
      final result = SatsangStructuredResponse.parse(
        jsonEncode({
          'discourse': 'A teaching',
          'referencedVerses': [
            {'verseId': 'invented-verse', 'sanskrit': 'invented'},
            {
              'verseId': verse.id,
              'scriptureId': verse.scriptureId,
              'sanskrit': 'invented quote',
              'reference': 'wrong reference',
            },
          ],
        }),
        catalog,
        'en',
        allowedVerseIds: {verse.id},
      );
      expect(result.referencedVerses.length, 1);
      expect(result.referencedVerses.single.sanskrit, verse.original);
      expect(result.referencedVerses.single.reference, verse.reference);
      final clarification = SatsangStructuredResponse.parse(
        '{"discourse":"Could you clarify?","referencedVerses":[]}',
        catalog,
        'en',
      );
      expect(clarification.referencedVerses, isEmpty);
    },
  );

  test('Satsang parses JSON with unescaped newlines in strings and resolves hyphenated catalog IDs', () {
    final kenaVerse = catalog.passages.firstWhere(
      (p) => p.scriptureId == 'kena',
    );
    final hyphenatedId = kenaVerse.id.replaceAll('_', '-');
    final rawWithLiteralNewlines =
        '''
{
  "satsangOpening": "ॐ सह नाववतु।",
  "discourse": "केनोपनिषद्ले स्पष्ट रूपमा बताउँछ।

आत्म-चैतन्य नै वास्तविक द्रष्टा हो।",
  "drishtanta": "जसरी पर्दा स्थिर रहन्छ।",
  "referencedVerses": [
    {
      "verseId": "$hyphenatedId",
      "scriptureId": "kena-upanishad",
      "scriptureName": "केनोपनिषद्",
      "chapter": 1,
      "verse": 1,
      "reference": "केनोपनिषद् १.१",
      "sanskrit": "श्रोत्रस्य श्रोत्रं
मनसो मनो यद्",
      "meaning": "अर्थ",
      "relevance": "सार"
    }
  ],
  "sadhanaPointer": "साक्षी भावमा स्थिर रहनुहोस्।"
}
''';
    final parsed = SatsangStructuredResponse.parse(
      rawWithLiteralNewlines,
      catalog,
      'ne',
      allowedVerseIds: {kenaVerse.id},
    );
    expect(parsed.satsangOpening, 'ॐ सह नाववतु।');
    expect(parsed.discourse, isNot(contains('"satsangOpening"')));
    expect(parsed.drishtanta, 'जसरी पर्दा स्थिर रहन्छ।');
    expect(parsed.sadhanaPointer, 'साक्षी भावमा स्थिर रहनुहोस्।');
    expect(parsed.referencedVerses.length, 1);
    expect(parsed.referencedVerses.single.verseId, kenaVerse.id);
    expect(parsed.referencedVerses.single.sanskrit, kenaVerse.original);
  });

  Widget host(
    AppController app, {
    Passage? verse,
    bool contemplation = false,
  }) => MaterialApp(
    home: AtmaLocaleScope(
      language: app.uiLanguage,
      child: Scaffold(
        body: SingleChildScrollView(
          child: AiVerseStudy(
            key: ValueKey('${verse?.id}:${app.readingLanguage}'),
            app: app,
            verse: verse ?? catalog.passages.first,
            contemplation: contemplation,
          ),
        ),
      ),
    ),
  );

  testWidgets(
    'unconfigured commentary is disabled and tapping explains setup',
    (tester) async {
      final app = AppController(catalog);
      addTearDown(app.dispose);
      await tester.pumpWidget(host(app));
      final button = find.widgetWithText(
        OutlinedButton,
        'More commentary from Acharya AI',
      );
      expect(tester.widget<OutlinedButton>(button).onPressed, isNull);
      await tester.tapAt(tester.getCenter(button));
      await tester.pumpAndSettle();
      expect(find.text('Set up AI in Settings first.'), findsWidgets);
    },
  );

  testWidgets(
    'all lengths use verse-page language independently of UI and show generated answer',
    (tester) async {
      Json? request;
      final app = AppController(
        catalog,
        aiKeyStore: MemoryKeys(),
        acharya: AcharyaService(
          client: MockClient((r) async {
            request = jsonDecode(r.body) as Json;
            return jsonResponse({
              'choices': [
                {
                  'message': {'content': 'आत्मविचारको अभ्यास गर्नुहोस्।'},
                  'finish_reason': 'stop',
                },
              ],
            });
          }),
        ),
      );
      addTearDown(app.dispose);
      await app.saveAiConfiguration('Groq', 'test', 'key');
      app.uiLanguage = AppLanguage.english;
      for (final language in AppLanguage.values) {
        app.readingLanguage = language;
        await tester.pumpWidget(host(app));
        for (final length in CommentaryLength.values) {
          await tester.tap(find.text(length.label));
          await tester.pump();
          await tester.tap(find.text('More commentary from Acharya AI'));
          await tester.pumpAndSettle();
          expect(request!['messages'][0]['content'], contains(language.name));
          expect(request!['messages'][0]['content'], contains(length.target));
          if (length == CommentaryLength.short) {
            expect(
              request!['messages'][0]['content'],
              contains('ONE single concise paragraph'),
            );
          } else if (length == CommentaryLength.medium) {
            expect(
              request!['messages'][0]['content'],
              contains('2 clear, balanced paragraphs'),
            );
          } else if (length == CommentaryLength.long) {
            expect(
              request!['messages'][0]['content'],
              contains('3 to 4 focused paragraphs'),
            );
          }
          expect(find.text('आत्मविचारको अभ्यास गर्नुहोस्।'), findsOneWidget);
          expect(find.text('AI-generated guidance'), findsOneWidget);
        }
      }
    },
  );

  testWidgets(
    'Nididhyasana requests concrete practices in the selected verse language',
    (tester) async {
      Json? request;
      final app = AppController(
        catalog,
        aiKeyStore: MemoryKeys(),
        acharya: AcharyaService(
          client: MockClient((r) async {
            request = jsonDecode(r.body) as Json;
            return jsonResponse(cases['Groq']!.$2);
          }),
        ),
      );
      addTearDown(app.dispose);
      await app.saveAiConfiguration('Groq', 'test', 'key');
      app.readingLanguage = AppLanguage.hindi;
      await tester.pumpWidget(host(app, contemplation: true));
      await tester.tap(find.text('Bring this verse into daily life'));
      await tester.pumpAndSettle();
      final instruction = request!['messages'][0]['content'] as String;
      expect(instruction, contains('hindi'));
      expect(instruction, contains('Do NOT explain the verse'));
      expect(instruction, contains('**1. Anchor**'));
      expect(instruction, contains('**2. Practice**'));
      expect(instruction, contains('**3. Abidance**'));
      expect(instruction, contains('90–120 words'));
      expect(find.text('Clear answer'), findsOneWidget);
    },
  );

  testWidgets('a late response never lands on another verse', (tester) async {
    final response = Completer<http.Response>();
    final app = AppController(
      catalog,
      aiKeyStore: MemoryKeys(),
      acharya: AcharyaService(client: MockClient((_) => response.future)),
    );
    addTearDown(app.dispose);
    await app.saveAiConfiguration('Groq', 'test', 'key');
    await tester.pumpWidget(host(app, verse: catalog.passages.first));
    await tester.tap(find.text('More commentary from Acharya AI'));
    await tester.pump();
    await tester.pumpWidget(host(app, verse: catalog.passages[1]));
    response.complete(jsonResponse(cases['Groq']!.$2));
    await tester.pumpAndSettle();
    expect(find.text('Clear answer'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Acharya greeting welcomes the seeker with Namaskaram', (
    tester,
  ) async {
    final app = AppController(catalog);
    addTearDown(app.dispose);

    Widget buildAcharya() => MaterialApp(
      home: AtmaLocaleScope(
        language: app.uiLanguage,
        child: AcharyaScreen(app: app),
      ),
    );

    // 1. English
    app.uiLanguage = AppLanguage.english;
    await tester.pumpWidget(buildAcharya());
    await tester.pumpAndSettle();
    expect(find.text('Namaskaram Sadhak!'), findsOneWidget);
    expect(find.text('प्रणाम साधक!'), findsNothing);
    expect(find.text('Your question for Acharya…'), findsOneWidget);
    expect(find.text('Set up AI · explore FAQs meanwhile'), findsOneWidget);

    // 2. Hindi
    app.uiLanguage = AppLanguage.hindi;
    await tester.pumpWidget(buildAcharya());
    await tester.pumpAndSettle();
    expect(find.text('नमस्कारम् साधक!'), findsOneWidget);
    expect(find.text('Namaskaram Sadhak!'), findsNothing);
    expect(find.text('आचार्य से अपना प्रश्न…'), findsOneWidget);

    // 3. Nepali
    app.uiLanguage = AppLanguage.nepali;
    await tester.pumpWidget(buildAcharya());
    await tester.pumpAndSettle();
    expect(find.text('नमस्कारम् साधक!'), findsOneWidget);
    expect(find.text('Namaskaram Sadhak!'), findsNothing);
    expect(find.text('आचार्यलाई तपाईंको प्रश्न…'), findsOneWidget);
  });

  test(
    'openSettings navigates to settings destination with target section id',
    () {
      final app = AppController(catalog);
      addTearDown(app.dispose);
      app.openSettings(section: 'ai');
      expect(app.route.destination, Destination.settings);
      expect(app.route.id, 'ai');

      app.openSettings(section: 'audio');
      expect(app.route.destination, Destination.settings);
      expect(app.route.id, 'audio');

      app.openSettings(section: 'study_language');
      expect(app.route.destination, Destination.settings);
      expect(app.route.id, 'study_language');
    },
  );

  group('AcharyaService.testConnection', () {
    test(
      'verifies Gemini credentials with a real lightweight completion',
      () async {
        http.Request? captured;
        final acharya = AcharyaService(
          client: MockClient((request) async {
            captured = request;
            return http.Response(
              jsonEncode({
                'candidates': [
                  {
                    'content': {
                      'parts': [
                        {'text': 'OK'},
                      ],
                    },
                    'finishReason': 'STOP',
                  },
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        );

        await acharya.testConnection(
          provider: AiProvider.named('Gemini'),
          model: 'gemini-3.6-flash',
          key: 'valid-test-key',
        );

        expect(captured, isNotNull);
        expect(captured!.method, 'POST');
        expect(
          captured!.url.path,
          contains('/models/gemini-3.6-flash:generateContent'),
        );
        expect(captured!.headers['x-goog-api-key'], 'valid-test-key');
      },
    );

    test(
      'instantly maps 400 API_KEY_INVALID to clear invalid key message',
      () async {
        final acharya = AcharyaService(
          client: MockClient((_) async {
            return http.Response(
              jsonEncode({
                'error': {
                  'code': 400,
                  'message': 'API key not valid. Please pass a valid API key.',
                  'status': 'INVALID_ARGUMENT',
                },
              }),
              400,
              headers: {'content-type': 'application/json'},
            );
          }),
        );

        expect(
          () => acharya.testConnection(
            provider: AiProvider.named('Gemini'),
            model: 'gemini-3.6-flash',
            key: 'bad-key',
          ),
          throwsA(
            isA<AcharyaException>().having(
              (e) => e.message,
              'message',
              contains('The API key is invalid'),
            ),
          ),
        );
      },
    );

    test(
      'verifies OpenRouter and Groq with real lightweight completions',
      () async {
        http.Request? capturedOpenRouter;
        final acharyaOpenRouter = AcharyaService(
          client: MockClient((request) async {
            capturedOpenRouter = request;
            return http.Response(
              jsonEncode({
                'choices': [
                  {
                    'message': {'content': 'OK'},
                    'finish_reason': 'stop',
                  },
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        );

        await acharyaOpenRouter.testConnection(
          provider: AiProvider.named('OpenRouter'),
          model: 'google/gemini-2.5-flash:free',
          key: 'openrouter-key',
        );

        expect(capturedOpenRouter!.method, 'POST');
        expect(capturedOpenRouter!.url.path, contains('/chat/completions'));
        expect(
          capturedOpenRouter!.headers['authorization'],
          'Bearer openrouter-key',
        );

        http.Request? capturedGroq;
        final acharyaGroq = AcharyaService(
          client: MockClient((request) async {
            capturedGroq = request;
            return http.Response(
              jsonEncode({
                'choices': [
                  {
                    'message': {'content': 'OK'},
                    'finish_reason': 'stop',
                  },
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        );

        await acharyaGroq.testConnection(
          provider: AiProvider.named('Groq'),
          model: 'llama-3.3-70b-versatile',
          key: 'groq-key',
        );

        expect(capturedGroq!.method, 'POST');
        expect(capturedGroq!.url.path, contains('/chat/completions'));
      },
    );
  });

  group('Gemini retry & fallback priority', () {
    test('uses 20s initial timeout and 21s retry timeout', () {
      expect(AcharyaService.responseTimeout, const Duration(seconds: 20));
      expect(AcharyaService.retryResponseTimeout, const Duration(seconds: 21));
    });

    test('retries 3 times with priority fallback models when primary model times out', () async {
      final requestedModels = <String>[];
      final retryEvents = <(int, int)>[];

      final service = AcharyaService(
        client: MockClient((request) async {
          final match = RegExp(r'/models/([^:]+):generateContent')
              .firstMatch(request.url.path);
          final modelId = Uri.decodeComponent(match?.group(1) ?? '');
          requestedModels.add(modelId);

          if (requestedModels.length < 4) {
            return jsonResponse({'error': 'timeout'}, 504);
          }
          return jsonResponse({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'Recovered answer'},
                  ],
                },
                'finishReason': 'STOP',
              },
            ],
          });
        }),
      );
      addTearDown(service.dispose);

      final answer = await service.generate(
        provider: AiProvider.named('Gemini'),
        model: 'gemini-3.6-flash',
        key: 'test-key',
        instruction: 'teacher',
        messages: const [
          {'role': 'user', 'content': 'hello'},
        ],
        onRetry: (attempt, maxRetries) {
          retryEvents.add((attempt, maxRetries));
        },
      );

      expect(answer, 'Recovered answer');
      expect(requestedModels, [
        'gemini-3.6-flash',
        'gemini-3.8-flash',
        'gemini-3.5-flash-lite',
        'gemini-3-flash-preview',
      ]);
      expect(retryEvents, [(1, 3), (2, 3), (3, 3)]);
    });

    test('503 high demand skips hammering key pool and advances straight to fallback models', () async {
      GeminiKeyPool.instance.setKeys(['pool_k1', 'pool_k2', 'pool_k3']);
      addTearDown(() => GeminiKeyPool.instance.setKeys(const []));

      final requestedModels = <String>[];
      final retryEvents = <(int, int)>[];
      final service = AcharyaService(
        client: MockClient((request) async {
          final match = RegExp(r'/models/([^:]+):generateContent')
              .firstMatch(request.url.path);
          final modelId = Uri.decodeComponent(match?.group(1) ?? '');
          requestedModels.add(modelId);
          if (modelId == 'gemini-3.6-flash' || modelId == 'gemini-3.8-flash') {
            return jsonResponse({'error': 'high demand'}, 503);
          }
          return jsonResponse({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'Fallback ok'},
                  ],
                },
                'finishReason': 'STOP',
              },
            ],
          });
        }),
      );
      addTearDown(service.dispose);

      final answer = await service.generate(
        provider: AiProvider.named('Gemini'),
        model: 'gemini-3.6-flash',
        key: 'pool_k1',
        instruction: 'teacher',
        messages: const [
          {'role': 'user', 'content': 'hello'},
        ],
        onRetry: (attempt, maxRetries) {
          retryEvents.add((attempt, maxRetries));
        },
      );

      expect(answer, 'Fallback ok');
      expect(requestedModels, [
        'gemini-3.6-flash',
        'gemini-3.8-flash',
        'gemini-3.5-flash-lite',
      ]);
      expect(retryEvents, isEmpty);
      expect(GeminiKeyPool.instance.isInCooldown('pool_k1'), isFalse);
      expect(GeminiKeyPool.instance.isInCooldown('pool_k2'), isFalse);
    });

    test('throws after 3 failed retries (4 total attempts)', () async {
      final requestedModels = <String>[];
      final retryEvents = <(int, int)>[];

      final service = AcharyaService(
        client: MockClient((request) async {
          final match = RegExp(r'/models/([^:]+):generateContent')
              .firstMatch(request.url.path);
          requestedModels.add(Uri.decodeComponent(match?.group(1) ?? ''));
          return jsonResponse({'error': 'timeout'}, 504);
        }),
      );
      addTearDown(service.dispose);

      await expectLater(
        service.generate(
          provider: AiProvider.named('Gemini'),
          model: 'gemini-3.6-flash',
          key: 'test-key',
          instruction: 'teacher',
          messages: const [
            {'role': 'user', 'content': 'hello'},
          ],
          onRetry: (attempt, maxRetries) {
            retryEvents.add((attempt, maxRetries));
          },
        ),
        throwsA(
          isA<AcharyaException>().having(
            (e) => e.kind,
            'kind',
            AcharyaFailureKind.timeout,
          ),
        ),
      );

      expect(requestedModels, [
        'gemini-3.6-flash',
        'gemini-3.8-flash',
        'gemini-3.5-flash-lite',
        'gemini-3-flash-preview',
      ]);
      expect(retryEvents, [(1, 3), (2, 3), (3, 3)]);
    });

    testWidgets(
      'AcharyaContemplationCard keeps main status and total seconds above while showing Retrying X/3 and retry seconds below',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 400,
                child: AcharyaContemplationCard(
                  mode: AcharyaContemplationMode.satsang,
                  language: AppLanguage.english,
                  margin: EdgeInsets.zero,
                ),
              ),
            ),
          ),
        );

        expect(find.text('Acharya-AI is responding…'), findsOneWidget);
        final statusText = tester.widget<Text>(
          find.byKey(const ValueKey('status_english')),
        );
        expect(statusText.style?.fontStyle, FontStyle.italic);
        expect(statusText.style?.color?.a ?? 1.0, lessThan(0.8));
        expect(
          find.byKey(const ValueKey('acharya-total-elapsed')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('acharya-retry-elapsed')),
          findsNothing,
        );
        expect(
          tester
              .getSize(find.byKey(const ValueKey('acharya-contemplation-card')))
              .width,
          400,
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 400,
                child: AcharyaContemplationCard(
                  mode: AcharyaContemplationMode.satsang,
                  language: AppLanguage.english,
                  retryAttempt: 2,
                  maxRetries: 3,
                  margin: EdgeInsets.zero,
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('Acharya-AI is responding…'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('acharya-total-elapsed')),
          findsOneWidget,
        );
        expect(find.text('Retrying 2/3'), findsOneWidget);
        final retryText = tester.widget<Text>(
          find.byKey(const ValueKey('retry_2_3')),
        );
        expect(retryText.style?.fontStyle, FontStyle.italic);
        expect(retryText.style?.color?.a ?? 1.0, lessThan(0.9));
        expect(
          find.byKey(const ValueKey('acharya-retry-elapsed')),
          findsOneWidget,
        );
      },
    );
  });
}
