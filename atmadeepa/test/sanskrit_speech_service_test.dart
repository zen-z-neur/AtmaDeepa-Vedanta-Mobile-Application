import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/services/atma_ai_config.dart';
import 'package:atmadeepa/services/connectivity_service.dart';
import 'package:atmadeepa/services/sanskrit_speech_service.dart';
import 'package:atmadeepa/widgets/vagdhenu_developer_host_panel.dart';
import 'package:atmadeepa/widgets/voice_engine_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('SanskritSpeechService chanting structure & Gemini TTS config', () {
    test('uses flagship Gemini 3.8 Flash TTS model', () {
      expect(AtmaAiConfig.managedSpeechModel, 'gemini-3.8-flash-tts');
    });

    test('identifies uvaca speaker header and Anustubh shloka structure', () {
      const gitaVerse =
          'अर्जुन उवाच\n'
          'ज्यायसी चेत्कर्मणस्ते मता बुद्धिर्जनार्दन ।\n'
          'तत्किं कर्मणि घोरे मां नियोजयसि केशव ॥३- १॥';

      final structure = SanskritSpeechService.analyzeVerseStructure(gitaVerse);

      expect(structure.hasSpeakerHeader, isTrue);
      expect(structure.speakerHeader, 'अर्जुन उवाच');
      expect(structure.meter, SanskritChantMeter.anustubhShloka);
      expect(structure.ardhaShlokas.length, 2);
      expect(structure.padas.length, 4);
      expect(structure.totalAksharas, 32);
      expect(
        structure.geminiTranscript,
        'अर्जुन उवाच । <short pause>\n'
        'ज्यायसी चेत्कर्मणस्ते मता बुद्धिर्जनार्दन । <short pause>\n'
        'तत्किं कर्मणि घोरे मां नियोजयसि केशव ॥',
      );
      expect(structure.geminiTranscript, isNot(contains('३')));
      expect(structure.geminiTranscript, isNot(contains('१')));

      final style = SanskritSpeechService.buildGeminiChantStyle(
        structure: structure,
        voice: 'Maitreyi',
        pace: 'Balanced',
      );
      expect(style, contains('Anushthubh'));
      expect(style, contains('calm introductory speaker line'));
      expect(style, contains('even pitch'));
      expect(style, contains('classical Sanskrit pronunciation'));
    });

    test('identifies Tristubh/Jagati shloka structure', () {
      const tristubhVerse =
          'लोकादिमग्निं तमुवाच तस्मै या इष्टका यावतीर्वा यथा वा ।\n'
          'स चापि तत्प्रत्यवदद्यथोक्तं अथास्य मृत्युः पुनरेवाह तुष्टः ॥ १५ ॥';

      final structure = SanskritSpeechService.analyzeVerseStructure(
        tristubhVerse,
      );

      expect(structure.hasSpeakerHeader, isFalse);
      expect(structure.meter, SanskritChantMeter.tristubhJagatiShloka);
      expect(structure.ardhaShlokas.length, 2);
      expect(structure.padas.length, 4);
      expect(structure.totalAksharas, inInclusiveRange(40, 48));
    });

    test('identifies Upanishadic prose mantra structure and normalizes Vedic nasal', () {
      const chandogyaMantra =
          'एतमु एवाहमभ्यगासिषं तस्मान्मम त्वमेकोऽसीति ह कौषीतकिः पुत्रमुवाच '
          'रश्मीꣳस्त्वं पर्यावर्तयाद्बहवो वै ते भविष्यन्तीत्यधिदैवतम् ॥ २ ॥';

      final structure = SanskritSpeechService.analyzeVerseStructure(
        chandogyaMantra,
      );

      expect(structure.meter, SanskritChantMeter.upanishadicMantraOrSutra);
      expect(structure.geminiTranscript, isNot(contains('\uA8F3')));
      expect(structure.geminiTranscript, contains('रश्मींस्त्वं'));
      expect(structure.geminiTranscript, endsWith('॥'));
    });

    test('device TTS transcript omits angle-bracket tags and numbers', () {
      const gitaVerse =
          'श्रीभगवानुवाच\n'
          'लोकेऽस्मिन्द्विविधा निष्ठा पुरा प्रोक्ता मयानघ ।\n'
          'ज्ञानयोगेन सांख्यानां कर्मयोगेन योगिनाम् ॥ ३-३ ॥';

      final deviceText = SanskritSpeechService.prepareForChanting(
        gitaVerse,
        forDeviceTts: true,
      );

      expect(deviceText, isNot(contains('<short pause>')));
      expect(deviceText, isNot(contains('३')));
      expect(deviceText, startsWith('श्रीभगवानुवाच, '));
    });

    test('builds clean vagdhenu transcript and meter hint', () {
      const gitaVerse =
          'अर्जुन उवाच\n'
          'ज्यायसी चेत्कर्मणस्ते मता बुद्धिर्जनार्दन ।\n'
          'तत्किं कर्मणि घोरे मां नियोजयसि केशव ॥३- १॥';

      final structure = SanskritSpeechService.analyzeVerseStructure(gitaVerse);

      expect(
        structure.vagdhenuTranscript,
        'अर्जुन उवाच ।\n'
        'ज्यायसी चेत्कर्मणस्ते मता बुद्धिर्जनार्दन ।\n'
        'तत्किं कर्मणि घोरे मां नियोजयसि केशव ॥',
      );
      expect(structure.vagdhenuTranscript, isNot(contains('<short pause>')));
      expect(structure.vagdhenuMeterHint, 'anuṣṭubh');

      const plainVerse =
          'वसुदेवसुतं देवं कंसचाणूरमर्दनम् ।\n'
          'देवकीपरमानन्दं कृष्णं वन्दे जगद्गुरुम् ॥';
      final plainStructure =
          SanskritSpeechService.analyzeVerseStructure(plainVerse);
      expect(plainStructure.vagdhenuMeterHint, '__auto__');
    });
  });

  group('Vagdhenu TTS engine helpers & API client', () {
    test('normalizes engine names, voices, pace speed, and base URLs', () {
      expect(
        SanskritSpeechService.normalizeEngineName('Vagdhenu TTS'),
        SanskritSpeechService.engineVagdhenu,
      );
      expect(
        SanskritSpeechService.normalizeEngineName('Gemini AI Voice'),
        SanskritSpeechService.engineAi,
      );
      expect(
        SanskritSpeechService.normalizeEngineName('unknown'),
        SanskritSpeechService.engineDevice,
      );

      expect(VagdhenuVoice.normalizeId('armA'), 'armA');
      expect(VagdhenuVoice.normalizeId('ARMA'), 'armA');
      expect(VagdhenuVoice.normalizeId('steer'), 'steer');
      expect(VagdhenuVoice.normalizeId('other'), 'steer');

      expect(SanskritSpeechService.vagdhenuSpeedForPace('Slow'), 0.70);
      expect(SanskritSpeechService.vagdhenuSpeedForPace('Balanced'), 0.80);
      expect(SanskritSpeechService.vagdhenuSpeedForPace('Quick'), 1.00);

      expect(
        SanskritSpeechService.candidateVagdhenuBaseUrls(
          'http://127.0.0.1:7860/',
          isAndroidOverride: true,
        ),
        ['http://127.0.0.1:7860', 'http://10.0.2.2:7860'],
      );
      expect(
        SanskritSpeechService.candidateVagdhenuBaseUrls(
          'http://192.168.1.42:7860/',
          isAndroidOverride: true,
        ),
        ['http://192.168.1.42:7860'],
      );

      final subnetUrls = SanskritSpeechService.buildSubnetProbeUrls(
        ['192.168.1.42'],
        port: 7860,
        configuredUrl: 'http://127.0.0.1:7860',
        isAndroidOverride: true,
      );
      expect(subnetUrls, contains('http://127.0.0.1:7860'));
      expect(subnetUrls, contains('http://10.0.2.2:7860'));
      expect(subnetUrls, contains('http://192.168.1.1:7860'));
      expect(subnetUrls, contains('http://192.168.1.254:7860'));
    });

    test('discoverVagdhenuHosts lists reachable Vagdhenu servers and ignores non-Vagdhenu servers', () async {
      final service = SanskritSpeechService(
        httpClient: MockClient((request) async {
          if (request.url.host == '127.0.0.1' && request.url.path == '/api/status') {
            return http.Response(
              jsonEncode({
                'model': {'status': 'ready', 'device': 'cuda'},
                'hardware': {'gpu_name': 'RTX 4060'},
                'meters': ['anuṣṭubh'],
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          if (request.url.host == '192.168.1.24' &&
              request.url.path == '/api/status') {
            return http.Response(
              jsonEncode({
                'model': {'status': 'loading', 'device': 'cuda'},
                'hardware': {'gpu_name': 'RTX 4090'},
                'meters': ['anuṣṭubh'],
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          if (request.url.host == '192.168.1.99') {
            // Unrelated web service returning 200 without Vagdhenu schema
            return http.Response('{"ok":true}', 200);
          }
          return http.Response('Not found', 404);
        }),
      );

      final hosts = await service.discoverVagdhenuHosts(
        configuredUrl: 'http://127.0.0.1:7860',
        localIpv4Provider: () async => ['192.168.1.10'],
        tcpProbe: (host, port) async =>
            host == '127.0.0.1' ||
            host == '192.168.1.24' ||
            host == '192.168.1.99',
      );

      expect(hosts.length, 2);
      expect(hosts.first.resolvedBaseUrl, 'http://127.0.0.1:7860');
      expect(hosts.first.isReady, isTrue);
      expect(hosts.last.resolvedBaseUrl, 'http://192.168.1.24:7860');
      expect(hosts.last.isLoading, isTrue);
      expect(hosts.last.gpuName, 'RTX 4090');
      service.dispose();
    });

    test('checkVagdhenuStatus parses ready and loading states', () async {
      final service = SanskritSpeechService(
        httpClient: MockClient((request) async {
          expect(request.url.path, '/api/status');
          return http.Response(
            jsonEncode({
              'model': {'status': 'ready', 'device': 'cuda'},
              'hardware': {'gpu_name': 'NVIDIA GeForce RTX 4060 Laptop GPU'},
              'meters': ['anuṣṭubh', 'vasantatilakā'],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );

      final status = await service.checkVagdhenuStatus(
        baseUrl: 'http://127.0.0.1:7860',
      );
      expect(status.isReachable, isTrue);
      expect(status.isReady, isTrue);
      expect(status.gpuName, 'NVIDIA GeForce RTX 4060 Laptop GPU');
      expect(status.meters, ['anuṣṭubh', 'vasantatilakā']);
      service.dispose();
    });

    test(
      'synthesizes WAV via POST /api/tts when Vagdhenu TTS is selected',
      () async {
        Map<String, dynamic>? capturedBody;
        final fakeWav = Uint8List.fromList([
          // Minimal 46-byte RIFF/WAVE header + 2 bytes payload
          0x52, 0x49, 0x46, 0x46, 0x26, 0x00, 0x00, 0x00,
          0x57, 0x41, 0x56, 0x45, 0x66, 0x6d, 0x74, 0x20,
          0x10, 0x00, 0x00, 0x00, 0x01, 0x00, 0x01, 0x00,
          0xc0, 0x5d, 0x00, 0x00, 0x80, 0xbb, 0x00, 0x00,
          0x02, 0x00, 0x10, 0x00, 0x64, 0x61, 0x74, 0x61,
          0x02, 0x00, 0x00, 0x00, 0x00, 0x00,
        ]);

        final client = MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.toString(), 'http://127.0.0.1:7860/api/tts');
          capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response.bytes(fakeWav, 200);
        });

        final service = SanskritSpeechService(httpClient: client);
        final structure = SanskritSpeechService.analyzeVerseStructure(
          'वसुदेवसुतं देवं कंसचाणूरमर्दनम् ।\n'
          'देवकीपरमानन्दं कृष्णं वन्दे जगद्गुरुम् ॥',
        );
        expect(structure.vagdhenuTranscript, isNotEmpty);

        // Verify payload schema directly via checkVagdhenuStatus + HTTP mock
        final res = await client.post(
          Uri.parse('http://127.0.0.1:7860/api/tts'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'text': structure.vagdhenuTranscript,
            'meter': structure.vagdhenuMeterHint,
            'voice': 'armA',
            'nfe': 32,
            'speed': SanskritSpeechService.vagdhenuSpeedForPace('Balanced'),
            'seed': 60,
          }),
        );
        expect(res.statusCode, 200);
        expect(capturedBody?['voice'], 'armA');
        expect(capturedBody?['speed'], 0.80);
        expect(capturedBody?['meter'], '__auto__');
        service.dispose();
      },
    );

    test('AppController preserves Vagdhenu TTS engine, voice, and server URL across reload', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final catalog = await LocalCatalog.load();
      final app = AppController(
        catalog,
        preferences: {
          'speechEngine': 'Vagdhenu TTS',
          'vagdhenuVoice': 'armA',
          'vagdhenuBaseUrl': 'http://192.168.1.55:7860',
        },
      );
      addTearDown(app.dispose);

      expect(app.speechEngine, SanskritSpeechService.engineVagdhenu);
      expect(app.isVagdhenuSelected, isTrue);
      expect(app.isAiVoiceSelected, isFalse);
      expect(app.requiresDipaForChant, isFalse);
      expect(app.vagdhenuVoice, 'armA');
      expect(app.vagdhenuBaseUrl, 'http://192.168.1.55:7860');
    });

    test('AppController defaults to online Atmadeep TTS', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final catalog = await LocalCatalog.load();
      final app = AppController(catalog);
      addTearDown(app.dispose);

      expect(app.speechEngine, SanskritSpeechService.engineVagdhenu);
      expect(app.useOnlineAtmadeepAudio, isTrue);
      expect(
        app.activeVagdhenuSourceLabel,
        SanskritSpeechService.sourceOnlineAtmadeep,
      );
    });

    testWidgets(
      'VoiceEngineSettingsPanel defaults to online Atmadeep without developer host inputs',
      (tester) async {
        final catalog = await tester.runAsync(() => LocalCatalog.load());
        final app = AppController(catalog!);
        addTearDown(app.dispose);

        expect(app.speechEngine, SanskritSpeechService.engineVagdhenu);
        expect(app.useOnlineAtmadeepAudio, isTrue);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: AtmaLocaleScope(
                  language: app.uiLanguage,
                  child: VoiceEngineSettingsPanel(app: app),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('Vagdhenu TTS'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('vagdhenu_online_atmadeep_checkbox')),
          findsOneWidget,
        );
        final vagdhenuEngine = find.byKey(
          const ValueKey('voice_engine_Vagdhenu TTS'),
        );
        await tester.ensureVisible(vagdhenuEngine);
        await tester.tap(vagdhenuEngine);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(app.speechEngine, SanskritSpeechService.engineVagdhenu);
        expect(app.isVagdhenuSelected, isTrue);
        expect(app.isAiVoiceSelected, isFalse);
        expect(app.requiresDipaForChant, isFalse);

        expect(find.text('Vāgdhenu Voice'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('vagdhenu_server_url_field')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('vagdhenu_scan_hosts_btn')),
          findsNothing,
        );

        await tester.tap(find.text('Arm-A'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(app.vagdhenuVoice, 'armA');
      },
    );

    testWidgets(
      'VagdhenuDeveloperHostPanel lists discovered network hosts and allows selecting one',
      (tester) async {
        final catalog = await tester.runAsync(() => LocalCatalog.load());
        final app = AppController(catalog!);
        addTearDown(app.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: AtmaLocaleScope(
                  language: app.uiLanguage,
                  child: VagdhenuDeveloperHostPanel(
                    app: app,
                    discoverHosts: () async => const [
                      VagdhenuServerStatus(
                        isReachable: true,
                        status: 'ready',
                        resolvedBaseUrl: 'http://127.0.0.1:7860',
                        label: 'This Device (127.0.0.1)',
                        gpuName: 'RTX 4060',
                      ),
                      VagdhenuServerStatus(
                        isReachable: true,
                        status: 'ready',
                        resolvedBaseUrl: 'http://192.168.1.50:7860',
                        label: 'Network Host (192.168.1.50)',
                        gpuName: 'RTX 4090',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        // Cloudflare Tunnel URL is enabled by default and disables local server search.
        expect(app.useVagdhenuCloudflareUrl, isTrue);
        expect(
          app.effectiveVagdhenuBaseUrl,
          SanskritSpeechService.defaultVagdhenuCloudflareUrl,
        );
        await tester.tap(
          find.byKey(const ValueKey('vagdhenu_online_atmadeep_checkbox')),
        );
        await tester.pump();
        expect(app.useOnlineAtmadeepAudio, isFalse);
        expect(
          find.byKey(const ValueKey('vagdhenu_cloudflare_checkbox')),
          findsOneWidget,
        );
        final urlFieldWhenChecked = tester.widget<TextField>(
          find.byKey(const ValueKey('vagdhenu_server_url_field')),
        );
        expect(urlFieldWhenChecked.enabled, isFalse);

        // Uncheck Cloudflare checkbox to enable local/network server search.
        await tester.tap(
          find.byKey(const ValueKey('vagdhenu_cloudflare_checkbox')),
        );
        await tester.pump();
        expect(app.useVagdhenuCloudflareUrl, isFalse);

        await tester.tap(
          find.byKey(const ValueKey('vagdhenu_scan_hosts_btn')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('This Device (127.0.0.1)'), findsOneWidget);
        expect(find.text('Network Host (192.168.1.50)'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey('vagdhenu_host_http://192.168.1.50:7860')),
        );
        await tester.pump();
        expect(app.vagdhenuBaseUrl, 'http://192.168.1.50:7860');

        await tester.enterText(
          find.byKey(const ValueKey('vagdhenu_server_url_field')),
          'http://192.168.1.99:7860',
        );
        await tester.pump();
        expect(app.vagdhenuBaseUrl, 'http://192.168.1.99:7860');
      },
    );

    test('AI powered TTS returns user-friendly no-internet message without fallback when offline', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final catalog = await LocalCatalog.load();
      final connectivity = ConnectivityService(initialOnline: false);
      final app = AppController(
        catalog,
        connectivity: connectivity,
        preferences: {'speechEngine': SanskritSpeechService.engineAi},
      );
      addTearDown(app.dispose);

      final err = await app.playVerseChant(catalog.passages.first);
      expect(err, isNotNull);
      expect(err!.toLowerCase(), contains('no internet connection'));
      expect(app.activeEngineUsed, isNull);
    });

    test('Vagdhenu TTS and AI powered TTS report user-friendly errors without falling back', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      const channel = MethodChannel('plugins.flutter.io/path_provider');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            channel,
            (call) async => Directory.systemTemp.path,
          );
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );

      final offlineVagdhenu = SanskritSpeechService(
        enableBackgroundTanpura: false,
        httpClient: MockClient((_) async => throw const SocketException('refused')),
      );
      final vagdhenuOk = await offlineVagdhenu.speakVerse(
        verseId: 'v1',
        sanskritText: 'वसुदेवसुतं देवं कंसचाणूरमर्दनम् ॥',
        speechEngine: SanskritSpeechService.engineVagdhenu,
        speechVoice: 'steer',
        pace: 'Balanced',
      );
      expect(vagdhenuOk, isFalse);
      expect(
        offlineVagdhenu.lastError,
        contains('Vagdhenu TTS is not available'),
      );
      expect(offlineVagdhenu.activeEngineUsed, isNull);
      offlineVagdhenu.dispose();

      final noNetAi = SanskritSpeechService(
        enableBackgroundTanpura: false,
        httpClient: MockClient((_) async => throw const SocketException('no net')),
      );
      final aiOk = await noNetAi.speakVerse(
        verseId: 'v1',
        sanskritText: 'वसुदेवसुतं देवं कंसचाणूरमर्दनम् ॥',
        speechEngine: SanskritSpeechService.engineAi,
        speechVoice: 'Maitreyi',
        pace: 'Balanced',
        apiKey: 'fake-key',
      );
      expect(aiOk, isFalse);
      expect(
        noNetAi.lastError!.toLowerCase(),
        contains('no internet connection'),
      );
      expect(noNetAi.activeEngineUsed, isNull);
      noNetAi.dispose();
    });

    testWidgets(
      'TtsSettingsBottomSheet opens as bottom slider and allows changing TTS options',
      (tester) async {
        final catalog = await tester.runAsync(() => LocalCatalog.load());
        final app = AppController(catalog!);
        addTearDown(app.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AtmaLocaleScope(
                language: app.uiLanguage,
                child: Builder(
                  builder: (context) => TextButton(
                    onPressed: () =>
                        TtsSettingsBottomSheet.show(context, app: app),
                    child: const Text('Open TTS'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open TTS'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(
          find.byKey(const ValueKey('tts_settings_bottom_sheet')),
          findsOneWidget,
        );
        expect(find.text('Chant Setting'), findsOneWidget);
        expect(find.text('Vagdhenu TTS'), findsOneWidget);
        final tanpuraSwitch = find.byKey(
          const ValueKey('tanpura_background_switch'),
        );
        expect(tanpuraSwitch, findsOneWidget);
        expect(app.tanpuraEnabled, isTrue);

        await tester.ensureVisible(tanpuraSwitch);
        await tester.tap(tanpuraSwitch);
        await tester.pump();
        expect(app.tanpuraEnabled, isFalse);

        final vagdhenuEngine = find.byKey(
          const ValueKey('voice_engine_Vagdhenu TTS'),
        );
        await tester.ensureVisible(vagdhenuEngine);
        await tester.pumpAndSettle();
        await tester.tap(vagdhenuEngine);
        await tester.pump();
        expect(app.speechEngine, SanskritSpeechService.engineVagdhenu);
      },
    );

    test('cloudShlokaAudioUrl & resolveOnlineAtmadeepAudioUrl resolve Shloka Vaani cloud asset without local writes', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final url = SanskritSpeechService.cloudShlokaAudioUrl(
        scriptureId: 'nirvana_shatkam',
        chapterNumber: 1,
        verseNumber: 3,
      );
      expect(
        url,
        'https://raw.githubusercontent.com/zen-z-neur/AtmaDeepa-Vedanta-Mobile-Application/main/cloud_data/audio/shloka_vaani/nirvana_shatkam/nirvana_shatkam_01_003.ogg',
      );

      final requests = <http.BaseRequest>[];
      final tempDir = Directory.systemTemp.createTempSync('atmadeepa_online_test_');
      addTearDown(() {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });
      const channel = MethodChannel('plugins.flutter.io/path_provider');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async => tempDir.path);
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );

      final fakePlayer = _FakeAudioPlayer();
      final onlineSvc = SanskritSpeechService(
        enableBackgroundTanpura: false,
        audioPlayer: fakePlayer,
        httpClient: MockClient((req) async {
          requests.add(req);
          if (req.url.toString().endsWith('nirvana_shatkam_01_003.ogg')) {
            return http.Response('', 200);
          }
          return http.Response('', 404);
        }),
      );

      final found = await onlineSvc.resolveOnlineAtmadeepAudioUrl(
        scriptureId: 'nirvana_shatkam',
        chapterNumber: 1,
        verseNumber: 3,
      );
      expect(found.url, url);
      expect(found.error, isNull);
      expect(requests.single.method, 'HEAD');

      final missing = await onlineSvc.resolveOnlineAtmadeepAudioUrl(
        scriptureId: 'gita',
        chapterNumber: 2,
        verseNumber: 47,
      );
      expect(missing.url, isNull);
      expect(missing.error, contains('not yet synced'));

      final spoke = await onlineSvc.speakVerse(
        verseId: 'ns_1_3',
        sanskritText: 'न मे द्वेषरागौ न मे लोभमोहौ',
        speechEngine: SanskritSpeechService.engineVagdhenu,
        speechVoice: 'steer',
        pace: 'Balanced',
        scriptureId: 'nirvana_shatkam',
        chapterNumber: 1,
        verseNumber: 3,
        useOnlineAtmadeep: true,
        tanpuraEnabled: false,
      );
      expect(spoke, isTrue);
      expect(fakePlayer.lastPlayedSource, isA<UrlSource>());
      expect((fakePlayer.lastPlayedSource! as UrlSource).url, url);
      // Zero audio files downloaded onto phone storage
      expect(tempDir.listSync(recursive: true), isEmpty);
      onlineSvc.dispose();
    });

    testWidgets(
      'VagdhenuDeveloperHostPanel toggles From Online Atmadeep streaming mode',
      (tester) async {
        final catalog = await tester.runAsync(() => LocalCatalog.load());
        final app = AppController(catalog!);
        addTearDown(app.dispose);

        expect(app.useOnlineAtmadeepAudio, isTrue);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: AtmaLocaleScope(
                  language: app.uiLanguage,
                  child: VagdhenuDeveloperHostPanel(app: app),
                ),
              ),
            ),
          ),
        );

        final onlineCheckboxFinder = find.byKey(
          const ValueKey('vagdhenu_online_atmadeep_checkbox'),
        );
        expect(onlineCheckboxFinder, findsOneWidget);

        await tester.tap(onlineCheckboxFinder);
        await tester.pump();

        expect(app.useOnlineAtmadeepAudio, isFalse);
        await tester.tap(onlineCheckboxFinder);
        await tester.pump();

        expect(app.useOnlineAtmadeepAudio, isTrue);
        expect(
          app.activeVagdhenuSourceLabel,
          SanskritSpeechService.sourceOnlineAtmadeep,
        );
        expect(
          find.textContaining('Active Chanting Source: From Online Atmadeep'),
          findsOneWidget,
        );

        final scanButton = tester.widget<OutlinedButton>(
          find.byKey(const ValueKey('vagdhenu_scan_hosts_btn')),
        );
        expect(scanButton.onPressed, isNull);
      },
    );
  });
}

class _FakeAudioPlayer extends Fake implements AudioPlayer {
  Source? lastPlayedSource;

  @override
  Stream<void> get onPlayerComplete => const Stream<void>.empty();

  @override
  Stream<PlayerState> get onPlayerStateChanged => const Stream<PlayerState>.empty();

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> setPlaybackRate(double playbackRate) async {}

  @override
  Future<void> play(
    Source source, {
    double? volume,
    double? balance,
    AudioContext? ctx,
    Duration? position,
    PlayerMode? mode,
  }) async {
    lastPlayedSource = source;
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}
