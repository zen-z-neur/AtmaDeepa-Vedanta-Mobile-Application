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
import 'cloud_asset_manager.dart';

enum SpeechEngineMode { device, gemini, vagdhenu }

/// Metrical and structural classification of a Sanskrit passage for chanting prosody.
enum SanskritChantMeter {
  /// Classical 32-syllable Anuṣṭubh (Śloka) meter: 4 pādas of ~8 akṣaras across 2 ardha-ślokas.
  anustubhShloka,

  /// Vedic/Epic 44–48 syllable Triṣṭubh or Jagatī meter: 4 pādas of 11–12 akṣaras across 2 ardha-ślokas.
  tristubhJagatiShloka,

  /// Other classical metrical śloka or stanzaic verse with ardha-śloka (।) and pūrṇa-śloka (॥) divisions.
  otherMetricalShloka,

  /// Upaniṣadic prose mantra, mahāvākya, or aphoristic sūtra chanted in clause-by-clause svādhyāya cadence.
  upanishadicMantraOrSutra,
}

/// Parsed structural representation of a Sanskrit verse or mantra for authentic recitation.
class SanskritVerseStructure {
  const SanskritVerseStructure({
    required this.speakerHeader,
    required this.ardhaShlokas,
    required this.padas,
    required this.meter,
    required this.totalAksharas,
    required this.geminiTranscript,
    required this.deviceTranscript,
    this.vagdhenuTranscript = '',
  });

  /// Optional speaker attribution (e.g., `श्रीभगवानुवाच`, `अर्जुन उवाच`, `सञ्जय उवाच`).
  final String? speakerHeader;

  /// Half-verse (*ardha-śloka*) or clause (*khaṇḍa*) segments.
  final List<String> ardhaShlokas;

  /// Metrical quarters (*pādas*) or rhythmic sub-lines across the verse.
  final List<String> padas;

  /// Identified metrical form (*chandas*) or mantra structure.
  final SanskritChantMeter meter;

  /// Total counted Devanāgarī syllabic nuclei (*akṣaras*) in the verse body.
  final int totalAksharas;

  /// Verbatim Devanāgarī transcript structured with pāda line breaks, dandas, and inline pause tags for Gemini 3.8 TTS.
  final String geminiTranscript;

  /// Clean comma-paused Devanāgarī transcript for offline device TTS.
  final String deviceTranscript;

  /// Clean danda-delimited Devanāgarī transcript for local Vāgdhenu meter-aware chant synthesis.
  final String vagdhenuTranscript;

  bool get hasSpeakerHeader =>
      speakerHeader != null && speakerHeader!.trim().isNotEmpty;

  /// Recommended Vāgdhenu meter argument (`__auto__`, or `'anuṣṭubh'` when a
  /// speaker invocation line would otherwise skew Vāgdhenu's syllable count).
  String get vagdhenuMeterHint =>
      hasSpeakerHeader && meter == SanskritChantMeter.anustubhShloka
      ? 'anuṣṭubh'
      : '__auto__';
}

/// Voice checkpoints supported by the local Vāgdhenu FastAPI server (`/api/tts`).
class VagdhenuVoice {
  const VagdhenuVoice({
    required this.id,
    required this.label,
    required this.devanagari,
    required this.role,
  });

  final String id;
  final String label;
  final String devanagari;
  final String role;

  String get subtitle => '$devanagari · $role';

  static const String defaultId = 'steer';

  static const List<VagdhenuVoice> all = [
    VagdhenuVoice(
      id: 'steer',
      label: 'Steer',
      devanagari: 'वाग्धेनु',
      role: 'Default Metered Chant',
    ),
    VagdhenuVoice(
      id: 'armA',
      label: 'Arm-A',
      devanagari: 'वाग्धेनु-अ',
      role: 'Alternate Chant Timbre',
    ),
  ];

  static String normalizeId(String? raw) {
    final trimmed = (raw ?? '').trim().toLowerCase();
    return trimmed == 'arma' ? 'armA' : defaultId;
  }

  static VagdhenuVoice byId(String? raw) {
    final normalized = normalizeId(raw);
    return all.firstWhere((v) => v.id == normalized, orElse: () => all.first);
  }
}

/// Snapshot of a Vāgdhenu server's `/api/status` health endpoint.
class VagdhenuServerStatus {
  const VagdhenuServerStatus({
    required this.isReachable,
    required this.status,
    this.resolvedBaseUrl,
    this.label,
    this.device,
    this.gpuName,
    this.error,
    this.meters = const [],
  });

  final bool isReachable;
  final String status;
  final String? resolvedBaseUrl;
  final String? label;
  final String? device;
  final String? gpuName;
  final String? error;
  final List<String> meters;

  bool get isReady => isReachable && status == 'ready';
  bool get isLoading => isReachable && status == 'loading';
}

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
      geminiVoice: 'Sulafat',
    ),
    SanskritReciterVoice(
      id: 'Gargi',
      label: 'Gārgī',
      devanagari: 'गार्गी',
      role: 'Gentle Meditative Voice',
      geminiVoice: 'Vindemiatrix',
    ),
  ];

  static String normalizeId(String? raw) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty) return defaultId;
    final lower = trimmed.toLowerCase();
    return switch (lower) {
      'kore' || 'maitreyi' || 'maitreyī' || 'मैत्रेयी' => 'Maitreyi',
      'orus' || 'vasistha' || 'vasiṣṭha' || 'वसिष्ठ' => 'Vasistha',
      'puck' || 'sulafat' || 'ananda' || 'ānanda' || 'आनन्द' => 'Ananda',
      'zephyr' || 'vindemiatrix' || 'gargi' || 'gārgī' || 'गार्गी' => 'Gargi',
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
    return all.firstWhere((r) => r.id == normalized, orElse: () => all.first);
  }
}

class SanskritSpeechService with ChangeNotifier {
  SanskritSpeechService({
    FlutterTts? flutterTts,
    AudioPlayer? audioPlayer,
    http.Client? httpClient,
    this.enableBackgroundTanpura = true,
  }) : _flutterTts = flutterTts,
       _audioPlayer = audioPlayer,
       _httpClient = httpClient ?? http.Client() {
    if (flutterTts != null) _initFlutterTts();
    if (audioPlayer != null) _initAudioPlayer();
  }

  final bool enableBackgroundTanpura;
  bool _disposed = false;

  static const String engineDevice = 'Device TTS';
  static const String engineAi = 'AI powered TTS';
  static const String engineVagdhenu = 'Vagdhenu TTS';
  static const String sourceOnlineAtmadeep = 'From Online Atmadeep';
  static const String defaultVagdhenuBaseUrl = 'http://127.0.0.1:7860';
  static const String defaultVagdhenuCloudflareUrl =
      'https://difficulties-luggage-tahoe-runtime.trycloudflare.com';
  static const String tanpuraAssetPath = 'audio/tanpura_chant_bg.mp3';

  /// Canonical GitHub Raw URL for a Shloka Vaani `.ogg` audio clip hosted under
  /// `cloud_data/audio/shloka_vaani/`. Streamed on demand without saving locally.
  static String cloudShlokaAudioUrl({
    required String scriptureId,
    required int chapterNumber,
    required int verseNumber,
    String ext = 'ogg',
  }) {
    final sc = scriptureId.trim();
    final ch = chapterNumber.clamp(0, 99).toString().padLeft(2, '0');
    final vs = verseNumber.clamp(0, 999).toString().padLeft(3, '0');
    return '${CloudAssetManager.githubRawBaseUrl}/audio/shloka_vaani/$sc/${sc}_${ch}_$vs.$ext';
  }
  static const double _tanpuraBaseVolume = 0.28;

  /// Normalizes persisted or legacy engine labels to one of the canonical names.
  static String normalizeEngineName(String? raw) {
    final trimmed = (raw ?? '').trim().toLowerCase();
    if (trimmed.contains('vagdhenu')) return engineVagdhenu;
    if (trimmed == 'gemini ai voice' || trimmed == 'ai powered tts') {
      return engineAi;
    }
    return engineDevice;
  }

  /// Returns true when [currentEngine] (including legacy aliases) matches [optionEngine].
  static bool isEngineSelected(String currentEngine, String optionEngine) =>
      normalizeEngineName(currentEngine) == normalizeEngineName(optionEngine);

  /// Maps AtmaDeepa's pace setting to Vāgdhenu's `/api/tts` `speed` multiplier.
  static double vagdhenuSpeedForPace(String pace) =>
      switch (pace.toLowerCase()) {
        'slow' => 0.70,
        'balanced' => 0.80,
        'quick' => 1.00,
        _ => 1.00,
      };

