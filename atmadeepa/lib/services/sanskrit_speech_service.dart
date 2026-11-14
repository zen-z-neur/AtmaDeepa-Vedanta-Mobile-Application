import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'atma_ai_config.dart';

enum SpeechEngineMode { device, gemini }

/// Authentic Sanskrit reciter personas mapping local Vedic names to Gemini TTS voice IDs.
class SanskritReciterVoice {
  const SanskritReciterVoice({
    required this.id,
    required this.label,
    required this.devanagari,
    required this.role,
    required this.geminiVoice,
  });

  final String id;
  final String label;
  final String devanagari;
  final String role;
  final String geminiVoice;

  String get subtitle => '$devanagari · $role';

  static const String defaultId = 'Maitreyi';

  static const List<SanskritReciterVoice> all = [
    SanskritReciterVoice(
      id: 'Maitreyi',
      label: 'Maitreyī',
      devanagari: 'मैत्रेयी',
      role: 'Serene Vedic Reciter',
      geminiVoice: 'Kore',
    ),
    SanskritReciterVoice(
      id: 'Vasistha',
      label: 'Vasiṣṭha',
      devanagari: 'वसिष्ठ',
      role: 'Deep Ashram Baritone',
      geminiVoice: 'Orus',
    ),
    SanskritReciterVoice(
      id: 'Ananda',
      label: 'Ānanda',
      devanagari: 'आनन्द',
      role: 'Warm Gurukula Voice',
      geminiVoice: 'Puck',
    ),
    SanskritReciterVoice(
      id: 'Gargi',
      label: 'Gārgī',
      devanagari: 'गार्गी',
      role: 'Gentle Meditative Voice',
      geminiVoice: 'Zephyr',
    ),
  ];

  static String normalizeId(String? raw) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty) return defaultId;
    final lower = trimmed.toLowerCase();
    return switch (lower) {
      'kore' || 'maitreyi' || 'maitreyī' || 'मैत्रेयी' => 'Maitreyi',
      'orus' || 'vasistha' || 'vasiṣṭha' || 'वसिष्ठ' => 'Vasistha',
      'puck' || 'ananda' || 'ānanda' || 'आनन्द' => 'Ananda',
      'zephyr' || 'gargi' || 'gārgī' || 'गार्गी' => 'Gargi',
      _ => defaultId,
    };
  }

  static String toGeminiVoice(String? raw) {
    final normalized = normalizeId(raw);
    for (final reciter in all) {
      if (reciter.id == normalized) return reciter.geminiVoice;
    }
    return 'Kore';
  }

  static SanskritReciterVoice byId(String? raw) {
    final normalized = normalizeId(raw);
    return all.firstWhere(
      (r) => r.id == normalized,
      orElse: () => all.first,
    );
  }
}

class SanskritSpeechService with ChangeNotifier {
  SanskritSpeechService({
    FlutterTts? flutterTts,
    AudioPlayer? audioPlayer,
    http.Client? httpClient,
  }) : _flutterTts = flutterTts,
       _audioPlayer = audioPlayer,
       _httpClient = httpClient ?? http.Client() {
    if (flutterTts != null) _initFlutterTts();
    if (audioPlayer != null) _initAudioPlayer();
  }

  FlutterTts? _flutterTts;
  AudioPlayer? _audioPlayer;
  final http.Client _httpClient;

  bool _isPlaying = false;
  bool get isPlaying => _isPlaying;

  /// Whether speech is currently playing for the given [id] (or generally if [id] is null).
  bool isSpeaking([String? id]) {
    if (!_isPlaying) return false;
    if (id == null) return _isPlaying;
    return _activeVerseId == id;
  }

  /// Convenience wrapper to speak an Acharya response / discourse prose.
  Future<void> speakAcharyaResponse({
    required String text,
    String? languageCode,
    String? id,
    String pace = 'Quick',
  }) =>
      speakProse(
        text: text,
        languageCode: languageCode,
        id: id,
        pace: pace,
      );

  bool _isProcessing = false;
  bool get isProcessing => _isProcessing;

  String? _activeVerseId;
  String? get activeVerseId => _activeVerseId;

  String? _activeEngineUsed;
  String? get activeEngineUsed => _activeEngineUsed;

  bool _isOfflineTtsInitialized = false;
  String? _preferredOfflineLanguage;
  Directory? _cacheDir;

  FlutterTts? _getFlutterTts() {
    if (_flutterTts == null) {
      try {
        _flutterTts = FlutterTts();
        _initFlutterTts();
      } catch (e) {
        debugPrint('FlutterTts initialization failed or unavailable: $e');
        return null;
      }
    }
    return _flutterTts;
  }

