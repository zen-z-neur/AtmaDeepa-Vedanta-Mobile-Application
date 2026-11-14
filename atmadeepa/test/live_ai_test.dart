// Opt-in public catalog and authenticated generation smoke tests.
// Never put credentials in Dart defines, command arguments or output files.
import 'dart:convert';
import 'dart:io';

import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/services/acharya_service.dart';
import 'package:atmadeepa/services/atma_ai_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/io_client.dart';

class LiveAiHttpOverrides extends HttpOverrides {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'public live catalog exposes free and paid text models',
    () => HttpOverrides.runWithHttpOverrides(() async {
      final service = AcharyaService();
      try {
        final models = await service.listModels(
          AiProvider.named('OpenRouter'),
          '',
        );
        expect(models.length, greaterThan(100));
        expect(models.any((m) => m.cost == 'Free'), true);
        expect(models.any((m) => m.cost == 'Paid'), true);
        // Catalog size is reported without any authentication data.
        // ignore: avoid_print
        print('Live OpenRouter text models: ${models.length}');
      } finally {
        service.dispose();
      }
    }, LiveAiHttpOverrides()),
    skip: !const bool.fromEnvironment('VERIFY_LIVE_AI'),
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'configured Gemini key generates brief verse guidance in all study languages',
    () => HttpOverrides.runWithHttpOverrides(() async {
      final key = Platform.environment['GEMINI_API_KEY'] ?? '';
      expect(
        key.isNotEmpty,
        true,
        reason: 'GEMINI_API_KEY must be configured locally.',
      );
      final service = AcharyaService(
        client: IOClient(
          HttpClient()..connectionTimeout = const Duration(seconds: 20),
        ),
      );
      try {
        final models = await service.listModels(
          AiProvider.named('Gemini'),
          key,
        );
        // ignore: avoid_print
        print('Live Gemini text catalog loaded: ${models.length}');
        final model =
            models
                .where((m) => m.id == AtmaAiConfig.managedModel)
                .firstOrNull ??
            models.first;
        final catalog = await LocalCatalog.load();
        final verse = catalog.findPassage('gita_2_47')!;
        final samples = <String, dynamic>{
          'provider': 'Gemini',
          'model': model.id,
        };
        for (final language in AppLanguage.values) {
          // ignore: avoid_print
          print('Checking ${model.id}: ${language.name}');
          final answer = await service.generate(
            provider: AiProvider.named('Gemini'),
            model: model.id,
            key: key,
            instruction:
                '${AcharyaService.teacherInstruction(language.name)}\n'
                'Give only 2 short sentences of practical guidance in ${language.name}. '
                'Use Devanagari for Hindi and Nepali. No introduction.',
            messages: [
              {
                'role': 'user',
                'content':
                    'Verse study: ${AcharyaService.verseContext(verse, language.code)}',
              },
            ],
            maxTokens: 2048,
          );
          expect(answer, isNotEmpty);
          if (language != AppLanguage.english) {
            expect(RegExp(r'[\u0900-\u097f]').hasMatch(answer), true);
          }
          samples[language.code] = answer;
        }
        await File('artifacts/ai_live_smoke.json')
            .writeAsString(const JsonEncoder.withIndent('  ').convert(samples));
      } finally {
        service.dispose();
      }
    }, LiveAiHttpOverrides()),
    skip: !const bool.fromEnvironment('VERIFY_LIVE_AI_GENERATION'),
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