  /// Normalizes a configured Vāgdhenu base URL and adds the Android emulator
  /// host loopback alias (`10.0.2.2`) when targeting localhost on Android.
  static List<String> candidateVagdhenuBaseUrls(
    String? configuredUrl, {
    bool? isAndroidOverride,
  }) {
    final trimmed = (configuredUrl ?? '').trim().replaceAll(RegExp(r'/+$'), '');
    final primary = trimmed.isEmpty ? defaultVagdhenuBaseUrl : trimmed;
    final candidates = <String>[primary];

    final isAndroid = isAndroidOverride ?? (!kIsWeb && Platform.isAndroid);
    if (isAndroid) {
      final parsed = Uri.tryParse(primary);
      if (parsed != null &&
          (parsed.host == '127.0.0.1' || parsed.host == 'localhost')) {
        candidates.add(parsed.replace(host: '10.0.2.2').toString());
      }
    }
    return candidates;
  }

  /// Builds a deduplicated list of candidate Vāgdhenu base URLs across
  /// loopback, Android emulator host loopback, [configuredUrl], and `/24`
  /// subnets derived from [localIpv4Addresses].
  static List<String> buildSubnetProbeUrls(
    Iterable<String> localIpv4Addresses, {
    int port = 7860,
    String? configuredUrl,
    bool? isAndroidOverride,
  }) {
    final seen = <String>{};
    final urls = <String>[];

    void addUrl(String raw) {
      final normalized = raw.trim().replaceAll(RegExp(r'/+$'), '');
      if (normalized.isNotEmpty && seen.add(normalized)) {
        urls.add(normalized);
      }
    }

    for (final url in candidateVagdhenuBaseUrls(
      configuredUrl,
      isAndroidOverride: isAndroidOverride,
    )) {
      addUrl(url);
    }
    addUrl('http://127.0.0.1:$port');
    addUrl('http://localhost:$port');
    final isAndroid = isAndroidOverride ?? (!kIsWeb && Platform.isAndroid);
    if (isAndroid) {
      addUrl('http://10.0.2.2:$port');
    }

    for (final ip in localIpv4Addresses) {
      final parts = ip.trim().split('.');
      if (parts.length != 4) continue;
      final octets = parts.map(int.tryParse).toList();
      if (octets.any((o) => o == null || o < 0 || o > 255)) continue;
      addUrl('http://${ip.trim()}:$port');
      final prefix = '${octets[0]}.${octets[1]}.${octets[2]}';
      for (var hostOctet = 1; hostOctet <= 254; hostOctet++) {
        addUrl('http://$prefix.$hostOctet:$port');
      }
    }
    return urls;
  }

  static String describeHostLabel(String baseUrl) {
    final host = Uri.tryParse(baseUrl)?.host ?? baseUrl;
    if (host == '127.0.0.1' || host == 'localhost') {
      return 'This Device ($host)';
    }
    if (host == '10.0.2.2') {
      return 'Host PC (Emulator 10.0.2.2)';
    }
    return 'Network Host ($host)';
  }

  FlutterTts? _flutterTts;
  AudioPlayer? _audioPlayer;
  AudioPlayer? _tanpuraPlayer;
  Timer? _tanpuraFadeTimer;
  bool _tanpuraActive = false;
  bool _continuousTanpuraSession = false;
  bool get isContinuousSession => _continuousTanpuraSession;
  bool get isTanpuraActive => _tanpuraActive;
  int _playbackToken = 0;
  int _audioPlayerToken = 0;
  int _completedAudioToken = -1;
  int _ttsToken = 0;
  void Function(String verseId)? onVerseCompletedNaturally;
  final http.Client _httpClient;

  bool _isPlaying = false;
  bool get isPlaying => _isPlaying;

  bool _isPaused = false;
  bool get isPaused => _isPaused;

  /// Whether there is an active recitation session (playing, synthesizing, or paused).
  bool get hasActiveSession =>
      (_isPlaying || _isProcessing || _isPaused) && _activeVerseId != null;

  String? _lastDeviceText;
  String? _lastDevicePace;
  String? _lastDeviceLanguageCode;
  bool _lastDeviceWasProse = false;