  AudioPlayer? _getAudioPlayer() {
    if (_audioPlayer == null) {
      try {
        _audioPlayer = AudioPlayer();
        _initAudioPlayer();
      } catch (e) {
        debugPrint('AudioPlayer initialization failed or unavailable: $e');
        return null;
      }
    }
    return _audioPlayer;
  }

  void _initFlutterTts() {
    final tts = _flutterTts;
    if (tts == null) return;
    try {
      tts.setStartHandler(() {
        _isPlaying = true;
        notifyListeners();
      });

      tts.setCompletionHandler(() {
        _onPlaybackComplete();
      });

      tts.setCancelHandler(() {
        _onPlaybackComplete();
      });

      tts.setErrorHandler((dynamic msg) {
        debugPrint('SanskritSpeechService FlutterTTS error: $msg');
        _onPlaybackComplete();
      });
    } catch (e) {
      debugPrint('Error setting FlutterTTS handlers: $e');
    }
  }

  void _initAudioPlayer() {
    final player = _audioPlayer;
    if (player == null) return;
    try {
      player.onPlayerStateChanged.listen((state) {
        if (state == PlayerState.playing) {
          _isPlaying = true;
          notifyListeners();
        } else if (state == PlayerState.completed ||
            state == PlayerState.stopped) {
          _onPlaybackComplete();
        }
      });
    } catch (e) {
      debugPrint('Error setting AudioPlayer listener: $e');
    }
  }

  void _onPlaybackComplete() {
    _isProcessing = false;
    _isPlaying = false;
    _activeVerseId = null;
    _activeEngineUsed = null;
    notifyListeners();
  }

  Future<void> _ensureOfflineTtsLanguage() async {
    final tts = _getFlutterTts();
    if (tts == null) {
      _isOfflineTtsInitialized = true;
      return;
    }
    try {
      if (!_isOfflineTtsInitialized) {
        if (!kIsWeb && Platform.isAndroid) {
          try {
            await tts.setEngine('com.google.android.tts');
          } catch (_) {}
        }
        final dynamic langs = await tts.getLanguages;
        final available = (langs is List ? langs : <dynamic>[])
            .map((e) => e.toString().toLowerCase().replaceAll('_', '-'))
            .toSet();

        // Check Google Devanagari Sanskrit ('sa-IN') first, then Hindi ('hi-IN') Devanagari
        if (available.any((l) => l.startsWith('sa'))) {
          _preferredOfflineLanguage = 'sa-IN';
        } else if (available.any((l) => l.startsWith('hi'))) {
          _preferredOfflineLanguage = 'hi-IN';
        } else {
          _preferredOfflineLanguage = 'sa-IN'; // Attempt Sanskrit directly
        }
        _isOfflineTtsInitialized = true;
      }

      await tts.setLanguage(_preferredOfflineLanguage ?? 'sa-IN');
      await tts.setPitch(0.95);
      await tts.setVolume(1.0);
    } catch (e) {
      debugPrint('Error configuring offline TTS language: $e');
      _isOfflineTtsInitialized = true;
    }
  }

  Future<Directory> _getCacheDirectory() async {
    if (_cacheDir != null) return _cacheDir!;
    try {
      final base = await getApplicationDocumentsDirectory();
      final dir = Directory('${base.path}/chanting_audio');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      _cacheDir = dir;
      return dir;
    } catch (_) {
      final temp = await getTemporaryDirectory();
      final dir = Directory('${temp.path}/chanting_audio');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      _cacheDir = dir;
      return dir;
    }
  }

  /// Clean Sanskrit text specifically for chanting prosody.
  /// Follows the same canonical pipeline as the original app.
  static String prepareForChanting(String text, {bool forDeviceTts = true}) {
    // 1. Remove parenthesized text (variants, glosses, notes)
    var cleaned = text
        .replaceAll(RegExp(r'\([^)]*\)'), ' ')
        .replaceAll(RegExp(r'\[[^\]]*\]'), ' ');

    // 2. Normalize ASCII pipes to Devanagari dandas
    cleaned = cleaned.replaceAll('||', '॥').replaceAll('|', '।');

    // 3. Remove all digits (Devanagari ०-९ and Western 0-9) so no verse/chapter numbers are spoken
    cleaned = cleaned.replaceAll(RegExp(r'[\d\u0966-\u096f]+'), ' ');

    // 4. Strip trailing dandas, punctuation, and whitespace
    cleaned = cleaned.replaceAll(RegExp(r'[\s॥|।\.\-]+$'), '').trim();

    if (forDeviceTts) {
      // 5. Replace internal dandas and newlines with a gentle pause comma for device TTS prosody
      cleaned = cleaned
          .replaceAll('\n', ' ')
          .replaceAll(RegExp(r'\s*[॥।]\s*'), ', ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();

      // Ensure no trailing comma
      cleaned = cleaned.replaceAll(RegExp(r'[,\s]+$'), '').trim();
      return cleaned;
    } else {
      // 5. Preserve line boundaries for Gemini TTS
      cleaned = cleaned
          .replaceAll(RegExp(r'[ \t\r]+'), ' ')
          .replaceAll(RegExp(r'\n{2,}'), '\n')
          .trim();
      return cleaned.isNotEmpty ? '$cleaned.' : '';
    }
  }

  /// Plays the given Sanskrit verse chanting.
  ///
  /// Fallback Strategy:
  /// - If [speechEngine] is 'Gemini AI Voice' and [apiKey] is provided:
  ///   1. Check cache first. If found, play cached audio.
  ///   2. If not cached, call the configured Gemini TTS model.
  ///   3. If Gemini fails (e.g. quota, network, 4xx, 5xx), automatically fall back to offline TTS.
  /// - If [speechEngine] is 'Device Voice' or [apiKey] is not configured:
  ///   - Directly use offline device TTS (`flutter_tts`).
  Future<void> speakVerse({
    required String verseId,
    required String sanskritText,
    required String speechEngine,
    required String speechVoice,
    required String pace,
    String? apiKey,
  }) async {
    await stop();

    _activeVerseId = verseId;
    _isProcessing = true;
    _isPlaying = false;
    notifyListeners();

    final wantsAi =
        speechEngine.toLowerCase().contains('gemini') ||
        speechEngine.toLowerCase().contains('ai');
    final hasKey = apiKey != null && apiKey.trim().isNotEmpty;

    if (wantsAi && hasKey) {
      final aiSuccess = await _tryGeminiChant(
        verseId: verseId,
        sanskritText: sanskritText,
        voice: speechVoice,
        pace: pace,
        apiKey: apiKey.trim(),
      );
      if (aiSuccess) {
        _activeEngineUsed = 'AI powered TTS';
        _isProcessing = false;
        _isPlaying = true;
        notifyListeners();
        return;
      }
      debugPrint(
        'AI chanting unavailable or failed. Gracefully falling back to offline TTS.',
      );
    }

    // Fallback or explicit offline device chant
    await _playOfflineChant(sanskritText, pace);
    _activeEngineUsed = 'Device TTS';
    _isProcessing = false;
    _isPlaying = true;
    notifyListeners();
  }

  Future<bool> _tryGeminiChant({
    required String verseId,
    required String sanskritText,
    required String voice,
    required String pace,
    required String apiKey,
  }) async {
    try {
      final player = _getAudioPlayer();
      if (player == null) return false;

      final preparedText = prepareForChanting(
        sanskritText,
        forDeviceTts: false,
      );
      if (preparedText.isEmpty) return false;

      final geminiVoice = SanskritReciterVoice.toGeminiVoice(voice);
      final cacheDir = await _getCacheDirectory();
      final cacheKey = '$preparedText\u0000$geminiVoice\u0000$pace';
      final digest = sha256.convert(utf8.encode(cacheKey)).toString();
      final cachedFile = File('${cacheDir.path}/chant_$digest.wav');

      final playbackRate = switch (pace.toLowerCase()) {
        'slow' => 0.82,
        'quick' => 1.25,
        _ => 1.0,
      };

      // Check cache first
      if (await cachedFile.exists() && (await cachedFile.length()) > 44) {
        _isProcessing = false;
        _isPlaying = true;
        notifyListeners();
        await player.setPlaybackRate(playbackRate);
        await player.play(DeviceFileSource(cachedFile.path));
        await player.setPlaybackRate(playbackRate);
        return true;
      }

      // Generate via Gemini TTS
      final speedInstruction = switch (pace.toLowerCase()) {
        'slow' => 'slow and spacious',
        'quick' => 'moderately quick but clear',
        _ => 'balanced and measured',
      };

      final payload = {
        'model': AtmaAiConfig.managedSpeechModel,
        'input': [
          {
            'type': 'user_input',
            'content': [
              {
                'type': 'text',
                'text': preparedText,
                'annotations': [
                  {
                    'type': 'speech_metadata',
                    'style':
                        '$speedInstruction, traditional Indian Sanskrit shloka chanting in a reverent Indian temple style; precise Devanagari pronunciation; preserve short and long vowels and dental versus retroflex consonants; natural breath pauses between padas and lines; do not add an accent, translation, commentary, or extra words',
                  },
                ],
              },
            ],
          },
        ],
        'response_format': {'type': 'audio'},
        'generation_config': {
          'speech_config': [
            {'voice': geminiVoice},
          ],
        },
      };

      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/interactions',
      );
      final response = await _httpClient
          .post(
            uri,
            headers: {
              'x-goog-api-key': apiKey,
              'Content-Type': 'application/json',
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 25));

      if (response.statusCode != 200) {
        debugPrint(
          'Gemini TTS HTTP error ${response.statusCode}: ${response.body}',
        );
        return false;
      }

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final base64Audio = _findAudioData(body);
      if (base64Audio == null || base64Audio.isEmpty) {
        debugPrint('No audio returned in Gemini TTS response.');
        return false;
      }

      final audioBytes = base64Decode(base64Audio);
      if (audioBytes.isEmpty) return false;

      final tempFile = File('${cachedFile.path}.tmp');
      await _writePlayableWav(audioBytes, tempFile);
      if (await tempFile.exists()) {
        await tempFile.rename(cachedFile.path);
      }

      _isProcessing = false;
      _isPlaying = true;
      notifyListeners();
      await player.setPlaybackRate(playbackRate);
      await player.play(DeviceFileSource(cachedFile.path));
      await player.setPlaybackRate(playbackRate);
      return true;
    } catch (e) {
      debugPrint('Gemini TTS error: $e');
      return false;
    }
  }