  void _clearDeviceReplayState() {
    _lastDeviceText = null;
    _lastDevicePace = null;
    _lastDeviceLanguageCode = null;
    _lastDeviceWasProse = false;
  }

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
  }) => speakProse(text: text, languageCode: languageCode, id: id, pace: pace);

  bool _isProcessing = false;
  bool get isProcessing => _isProcessing;

  String? _activeVerseId;
  String? get activeVerseId => _activeVerseId;

  String? _activeEngineUsed;
  String? get activeEngineUsed => _activeEngineUsed;

  String? _lastError;
  String? get lastError => _lastError;

  void clearError() {
    _lastError = null;
  }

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
        if (_ttsToken != _playbackToken) return;
        _isPlaying = true;
        notifyListeners();
      });

      tts.setCompletionHandler(() {
        if (_ttsToken != _playbackToken) return;
        final completedId = _activeVerseId;
        _onPlaybackComplete();
        if (_continuousTanpuraSession && completedId != null) {
          onVerseCompletedNaturally?.call(completedId);
        }
      });

      tts.setCancelHandler(() {
        if (_ttsToken != _playbackToken) return;
        _onPlaybackComplete();
      });

      tts.setErrorHandler((dynamic msg) {
        if (_ttsToken != _playbackToken) return;
        debugPrint('SanskritSpeechService FlutterTTS error: $msg');
        _lastError ??=
            'Device TTS is not available on this device. Please check your device TTS settings.';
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
      unawaited(
        player
            .setAudioContext(
              AudioContext(
                android: const AudioContextAndroid(
                  isSpeakerphoneOn: false,
                  stayAwake: false,
                  contentType: AndroidContentType.speech,
                  usageType: AndroidUsageType.media,
                  audioFocus: AndroidAudioFocus.none,
                ),
                iOS: AudioContextIOS(
                  category: AVAudioSessionCategory.playback,
                  options: const {AVAudioSessionOptions.mixWithOthers},
                ),
              ),
            )
            .catchError((_) {}),
      );
      player.onPlayerStateChanged.listen((state) {
        if (_audioPlayerToken != _playbackToken) return;
        if (state == PlayerState.playing) {
          _isPlaying = true;
          _isPaused = false;
          notifyListeners();
        } else if (state == PlayerState.paused) {
          _isPlaying = false;
          _isPaused = true;
          notifyListeners();
        } else if (state == PlayerState.completed) {
          _handleAudioCompleted();
        } else if (state == PlayerState.stopped) {
          if (!_tanpuraActive && !_continuousTanpuraSession && !_isPaused) {
            _onPlaybackComplete();
          }
        }
      });
      player.onPlayerComplete.listen((_) {
        if (_audioPlayerToken != _playbackToken) return;
        _handleAudioCompleted();
      });
    } catch (e) {
      debugPrint('Error setting AudioPlayer listener: $e');
    }
  }

  void _handleAudioCompleted() {
    if (_completedAudioToken == _audioPlayerToken) return;
    _completedAudioToken = _audioPlayerToken;
    final completedId = _activeVerseId;
    if (_continuousTanpuraSession) {
      _onPlaybackComplete();
      if (completedId != null) {
        onVerseCompletedNaturally?.call(completedId);
      }
    } else if (_tanpuraActive) {
      // Keep isPlaying/activeVerseId true until the 3s tanpura taper finishes.
      _fadeOutTanpuraAndStop();
    } else {
      _onPlaybackComplete();
    }
  }

  void _onPlaybackComplete() {
    _isProcessing = false;
    _isPlaying = false;
    _isPaused = false;
    _activeVerseId = null;
    _activeEngineUsed = null;
    _clearDeviceReplayState();
    if (!_disposed) {
      notifyListeners();
    }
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

  static const int maxCachedChantFiles = 10;

  Future<Directory> _getCacheDirectory() async {
    if (_cacheDir != null) return _cacheDir!;
    Directory dir;
    try {
      final temp = await getTemporaryDirectory();
      dir = Directory('${temp.path}/chanting_audio');
    } catch (_) {
      final base = await getApplicationDocumentsDirectory();
      dir = Directory('${base.path}/chanting_audio');
    }
    if (await dir.exists()) {
      // Fresh app session: dispose any leftover chant files from a previous run.
      await _deleteAllFilesInDir(dir);
    } else {
      await dir.create(recursive: true);
    }
    _cacheDir = dir;
    return dir;
  }

  Future<void> _deleteAllFilesInDir(Directory dir) async {
    try {
      if (!await dir.exists()) return;
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is File) {
          try {
            await entity.delete();
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  Future<void> _touchCachedFile(File file) async {
    try {
      await file.setLastModified(DateTime.now());
    } catch (_) {}
  }

  /// Keeps at most [maxCachedChantFiles] (10) audio files in the session cache,
  /// evicting the least-recently-used files first.
  Future<void> _enforceChantCacheLimit({File? keepFile}) async {
    try {
      final dir = _cacheDir ?? await _getCacheDirectory();
      if (!await dir.exists()) return;
      final wavFiles = <({File file, DateTime modified})>[];
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is File && entity.path.endsWith('.wav')) {
          try {
            final stat = await entity.stat();
            wavFiles.add((file: entity, modified: stat.modified));
          } catch (_) {}
        }
      }
      if (wavFiles.length <= maxCachedChantFiles) return;
      wavFiles.sort((a, b) => b.modified.compareTo(a.modified));
      final keepPath = keepFile?.path;
      var kept = 0;
      for (final entry in wavFiles) {
        if (keepPath != null && entry.file.path == keepPath) {
          kept++;
          continue;
        }
        if (kept < maxCachedChantFiles) {
          kept++;
          continue;
        }
        try {
          await entry.file.delete();
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('Chant cache prune error: $e');
    }
  }

  /// Disposes all cached chant audio files (called when the app closes or
  /// the speech service is disposed).
  Future<void> clearChantCache() async {
    if (_cacheDir != null) {
      await _deleteAllFilesInDir(_cacheDir!);
    } else {
      try {
        final temp = await getTemporaryDirectory();
        await _deleteAllFilesInDir(Directory('${temp.path}/chanting_audio'));
      } catch (_) {}
    }
    try {
      final docs = await getApplicationDocumentsDirectory();
      await _deleteAllFilesInDir(Directory('${docs.path}/chanting_audio'));
    } catch (_) {}
  }

  /// Test-friendly helper to register a cache directory override.
  @visibleForTesting
  void setCacheDirectoryForTesting(Directory dir) {
    _cacheDir = dir;
  }

  /// Test-friendly helper to invoke LRU cache pruning directly.
  @visibleForTesting
  Future<void> enforceChantCacheLimitForTesting({File? keepFile}) =>
      _enforceChantCacheLimit(keepFile: keepFile);

  /// Counts Devanāgarī syllabic nuclei (*akṣaras*) in [segment].
  ///
  /// Each independent vowel (`अ`–`औ`, `ऋ`, `ॠ`, `ऌ`, `ॡ`) and each consonant
  /// not followed by an explicit *virāma/halanta* (`्`) forms one *akṣara*.
  static int countDevanagariAksharas(String segment) {
    var count = 0;
    final runes = segment.runes.toList();
    for (var i = 0; i < runes.length; i++) {
      final r = runes[i];
      // Independent Devanagari vowels (अ-औ, ऋ, ॠ, ऌ, ॡ)
      final isIndependentVowel =
          (r >= 0x0904 && r <= 0x0914) || (r >= 0x0960 && r <= 0x0961);
      if (isIndependentVowel) {
        count++;
        continue;
      }
      // Devanagari consonants (क-ह and Nukta forms क़-य़)
      final isConsonant =
          (r >= 0x0915 && r <= 0x0939) || (r >= 0x0958 && r <= 0x095F);
      if (isConsonant) {
        var j = i + 1;
        // Skip optional Nukta (़)
        if (j < runes.length && runes[j] == 0x093C) {
          j++;
        }
        // If followed by Virama / Halanta (्), this consonant is part of a
        // conjunct cluster or final halanta and does not carry its own vowel nucleus.
        if (j < runes.length && runes[j] == 0x094D) {
          continue;
        }
        count++;
      }
    }
    return count;
  }

  /// Splits a single-line *ardha-śloka* into two metrical *pādas* at the word
  /// boundary closest to the *akṣara* midpoint (*yati*) when long enough.
  static List<String> _splitArdhaShlokaIntoPadas(String ardha) {
    final trimmed = ardha.trim();
    if (trimmed.isEmpty) return const [];
    if (trimmed.contains('\n')) {
      return trimmed
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();
    }
    final total = countDevanagariAksharas(trimmed);
    if (total < 12) return [trimmed];

    final words = trimmed.split(RegExp(r'\s+'));
    if (words.length < 2) return [trimmed];

    final target = total / 2.0;
    var bestSplitIndex = 1;
    var bestDiff = double.infinity;
    var runningAksharas = 0;

    for (var i = 0; i < words.length - 1; i++) {
      runningAksharas += countDevanagariAksharas(words[i]);
      final diff = (runningAksharas - target).abs();
      if (diff < bestDiff) {
        bestDiff = diff;
        bestSplitIndex = i + 1;
      }
    }

    final pada1 = words.sublist(0, bestSplitIndex).join(' ').trim();
    final pada2 = words.sublist(bestSplitIndex).join(' ').trim();
    if (pada1.isEmpty || pada2.isEmpty) return [trimmed];
    return [pada1, pada2];
  }

  /// Analyzes a raw Sanskrit passage to identify speaker attributions (*uvāca*),
  /// *ardha-ślokas* (half-verses), *pādas* (metrical quarters), *akṣara* count,
  /// and metrical form (*chandas*), producing structured transcripts for both
  /// Gemini 3.8 TTS and offline device TTS.
  static SanskritVerseStructure analyzeVerseStructure(String rawText) {
    // 1. Remove parenthesized/bracketed glosses, variant notes, and editorial markers
    var cleaned = rawText
        .replaceAll(RegExp(r'\([^)]*\)'), ' ')
        .replaceAll(RegExp(r'\[[^\]]*\]'), ' ');

    // 2. Normalize Vedic Devanagari nasal (ꣳ -> ं), strip Vedic cantillation marks
    //    that can confuse neural TTS tokenizers, and normalize ASCII pipes to dandas
    cleaned = cleaned
        .replaceAll('\uA8F3', 'ं')
        .replaceAll(RegExp(r'[\u0951-\u0954\u1CD0-\u1CFF]'), '')
        .replaceAll('||', '॥')
        .replaceAll('|', '।');

    // 3. Strip verse/chapter numbers enclosed in dandas (e.g., ॥३- १॥, ॥ ३.२ ॥, । १ ।)
    //    as well as standalone digits (Devanagari ०-९ and Western 0-9)
    cleaned = cleaned
        .replaceAll(
          RegExp(
            r'॥\s*[\d\u0966-\u096f]+(?:\s*[-.:/]\s*[\d\u0966-\u096f]+)*\s*॥',
          ),
          '॥',
        )
        .replaceAll(
          RegExp(
            r'।\s*[\d\u0966-\u096f]+(?:\s*[-.:/]\s*[\d\u0966-\u096f]+)*\s*।',
          ),
          '।',
        )
        .replaceAll(RegExp(r'[\d\u0966-\u096f]+'), ' ')
        .replaceAll(RegExp(r'॥\s*[-.:]+\s*॥'), '॥')
        .replaceAll(RegExp(r'।\s*[-.:]+\s*।'), '।')
        .replaceAll(RegExp(r'॥(\s*॥)+'), '॥')
        .replaceAll(RegExp(r'।(\s*।)+'), '।')
        .trim();

    if (cleaned.isEmpty) {
      return const SanskritVerseStructure(
        speakerHeader: null,
        ardhaShlokas: [],
        padas: [],
        meter: SanskritChantMeter.upanishadicMantraOrSutra,
        totalAksharas: 0,
        geminiTranscript: '',
        deviceTranscript: '',
      );
    }

    // 4. Identify leading speaker invocation (*uvāca* / *ūcuḥ* header), e.g.,
    //    "श्रीभगवानुवाच", "अर्जुन उवाच", "सञ्जय उवाच", "धृतराष्ट्र उवाच", "ऋषय ऊचुः"
    String? speakerHeader;
    var body = cleaned;
    final uvacaMatch = RegExp(
      r'^\s*((?:श्री)?[^\s।॥\n:-]{1,25}(?:\s+[^\s।॥\n:-]{1,20})?\s*(?:उवाच|नुवाच|ऊचुः)|(?:श्री)?[^\s।॥\n:-]{2,30}(?:उवाच|नुवाच|ऊचुः))\s*(?:[।॥:-]+\s*|\n+\s*|\s+)',
    ).firstMatch(cleaned);

    if (uvacaMatch != null) {
      final candidateHeader = uvacaMatch.group(1)?.trim() ?? '';
      final remaining = cleaned.substring(uvacaMatch.end).trim();
      // Only treat as a standalone speaker header if the header itself is short
      // (<= 10 akṣaras) and genuine verse content remains after it.
      if (candidateHeader.isNotEmpty &&
          remaining.isNotEmpty &&
          countDevanagariAksharas(candidateHeader) <= 10) {
        speakerHeader = candidateHeader;
        body = remaining;
      }
    }

    // 5. Strip trailing punctuation/dandas from body so we can inspect internal segments cleanly
    final hadDanda = body.contains('।') || body.contains('॥');
    final bodyCore = body.replaceAll(RegExp(r'[\s॥।.\-]+$'), '').trim();

    // 6. Split into ardha-ślokas (half-verses) or mantra clauses by single/double dandas
    final rawSegments = bodyCore
        .split(RegExp(r'\s*[॥।]\s*'))
        .map((s) => s.replaceAll(RegExp(r'[ \t\r]+'), ' ').trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final ardhaShlokas = rawSegments.isEmpty && bodyCore.isNotEmpty
        ? <String>[bodyCore]
        : rawSegments;

    // 7. Derive metrical pādas and count akṣaras
    final padas = <String>[];
    final ardhaAksharaCounts = <int>[];
    var totalAksharas = 0;

    for (final ardha in ardhaShlokas) {
      final count = countDevanagariAksharas(ardha);
      ardhaAksharaCounts.add(count);
      totalAksharas += count;
      padas.addAll(_splitArdhaShlokaIntoPadas(ardha));
    }

    // 8. Classify chandas / verse structure based on ardha-śloka symmetry and akṣara count
    final SanskritChantMeter meter;
    if (ardhaShlokas.length >= 2 &&
        ardhaAksharaCounts.every((c) => c >= 14 && c <= 18)) {
      meter = SanskritChantMeter.anustubhShloka;
    } else if (ardhaShlokas.length >= 2 &&
        ardhaAksharaCounts.every((c) => c >= 20 && c <= 26)) {
      meter = SanskritChantMeter.tristubhJagatiShloka;
    } else if (ardhaShlokas.length >= 2 && hadDanda) {
      meter = SanskritChantMeter.otherMetricalShloka;
    } else {
      meter = SanskritChantMeter.upanishadicMantraOrSutra;
    }

    // 9. Build Device TTS transcript (comma-separated pauses, no inline XML/angle tags)
    final deviceParts = <String>[
      ?speakerHeader,
      for (final ardha in ardhaShlokas)
        ardha.replaceAll('\n', ' ').replaceAll(RegExp(r'\s+'), ' ').trim(),
    ];
    final deviceTranscript = deviceParts
        .where((s) => s.isNotEmpty)
        .join(', ')
        .replaceAll(RegExp(r'[,\s]+$'), '')
        .trim();

    // 10. Build Gemini 3.8 TTS & Vāgdhenu verbatim Devanāgarī transcripts.
    //     Keep each ardha-śloka on one continuous line so the voice maintains
    //     a smooth, unbroken melodic pitch contour without resetting every few words.
    final geminiBuffer = StringBuffer();
    final vagdhenuBuffer = StringBuffer();
    if (speakerHeader != null) {
      geminiBuffer.write('$speakerHeader । <short pause>\n');
      vagdhenuBuffer.write('$speakerHeader ।\n');
    }
    for (var i = 0; i < ardhaShlokas.length; i++) {
      final smoothArdha = ardhaShlokas[i]
          .replaceAll('\n', ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      geminiBuffer.write(smoothArdha);
      vagdhenuBuffer.write(smoothArdha);
      final isLastArdha = i == ardhaShlokas.length - 1;
      if (isLastArdha) {
        geminiBuffer.write(' ॥');
        vagdhenuBuffer.write(' ॥');
      } else if (i % 2 == 1) {
        // End of a full two-hemistich śloka inside a multi-verse passage
        geminiBuffer.write(' ॥ <long pause>\n');
        vagdhenuBuffer.write(' ॥\n');
      } else {
        // End of the first ardha-śloka (half-verse)
        geminiBuffer.write(' । <short pause>\n');
        vagdhenuBuffer.write(' ।\n');
      }
    }
    final geminiTranscript = geminiBuffer.toString().trim();
    final vagdhenuTranscript = vagdhenuBuffer.toString().trim();

    return SanskritVerseStructure(
      speakerHeader: speakerHeader,
      ardhaShlokas: ardhaShlokas,
      padas: padas,
      meter: meter,
      totalAksharas: totalAksharas,
      geminiTranscript: geminiTranscript,
      deviceTranscript: deviceTranscript,
      vagdhenuTranscript: vagdhenuTranscript,
    );
  }

  /// Builds a concise, acoustically focused `speech_metadata.style` instruction
  /// for Gemini 3.8 Flash TTS (`gemini-3.8-flash-tts`), avoiding verbose
  /// multi-paragraph rules that cause pitch drift and vocal flutter.
  static String buildGeminiChantStyle({
    required SanskritVerseStructure structure,
    required String voice,
    required String pace,
  }) {
    final speedInstruction = switch (pace.toLowerCase()) {
      'slow' => 'speaking slowly and spaciously',
      'quick' => 'speaking smoothly at a calm, flowing pace',
      _ => 'speaking steadily at an unhurried, measured pace',
    };

    final meterCue = switch (structure.meter) {
      SanskritChantMeter.anustubhShloka =>
        'classical 4-pada Anushthubh Sanskrit shloka chanting',
      SanskritChantMeter.tristubhJagatiShloka =>
        'classical 4-pada Trishtubh Sanskrit shloka chanting',
      SanskritChantMeter.otherMetricalShloka =>
        'classical metrical Sanskrit shloka chanting',
      SanskritChantMeter.upanishadicMantraOrSutra =>
        'meditative Upanishadic Sanskrit mantra chanting',
    };

    final speakerCue = structure.hasSpeakerHeader
        ? 'calm introductory speaker line followed by '
        : '';

    return '$speedInstruction, $speakerCue$meterCue in traditional Indian temple parayana style; '
        'steady, even pitch with minimal pitch variation, calm drone-centered monotone-chanting inflection around F major (Sa = F3/F4), '
        'measured laghu-guru metrical rhythm, resonant voice, and clear classical Sanskrit pronunciation with natural breath pauses at dandas';
  }

  /// Clean Sanskrit text specifically for chanting prosody.
  static String prepareForChanting(String text, {bool forDeviceTts = true}) {
    final structure = analyzeVerseStructure(text);
    return forDeviceTts
        ? structure.deviceTranscript
        : structure.geminiTranscript;
  }

  /// Checks whether the local Vāgdhenu FastAPI server is reachable and ready.
  Future<VagdhenuServerStatus> checkVagdhenuStatus({String? baseUrl}) async {
    String? lastError;
    for (final base in candidateVagdhenuBaseUrls(baseUrl)) {
      final result = await _probeVagdhenuStatusUrl(
        base,
        timeout: const Duration(seconds: 4),
      );
      if (result.isReachable) return result;
      lastError = result.error;
    }
    return VagdhenuServerStatus(
      isReachable: false,
      status: 'unreachable',
      error: lastError ?? 'Server unreachable',
    );
  }

  Future<VagdhenuServerStatus> _probeVagdhenuStatusUrl(
    String baseUrl, {
    Duration timeout = const Duration(milliseconds: 2200),
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/api/status');
      final response = await _httpClient.get(uri).timeout(timeout);
      if (response.statusCode != 200) {
        return VagdhenuServerStatus(
          isReachable: false,
          status: 'unreachable',
          resolvedBaseUrl: baseUrl,
          label: describeHostLabel(baseUrl),
          error: 'HTTP ${response.statusCode}',
        );
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic> || decoded['model'] is! Map) {
        return VagdhenuServerStatus(
          isReachable: false,
          status: 'unreachable',
          resolvedBaseUrl: baseUrl,
          label: describeHostLabel(baseUrl),
          error: 'Not a Vāgdhenu server',
        );
      }
      final model = Map<String, dynamic>.from(decoded['model'] as Map);
      final hardware = decoded['hardware'] is Map
          ? Map<String, dynamic>.from(decoded['hardware'] as Map)
          : const <String, dynamic>{};
      final meters =
          (decoded['meters'] is List ? decoded['meters'] as List : const [])
              .map((e) => e.toString())
              .toList();
      return VagdhenuServerStatus(
        isReachable: true,
        status: model['status']?.toString() ?? 'unknown',
        resolvedBaseUrl: baseUrl,
        label: describeHostLabel(baseUrl),
        device: model['device']?.toString(),
        gpuName: hardware['gpu_name']?.toString(),
        error: model['error']?.toString(),
        meters: meters,
      );
    } catch (e) {
      return VagdhenuServerStatus(
        isReachable: false,
        status: 'unreachable',
        resolvedBaseUrl: baseUrl,
        label: describeHostLabel(baseUrl),
        error: e.toString(),
      );
    }
  }

  static Future<bool> _defaultTcpProbe(String host, int port) async {
    try {
      final socket = await Socket.connect(
        host,
        port,
        timeout: const Duration(milliseconds: 350),
      );
      socket.destroy();
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<List<String>> _defaultLocalIpv4Provider() async {
    if (kIsWeb) return const [];
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      return [
        for (final iface in interfaces)
          for (final addr in iface.addresses) addr.address,
      ];
    } catch (_) {
      return const [];
    }
  }

  /// Scans loopback, emulator host aliases, and active `/24` LAN subnets for
  /// reachable Vāgdhenu TTS servers.
  Future<List<VagdhenuServerStatus>> discoverVagdhenuHosts({
    String? configuredUrl,
    int defaultPort = 7860,
    Future<List<String>> Function()? localIpv4Provider,
    Future<bool> Function(String host, int port)? tcpProbe,
  }) async {
    final parsedConfigured = Uri.tryParse((configuredUrl ?? '').trim());
    final effectivePort =
        (parsedConfigured != null && parsedConfigured.hasPort)
        ? parsedConfigured.port
        : defaultPort;

    final localIps =
        await (localIpv4Provider ?? _defaultLocalIpv4Provider)();
    final candidateUrls = buildSubnetProbeUrls(
      localIps,
      port: effectivePort,
      configuredUrl: configuredUrl,
    );

    final probe = tcpProbe ?? _defaultTcpProbe;
    final openUrls = <String>[];
    const batchSize = 48;

    for (var i = 0; i < candidateUrls.length; i += batchSize) {
      final batch = candidateUrls.sublist(
        i,
        (i + batchSize > candidateUrls.length)
            ? candidateUrls.length
            : i + batchSize,
      );
      final checks = await Future.wait(
        batch.map((url) async {
          final uri = Uri.tryParse(url);
          if (uri == null || uri.host.isEmpty) return null;
          if (kIsWeb || uri.scheme == 'https') return url;
          final port = uri.hasPort ? uri.port : effectivePort;
          final open = await probe(uri.host, port);
          return open ? url : null;
        }),
      );
      for (final hit in checks) {
        if (hit != null) openUrls.add(hit);
      }
    }

    final statuses = await Future.wait(
      openUrls.map((url) => _probeVagdhenuStatusUrl(url)),
    );
    final found = statuses.where((s) => s.isReachable).toList();

    final hasLoopbackIp = found.any(
      (s) => Uri.tryParse(s.resolvedBaseUrl ?? '')?.host == '127.0.0.1',
    );
    final filtered = found.where((s) {
      if (!hasLoopbackIp) return true;
      return Uri.tryParse(s.resolvedBaseUrl ?? '')?.host != 'localhost';
    }).toList();

    filtered.sort((a, b) {
      if (a.isReady != b.isReady) return a.isReady ? -1 : 1;
      return (a.resolvedBaseUrl ?? '').compareTo(b.resolvedBaseUrl ?? '');
    });
    return filtered;
  }

  /// Starts a continuous listening session (Grantha Vaani) where the Tanpura
  /// drone loops uninterrupted across verse transitions and Next/Prev skips.
  Future<void> startContinuousSession({bool tanpuraEnabled = true}) async {
    _continuousTanpuraSession = true;
    if (tanpuraEnabled) {
      await _startTanpuraBackground();
    }
    if (!_disposed) notifyListeners();
  }

  /// Toggles the background Tanpura during an active continuous session.
  Future<void> setContinuousTanpuraEnabled(bool enabled) async {
    if (!_continuousTanpuraSession) return;
    if (enabled) {
      await _startTanpuraBackground();
    } else {
      await _stopTanpuraImmediately();
    }
    if (!_disposed) notifyListeners();
  }

  /// Interrupts only the currently speaking/synthesizing verse voice without
  /// stopping the continuous Tanpura drone.
  Future<void> stopVoiceOnly() async {
    _playbackToken++;
    _isProcessing = false;
    _isPlaying = false;
    _isPaused = false;
    _activeVerseId = null;
    _activeEngineUsed = null;
    _clearDeviceReplayState();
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
    if (!_disposed) {
      notifyListeners();
    }
  }

  /// Ends an active continuous listening session, stopping voice and optionally
  /// fading out the Tanpura drone.
  Future<void> endContinuousSession({bool fadeOut = false}) async {
    _continuousTanpuraSession = false;
    _playbackToken++;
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
    if (fadeOut && _tanpuraActive) {
      _fadeOutTanpuraAndStop();
    } else {
      await _stopTanpuraImmediately();
      _onPlaybackComplete();
    }
  }

  /// Plays the given Sanskrit verse chanting using the selected [speechEngine].
  ///
  /// Does NOT fall back to another engine on failure; instead sets [lastError]
  /// with a user-friendly message and returns `false` (and `null` vs error string
  /// is surfaced by [AppController.playVerseChant]).
  Future<bool> speakVerse({
    required String verseId,
    required String sanskritText,
    required String speechEngine,
    required String speechVoice,
    required String pace,
    String? apiKey,
    String vagdhenuBaseUrl = defaultVagdhenuBaseUrl,
    String vagdhenuVoice = VagdhenuVoice.defaultId,
    String vagdhenuMeter = '__auto__',
    int vagdhenuNfe = 12,
    int vagdhenuSeed = 60,
    String? scriptureId,
    int? chapterNumber,
    int? verseNumber,
    bool useOnlineAtmadeep = false,
    bool tanpuraEnabled = true,
    bool keepTanpuraAlive = false,
  }) async {
    final inContinuous = keepTanpuraAlive || _continuousTanpuraSession;
    if (inContinuous) {
      await stopVoiceOnly();
    } else {
      await stop();
    }
    _lastError = null;

    final token = ++_playbackToken;
    _activeVerseId = verseId;
    _isProcessing = true;
    _isPlaying = false;
    notifyListeners();

    final normalizedEngine = normalizeEngineName(speechEngine);

    if (inContinuous && tanpuraEnabled && !_tanpuraActive) {
      await _startTanpuraBackground();
    }

    if (normalizedEngine == engineVagdhenu) {
      if (tanpuraEnabled && !inContinuous) {
        await _startTanpuraBackground();
      }
      bool vagdhenuSuccess = false;
      if (useOnlineAtmadeep) {
        final cloudRes = await resolveOnlineAtmadeepAudioUrl(
          scriptureId: scriptureId,
          chapterNumber: chapterNumber,
          verseNumber: verseNumber,
        );
        if (cloudRes.url != null) {
          vagdhenuSuccess = await _playAudioSource(
            UrlSource(cloudRes.url!),
            verseId,
            delayForTanpura: !inContinuous,
            expectedToken: token,
          );
        } else {
          _lastError = cloudRes.error;
        }
      } else {
        vagdhenuSuccess = await _tryVagdhenuChant(
          verseId: verseId,
          sanskritText: sanskritText,
          baseUrl: vagdhenuBaseUrl,
          voice: vagdhenuVoice,
          pace: pace,
          meter: vagdhenuMeter,
          nfe: vagdhenuNfe,
          seed: vagdhenuSeed,
          expectedToken: token,
          delayForTanpura: !inContinuous,
        );
      }
      if (vagdhenuSuccess) {
        _activeEngineUsed = engineVagdhenu;
        _isProcessing = false;
        _isPlaying = true;
        notifyListeners();
        return true;
      }
      if (!inContinuous) {
        await _stopTanpuraImmediately();
      }
      if (_activeVerseId == verseId && token == _playbackToken) {
        _lastError ??=
            'Vagdhenu TTS is not available right now. Please check your settings or try again.';
        _onPlaybackComplete();
      }
      return false;
    }

    if (normalizedEngine == engineAi) {
      final key = (apiKey ?? '').trim();
      if (key.isEmpty) {
        if (!inContinuous) {
          await _stopTanpuraImmediately();
        }
        _lastError =
            'AI powered TTS is not available right now. Please check your AI settings.';
        if (_activeVerseId == verseId && token == _playbackToken) {
          _onPlaybackComplete();
        }
        return false;
      }
      if (tanpuraEnabled && !inContinuous) {
        await _startTanpuraBackground();
      }
      final aiSuccess = await _tryGeminiChant(
        verseId: verseId,
        sanskritText: sanskritText,
        voice: speechVoice,
        pace: pace,
        apiKey: key,
        expectedToken: token,
        delayForTanpura: !inContinuous,
      );
      if (aiSuccess) {
        _activeEngineUsed = engineAi;
        _isProcessing = false;
        _isPlaying = true;
        notifyListeners();
        return true;
      }
      if (!inContinuous) {
        await _stopTanpuraImmediately();
      }
      if (_activeVerseId == verseId && token == _playbackToken) {
        _lastError ??=
            'AI powered TTS is not available right now. Please try again later.';
        _onPlaybackComplete();
      }
      return false;
    }

    // Explicit Device TTS
    final deviceSuccess = await _playOfflineChant(
      sanskritText,
      pace,
      expectedToken: token,
    );
    if (!deviceSuccess) {
      if (_activeVerseId == verseId && token == _playbackToken) {
        _lastError ??=
            'Device TTS is not available on this device. Please install a Sanskrit or Hindi voice in device settings.';
        _onPlaybackComplete();
      }
      return false;
    }
    _activeEngineUsed = engineDevice;
    _isProcessing = false;
    _isPlaying = true;
    notifyListeners();
    return true;
  }

  /// Verifies that the canonical Shloka Vaani `.ogg` asset exists on AtmaDeepa
  /// Cloud via HTTP HEAD without downloading or persisting it on phone storage.
  Future<({String? url, String? error})> resolveOnlineAtmadeepAudioUrl({
    required String? scriptureId,
    required int? chapterNumber,
    required int? verseNumber,
  }) async {
    final sc = (scriptureId ?? '').trim();
    if (sc.isEmpty || chapterNumber == null || verseNumber == null) {
      return (
        url: null,
        error:
            'Missing scripture chapter/verse metadata for From Online Atmadeep audio.',
      );
    }
    final candidateUrl = cloudShlokaAudioUrl(
      scriptureId: sc,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
    );
    try {
      final resp = await _httpClient
          .head(Uri.parse(candidateUrl))
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        return (url: candidateUrl, error: null);
      }
      if (resp.statusCode == 404) {
        return (
          url: null,
          error:
              'Shloka Vaani audio not yet synced to Online Atmadeep for $sc $chapterNumber.$verseNumber.',
        );
      }
      return (
        url: null,
        error: 'From Online Atmadeep returned HTTP ${resp.statusCode}.',
      );
    } on TimeoutException {
      return (
        url: null,
        error: 'From Online Atmadeep timed out. Please check your connection.',
      );
    } catch (e) {
      return (
        url: null,
        error: 'Unable to stream From Online Atmadeep audio: $e',
      );
    }
  }

  Future<bool> _playCachedAudioFile(
    File file,
    String expectedVerseId, {
    bool delayForTanpura = false,
    int? expectedToken,
  }) =>
      _playAudioSource(
        DeviceFileSource(file.path),
        expectedVerseId,
        delayForTanpura: delayForTanpura,
        expectedToken: expectedToken,
      );

  Future<bool> _playAudioSource(
    Source source,
    String expectedVerseId, {
    bool delayForTanpura = false,
    int? expectedToken,
  }) async {
    if (_activeVerseId != expectedVerseId) return false;
    if (expectedToken != null && expectedToken != _playbackToken) return false;
    if (delayForTanpura && _tanpuraActive) {
      _isProcessing = false;
      _isPlaying = true;
      notifyListeners();
      await Future<void>.delayed(const Duration(seconds: 3));
      if (_activeVerseId != expectedVerseId ||
          _disposed ||
          (expectedToken != null && expectedToken != _playbackToken)) {
        return false;
      }
    }
    final player = _getAudioPlayer();
    if (player == null) {
      _lastError = 'Audio playback is not available on this device.';
      return false;
    }
    _audioPlayerToken = expectedToken ?? _playbackToken;
    _isProcessing = false;
    _isPlaying = true;
    notifyListeners();
    await player.setVolume(1.0);
    await player.setPlaybackRate(1.0);
    await player.play(source);
    await player.setPlaybackRate(1.0);
    return true;
  }

  /// Synthesizes [sanskritText] into a cached WAV [File] using Vāgdhenu or
  /// Gemini AI TTS without touching any [AudioPlayer] or Tanpura state.
  /// Used by [GranthaVaaniPlayer] so continuous listening manages its own
  /// independent voice player and uninterrupted background Tanpura loop.
  Future<({File? file, String? error, String? engineUsed})>
  synthesizeVerseToFile({
    required String sanskritText,
    required String speechEngine,
    required String speechVoice,
    required String pace,
    String? apiKey,
    String vagdhenuBaseUrl = defaultVagdhenuBaseUrl,
    String vagdhenuVoice = VagdhenuVoice.defaultId,
    String vagdhenuMeter = '__auto__',
    int vagdhenuNfe = 12,
    int vagdhenuSeed = 60,
  }) async {
    final normalizedEngine = normalizeEngineName(speechEngine);
    if (normalizedEngine == engineVagdhenu) {
      return _synthesizeVagdhenuFile(
        sanskritText: sanskritText,
        baseUrl: vagdhenuBaseUrl,
        voice: vagdhenuVoice,
        pace: pace,
        meter: vagdhenuMeter,
        nfe: vagdhenuNfe,
        seed: vagdhenuSeed,
      );
    }
    if (normalizedEngine == engineAi) {
      final key = (apiKey ?? '').trim();
      if (key.isEmpty) {
        return (
          file: null,
          error:
              'AI powered TTS is not available right now. Please check your AI settings.',
          engineUsed: null,
        );
      }
      return _synthesizeGeminiFile(
        sanskritText: sanskritText,
        voice: speechVoice,
        pace: pace,
        apiKey: key,
      );
    }
    return (file: null, error: null, engineUsed: engineDevice);
  }

  Future<({File? file, String? error, String? engineUsed})>
  _synthesizeVagdhenuFile({
    required String sanskritText,
    required String baseUrl,
    required String voice,
    required String pace,
    required String meter,
    required int nfe,
    required int seed,
  }) async {
    try {
      final structure = analyzeVerseStructure(sanskritText);
      final preparedText = structure.vagdhenuTranscript.isNotEmpty
          ? structure.vagdhenuTranscript
          : structure.deviceTranscript;
      if (preparedText.isEmpty) {
        return (
          file: null,
          error: 'No readable Sanskrit text found for recitation.',
          engineUsed: null,
        );
      }

      final normalizedVoice = VagdhenuVoice.normalizeId(voice);
      final effectiveMeter = meter.trim().isEmpty || meter == '__auto__'
          ? structure.vagdhenuMeterHint
          : meter.trim();
      final speed = vagdhenuSpeedForPace(pace);

      final cacheDir = await _getCacheDirectory();
      final cacheKey =
          'vagdhenu_v2_bf16\u0000$preparedText\u0000$normalizedVoice\u0000'
          '$effectiveMeter\u0000$nfe\u0000${speed.toStringAsFixed(2)}\u0000$seed';
      final digest = sha256.convert(utf8.encode(cacheKey)).toString();
      final cachedFile = File('${cacheDir.path}/vagdhenu_$digest.wav');

      if (await cachedFile.exists() && (await cachedFile.length()) > 44) {
        await _touchCachedFile(cachedFile);
        return (file: cachedFile, error: null, engineUsed: engineVagdhenu);
      }

      final payload = jsonEncode({
        'text': preparedText,
        'meter': effectiveMeter,
        'voice': normalizedVoice,
        'precision': 'bf16',
        'nfe': nfe,
        'speed': speed,
        'seed': seed,
      });

      var sawTimeout = false;
      var sawServerError = false;
      for (final candidate in candidateVagdhenuBaseUrls(baseUrl)) {
        try {
          final uri = Uri.parse('$candidate/api/tts');
          final response = await _httpClient
              .post(
                uri,
                headers: {'Content-Type': 'application/json'},
                body: payload,
              )
              .timeout(const Duration(seconds: 90));

          if (response.statusCode != 200) {
            sawServerError = true;
            continue;
          }

          final audioBytes = response.bodyBytes;
          if (audioBytes.length <= 44) {
            sawServerError = true;
            continue;
          }

          final tempFile = File('${cachedFile.path}.tmp');
          await _writePlayableWav(audioBytes, tempFile);
          if (await tempFile.exists()) {
            await tempFile.rename(cachedFile.path);
          }
          await _enforceChantCacheLimit(keepFile: cachedFile);
          return (file: cachedFile, error: null, engineUsed: engineVagdhenu);
        } on TimeoutException {
          sawTimeout = true;
        } catch (e) {
          debugPrint('Grantha Vaani Vagdhenu TTS failed on $candidate: $e');
        }
      }
      final err = sawTimeout
          ? 'Vagdhenu TTS took too long to respond. Please try again.'
          : sawServerError
          ? 'Vagdhenu TTS is not available right now. Please try again in a moment.'
          : 'Vagdhenu TTS is not available. Please make sure the Vagdhenu server is running.';
      return (file: null, error: err, engineUsed: null);
    } catch (e) {
      debugPrint('Grantha Vaani Vagdhenu TTS error: $e');
      return (
        file: null,
        error: 'Vagdhenu TTS is not available right now.',
        engineUsed: null,
      );
    }
  }

  Future<({File? file, String? error, String? engineUsed})>
  _synthesizeGeminiFile({
    required String sanskritText,
    required String voice,
    required String pace,
    required String apiKey,
  }) async {
    try {
      final structure = analyzeVerseStructure(sanskritText);
      final preparedText = structure.geminiTranscript;
      if (preparedText.isEmpty) {
        return (
          file: null,
          error: 'No readable Sanskrit text found for recitation.',
          engineUsed: null,
        );
      }

      final geminiVoice = SanskritReciterVoice.toGeminiVoice(voice);
      final styleInstruction = buildGeminiChantStyle(
        structure: structure,
        voice: voice,
        pace: pace,
      );

      final cacheDir = await _getCacheDirectory();
      final cacheKey =
          'v6\u0000${AtmaAiConfig.managedSpeechModel}\u0000$preparedText\u0000$geminiVoice\u0000$pace';
      final digest = sha256.convert(utf8.encode(cacheKey)).toString();
      final cachedFile = File('${cacheDir.path}/chant_$digest.wav');

      if (await cachedFile.exists() && (await cachedFile.length()) > 44) {
        await _touchCachedFile(cachedFile);
        return (file: cachedFile, error: null, engineUsed: engineAi);
      }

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
                  {'type': 'speech_metadata', 'style': styleInstruction},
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
          .timeout(const Duration(seconds: 21));

      if (response.statusCode != 200) {
        final err = (response.statusCode == 401 || response.statusCode == 403)
            ? 'AI powered TTS is not available. Please check your API key in settings.'
            : response.statusCode == 429
            ? 'AI powered TTS is temporarily busy. Please try again in a moment.'
            : 'AI powered TTS is not available right now. Please try again later.';
        return (file: null, error: err, engineUsed: null);
      }

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final base64Audio = _findAudioData(body);
      if (base64Audio == null || base64Audio.isEmpty) {
        return (
          file: null,
          error:
              'AI powered TTS could not generate audio for this verse. Please try again.',
          engineUsed: null,
        );
      }

      final audioBytes = base64Decode(base64Audio);
      if (audioBytes.isEmpty) {
        return (
          file: null,
          error:
              'AI powered TTS could not generate audio for this verse. Please try again.',
          engineUsed: null,
        );
      }

      final tempFile = File('${cachedFile.path}.tmp');
      await _writePlayableWav(audioBytes, tempFile);
      if (await tempFile.exists()) {
        await tempFile.rename(cachedFile.path);
      }
      await _enforceChantCacheLimit(keepFile: cachedFile);
      return (file: cachedFile, error: null, engineUsed: engineAi);
    } on SocketException {
      return (
        file: null,
        error:
            'No internet connection. Please connect to the internet or change TTS in settings.',
        engineUsed: null,
      );
    } on TimeoutException {
      return (
        file: null,
        error:
            'AI powered TTS timed out. Please check your internet connection and try again.',
        engineUsed: null,
      );
    } catch (e) {
      debugPrint('Grantha Vaani Gemini TTS error: $e');
      final lower = e.toString().toLowerCase();
      final err = (lower.contains('socket') ||
              lower.contains('network') ||
              lower.contains('host lookup') ||
              lower.contains('clientexception'))
          ? 'No internet connection. Please connect to the internet or change TTS in settings.'
          : 'AI powered TTS is not available right now. Please try again later.';
      return (file: null, error: err, engineUsed: null);
    }
  }

  /// Pre-generates and caches the chant audio file for [verseId] in the
  /// background without interrupting currently playing voice or Tanpura.
  Future<void> prefetchVerse({
    required String verseId,
    required String sanskritText,
    required String speechEngine,
    required String speechVoice,
    required String pace,
    String? apiKey,
    String vagdhenuBaseUrl = defaultVagdhenuBaseUrl,
    String vagdhenuVoice = VagdhenuVoice.defaultId,
    String vagdhenuMeter = '__auto__',
    int vagdhenuNfe = 12,
    int vagdhenuSeed = 60,
    bool useOnlineAtmadeep = false,
  }) async {
    final normalizedEngine = normalizeEngineName(speechEngine);
    if (normalizedEngine == engineVagdhenu) {
      // Cloud Shloka Vaani streams on-demand from cloud storage; never download to phone.
      if (useOnlineAtmadeep) return;
      await _tryVagdhenuChant(
        verseId: verseId,
        sanskritText: sanskritText,
        baseUrl: vagdhenuBaseUrl,
        voice: vagdhenuVoice,
        pace: pace,
        meter: vagdhenuMeter,
        nfe: vagdhenuNfe,
        seed: vagdhenuSeed,
        prefetchOnly: true,
      );
    } else if (normalizedEngine == engineAi) {
      final key = (apiKey ?? '').trim();
      if (key.isEmpty) return;
      await _tryGeminiChant(
        verseId: verseId,
        sanskritText: sanskritText,
        voice: speechVoice,
        pace: pace,
        apiKey: key,
        prefetchOnly: true,
      );
    }
  }

  Future<bool> _tryVagdhenuChant({
    required String verseId,
    required String sanskritText,
    required String baseUrl,
    required String voice,
    required String pace,
    required String meter,
    required int nfe,
    required int seed,
    int? expectedToken,
    bool delayForTanpura = true,
    bool prefetchOnly = false,
  }) async {
    try {
      final structure = analyzeVerseStructure(sanskritText);
      final preparedText = structure.vagdhenuTranscript.isNotEmpty
          ? structure.vagdhenuTranscript
          : structure.deviceTranscript;
      if (preparedText.isEmpty) return false;

      final normalizedVoice = VagdhenuVoice.normalizeId(voice);
      final effectiveMeter = meter.trim().isEmpty || meter == '__auto__'
          ? structure.vagdhenuMeterHint
          : meter.trim();
      final speed = vagdhenuSpeedForPace(pace);

      final cacheDir = await _getCacheDirectory();
      final cacheKey =
          'vagdhenu_v2_bf16\u0000$preparedText\u0000$normalizedVoice\u0000'
          '$effectiveMeter\u0000$nfe\u0000${speed.toStringAsFixed(2)}\u0000$seed';
      final digest = sha256.convert(utf8.encode(cacheKey)).toString();
      final cachedFile = File('${cacheDir.path}/vagdhenu_$digest.wav');

      if (await cachedFile.exists() && (await cachedFile.length()) > 44) {
        if (prefetchOnly) return true;
        return await _playCachedAudioFile(
          cachedFile,
          verseId,
          delayForTanpura: delayForTanpura,
          expectedToken: expectedToken,
        );
      }

      final payload = jsonEncode({
        'text': preparedText,
        'meter': effectiveMeter,
        'voice': normalizedVoice,
        'precision': 'bf16',
        'nfe': nfe,
        'speed': speed,
        'seed': seed,
      });

      var sawTimeout = false;
      var sawServerError = false;
      for (final candidate in candidateVagdhenuBaseUrls(baseUrl)) {
        if (!prefetchOnly &&
            (_activeVerseId != verseId ||
                (expectedToken != null && expectedToken != _playbackToken))) {
          return false;
        }
        try {
          final uri = Uri.parse('$candidate/api/tts');
          final response = await _httpClient
              .post(
                uri,
                headers: {'Content-Type': 'application/json'},
                body: payload,
              )
              .timeout(const Duration(seconds: 90));

          if (!prefetchOnly &&
              (_activeVerseId != verseId ||
                  (expectedToken != null && expectedToken != _playbackToken))) {
            return false;
          }

          if (response.statusCode != 200) {
            debugPrint(
              'Vagdhenu TTS HTTP error ${response.statusCode} from $candidate: ${response.body}',
            );
            sawServerError = true;
            continue;
          }

          final audioBytes = response.bodyBytes;
          if (audioBytes.length <= 44) {
            debugPrint(
              'Vagdhenu TTS returned empty/invalid audio from $candidate.',
            );
            sawServerError = true;
            continue;
          }

          final tempFile = File('${cachedFile.path}.tmp');
          await _writePlayableWav(audioBytes, tempFile);
          if (await tempFile.exists()) {
            await tempFile.rename(cachedFile.path);
          }
          await _enforceChantCacheLimit(keepFile: cachedFile);

          if (prefetchOnly) return true;
          return await _playCachedAudioFile(
            cachedFile,
            verseId,
            expectedToken: expectedToken,
          );
        } on TimeoutException {
          sawTimeout = true;
        } catch (e) {
          debugPrint('Vagdhenu TTS request failed on $candidate: $e');
        }
      }
      if (!prefetchOnly) {
        _lastError = sawTimeout
            ? 'Vagdhenu TTS took too long to respond. Please try again.'
            : sawServerError
            ? 'Vagdhenu TTS is not available right now. Please try again in a moment.'
            : 'Vagdhenu TTS is not available. Please make sure the Vagdhenu server is running.';
      }
      return false;
    } catch (e) {
      debugPrint('Vagdhenu TTS error: $e');
      if (!prefetchOnly) {
        _lastError = 'Vagdhenu TTS is not available right now.';
      }
      return false;
    }
  }

  Future<bool> _tryGeminiChant({
    required String verseId,
    required String sanskritText,
    required String voice,
    required String pace,
    required String apiKey,
    int? expectedToken,
    bool delayForTanpura = true,
    bool prefetchOnly = false,
  }) async {
    try {
      final structure = analyzeVerseStructure(sanskritText);
      final preparedText = structure.geminiTranscript;
      if (preparedText.isEmpty) return false;

      final geminiVoice = SanskritReciterVoice.toGeminiVoice(voice);
      final styleInstruction = buildGeminiChantStyle(
        structure: structure,
        voice: voice,
        pace: pace,
      );

      final cacheDir = await _getCacheDirectory();
      final cacheKey =
          'v6\u0000${AtmaAiConfig.managedSpeechModel}\u0000$preparedText\u0000$geminiVoice\u0000$pace';
      final digest = sha256.convert(utf8.encode(cacheKey)).toString();
      final cachedFile = File('${cacheDir.path}/chant_$digest.wav');

      // Check cache first
      if (await cachedFile.exists() && (await cachedFile.length()) > 44) {
        if (prefetchOnly) return true;
        return await _playCachedAudioFile(
          cachedFile,
          verseId,
          delayForTanpura: delayForTanpura,
          expectedToken: expectedToken,
        );
      }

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
                  {'type': 'speech_metadata', 'style': styleInstruction},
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
          .timeout(const Duration(seconds: 21));

      if (!prefetchOnly &&
          (_activeVerseId != verseId ||
              (expectedToken != null && expectedToken != _playbackToken))) {
        return false;
      }

      if (response.statusCode != 200) {
        debugPrint(
          'Gemini TTS HTTP error ${response.statusCode}: ${response.body}',
        );
        if (!prefetchOnly) {
          if (response.statusCode == 401 || response.statusCode == 403) {
            _lastError =
                'AI powered TTS is not available. Please check your API key in settings.';
          } else if (response.statusCode == 429) {
            _lastError =
                'AI powered TTS is temporarily busy. Please try again in a moment.';
          } else {
            _lastError =
                'AI powered TTS is not available right now. Please try again later.';
          }
        }
        return false;
      }

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final base64Audio = _findAudioData(body);
      if (base64Audio == null || base64Audio.isEmpty) {
        debugPrint('No audio returned in Gemini TTS response.');
        if (!prefetchOnly) {
          _lastError =
              'AI powered TTS could not generate audio for this verse. Please try again.';
        }
        return false;
      }

      final audioBytes = base64Decode(base64Audio);
      if (audioBytes.isEmpty) {
        if (!prefetchOnly) {
          _lastError =
              'AI powered TTS could not generate audio for this verse. Please try again.';
        }
        return false;
      }

      final tempFile = File('${cachedFile.path}.tmp');
      await _writePlayableWav(audioBytes, tempFile);
      if (await tempFile.exists()) {
        await tempFile.rename(cachedFile.path);
      }
      await _enforceChantCacheLimit(keepFile: cachedFile);

      if (prefetchOnly) return true;
      return await _playCachedAudioFile(
        cachedFile,
        verseId,
        expectedToken: expectedToken,
      );
    } on SocketException {
      _lastError =
          'No internet connection. Please connect to the internet or change TTS in settings.';
      return false;
    } on TimeoutException {
      _lastError =
          'AI powered TTS timed out. Please check your internet connection and try again.';
      return false;
    } catch (e) {
      debugPrint('Gemini TTS error: $e');
      final lower = e.toString().toLowerCase();
      _lastError = (lower.contains('socket') ||
              lower.contains('network') ||
              lower.contains('host lookup') ||
              lower.contains('clientexception'))
          ? 'No internet connection. Please connect to the internet or change TTS in settings.'
          : 'AI powered TTS is not available right now. Please try again later.';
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

  Future<bool> _playOfflineChant(
    String text,
    String pace, {
    int? expectedToken,
  }) async {
    final tts = _getFlutterTts();
    if (tts == null) {
      _lastError =
          'Device TTS is not available on this device. Please check your device TTS settings.';
      _onPlaybackComplete();
      return false;
    }
    await _ensureOfflineTtsLanguage();
    if (expectedToken != null && expectedToken != _playbackToken) return false;
    final prepared = prepareForChanting(text, forDeviceTts: true);
    if (prepared.isEmpty) {
      _lastError = 'No readable Sanskrit text found for recitation.';
      _onPlaybackComplete();
      return false;
    }

    final speechRate = switch (pace.toLowerCase()) {
      'slow' => 0.32,
      'quick' => 0.55,
      _ => 0.42,
    };

    _lastDeviceText = text;
    _lastDevicePace = pace;
    _lastDeviceLanguageCode = null;
    _lastDeviceWasProse = false;
    _ttsToken = expectedToken ?? _playbackToken;
    _isProcessing = false;
    _isPaused = false;
    _isPlaying = true;
    notifyListeners();

    try {
      await tts.setSpeechRate(speechRate);
      await tts.speak(prepared);
      return true;
    } catch (e) {
      debugPrint('Error speaking via FlutterTTS: $e');
      _lastError =
          'Device TTS is not available on this device. Please install a Sanskrit or Hindi voice in device settings.';
      _onPlaybackComplete();
      return false;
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

    _lastDeviceText = text;
    _lastDevicePace = pace;
    _lastDeviceLanguageCode = languageCode;
    _lastDeviceWasProse = true;
    _activeVerseId = id;
    _isProcessing = false;
    _isPaused = false;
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

  Future<void> _startTanpuraBackground() async {
    if (!enableBackgroundTanpura) return;
    _tanpuraFadeTimer?.cancel();
    _tanpuraFadeTimer = null;
    if (_tanpuraActive && _tanpuraPlayer != null) {
      try {
        await _tanpuraPlayer!.setVolume(_tanpuraBaseVolume);
      } catch (_) {}
      return;
    }
    try {
      _tanpuraPlayer ??= AudioPlayer();
      await _tanpuraPlayer!.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: false,
            contentType: AndroidContentType.music,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.none,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playback,
            options: const {AVAudioSessionOptions.mixWithOthers},
          ),
        ),
      );
      await _tanpuraPlayer!.setReleaseMode(ReleaseMode.loop);
      await _tanpuraPlayer!.setVolume(_tanpuraBaseVolume);
      final cachedFile = await CloudAssetManager.instance.ensureAudioFile(
        tanpuraAssetPath,
      );
      if (cachedFile != null) {
        await _tanpuraPlayer!.play(DeviceFileSource(cachedFile.path));
      } else {
        await _tanpuraPlayer!.play(
          UrlSource(CloudAssetManager.instance.getCloudUrl(tanpuraAssetPath)),
        );
      }
      _tanpuraActive = true;
    } catch (e) {
      _tanpuraActive = false;
      debugPrint('Tanpura background playback unavailable: $e');
    }
  }

  void _fadeOutTanpuraAndStop() {
    if (!_tanpuraActive || _tanpuraPlayer == null) {
      _onPlaybackComplete();
      return;
    }
    _tanpuraFadeTimer?.cancel();
    const totalSteps = 15; // 15 * 200ms = 3.0 seconds
    var step = 0;
    _tanpuraFadeTimer = Timer.periodic(
      const Duration(milliseconds: 200),
      (timer) async {
        step++;
        final remaining = (totalSteps - step) / totalSteps;
        final volume = (_tanpuraBaseVolume * remaining).clamp(0.0, 1.0);
        try {
          await _tanpuraPlayer?.setVolume(volume);
        } catch (_) {}
        if (step >= totalSteps) {
          timer.cancel();
          _tanpuraFadeTimer = null;
          await _stopTanpuraImmediately();
          _onPlaybackComplete();
        }
      },
    );
  }

  Future<void> _stopTanpuraImmediately() async {
    _tanpuraFadeTimer?.cancel();
    _tanpuraFadeTimer = null;
    _tanpuraActive = false;
    if (_tanpuraPlayer != null) {
      try {
        await _tanpuraPlayer!.stop();
      } catch (_) {}
    }
  }

  /// Pauses active recitation while preserving the session so [resume] can continue.
  Future<void> pause() async {
    if (!_isPlaying || _isPaused || _activeVerseId == null) return;
    final usesAudioPlayer =
        _activeEngineUsed == engineAi || _activeEngineUsed == engineVagdhenu;
    if (usesAudioPlayer) {
      _tanpuraFadeTimer?.cancel();
      _tanpuraFadeTimer = null;
      _isPaused = true;
      _isPlaying = false;
      try {
        await _audioPlayer?.pause();
      } catch (_) {}
      if (_tanpuraActive) {
        try {
          await _tanpuraPlayer?.pause();
        } catch (_) {}
      }
      if (!_disposed) notifyListeners();
      return;
    }

    // Device TTS / prose: halt speech while keeping session metadata for clean resume.
    _isPaused = true;
    _isPlaying = false;
    _ttsToken++;
    try {
      await _flutterTts?.stop();
    } catch (_) {}
    if (!_disposed) notifyListeners();
  }

  /// Resumes a paused recitation session.
  Future<void> resume() async {
    if (!_isPaused || _activeVerseId == null) return;
    final usesAudioPlayer =
        _activeEngineUsed == engineAi || _activeEngineUsed == engineVagdhenu;
    if (usesAudioPlayer) {
      _isPaused = false;
      _isPlaying = true;
      if (_tanpuraActive) {
        try {
          await _tanpuraPlayer?.resume();
        } catch (_) {}
      }
      try {
        await _audioPlayer?.resume();
      } catch (_) {}
      if (!_disposed) notifyListeners();
      return;
    }

    final replayText = _lastDeviceText;
    final replayPace = _lastDevicePace ?? 'Normal';
    final replayId = _activeVerseId;
    if (replayText == null || replayId == null) {
      _onPlaybackComplete();
      return;
    }
    _isPaused = false;
    if (_lastDeviceWasProse) {
      await speakProse(
        text: replayText,
        languageCode: _lastDeviceLanguageCode,
        id: replayId,
        pace: replayPace,
      );
    } else {
      final token = ++_playbackToken;
      await _playOfflineChant(replayText, replayPace, expectedToken: token);
    }
  }

  Future<void> stop() async {
    _continuousTanpuraSession = false;
    _playbackToken++;
    _isProcessing = false;
    _isPaused = false;
    await _stopTanpuraImmediately();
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
    _disposed = true;
    _tanpuraFadeTimer?.cancel();
    _tanpuraFadeTimer = null;
    _httpClient.close();
    unawaited(clearChantCache());
    try {
      _audioPlayer?.dispose();
    } catch (_) {}
    try {
      _tanpuraPlayer?.dispose();
    } catch (_) {}
    super.dispose();
  }
}