  String? _findAudioData(Map<String, dynamic> root) {
    if (root['output_audio'] is Map) {
      final out = root['output_audio'] as Map<String, dynamic>;
      final data = out['data']?.toString();
      if (data != null && data.isNotEmpty) return data;
    }

    final steps = root['steps'];
    if (steps is List) {
      for (final step in steps) {
        if (step is Map && step['content'] is List) {
          for (final item in step['content'] as List) {
            if (item is Map &&
                item['type'] == 'audio' &&
                item['data'] != null) {
              return item['data'].toString();
            }
          }
        }
      }
    }
    return null;
  }

  Future<void> _writePlayableWav(Uint8List audioBytes, File file) async {
    // If already has RIFF/WAVE header
    if (audioBytes.length >= 12 &&
        audioBytes[0] == 0x52 && // 'R'
        audioBytes[1] == 0x49 && // 'I'
        audioBytes[2] == 0x46 && // 'F'
        audioBytes[3] == 0x46 && // 'F'
        audioBytes[9] == 0x41 && // 'A'
        audioBytes[10] == 0x56 && // 'V'
        audioBytes[11] == 0x45) {
      // 'E'
      await file.writeAsBytes(audioBytes);
      return;
    }

    // Otherwise wrap raw 24kHz 16-bit PCM in standard 44-byte WAV header
    const sampleRate = 24000;
    const channels = 1;
    const bitsPerSample = 16;
    const byteRate = sampleRate * channels * bitsPerSample ~/ 8;
    const blockAlign = channels * bitsPerSample ~/ 8;

    final header = ByteData(44);
    // RIFF
    header.setUint8(0, 0x52);
    header.setUint8(1, 0x49);
    header.setUint8(2, 0x46);
    header.setUint8(3, 0x46);
    header.setUint32(4, 36 + audioBytes.length, Endian.little);
    // WAVE
    header.setUint8(8, 0x57);
    header.setUint8(9, 0x41);
    header.setUint8(10, 0x56);
    header.setUint8(11, 0x45);
    // fmt
    header.setUint8(12, 0x66);
    header.setUint8(13, 0x6d);
    header.setUint8(14, 0x74);
    header.setUint8(15, 0x20);
    header.setUint32(16, 16, Endian.little); // subchunk1size
    header.setUint16(20, 1, Endian.little); // audio format (PCM = 1)
    header.setUint16(22, channels, Endian.little);
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(28, byteRate, Endian.little);
    header.setUint16(32, blockAlign, Endian.little);
    header.setUint16(34, bitsPerSample, Endian.little);
    // data
    header.setUint8(36, 0x64);
    header.setUint8(37, 0x61);
    header.setUint8(38, 0x74);
    header.setUint8(39, 0x61);
    header.setUint32(40, audioBytes.length, Endian.little);

    final combined = Uint8List(44 + audioBytes.length);
    combined.setRange(0, 44, header.buffer.asUint8List());
    combined.setRange(44, combined.length, audioBytes);

    await file.writeAsBytes(combined);
  }

  /// Speaks a Sanskrit vocabulary word directly using Google's Devanagari
  /// (Sanskrit `sa-IN` / `hi-IN`) device TTS — never using AI TTS.
  Future<void> speakSanskritWord({
    required String sanskritWord,
    String? id,
    String pace = 'Normal',
  }) async {
    await stop();
    _activeVerseId = id ?? 'word_${DateTime.now().millisecondsSinceEpoch}';
    _isProcessing = true;
    _isPlaying = false;
    notifyListeners();

    await _playOfflineChant(sanskritWord, pace);
    _activeEngineUsed = 'Device TTS';
    _isProcessing = false;
    _isPlaying = true;
    notifyListeners();
  }

  Future<void> _playOfflineChant(String text, String pace) async {
    final tts = _getFlutterTts();
    if (tts == null) {
      _onPlaybackComplete();
      return;
    }
    await _ensureOfflineTtsLanguage();
    final prepared = prepareForChanting(text, forDeviceTts: true);
    if (prepared.isEmpty) {
      _onPlaybackComplete();
      return;
    }

    final speechRate = switch (pace.toLowerCase()) {
      'slow' => 0.32,
      'quick' => 0.55,
      _ => 0.42,
    };

    _isProcessing = false;
    _isPlaying = true;
    notifyListeners();

    try {
      await tts.setSpeechRate(speechRate);
      await tts.speak(prepared);
    } catch (e) {
      debugPrint('Error speaking via FlutterTTS: $e');
      _onPlaybackComplete();
    }
  }

  /// Speaks conversational prose (e.g. Acharya's discourse or inner state guidance).
  /// Dynamically configures TTS language for Nepali ('ne-NP'), Hindi ('hi-IN'),
  /// Sanskrit ('sa-IN') or English ('en-US') with markdown stripped for natural cadence.
  Future<void> speakProse({
    required String text,
    String? languageCode,
    String? id,
    String pace = 'Quick',
  }) async {
    await stop();
    final tts = _getFlutterTts();
    if (tts == null) {
      _onPlaybackComplete();
      return;
    }

    _activeVerseId = id;
    _isProcessing = false;
    _isPlaying = true;
    _activeEngineUsed = 'Device TTS (Acharya Voice)';
    notifyListeners();

    try {
      final code = (languageCode ?? 'hi').toLowerCase();
      String ttsLang = 'hi-IN';
      if (code.startsWith('ne')) {
        ttsLang = 'ne-NP';
      } else if (code.startsWith('en')) {
        ttsLang = 'en-US';
      } else if (code.startsWith('sa')) {
        ttsLang = 'sa-IN';
      }

      try {
        final dynamic langs = await tts.getLanguages;
        final available = (langs is List ? langs : <dynamic>[])
            .map((e) => e.toString().toLowerCase().replaceAll('_', '-'))
            .toSet();

        // Fallback if specific locale is missing on device
        if (!available.any((l) => l.startsWith(ttsLang.split('-')[0]))) {
          if (available.any((l) => l.startsWith('hi'))) {
            ttsLang = 'hi-IN';
          } else if (available.any((l) => l.startsWith('en'))) {
            ttsLang = 'en-US';
          }
        }
      } catch (_) {}

      await tts.setLanguage(ttsLang);
      final rate = switch (pace.toLowerCase()) {
        'slow' => 0.38,
        'quick' => 0.52,
        _ => 0.44,
      };
      await tts.setSpeechRate(rate);
      await tts.setPitch(0.98);
      await tts.setVolume(1.0);

      final clean = cleanProseForSpeech(text);
      if (clean.isEmpty) {
        _onPlaybackComplete();
        return;
      }
      await tts.speak(clean);
    } catch (e) {
      debugPrint('Error speaking prose via FlutterTTS: $e');
      _onPlaybackComplete();
    }
  }

  /// Cleans markdown symbols, emojis, tags, and code fences so TTS speaks natural sentences.
  static String cleanProseForSpeech(String raw) {
    return raw
        .replaceAll(RegExp(r'\*\*|\*|#+|`|~|_'), '')
        .replaceAll(RegExp(r'\[(.*?)\]\(.*?\)'), r'$1')
        .replaceAll(RegExp(r'[\u{1F300}-\u{1F9FF}]', unicode: true), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  Future<void> stop() async {
    _isProcessing = false;
    if (_audioPlayer != null) {
      try {
        await _audioPlayer!.stop();
      } catch (_) {}
    }
    if (_flutterTts != null) {
      try {
        await _flutterTts!.stop();
      } catch (_) {}
    }
    _onPlaybackComplete();
  }

  @override
  void dispose() {
    stop();
    _httpClient.close();
    try {
      _audioPlayer?.dispose();
    } catch (_) {}
    super.dispose();
  }
}
