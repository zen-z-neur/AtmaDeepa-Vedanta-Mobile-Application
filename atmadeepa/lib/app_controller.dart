import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'content_catalog.dart';
import 'app_localizations.dart';
import 'services/acharya_service.dart';
import 'services/atma_ai_config.dart';
import 'services/gemini_key_pool.dart';
import 'services/auth_service.dart';
import 'services/cloud_sync_service.dart';
import 'services/connectivity_service.dart';
import 'services/content_release_service.dart';
import 'services/database_content_service.dart';
import 'services/dipti_credit_service.dart';
import 'services/nepali_date_service.dart';
import 'services/sanskrit_speech_service.dart';
import 'services/speech_recognition_service.dart';
import 'database/database.dart' show AppDatabase;
import 'sangha/sangha_repository.dart';
import 'sangha/sangha_service.dart';

export 'services/nepali_date_service.dart'
    show AppDateScript, NepaliDateService, FormattedDateTime;
export 'services/sanskrit_speech_service.dart' show SanskritReciterVoice;

enum StartupStage { splash, language, onboarding, welcome, auth, ready }

/// Modes for accessing AI capabilities in AtmaDeepa.
enum AiAccessMode {
  diptiCredits('dipti', 'Dipa Offering System', 'दीप अर्पण'),
  customKey('customKey', 'Manual API Key (BYOK)', 'स्वनिर्धारित कुञ्जिका');

  const AiAccessMode(this.id, this.label, this.devanagari);
  final String id;
  final String label;
  final String devanagari;
}

enum Destination {
  home,
  darshanam,
  category,
  scripture,
  reader,
  dictionary,
  wordDetail,
  acharya,
  saved,
  sangha,
  sanghaCircle,
  sanghaThread,
  sanghaSaved,
  sanghaModeration,
  sanghaActivity,
  search,
  concepts,
  concept,
  verseDetail,
  settings,
  profile,
  dipaHub,
  dailyQuiz,
  sankalpa,
}

enum NavDirection { forward, back, tabLeft, tabRight, modalUp, modalDown }

class AppRoute {
  const AppRoute(this.destination, {this.id, this.category});
  final Destination destination;
  final String? id;
  final ScriptureCategory? category;

  Map<String, dynamic> toJson() => {
    'destination': destination.name,
    if (id != null) 'id': id,
    if (category != null) 'category': category!.name,
  };

  factory AppRoute.fromJson(Map<String, dynamic> json) {
    final destName = json['destination'] as String?;
    final dest = Destination.values.firstWhere(
      (d) => d.name == destName,
      orElse: () => Destination.home,
    );
    final catName = json['category'] as String?;
    final cat = catName != null
        ? ScriptureCategory.values.firstWhere(
            (c) => c.name == catName,
            orElse: () => ScriptureCategory.upanishads,
          )
        : null;
    return AppRoute(dest, id: json['id'] as String?, category: cat);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppRoute &&
          runtimeType == other.runtimeType &&
          destination == other.destination &&
          id == other.id &&
          category == other.category;

  @override
  int get hashCode => Object.hash(destination, id, category);

  String get routeKey =>
      '${destination.name}:${id ?? ""}:${category?.name ?? ""}';
}

class AppController extends ChangeNotifier {
  AppController(
    this.catalog, {
    Json? preferences,
    this.writePreferences,
    AuthService? auth,
    CloudSyncService? syncService,
    ConnectivityService? connectivity,
    ContentReleaseService? contentSync,
    AcharyaService? acharya,
    AiKeyStore? aiKeyStore,
    DatabaseContentService? databaseContent,
    SanghaRepository? sanghaRepository,
    this.database,
  }) : auth = auth ?? AuthService(),
       syncService = syncService ?? CloudSyncService(),
       connectivity = connectivity ?? ConnectivityService(),
       contentSync = contentSync ?? ContentReleaseService(),
       acharya = acharya ?? AcharyaService(),
       aiKeyStore = aiKeyStore ?? SecureAiKeyStore(),
       databaseContent = databaseContent ?? DatabaseContentService() {
    final p = preferences ?? {};
    languageSelected =
        p['languageSelected'] == true ||
        p['onboarding'] == true ||
        p['welcome'] == true;
    onboardingCompleted = p['onboarding'] == true;
    welcomeCompleted = p['welcome'] == true;
    authSkipped = p['authSkipped'] == true;
    authCompleted = p['authCompleted'] == true;
    themeMode = ThemeMode.values.firstWhere(
      (t) => t.name == p['theme'],
      orElse: () => ThemeMode.light,
    );
    fontScale = (p['fontScale'] as num?)?.toDouble() ?? 1;
    sanskritFont = p['sanskritFont'] as String? ?? defaultSanskritFont;
    keepAwake = p['keepAwake'] == true;
    autoOfferDipa = p['autoOfferDipa'] == true;
    _privateAccounts.addAll(
      Map<String, dynamic>.from(p['privateAccounts'] as Map? ?? {}),
    );
    _dataOwner = this.auth.currentUser?.id ?? 'guest';
    final ownerData =
        _privateAccounts[_dataOwner] as Map? ??
        (p['dataOwner'] == _dataOwner ||
                (_dataOwner == 'guest' && p['dataOwner'] == null)
            ? p
            : <String, dynamic>{});
    savedIds.addAll(List<String>.from(ownerData['saved'] as List? ?? []));
    favoriteScriptureIds.addAll(
      List<String>.from(ownerData['favoriteScriptures'] as List? ?? []),
    );
    positions.addAll(
      Map<String, String>.from(ownerData['positions'] as Map? ?? {}),
    );
    positionTimestamps.addAll(
      (ownerData['positionTimestamps'] as Map? ?? {}).map(
        (k, v) => MapEntry(k.toString(), (v as num).toInt()),
      ),
    );
    verseNotes.addAll(
      Map<String, String>.from(
        (ownerData['notes'] as Map?)?.map(
              (k, v) => MapEntry(k.toString(), v.toString()),
            ) ??
            {},
      ),
    );
    final rawChatHistory =
        ownerData['chatHistoryRecords'] as List? ??
        p['chatHistoryRecords'] as List? ??
        const [];
    for (final item in rawChatHistory) {
      if (item is Map) {
        chatHistoryRecords.add(Map<String, dynamic>.from(item));
      }
    }
    lastScriptureId = p['lastScripture'] as String? ?? 'tattvabodha';
    if (catalog.versesFor(lastScriptureId).isEmpty) {
      lastScriptureId = catalog.passages.first.scriptureId;
    }
    final remembered = catalog.findPassage(positions[lastScriptureId] ?? '');
    currentId = remembered?.scriptureId == lastScriptureId
        ? remembered!.id
        : catalog.versesFor(lastScriptureId).first.id;
    positionTimestamps.putIfAbsent(
      lastScriptureId,
      () => DateTime.now().millisecondsSinceEpoch,
    );
    final order = List<String>.from(p['layerOrder'] as List? ?? []);
    if (order.isNotEmpty) {
      layerOrder = [
        VerseLayer.original,

        ...order
            .map((id) => VerseLayer.values.where((l) => l.id == id).firstOrNull)
            .whereType<VerseLayer>()
            .where((l) => l != VerseLayer.original)
            .toSet(),
      ];
      for (final l in VerseLayer.values) {
        if (!layerOrder.contains(l)) layerOrder.add(l);
      }
    }
    visibleLayers = p['visibleLayers'] == null
        ? VerseLayer.values.toSet()
        : VerseLayer.values
              .where((l) => (p['visibleLayers'] as List).contains(l.id))
              .toSet();
    visibleLayers.add(VerseLayer.original);
    final savedSpeech = p['speechEngine'] as String? ?? 'Device TTS';
    speechEngine =
        (savedSpeech == 'Gemini AI Voice' || savedSpeech == 'AI powered TTS')
        ? 'AI powered TTS'
        : 'Device TTS';
    speechVoice = SanskritReciterVoice.normalizeId(p['speechVoice'] as String?);
    pace = p['pace'] as String? ?? 'Quick';
    language = p['language'] as String? ?? 'Auto';
    provider = p['provider'] as String? ?? 'Gemini';
    final savedModel = p['model'] as String? ?? '';
    if (provider == 'Gemini') {
      model = AtmaAiConfig.managedModel;
    } else {
      model = savedModel.isEmpty ? AtmaAiConfig.managedModel : savedModel;
    }
    uiLanguage = AppLanguage.values.firstWhere(
      (value) => value.code == p['uiLanguage'],
      orElse: () => AppLanguage.english,
    );
    readingLanguage = AppLanguage.values.firstWhere(
      (value) => value.code == p['readingLanguage'],
      orElse: () => AppLanguage.english,
    );
    dateScript = AppDateScript.values.firstWhere(
      (s) => s.id == p['dateScript'],
      orElse: () => AppDateScript.nepali,
    );
    apiKeyDraft =
        p['geminiApiKey'] as String? ?? p['apiKeyDraft'] as String? ?? '';
    managedApiKey =
        p['managedApiKey'] as String? ?? AtmaAiConfig.compileTimeKey;
    final savedMode = p['aiAccessMode'] as String?;
    aiAccessMode = savedMode == 'customKey'
        ? AiAccessMode.customKey
        : AiAccessMode.diptiCredits;
    final initialBalance = this.auth.isAuthenticated
        ? AtmaAiConfig.initialDiptiGift
        : 0;
    dipti = DiptiCreditService(
      initialBalance: initialBalance,
      quizRewardsEnabled: this.auth.isAuthenticated,
    );
    if (this.auth.isAuthenticated) {
      if (ownerData['dipti'] is Map) {
        dipti.loadFromJson(
          Map<String, dynamic>.from(ownerData['dipti'] as Map),
        );
      } else if (p['dipti'] is Map && p['dataOwner'] == _dataOwner) {
        dipti.loadFromJson(Map<String, dynamic>.from(p['dipti'] as Map));
      }
    } else {
      dipti.loadFromJson({'balance': 0});
      verseNotes.clear();
      savedIds.clear();
      favoriteScriptureIds.clear();
      chatHistoryRecords.clear();
    }
    speechService = SanskritSpeechService();
    speechRecognition = SpeechRecognitionService();
    sangha = SanghaService(
      this.auth,
      sanghaRepository ?? FirestoreSanghaRepository(),
    );
    this.auth.addListener(_onIdentityChanged);
    dipti.addListener(_onDipaChanged);
    this.connectivity.addListener(changed);
    this.connectivity.addListener(_onConnectivityForStreak);
    unawaited(restoreAiKey());
    if (this.auth.isAuthenticated && _dataOwner != 'guest') {
      unawaited(recordDailyAppOpen());
    }
  }

  ContentCatalog catalog;
  final AuthService auth;
  final CloudSyncService syncService;
  final ConnectivityService connectivity;
  final ContentReleaseService contentSync;
  final DatabaseContentService databaseContent;
  final AppDatabase? database;
  late final SanghaService sangha;

  bool get isOffline =>
      connectivity.isOffline || syncService.status == SyncStatus.offline;
  bool get isOnline => !isOffline;
  final AcharyaService acharya;
  final AiKeyStore aiKeyStore;
  late final SanskritSpeechService speechService;
  late final SpeechRecognitionService speechRecognition;
  late final DiptiCreditService dipti;
  AiAccessMode aiAccessMode = AiAccessMode.diptiCredits;
  String managedApiKey = '';
  final Future<void> Function(Json)? writePreferences;
  Future<void> _pendingWrite = Future.value();
  Timer? _preferenceDebounce;
  final Map<String, Future<void>> _verseFetches = {};
  String? persistenceError;
  String? displayError;
  bool _disposed = false;
  StartupStage stage = StartupStage.splash;
  bool languageSelected = false;
  bool onboardingCompleted = false, welcomeCompleted = false;
  bool authSkipped = false, authCompleted = false;
  ThemeMode themeMode = ThemeMode.light;
  bool fullscreen = false, keepAwake = false;
  double fontScale = 1;
  String sanskritFont = defaultSanskritFont;
  static const defaultSanskritFont = 'Noto Serif Devanagari';
  final Set<String> savedIds = {};

  /// Scriptures the seeker starred (solid star) to appear under "My Books".
  /// Stored per account and synced to the cloud as `fav:<scriptureId>` entries.
  final Set<String> favoriteScriptureIds = {};
  final Map<String, String> positions = {};
  final Map<String, int> positionTimestamps = {};
  final Map<String, String> verseNotes = {};
  final List<Json> chatHistoryRecords = [];
  final Map<String, dynamic> _privateAccounts = {};
  final Map<String, double> _pageScrollOffsets = {};
  Map<String, double> get pageScrollOffsets =>
      Map.unmodifiable(_pageScrollOffsets);
  String _dataOwner = 'guest';
  int _settingsNavigationEpoch = 0;
  int get settingsNavigationEpoch => _settingsNavigationEpoch;

  void _onIdentityChanged() {
    final owner = auth.isAuthenticated ? auth.currentUser!.id : 'guest';
    if (owner != _dataOwner) {
      _switchPrivateOwner(owner);
      if (owner != 'guest') {
        unawaited(recordDailyAppOpen());
      }
      changed();
    }
  }

  void _onDipaChanged() {
    if (_applyingCloud || _switchingOwner) return;
    changed();
  }

  bool _applyingCloud = false, _switchingOwner = false;
  Timer? _privateSyncTimer;
  String? _lastSyncSnapshot;
  void _schedulePrivateSync() {
    if (!auth.isAuthenticated ||
        _applyingCloud ||
        _switchingOwner ||
        _disposed) {
      return;
    }
    _privateSyncTimer?.cancel();
    _privateSyncTimer = Timer(const Duration(milliseconds: 600), () {
      if (!_disposed) {
        unawaited(triggerCloudSync(force: false));
      }
    });
  }

  Future<void>? _dailyVisit;
  String? _dailyVisitOwner;
  String? _lastDailyOpenSyncKey;

  /// A seeker who opened the app offline still earns today's streak day as
  /// soon as the connection returns.
  void _onConnectivityForStreak() {
    if (_disposed || !connectivity.isOnline) return;
    if (!auth.isAuthenticated || _dataOwner == 'guest') return;
    if (dipti.streak.visitedToday) return;
    unawaited(recordDailyAppOpen());
  }
  Future<void> recordDailyAppOpen() {
    if (_dailyVisit != null && _dailyVisitOwner == _dataOwner) {
      return _dailyVisit!;
    }
    _dailyVisitOwner = _dataOwner;
    late final Future<void> pending;
    pending = _recordDailyAppOpen().whenComplete(() {
      if (identical(_dailyVisit, pending)) _dailyVisit = null;
    });
    _dailyVisit = pending;
    return pending;
  }

  Future<void> _recordDailyAppOpen() async {
    if (!auth.isAuthenticated || _dataOwner == 'guest') {
      return;
    }
    final syncKey = '$_dataOwner:${dipti.sankalpa.todayKey}';
    if (dipti.streak.visitedToday || _lastDailyOpenSyncKey == syncKey) {
      return;
    }
    // The streak only counts when the app is opened while connected.
    if (!connectivity.isOnline) return;
    final owner = _dataOwner;
    if (dipti.recordStreakPresence()) {
      changed();
    }
    await triggerCloudSync();
    if (_disposed || owner != _dataOwner || !auth.isAuthenticated) {
      return;
    }
    _lastDailyOpenSyncKey = syncKey;
    // Showing up extends the streak whether or not the daily Dipa is claimed.
    if (dipti.recordStreakPresence()) {
      changed();
    }
    // The daily Dipa reward itself is claimed manually from the check-in card.
  }

  Future<void> syncDipaToFirebase() => triggerCloudSync();

  bool autoOfferDipa = false;
  int dipaHubInitialTab = 0;

  int consumeDipaHubInitialTab() {
    final tab = dipaHubInitialTab;
    dipaHubInitialTab = 0;
    return tab;
  }

  void setAutoOfferDipa(bool value) {
    if (autoOfferDipa == value) return;
    autoOfferDipa = value;
    changed();
  }

  void openDipaHub({int initialTab = 0}) {
    dipaHubInitialTab = initialTab;
    go(Destination.dipaHub);
  }

  @visibleForTesting
  void switchPrivateOwnerForTesting(String owner) => _switchPrivateOwner(owner);

  void _switchPrivateOwner(String owner) {
    if (owner == _dataOwner) return;
    _switchingOwner = true;
    _privateSyncTimer?.cancel();
    _lastSyncSnapshot = null;
    clearAllScrollOffsets();
    autoOfferDipa = false;
    dipaHubInitialTab = 0;
    _privateAccounts[_dataOwner] = {
      'saved': savedIds.toList(),
      'favoriteScriptures': favoriteScriptureIds.toList(),
      'positions': Map<String, String>.from(positions),
      'positionTimestamps': Map<String, int>.from(positionTimestamps),
      'notes': Map<String, String>.from(verseNotes),
      'dipti': dipti.toJson(),
      'chatHistoryRecords': List<Json>.from(chatHistoryRecords),
    };
    conversation.clear();
    innerStateConversation.clear();
    satsangSending = false;
    innerSending = false;
    satsangChatError = null;
    innerChatError = null;
    activeInnerStateTopicId = null;
    activeInnerStateTopicTitle = null;
    _dataOwner = owner;
    final next = owner == 'guest'
        ? <String, dynamic>{}
        : _privateAccounts[owner] as Map? ?? {};
    savedIds
      ..clear()
      ..addAll(List<String>.from(next['saved'] as List? ?? []));
    favoriteScriptureIds
      ..clear()
      ..addAll(List<String>.from(next['favoriteScriptures'] as List? ?? []));
    positions
      ..clear()
      ..addAll(Map<String, String>.from(next['positions'] as Map? ?? {}));
    positionTimestamps
      ..clear()
      ..addAll(
        (next['positionTimestamps'] as Map? ?? {}).map(
          (k, v) => MapEntry(k.toString(), (v as num).toInt()),
        ),
      );
    verseNotes
      ..clear()
      ..addAll(
        Map<String, String>.from(
          (next['notes'] as Map?)?.map(
                (k, v) => MapEntry(k.toString(), v.toString()),
              ) ??
              {},
        ),
      );
    chatHistoryRecords
      ..clear()
      ..addAll(
        (next['chatHistoryRecords'] as List? ?? const []).whereType<Map>().map(
          (e) => Map<String, dynamic>.from(e),
        ),
      );
    dipti.quizRewardsEnabled = owner != 'guest';
    _developerDipaOverride = false;
    dipti.loadFromJson(
      next['dipti'] is Map
          ? Map<String, dynamic>.from(next['dipti'] as Map)
          : {'balance': owner == 'guest' ? 0 : AtmaAiConfig.initialDiptiGift},
    );
    syncService.reset();
    _switchingOwner = false;
  }

  bool _developerDipaOverride = false;
  late String currentId;
  late String lastScriptureId;
  List<VerseLayer> layerOrder = VerseLayer.values.toList();
  Set<VerseLayer> visibleLayers = VerseLayer.values.toSet();
  String speechEngine = 'Device TTS',
      speechVoice = SanskritReciterVoice.defaultId,
      pace = 'Quick';
  String provider = 'Gemini',
      model = AtmaAiConfig.managedModel,
      language = 'Auto';
  AppLanguage uiLanguage = AppLanguage.english;
  AppLanguage readingLanguage = AppLanguage.english;
  AppDateScript dateScript = AppDateScript.nepali;
  String apiKeyDraft = '';

  void setDateScript(AppDateScript script) {
    if (dateScript != script) {
      dateScript = script;
      changed();
    }
  }

  bool get isChanting => speechService.isPlaying;
  bool get isChantProcessing => speechService.isProcessing;
  String? get activeChantingVerseId => speechService.activeVerseId;
  String? get activeEngineUsed => speechService.activeEngineUsed;

  int get diptiBalance =>
      (auth.isAuthenticated || _developerDipaOverride) ? dipti.balance : 0;

  void setAiAccessMode(AiAccessMode mode) {
    aiAccessMode = mode;
    changed();
  }

  void setManagedApiKey(String key) {
    managedApiKey = key.trim();
    changed();
  }

  void replenishDipti([int amount = 50]) {
    _developerDipaOverride = true;
    dipti.replenish(amount, reason: 'Testing Top Up', forceDeveloper: true);
    changed();
  }

  void decreaseDipti([int amount = 10]) {
    _developerDipaOverride = true;
    dipti.decrease(amount, reason: 'Developer Decrease');
    changed();
  }

  void adjustDipti(int delta, {String? reason}) {
    _developerDipaOverride = true;
    dipti.adjustBalance(delta, reason: reason ?? 'Developer Adjustment');
    changed();
  }

  void resetDipti([int amount = 50]) {
    _developerDipaOverride = true;
    dipti.resetTo(amount, reason: 'Test Reset');
    changed();
  }

  int get dipaBalance => diptiBalance;

  bool get isAiVoiceSelected =>
      speechEngine.toLowerCase().contains('gemini') ||
      speechEngine.toLowerCase().contains('ai');

  bool get requiresDipaForChant =>
      isAiVoiceSelected && aiAccessMode == AiAccessMode.diptiCredits;

  bool get canPlayAiChant =>
      !requiresDipaForChant ||
      ((auth.isAuthenticated || _developerDipaOverride) &&
          dipti.hasEnough(DiptiAction.shlokaRecitation));

  Future<void> playVerseWithDeviceTts(Passage verse) async {
    await speechService.speakVerse(
      verseId: verse.id,
      sanskritText: verse.original,
      speechEngine: 'Device TTS',
      speechVoice: speechVoice,
      pace: pace,
    );
  }

  /// Resolves the active API key according to current access mode.
  Future<String> get effectiveAiKey async {
    if (aiAccessMode == AiAccessMode.customKey) {
      return apiKeyDraft.trim().isNotEmpty
          ? apiKeyDraft.trim()
          : await aiKeyFor(provider);
    }
    // Dīpti Credits Mode: prioritize managed developer key, then key pool, then draft, then compile-time
    if (managedApiKey.trim().isNotEmpty) {
      return managedApiKey.trim();
    }
    final pooledKey = GeminiKeyPool.instance.getNextKey();
    if (pooledKey != null && pooledKey.isNotEmpty) {
      return pooledKey;
    }
    if (apiKeyDraft.trim().isNotEmpty) {
      return apiKeyDraft.trim();
    }
    if (AtmaAiConfig.compileTimeKey.trim().isNotEmpty) {
      return AtmaAiConfig.compileTimeKey.trim();
    }
    final key = await aiKeyFor(provider);
    return key;
  }

  Future<void> playVerseChant(
    Passage verse, {
    bool forceDeviceTts = false,
  }) async {
    if (forceDeviceTts) {
      await playVerseWithDeviceTts(verse);
      return;
    }
    final key = await effectiveAiKey;
    final isGeminiVoice = isAiVoiceSelected;

    if (isGeminiVoice &&
        aiAccessMode == AiAccessMode.diptiCredits &&
        key.isNotEmpty) {
      if (!auth.isAuthenticated ||
          !dipti.hasEnough(DiptiAction.shlokaRecitation)) {
        displayError = !auth.isAuthenticated
            ? 'Sign in to use AI Sanskrit recitation.'
            : 'AI Chanting requires ${DiptiAction.shlokaRecitation.cost} Dipas.';
        notifyListeners();
        return;
      }
    }

    await speechService.speakVerse(
      verseId: verse.id,
      sanskritText: verse.original,
      speechEngine: speechEngine,
      speechVoice: speechVoice,
      pace: pace,
      apiKey: key,
    );

    // If Gemini TTS was used and succeeded, consume Dipti & track Sankalpa progress
    if (isGeminiVoice && speechService.activeEngineUsed == 'AI powered TTS') {
      if (aiAccessMode == AiAccessMode.diptiCredits) {
        dipti.consume(
          DiptiAction.shlokaRecitation,
          note: 'Chant: ${verse.location}',
        );
      }
      dipti.recordAiChantPlayed();
      changed();
    }
  }

  /// Speaks a Sanskrit word using Google's Devanagari (Sanskrit) device TTS
  /// directly (never invoking AI TTS).
  Future<void> speakText(String text, {String? id}) async {
    await speechService.speakSanskritWord(
      sanskritWord: text,
      id: id ?? 'text_${DateTime.now().millisecondsSinceEpoch}',
      pace: pace,
    );
  }

  Future<void> speakAcharyaResponse(String messageId, String text) async {
    if (speechService.isPlaying && speechService.activeVerseId == messageId) {
      await stopChant();
      return;
    }
    await speechService.speakProse(
      text: text,
      languageCode: uiLanguage.code,
      id: messageId,
      pace: pace,
    );
    notifyListeners();
  }

  Future<void> stopChant() async {
    await speechService.stop();
  }

  void setApiKey(String key) {
    apiKeyDraft = key;
    changed();
  }

  final Map<String, String> aiStudyResults = {};
  bool satsangSending = false;
  String? satsangChatError;
  AcharyaFailureKind? satsangFailure;
  bool innerSending = false;
  String? innerChatError;
  AcharyaFailureKind? innerFailure;
  int _inquirySeq = 0;
  int? _activeSatsangInquiryId;
  int? _activeInnerInquiryId;

  bool get aiSending => satsangSending || innerSending;
  String? get aiChatError => satsangChatError ?? innerChatError;

  /// Cancels an active in-flight Acharya inquiry and removes the pending
  /// user message bubble, returning its text so the composer can restore it.
  String? cancelAiInquiry({bool? isInner}) {
    String? restoredText;
    if ((isInner == null || !isInner) && satsangSending) {
      _activeSatsangInquiryId = null;
      satsangSending = false;
      satsangChatError = null;
      satsangFailure = null;
      if (conversation.isNotEmpty && conversation.last['isUser'] == true) {
        final removed = conversation.removeLast();
        restoredText = removed['text'] as String?;
      }
      notifyListeners();
    }
    if ((isInner == null || isInner) && innerSending) {
      _activeInnerInquiryId = null;
      innerSending = false;
      innerChatError = null;
      innerFailure = null;
      if (innerStateConversation.isNotEmpty &&
          innerStateConversation.last['isUser'] == true) {
        final removed = innerStateConversation.removeLast();
        restoredText ??= removed['text'] as String?;
      }
      notifyListeners();
    }
    return restoredText;
  }

  bool get aiReady {
    if (aiAccessMode == AiAccessMode.customKey) {
      return apiKeyDraft.trim().isNotEmpty && model.trim().isNotEmpty;
    }
    // In Dipa Credits mode, seeker must be authenticated and have Dipas
    if (!auth.isAuthenticated) return false;
    final hasKey =
        managedApiKey.trim().isNotEmpty ||
        AtmaAiConfig.hasManagedKeys ||
        apiKeyDraft.trim().isNotEmpty;
    return hasKey && dipti.hasEnough(DiptiAction.quickBreakdown);
  }

  AiProvider get selectedAiProvider => AiProvider.named(provider);

  /// Generates an in-app Acharya response through the shared routing policy.
  /// Managed Dīpti requests always use Gemini Flash; explicit BYOK settings
  /// continue to honor the seeker's selected provider.
  Future<String> generateAcharyaResponse({
    required String instruction,
    required List<Json> messages,
    int maxTokens = 3072,
  }) async {
    final key = await effectiveAiKey;
    final useManagedGemini =
        aiAccessMode == AiAccessMode.diptiCredits &&
        (managedApiKey.isNotEmpty || AtmaAiConfig.hasManagedKeys);
    return acharya.generate(
      provider: useManagedGemini
          ? AiProvider.named(AtmaAiConfig.managedProvider)
          : selectedAiProvider,
      model: useManagedGemini ? AtmaAiConfig.managedModel : model,
      key: key,
      instruction: instruction,
      messages: messages,
      maxTokens: maxTokens,
    );
  }

  Future<String> aiKeyFor(String provider) async {
    try {
      return (await aiKeyStore.read(provider)) ?? '';
    } catch (_) {
      return '';
    }
  }

  Future<void> restoreAiKey() async {
    try {
      apiKeyDraft = await aiKeyFor(provider);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> saveAiConfiguration(
    String provider,
    String model,
    String key,
  ) async {
    try {
      await aiKeyStore.write(provider, key.trim());
    } catch (e) {
      throw AcharyaException(
        e is AcharyaException ? e.message : 'Could not save the API key securely. Check device storage permissions.',
      );
    }
    this.provider = provider;
    this.model = model;
    apiKeyDraft = key.trim();
    if (key.trim().isNotEmpty) {
      aiAccessMode = AiAccessMode.customKey;
    }
    changed();
  }

  Future<bool> sendInquiry(
    String question, {
    Passage? verse,
    String scriptureScope = 'all',
    AppLanguage? responseLanguage,
    bool quizFollowUp = false,
  }) async {
    final requestOwner = _dataOwner;
    if (satsangSending) return false;
    final trimmed = question.trim();
    if (trimmed.isEmpty) return false;

    if (aiAccessMode == AiAccessMode.diptiCredits) {
      if (!auth.isAuthenticated) {
        satsangChatError = 'Please sign in to converse with Acharya-AI.';
        notifyListeners();
        return false;
      }
      if (!dipti.hasEnough(DiptiAction.acharyaChat)) {
        satsangChatError =
            'You need at least ${DiptiAction.acharyaChat.cost} Dipa offerings to converse with Acharya-AI. Kindle more in Dipa Hub.';
        notifyListeners();
        return false;
      }
    }

    final thisInquiryId = ++_inquirySeq;
    _activeSatsangInquiryId = thisInquiryId;
    satsangSending = true;
    satsangChatError = null;
    satsangFailure = null;
    notifyListeners();

    final userTimestamp = DateTime.now();
    conversation.add({
      'id': 'satsang_user_${userTimestamp.microsecondsSinceEpoch}',
      'isUser': true,
      'text': trimmed,
      'timestamp': userTimestamp.toIso8601String(),
      if (verse != null) 'verseId': verse.id,
    });

    try {
      final targetLang =
          responseLanguage ?? (verse != null ? readingLanguage : uiLanguage);
      final evidence = <Passage>[];
      if (!quizFollowUp) {
        final terms = trimmed
            .toLowerCase()
            .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
            .where((t) => t.length > 2)
            .toSet();
        bool inScope(Passage p) =>
            scriptureScope == 'all' ||
            p.scriptureId == scriptureScope ||
            catalog.scripture(p.scriptureId).category.name == scriptureScope;
        final scores = <String, int>{};
        for (final p in catalog.passages) {
          final text =
              '${p.reference} ${p.original} ${p.meaningFor(targetLang.code)} ${p.meaningFor('en')}'
                  .toLowerCase();
          scores[p.id] = terms.where(text.contains).length;
        }
        final ranked = catalog.passages.where((p) => scores[p.id]! > 0).toList()
          ..sort((a, b) => scores[b.id]!.compareTo(scores[a.id]!));
        evidence.addAll([
          if (verse != null && inScope(verse)) verse,
          ...ranked.where(inScope).take(12),
          if (scriptureScope != 'all')
            ...ranked.where((p) => !inScope(p)).take(4),
        ]);
      }
      final baseInstruction = quizFollowUp
          ? 'Briefly explain the selected quiz answer in ${targetLang.name} using the supplied scripture reference.'
          : AcharyaService.satsangChatInstruction(
              targetLang.name,
              catalog,
              scope: scriptureScope,
              evidence: evidence,
              languageCode: targetLang.code,
            );
      final instruction = !quizFollowUp && verse != null
          ? '$baseInstruction\n\nCurrent Verse Study Context:\n${AcharyaService.verseContext(verse, targetLang.code)}'
          : baseInstruction;

      final historyMessages = <Json>[];
      if (quizFollowUp) {
        historyMessages.add({'role': 'user', 'content': trimmed});
      } else {
        for (final msg in conversation) {
          if (msg['text'] is String) {
            historyMessages.add({
              'role': msg['isUser'] == true ? 'user' : 'assistant',
              'content': msg['text'] as String,
            });
          }
        }
      }
      // Keep Satsang responsive as a conversation grows. The system
      // instruction already carries the teaching contract, so only the most
      // recent turns are needed for continuity.
      final recentMessages = historyMessages.length > 8
          ? historyMessages.sublist(historyMessages.length - 8)
          : historyMessages;

      final answer = await generateAcharyaResponse(
        instruction: instruction,
        messages: recentMessages,
        maxTokens: quizFollowUp ? 600 : 3072,
      );

      if (_disposed ||
          requestOwner != _dataOwner ||
          _activeSatsangInquiryId != thisInquiryId) {
        return false;
      }
      final structured = SatsangStructuredResponse.parse(
        answer,
        catalog,
        targetLang.code,
        contextVerse: verse,
        allowedVerseIds: evidence.map((p) => p.id).toSet(),
      );
      final summaryText = structured.plainTextSummary.trim().isNotEmpty
          ? structured.plainTextSummary.trim()
          : answer;

      final shouldDeductDipa = aiAccessMode == AiAccessMode.diptiCredits;
      if (shouldDeductDipa && dipti.hasEnough(DiptiAction.acharyaChat)) {
        dipti.consume(
          DiptiAction.acharyaChat,
          note: verse != null ? 'Verse ${verse.location}' : 'Acharya Dialogue',
        );
      }
      dipti.recordAcharyaStudy();

      final structuredJson = structured.toJson();
      final responseTimestamp = DateTime.now();
      final timestamp = responseTimestamp.toIso8601String();
      final offeredCost = shouldDeductDipa ? DiptiAction.acharyaChat.cost : 0;
      conversation.add({
        'id': 'satsang_acharya_${responseTimestamp.microsecondsSinceEpoch}',
        'isUser': false,
        'text': summaryText,
        'structured': structuredJson,
        'timestamp': timestamp,
        if (verse != null) 'verseId': verse.id,
        'dipaOffered': offeredCost,
        'dipaRemaining': diptiBalance,
      });

      recordChatHistoryExchange({
        'id': 'satsang_${DateTime.now().millisecondsSinceEpoch}',
        'timestamp': timestamp,
        'question': trimmed,
        'language': targetLang.code,
        'mode': 'ai_satsang',
        if (verse != null) 'contextVerseId': verse.id,
        'dipaOffered': offeredCost,
        'dipaRemaining': diptiBalance,
        'structuredOutput': structuredJson,
        'referencedVerses': structuredJson['referencedVerses'],
      });

      _activeSatsangInquiryId = null;
      satsangSending = false;
      changed();
      return true;
    } catch (e) {
      if (_disposed ||
          requestOwner != _dataOwner ||
          _activeSatsangInquiryId != thisInquiryId) {
        return false;
      }
      _activeSatsangInquiryId = null;
      satsangSending = false;
      if (e is AcharyaException) {
        satsangFailure = e.kind;
        if (e.isOffline) connectivity.setOffline();
        satsangChatError = e.message;
      } else {
        satsangFailure = AcharyaFailureKind.other;
        satsangChatError = e.toString();
      }
      if (conversation.isNotEmpty && conversation.last['isUser'] == true) {
        conversation.removeLast();
      }
      notifyListeners();
      return false;
    }
  }

  final List<Json> conversation = [];
  final List<Json> innerStateConversation = [];
  String? activeInnerStateTopicId;
  String? activeInnerStateTopicTitle;
  String? pendingInnerStateInquiry;
  dynamic acharyaSessionState;

  /// Resolves the user's effective spiritual seeker gender for visual representations.
  /// If set to 'male' in Profile Settings, returns 'male'.
  /// In all other cases (when 'female', 'other', or unset/guest), defaults to 'female'.
  String get effectiveGender {
    final g = auth.currentUser?.gender?.trim().toLowerCase();
    if (g == 'male') return 'male';
    return 'female';
  }

  void openInnerStateGuidance({
    String? topicId,
    String? topicTitle,
    String? initialInquiry,
  }) {
    activeInnerStateTopicId = topicId;
    activeInnerStateTopicTitle = topicTitle;
    pendingInnerStateInquiry =
        initialInquiry?.trim().isNotEmpty == true ? initialInquiry!.trim() : null;
    go(
      Destination.acharya,
      id: topicId != null ? 'inner_state:$topicId' : 'inner_state:default',
    );
  }

  void clearConversation() {
    conversation.clear();
    satsangChatError = null;
    satsangFailure = null;
    notifyListeners();
  }

  void clearInnerStateConversation() {
    innerStateConversation.clear();
    innerChatError = null;
    innerFailure = null;
    notifyListeners();
  }

  Future<bool> sendInnerStateInquiry(
    String question, {
    String? topicTitle,
  }) async {
    final requestOwner = _dataOwner;
    if (innerSending) return false;
    final trimmed = question.trim();
    if (trimmed.isEmpty) return false;

    if (aiAccessMode == AiAccessMode.diptiCredits) {
      if (!auth.isAuthenticated) {
        innerChatError = 'Please sign in to converse with Acharya-AI.';
        notifyListeners();
        return false;
      }
      if (!dipti.hasEnough(DiptiAction.acharyaChat)) {
        innerChatError =
            'You need at least ${DiptiAction.acharyaChat.cost} Dipa offerings to converse with Acharya-AI. Kindle more in Dipa Hub.';
        notifyListeners();
        return false;
      }
    }

    final thisInquiryId = ++_inquirySeq;
    _activeInnerInquiryId = thisInquiryId;
    innerSending = true;
    innerChatError = null;
    innerFailure = null;
    notifyListeners();

    final userTimestamp = DateTime.now();
    innerStateConversation.add({
      'id': 'inner_user_${userTimestamp.microsecondsSinceEpoch}',
      'isUser': true,
      'text': trimmed,
      'topic': topicTitle ?? activeInnerStateTopicTitle ?? '',
      'timestamp': userTimestamp.toIso8601String(),
    });

    try {
      final targetLang = uiLanguage;
      final instruction = AcharyaService.innerStateCounselingInstruction(
        targetLang.name,
        topicTitle: topicTitle ?? activeInnerStateTopicTitle,
        catalog: catalog,
      );

      final historyMessages = <Json>[];
      for (final msg in innerStateConversation) {
        if (msg['text'] is String) {
          historyMessages.add({
            'role': msg['isUser'] == true ? 'user' : 'assistant',
            'content': msg['text'] as String,
          });
        }
      }
      // Keep inner guidance bounded as well as Satsang. Sending an ever-growing
      // transcript can dominate latency and leave the request looking stuck.
      final recentMessages = historyMessages.length > 8
          ? historyMessages.sublist(historyMessages.length - 8)
          : historyMessages;

      String answer;
      try {
        answer = await generateAcharyaResponse(
          instruction: instruction,
          messages: recentMessages,
          maxTokens: 2048,
        );
      } on AcharyaException catch (e) {
        if (e.isOffline || e.isTimeout) rethrow;
        answer = _generateOfflineInnerStateGuidance(
          trimmed,
          topicTitle ?? activeInnerStateTopicTitle,
          targetLang,
        );
      }

      if (_disposed ||
          requestOwner != _dataOwner ||
          _activeInnerInquiryId != thisInquiryId) {
        return false;
      }
      if (dipti.hasEnough(DiptiAction.acharyaChat)) {
        dipti.consume(
          DiptiAction.acharyaChat,
          note:
              'Inner Guidance: ${topicTitle ?? activeInnerStateTopicTitle ?? "Self-Inquiry"}',
        );
      }
      dipti.recordAcharyaStudy();

      final responseTimestamp = DateTime.now();
      final timestamp = responseTimestamp.toIso8601String();
      innerStateConversation.add({
        'id': 'inner_acharya_${responseTimestamp.microsecondsSinceEpoch}',
        'isUser': false,
        'text': answer,
        'timestamp': timestamp,
        'topic': topicTitle ?? activeInnerStateTopicTitle ?? '',
        'dipaOffered': DiptiAction.acharyaChat.cost,
        'dipaRemaining': diptiBalance,
      });

      recordChatHistoryExchange({
        'id': 'inner_guidance_${DateTime.now().millisecondsSinceEpoch}',
        'timestamp': timestamp,
        'question': trimmed,
        'language': targetLang.code,
        'mode': 'inner_state_guidance',
        'topic': topicTitle ?? activeInnerStateTopicTitle ?? '',
        'dipaOffered': DiptiAction.acharyaChat.cost,
        'dipaRemaining': diptiBalance,
      });

      _activeInnerInquiryId = null;
      innerSending = false;
      changed();
      return true;
    } catch (e) {
      if (_disposed ||
          requestOwner != _dataOwner ||
          _activeInnerInquiryId != thisInquiryId) {
        return false;
      }
      _activeInnerInquiryId = null;
      innerSending = false;
      if (e is AcharyaException) {
        innerFailure = e.kind;
        if (e.isOffline) connectivity.setOffline();
        innerChatError = e.message;
      } else {
        innerFailure = AcharyaFailureKind.other;
        innerChatError = e.toString();
      }
      if (innerStateConversation.isNotEmpty &&
          innerStateConversation.last['isUser'] == true) {
        innerStateConversation.removeLast();
      }
      notifyListeners();
      return false;
    }
  }

  String _generateOfflineInnerStateGuidance(
    String userText,
    String? topicTitle,
    AppLanguage lang,
  ) {
    return switch (lang) {
      AppLanguage.nepali =>
        '''प्रिय साधक, म तिम्रो मनको यो अवस्थालाई पूर्ण प्रेम र संवेदनशीलताका साथ सुन्दैछु। तिम्रो हृदयको यो हलचल म पूर्ण रूपमा महसुस गर्न सक्छु, र यो कुरा मसँग बाँडेकोमा म तिम्रो आभारी छु।

जब मनमा यस्तो तरङ्ग उठ्छ, हामी प्रायः त्यसैलाई आफ्नो अन्तिम सत्य मान्न पुग्छौं। तर हामी हतार नगरी एक-एक कदम सँगै हिँडौं। मलाई अझ स्पष्ट बुझ्न मद्दत गर—वास्तवमा कुन घटना वा कसको व्यवहारले तिम्रो मनमा यो भावना जगायो? के तिमीले चाहेजस्तो नभएर तिमीलाई चोट पुगेको हो?

र यदि मन अहिले केही शान्त वा खुसी छ भने पनि विचार गर—के यो शान्ति बाह्य परिस्थितिको अनुकूलतामा मात्र टिकेको छ? यसको गहिरो मूल के हो, मलाई बताऊ।''',
      AppLanguage.hindi =>
        '''प्रिय साधक, मैं तुम्हारी इस मनःस्थिति को पूरी करुणा, धैर्य और आत्मीयता से सुन रहा हूँ। तुम्हारे भीतर जो भी चल रहा है, उसे मैं पूरी संवेदनशीलता से महसूस कर रहा हूँ और यहाँ तुम पूरी तरह सुरक्षित हो।

जब मन में ऐसी भावनाएँ या विक्षेप उठते हैं, तो हम प्रायः स्वयं को उन्हीं विचारों का रूप मान लेते हैं। पर हम जल्दबाजी नहीं करेंगे; धीरे-धीरे एक-एक कदम आगे बढ़ेंगे। मुझे स्पष्ट समझने में मदद करो—वास्तव में किस घटना, बात या परिस्थिति ने तुम्हारे भीतर यह उथल-पुथल जगाई है? किस अधूरी अपेक्षा या विचार ने तुम्हें भीतर से घेरा हुआ है?

और यदि मन इस समय प्रसन्न या शान्त भी अनुभव कर रहा है, तो विचार करो—क्या यह शान्ति बाहरी अनुकूलता पर निर्भर है? उस द्रष्टा को पहचानो जो इस सुख-दुख दोनों को देख रहा है। मुझे और बताओ, तुम्हारे हृदय में वास्तव में क्या चल रहा है?''',
      AppLanguage.english =>
        '''Dear seeker, I am listening to what you are experiencing with deep warmth, patience, and tender care. Please know that your feelings are fully heard and welcomed here without any judgment.

When turbulent feelings or questions stir within, we often feel completely entangled in the storm. Let us walk together, step by step, sentence by sentence. Help me understand what is truly happening: what specific situation, person, or unexpressed fear has stirred this in your heart? What is the core expectation that feels hurt or restless right now?

And even if your mind feels calm or happy at this moment, pause and observe: is this peace dependent on things going your way, or does it come from something deeper that never changes? Who is the one quietly witnessing both the sorrow and the joy? Share with me what is truly alive in your heart.''',
    };
  }

  final List<AppRoute> _routes = [const AppRoute(Destination.home)];
  AppRoute get route => _routes.last;
  List<AppRoute> get routes => List.unmodifiable(_routes);
  NavDirection navDirection = NavDirection.forward;
  int navigationEpoch = 0;
  int verseTransitionDirection = 0;
  bool readerDrawerOpen = false;
  VoidCallback? closeReaderDrawer;
  int get routeDepth => _routes.length;
  final Map<String, Passage> _verseRamCache = {};
  Passage? findLoadedPassage(String id) =>
      _verseRamCache[id] ?? catalog.findPassage(id);
  Passage get current =>
      _verseRamCache[currentId] ??
      catalog.findPassage(currentId) ??
      Passage({
        'id': currentId,
        'scriptureId': lastScriptureId,
        'chapter': 1,
        'number': 1,
        'original': '',
      });
  Passage? get currentOrNull =>
      _verseRamCache[currentId] ?? catalog.findPassage(currentId);
  Scripture get currentScripture => catalog.scripture(current.scriptureId);

  double getScrollOffset(String pageKey) => _pageScrollOffsets[pageKey] ?? 0.0;

  void saveScrollOffset(String pageKey, double offset) {
    if (offset < 0) return;
    _pageScrollOffsets[pageKey] = offset;
  }

  void clearVerseScrollOffsets() {
    _pageScrollOffsets.removeWhere((key, _) => key.startsWith('verse:'));
  }

  void clearAllScrollOffsets() {
    _pageScrollOffsets.clear();
    acharyaSessionState = null;
  }

  bool _startupSyncStarted = false;
  void triggerStartupSync() {
    if (_startupSyncStarted || _disposed) return;
    _startupSyncStarted = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_disposed) _runStartupSync();
    });
  }

  void _runStartupSync() {
    if (_disposed) return;
    if (catalog is LocalCatalog) {
      unawaited(() async {
        await databaseContent.restoreCachedContent(catalog as LocalCatalog);
        await syncDatabaseScriptures();
        databaseContent.watchScriptures(
          catalog as LocalCatalog,
          onUpdated: notifyContentUpdated,
        );
      }());
    }
    if (auth.isAuthenticated) {
      unawaited(triggerCloudSync());
    }
    contentSync.start();
  }

  void finishSplash() {
    final nextStage = !languageSelected
        ? StartupStage.language
        : !onboardingCompleted
        ? StartupStage.onboarding
        : !welcomeCompleted
        ? StartupStage.welcome
        : (!authCompleted && !authSkipped && !auth.isAuthenticated)
        ? StartupStage.auth
        : StartupStage.ready;
    stage = nextStage;
    if (nextStage == StartupStage.ready) {
      triggerStartupSync();
    }
    notifyListeners();
  }

  void completeLanguageSelection(AppLanguage language) {
    languageSelected = true;
    uiLanguage = language;
    readingLanguage = language;
    stage = !onboardingCompleted
        ? StartupStage.onboarding
        : !welcomeCompleted
        ? StartupStage.welcome
        : (!authCompleted && !authSkipped && !auth.isAuthenticated)
        ? StartupStage.auth
        : StartupStage.ready;
    changed();
  }

  void completeOnboarding() {
    onboardingCompleted = true;
    stage = StartupStage.welcome;
    changed();
  }

  void completeWelcome(ScriptureCategory? category) {
    welcomeCompleted = true;
    if (!authCompleted && !authSkipped && !auth.isAuthenticated) {
      stage = StartupStage.auth;
    } else {
      stage = StartupStage.ready;
      _routes
        ..clear()
        ..add(const AppRoute(Destination.home));
      if (category != null) {
        openScripture(
          catalog.scriptures.firstWhere((s) => s.category == category).id,
        );
      }
      triggerStartupSync();
    }
    changed();
  }

  void completeAuth(UserModel user, {bool preserveRoute = false}) {
    _switchPrivateOwner(user.id);
    authCompleted = true;
    authSkipped = false;
    stage = StartupStage.ready;
    if (!preserveRoute) {
      _routes
        ..clear()
        ..add(const AppRoute(Destination.home));
    }
    triggerStartupSync();
    changed();
  }

  void skipAuth({bool preserveRoute = false}) {
    authSkipped = true;
    stage = StartupStage.ready;
    if (!preserveRoute) {
      _routes
        ..clear()
        ..add(const AppRoute(Destination.home));
    }
    unawaited(auth.continueAsGuest());
    triggerStartupSync();
    changed();
  }

  Future<void> signOut({bool preserveRoute = false}) async {
    if (auth.isAuthenticated) {
      await triggerCloudSync().timeout(
        const Duration(seconds: 10),
        onTimeout: () {},
      );
    }
    await auth.signOut();
    clearAllScrollOffsets();
    _switchPrivateOwner('guest');
    if (!preserveRoute) {
      _routes
        ..clear()
        ..add(const AppRoute(Destination.home));
    }
    authCompleted = false;
    authSkipped = true;
    syncService.reset();
    changed();
  }

  Future<void> triggerCloudSync({bool force = true}) async {
    if (!auth.isAuthenticated) return;
    _privateSyncTimer?.cancel();
    if (_dataOwner != auth.currentUser!.id) {
      _switchPrivateOwner(auth.currentUser!.id);
    }
    Set<String> combinedIds() => {
      ...savedIds,
      ...favoriteScriptureIds.map((id) => '$_favoritePrefix$id'),
    };
    final before = combinedIds();
    final beforePositions = Map<String, String>.from(positions);
    final beforeSettings = _buildSettingsSnapshot();
    final snapshotSignature = jsonEncode([
      before.toList()..sort(),
      beforePositions,
      beforeSettings,
    ]);
    if (!force &&
        _lastSyncSnapshot == snapshotSignature &&
        syncService.status == SyncStatus.synced) {
      return;
    }
    await syncService.syncUserData(
      auth: auth,
      savedIds: before,
      positions: beforePositions,
      settingsSnapshot: beforeSettings,
      onMergeCloudBookmarks: (merged) {
        _applyingCloud = true;
        final now = combinedIds();
        final addedWhileSyncing = now.difference(before);
        final removedWhileSyncing = before.difference(now);
        final result = merged
            .difference(removedWhileSyncing)
            .union(addedWhileSyncing);
        savedIds
          ..clear()
          ..addAll(result.where((id) => !id.startsWith(_favoritePrefix)));
        favoriteScriptureIds
          ..clear()
          ..addAll(
            result
                .where((id) => id.startsWith(_favoritePrefix))
                .map((id) => id.substring(_favoritePrefix.length)),
          );
        changed();
      },
      onMergeCloudPositions: (cloud) {
        for (final entry in cloud.entries) {
          if (positions[entry.key] == beforePositions[entry.key]) {
            positions[entry.key] = entry.value;
          }
        }
        changed();
      },
      onMergeCloudSettings: (cloud) {
        _applyingCloud = true;
        final currentSettings = _buildSettingsSnapshot();
        for (final entry in currentSettings.entries) {
          if (jsonEncode(entry.value) !=
              jsonEncode(beforeSettings[entry.key])) {
            cloud[entry.key] = entry.value;
          }
        }
        // Apply only recognized preferences and validate numeric limits. Cloud
        // data cannot set API keys, navigation, account or entitlement fields.
        themeMode =
            ThemeMode.values
                .where((t) => t.name == cloud['theme'])
                .firstOrNull ??
            themeMode;
        final size = cloud['fontScale'];
        if (size is num && size.isFinite && size >= .5 && size <= 3) {
          fontScale = size.toDouble();
        }
        if (cloud['keepAwake'] is bool && cloud['keepAwake'] != keepAwake) {
          setKeepAwake(cloud['keepAwake'] as bool);
        }
        uiLanguage =
            AppLanguage.values
                .where((l) => l.code == cloud['uiLanguage'])
                .firstOrNull ??
            uiLanguage;
        readingLanguage =
            AppLanguage.values
                .where((l) => l.code == cloud['readingLanguage'])
                .firstOrNull ??
            readingLanguage;
        for (final entry in cloud.entries) {
          if (entry.value is! String || (entry.value as String).length > 100) {
            continue;
          }
          switch (entry.key) {
            case 'sanskritFont':
              sanskritFont = entry.value as String;
            case 'speechEngine':
              speechEngine = entry.value as String;
            case 'speechVoice':
              speechVoice = entry.value as String;
            case 'pace':
              pace = entry.value as String;
          }
        }
        if (cloud['layerOrder'] is List) {
          final order = (cloud['layerOrder'] as List)
              .map(
                (id) => VerseLayer.values.where((l) => l.id == id).firstOrNull,
              )
              .whereType<VerseLayer>();
          layerOrder = {
            VerseLayer.original,
            ...order,
            ...VerseLayer.values,
          }.toList();
        }
        if (cloud['visibleLayers'] is List) {
          visibleLayers = {
            VerseLayer.original,
            ...VerseLayer.values.where(
              (l) => (cloud['visibleLayers'] as List).contains(l.id),
            ),
          };
        }
        if (auth.isAuthenticated) {
          final cloudSeekerTitle = cloud['seekerTitle'];
          final cloudSpiritualIntent = cloud['spiritualIntent'];
          final cloudAvatarUrl = cloud['avatarUrl'];
          final cloudGender = cloud['gender'];
          final newTitle =
              cloudSeekerTitle is String && cloudSeekerTitle.length <= 100
              ? cloudSeekerTitle
              : null;
          final newIntent =
              cloudSpiritualIntent is String &&
                  cloudSpiritualIntent.length <= 300
              ? cloudSpiritualIntent
              : null;
          final newAvatar =
              cloudAvatarUrl is String &&
                  (AuthService.isPictureData(cloudAvatarUrl) ||
                      cloudAvatarUrl.startsWith('preset:'))
              ? cloudAvatarUrl
              : null;
          final newGender =
              cloudGender is String && cloudGender.isNotEmpty
              ? cloudGender
              : null;
          if (newTitle != null ||
              newIntent != null ||
              newAvatar != null ||
              newGender != null) {
            auth.updateProfile(
              seekerTitle: newTitle,
              spiritualIntent: newIntent,
              avatarUrl: newAvatar,
              gender: newGender,
            );
          }
        }
        if (cloud['verseNotes'] is Map) {
          verseNotes
            ..clear()
            ..addAll(Map<String, String>.from(cloud['verseNotes'] as Map));
        }
        if (cloud['chatHistory'] is List) {
          chatHistoryRecords
            ..clear()
            ..addAll(
              (cloud['chatHistory'] as List).whereType<Map>().map(
                (e) => Map<String, dynamic>.from(e),
              ),
            );
        }
        if (cloud['dipa'] is Map) {
          dipti.loadFromJson(Map<String, dynamic>.from(cloud['dipa'] as Map));
          if (auth.isAuthenticated &&
              _dataOwner != 'guest' &&
              connectivity.isOnline) {
            dipti.recordStreakPresence();
          }
        }
        changed();
        _applyingCloud = false;
      },
    );
    if (syncService.status == SyncStatus.synced) {
      _lastSyncSnapshot = snapshotSignature;
    }
  }

  Map<String, dynamic> _buildSettingsSnapshot() {
    final user = auth.currentUser;
    return {
      'theme': themeMode.name,
      'fontScale': fontScale,
      'sanskritFont': sanskritFont,
      'keepAwake': keepAwake,
      'uiLanguage': uiLanguage.code,
      'readingLanguage': readingLanguage.code,
      'layerOrder': layerOrder.map((l) => l.id).toList(),
      'visibleLayers': visibleLayers.map((l) => l.id).toList(),
      'speechEngine': speechEngine,
      'speechVoice': speechVoice,
      'pace': pace,
      'dipa': dipti.toJson(),
      'verseNotes': Map<String, String>.from(verseNotes),
      'chatHistory': List<Json>.from(chatHistoryRecords),
      if (user?.seekerTitle != null && user!.seekerTitle!.isNotEmpty)
        'seekerTitle': user.seekerTitle,
      if (user?.spiritualIntent != null && user!.spiritualIntent!.isNotEmpty)
        'spiritualIntent': user.spiritualIntent,
      if (user?.avatarUrl != null && user!.avatarUrl!.isNotEmpty)
        'avatarUrl': user.avatarUrl,
      if (user?.gender != null && user!.gender!.isNotEmpty)
        'gender': user.gender,
    };
  }

  void replayJourney() {
    stage = StartupStage.onboarding;
    notifyListeners();
  }

  void enterPreview() {
    stage = StartupStage.ready;
    notifyListeners();
  }

  static int? _dockIndexFor(Destination d) => switch (d) {
    Destination.home => 0,
    Destination.darshanam => 1,
    Destination.dictionary => 3,
    Destination.sangha => 4,
    _ => null,
  };

  void go(Destination destination, {String? id, ScriptureCategory? category}) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (route.destination == destination &&
        route.id == id &&
        route.category == category) {
      return;
    }
    if (fullscreen) setFullscreen(false);

    if (destination == Destination.acharya) {
      navDirection = NavDirection.modalUp;
    } else {
      final oldDock = _dockIndexFor(route.destination);
      final newDock = _dockIndexFor(destination);
      if (oldDock != null && newDock != null) {
        navDirection = newDock >= oldDock
            ? NavDirection.tabRight
            : NavDirection.tabLeft;
      } else {
        navDirection = NavDirection.forward;
      }
    }
    navigationEpoch++;
    _routes.add(AppRoute(destination, id: id, category: category));
    changed();
  }

  void openSettings({String? section}) {
    _settingsNavigationEpoch++;
    if (section == 'all_settings' || section == null) {
      go(Destination.profile, id: 'all_settings');
      return;
    }
    if (route.destination == Destination.settings) {
      if (route.id != section) {
        _routes.removeLast();
        _routes.add(AppRoute(Destination.settings, id: section));
      }
      notifyListeners();
      return;
    }
    go(Destination.settings, id: section);
  }

  bool back() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (fullscreen) {
      setFullscreen(false);
      return true;
    }
    if (_routes.length > 1) {
      final popped = _routes.removeLast();
      if (popped.destination == Destination.acharya) {
        navDirection = NavDirection.modalDown;
        acharyaSessionState = null;
      } else {
        navDirection = NavDirection.back;
      }
      navigationEpoch++;
      _pageScrollOffsets.remove(popped.routeKey);
      if (popped.destination == Destination.reader) {
        clearVerseScrollOffsets();
      }
      changed();
      return true;
    }
    return false;
  }

  void home() {
    FocusManager.instance.primaryFocus?.unfocus();
    setFullscreen(false);
    if (route.destination != Destination.home) {
      navDirection = NavDirection.tabLeft;
      navigationEpoch++;
    }
    _pageScrollOffsets.clear();
    _routes
      ..clear()
      ..add(const AppRoute(Destination.home));
    changed();
  }

  void resumeReading() => openScripture(lastScriptureId);
  void openScripture(String id) {
    final verses = catalog.versesFor(id);
    if (verses.isEmpty) {
      unawaited(
        ensureScriptureLoaded(id).then((_) {
          final loaded = catalog.versesFor(id);
          if (loaded.isNotEmpty) {
            openPassage(loaded.first.id);
          }
        }),
      );
      return;
    }
    final remembered = catalog.findPassage(positions[id] ?? '');
    openPassage(remembered?.id ?? verses.first.id);
  }

  /// Marks a verse as read in the Sankalpa tracker when opened in the reader.
  void markVerseOpened(Passage verse) {
    String? catName;
    try {
      catName = catalog.scripture(verse.scriptureId).category.name;
    } catch (_) {}
    final loadedCount = catalog.versesFor(verse.scriptureId).length;
    final canonicalCount =
        Scripture.canonicalCounts[verse.scriptureId]?.verses ?? loadedCount;
    dipti.recordVerseRead(
      verseId: verse.id,
      scriptureId: verse.scriptureId,
      categoryName: catName,
      totalScriptureVerses: canonicalCount > 0 ? canonicalCount : loadedCount,
    );
  }

  void openPassage(String id) {
    final verse = _verseRamCache[id] ?? catalog.findPassage(id);
    if (verse == null) return;
    if (currentId != id) {
      final verses = catalog.versesFor(verse.scriptureId);
      final oldIdx = verses.indexWhere((v) => v.id == currentId);
      final newIdx = verses.indexWhere((v) => v.id == id);
      if (oldIdx != -1 && newIdx != -1 && oldIdx != newIdx) {
        verseTransitionDirection = newIdx > oldIdx ? 1 : -1;
      } else {
        verseTransitionDirection = 0;
      }
    }
    currentId = id;
    lastScriptureId = verse.scriptureId;
    positions[verse.scriptureId] = id;
    positionTimestamps[verse.scriptureId] =
        DateTime.now().millisecondsSinceEpoch;
    if (route.destination != Destination.reader) {
      clearVerseScrollOffsets();
      go(Destination.reader);
    }
    markVerseOpened(verse);
    changed();
    unawaited(
      fetchVerseForLanguage(id, readingLanguage.code).then((_) {
        preloadAdjacentVerses(id);
      }),
    );
  }

  /// Open the exact source used by a quiz even on an older offline edition.
  void openReferencedPassage(Passage passage) {
    if (catalog is LocalCatalog) {
      (catalog as LocalCatalog).mergePassages([passage]);
    }
    _verseRamCache[passage.id] = passage;
    openPassage(passage.id);
  }

  Future<void> syncDatabaseScriptures() async {
    if (catalog is LocalCatalog) {
      await databaseContent.syncScriptures(
        catalog as LocalCatalog,
        onUpdated: notifyListeners,
      );
    }
  }

  final Map<String, Future<void>> _scriptureFetches = {};

  bool isVerseLoading(String verseId, [String? languageCode]) {
    final lang = languageCode ?? readingLanguage.code;
    return _verseFetches.containsKey('$verseId:$lang');
  }

  bool isScriptureLoading(String scriptureId) =>
      _scriptureFetches.containsKey(scriptureId);

  bool get isCurrentVerseLoading => isVerseLoading(currentId);

  bool isVerseHydrated(String verseId, [String? languageCode]) {
    final lang = languageCode ?? readingLanguage.code;
    final verse = _verseRamCache[verseId] ?? catalog.findPassage(verseId);
    if (verse == null) return false;
    return verse.meaningStrict(lang).isNotEmpty &&
        verse.commentaryStrict(lang).isNotEmpty;
  }

  Future<void> fetchVerseForLanguage(
    String verseId,
    String languageCode, {
    bool notify = true,
  }) async {
    if (catalog is! LocalCatalog) return;
    if (isVerseHydrated(verseId, languageCode)) {
      final cached = catalog.findPassage(verseId);
      if (cached != null) _verseRamCache[verseId] = cached;
      return;
    }

    final key = '$verseId:$languageCode';
    final existing = _verseFetches[key];
    if (existing != null) return existing;

    final request = databaseContent
        .fetchVerseInLanguage(
          verseId,
          languageCode,
          catalog as LocalCatalog,
          onUpdated: notify ? changed : null,
        )
        .then<void>((passage) {
          if (passage != null) {
            _verseRamCache[verseId] = passage;
          }
        })
        .whenComplete(() {
          _verseFetches.remove(key);
          if (notify || verseId == currentId) {
            changed();
          }
        });
    _verseFetches[key] = request;
    if (notify) {
      changed();
    }
    return request;
  }

  void preloadAdjacentVerses(String verseId) {
    final passage = _verseRamCache[verseId] ?? catalog.findPassage(verseId);
    if (passage == null) return;
    final verses = catalog.versesFor(passage.scriptureId);
    final idx = verses.indexWhere((v) => v.id == verseId);
    if (idx == -1) return;

    for (final offset in const [-2, -1, 1, 2]) {
      final targetIdx = idx + offset;
      if (targetIdx >= 0 && targetIdx < verses.length) {
        final targetId = verses[targetIdx].id;
        if (!isVerseHydrated(targetId, readingLanguage.code)) {
          unawaited(
            fetchVerseForLanguage(
              targetId,
              readingLanguage.code,
              notify: false,
            ),
          );
        }
      }
    }
  }

  Future<void> ensureScriptureLoaded(String scriptureId) async {
    if (catalog.versesFor(scriptureId).isEmpty && catalog is LocalCatalog) {
      final existing = _scriptureFetches[scriptureId];
      if (existing != null) return existing;
      final request = databaseContent
          .fetchScripturePassages(
            scriptureId,
            catalog as LocalCatalog,
            onUpdated: changed,
          )
          .whenComplete(() {
            _scriptureFetches.remove(scriptureId);
            changed();
          });
      _scriptureFetches[scriptureId] = request;
      changed();
      await request;
    }
  }

  void openWord(String wordId) => go(Destination.wordDetail, id: wordId);

  void adjacent(int offset) {
    final verses = catalog.versesFor(current.scriptureId);
    final target = verses.indexWhere((v) => v.id == currentId) + offset;
    if (target >= 0 && target < verses.length) {
      verseTransitionDirection = offset > 0 ? 1 : -1;
      openPassage(verses[target].id);
    }
  }

  void toggleSaved(String id) {
    if (!auth.isAuthenticated) return;
    if (!savedIds.add(id)) savedIds.remove(id);
    if (auth.isAuthenticated) {
      unawaited(triggerCloudSync());
    }
    changed();
  }

  bool isFavoriteScripture(String scriptureId) =>
      favoriteScriptureIds.contains(scriptureId);

  /// Adds or removes a scripture from the seeker's favourites (My Books).
  /// Persists locally at once and, for signed-in seekers, syncs to the cloud.
  void toggleFavoriteScripture(String scriptureId) {
    if (!favoriteScriptureIds.add(scriptureId)) {
      favoriteScriptureIds.remove(scriptureId);
    }
    if (auth.isAuthenticated) {
      unawaited(triggerCloudSync());
    }
    changed();
  }

  static const String _favoritePrefix = 'fav:';

  String getVerseNote(String verseId) => verseNotes[verseId] ?? '';

  bool hasVerseNote(String verseId) =>
      (verseNotes[verseId] ?? '').trim().isNotEmpty;

  Future<void> saveVerseNote(String verseId, String note) async {
    if (!auth.isAuthenticated) {
      return;
    }
    if (note.length > 10000) {
      throw ArgumentError('Notes are limited to 10,000 characters.');
    }
    final trimmed = note.trim();
    if (trimmed.isEmpty) {
      await deleteVerseNote(verseId);
      return;
    }
    verseNotes[verseId] = trimmed;
    changed();
    await triggerCloudSync();
  }

  Future<void> deleteVerseNote(String verseId) async {
    if (!auth.isAuthenticated) return;
    verseNotes.remove(verseId);
    changed();
    await triggerCloudSync();
  }

  void setTheme(ThemeMode value) {
    themeMode = value;
    changed();
  }

  AppLanguage get effectiveFaqLanguage {
    if (uiLanguage != AppLanguage.english) {
      return uiLanguage;
    }
    return readingLanguage;
  }

  AppLanguage faqLanguageFor([AppLanguage? contextLanguage]) {
    if (contextLanguage != null && contextLanguage != AppLanguage.english) {
      return contextLanguage;
    }
    if (uiLanguage != AppLanguage.english) {
      return uiLanguage;
    }
    return readingLanguage;
  }

  void setUiLanguage(AppLanguage value) {
    uiLanguage = value;
    changed();
  }

  void setReadingLanguage(AppLanguage value) {
    readingLanguage = value;
    changed();
    if (route.destination == Destination.reader ||
        route.destination == Destination.verseDetail) {
      unawaited(fetchVerseForLanguage(currentId, value.code));
    }
  }

  void setFontScale(double value) {
    fontScale = value;
    changed();
  }

  void setSanskritFont(String font) {
    sanskritFont = font;
    changed();
  }

  void setKeepAwake(bool value) {
    keepAwake = value;
    unawaited(
      WakelockPlus.toggle(enable: value).catchError((Object error) {
        if (_disposed) return;
        displayError = 'Screen-awake control is unavailable on this device.';
        notifyListeners();
      }),
    );
    changed();
  }

  void setFullscreen(bool value) {
    fullscreen = value;
    unawaited(
      SystemChrome.setEnabledSystemUIMode(
        value ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
      ),
    );
    notifyListeners();
  }

  void toggleLayer(VerseLayer layer) {
    if (layer == VerseLayer.original) return;
    if (!visibleLayers.add(layer)) visibleLayers.remove(layer);
    changed();
  }

  void reorderLayer(int oldIndex, int newIndex) {
    if (oldIndex == 0) return;
    newIndex = newIndex.clamp(1, layerOrder.length - 1);
    layerOrder.insert(newIndex, layerOrder.removeAt(oldIndex));
    changed();
  }

  void resetLayers() {
    layerOrder = VerseLayer.values.toList();
    visibleLayers = VerseLayer.values.toSet();
    changed();
  }

  void resetAppearance() {
    themeMode = ThemeMode.light;
    fontScale = 1;
    sanskritFont = defaultSanskritFont;
    setKeepAwake(false);
    speechEngine = 'Device TTS';
    speechVoice = SanskritReciterVoice.defaultId;
    pace = 'Quick';
    resetLayers();
  }

  /// Resets seeker profile metadata (moniker, seeker title, spiritual intent,
  /// age, occupation, gender, and custom avatar) back to default values.
  Future<void> resetProfileSettings() async {
    await auth.resetProfileToDefaults();
    changed();
  }

  /// Clears active scripture reading places and personal study reflections.
  void clearReadingProgressAndNotes() {
    positions.clear();
    positionTimestamps.clear();
    verseNotes.clear();
    changed();
  }

  /// Resets today's daily check-in, quiz, and Sankalpa state for developer testing.
  void resetDailyPracticeForDeveloper() {
    dipti.resetDailyPracticeForDeveloper();
    changed();
  }

  /// Clears cached AI study analysis and conversation history for developer testing.
  void clearAiAndAudioCacheForDeveloper() {
    aiStudyResults.clear();
    conversation.clear();
    innerStateConversation.clear();
    changed();
  }

  /// Opens a specific startup stage (language, onboarding, welcome, auth) for developer testing.
  void reopenStartupStage(StartupStage targetStage) {
    stage = targetStage;
    notifyListeners();
  }

  void recordChatHistoryExchange(Json record) {
    if (!auth.isAuthenticated) return;
    chatHistoryRecords.insert(0, record);
    if (chatHistoryRecords.length > 100) {
      chatHistoryRecords.removeRange(100, chatHistoryRecords.length);
    }
    unawaited(_saveChatHistoryToFirebase(record));
  }

  Future<void> _saveChatHistoryToFirebase(Json record) => triggerCloudSync();

  void changed() {
    if (_disposed) return;
    _privateAccounts[_dataOwner] = {
      'saved': savedIds.toList(),
      'favoriteScriptures': favoriteScriptureIds.toList(),
      'positions': Map<String, String>.from(positions),
      'positionTimestamps': Map<String, int>.from(positionTimestamps),
      'notes': Map<String, String>.from(verseNotes),
      'dipti': dipti.toJson(),
      'chatHistoryRecords': List<Json>.from(chatHistoryRecords),
    };
    notifyListeners();
    if (!_applyingCloud) _schedulePrivateSync();
    if (writePreferences == null) return;
    _preferenceDebounce?.cancel();
    _preferenceDebounce = Timer(
      const Duration(milliseconds: 160),
      _commitPreferenceWrite,
    );
  }

  Json _preferenceSnapshot() => <String, dynamic>{
    'languageSelected': languageSelected,
    'onboarding': onboardingCompleted,
    'welcome': welcomeCompleted,
    'authSkipped': authSkipped,
    'authCompleted': authCompleted,
    'theme': themeMode.name,
    'fontScale': fontScale,
    'sanskritFont': sanskritFont,
    'keepAwake': keepAwake,
    if (!auth.isAuthenticated) ...{
      'saved': savedIds.toList(),
      'favoriteScriptures': favoriteScriptureIds.toList(),
      'positions': Map<String, String>.from(positions),
      'positionTimestamps': Map<String, int>.from(positionTimestamps),
      'notes': Map<String, String>.from(verseNotes),
      'chatHistoryRecords': List<Json>.from(chatHistoryRecords),
      'dipti': dipti.toJson(),
    },
    'dataOwner': _dataOwner,
    'privateAccounts': _privateAccounts,
    'lastScripture': lastScriptureId,
    'layerOrder': layerOrder.map((l) => l.id).toList(),
    'visibleLayers': visibleLayers.map((l) => l.id).toList(),
    'speechEngine': speechEngine,
    'speechVoice': speechVoice,
    'pace': pace,
    'provider': provider,
    'model': model,
    'language': language,
    'uiLanguage': uiLanguage.code,
    'readingLanguage': readingLanguage.code,
    'dateScript': dateScript.id,
    'aiAccessMode': aiAccessMode.id,
    'managedApiKey': managedApiKey,
    'autoOfferDipa': autoOfferDipa,
  };

  void _commitPreferenceWrite() {
    _preferenceDebounce?.cancel();
    _preferenceDebounce = null;
    if (writePreferences == null) return;
    final snapshot = _preferenceSnapshot();
    _pendingWrite = _pendingWrite
        .then((_) => writePreferences!(snapshot))
        .catchError((Object error) {
          persistenceError = 'Could not save preferences on this device.';
        });
  }

  void applyScriptureUpdate() {
    if (route.destination == Destination.reader ||
        route.destination == Destination.verseDetail) {
      return;
    }
    final next = contentSync.pendingCatalog;
    if (next != null) {
      catalog = next;
      contentSync.markApplied();
      notifyListeners();
    }
  }

  @override
  void dispose() {
    if (_preferenceDebounce != null) _commitPreferenceWrite();
    _disposed = true;
    _privateSyncTimer?.cancel();
    clearAllScrollOffsets();
    syncService.reset();
    databaseContent.dispose();
    auth.removeListener(_onIdentityChanged);
    sangha.dispose();
    dipti.removeListener(_onDipaChanged);
    dipti.dispose();
    speechService.dispose();
    speechRecognition.dispose();
    contentSync.dispose();
    acharya.dispose();
    connectivity.dispose();
    acharyaSessionState = null;
    database?.close();
    super.dispose();
  }

  void notifyContentUpdated() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  Future<void> flushPreferences() async {
    if (_preferenceDebounce != null) _commitPreferenceWrite();
    await _pendingWrite;
  }
}

Future<AppController> loadApplication() async {
  final preferences = SharedPreferencesAsync();
  final releaseService = ContentReleaseService();
  final catalog = await releaseService.load();
  final databaseContent = DatabaseContentService(prefs: preferences);

  final auth = AuthService(prefs: preferences);
  await auth.init();
  final syncService = CloudSyncService(prefs: preferences);
  await syncService.init();
  final connectivity = ConnectivityService();
  connectivity.startMonitoring();

  Json data = {};
  try {
    final raw = await preferences.getString('atmadipa_ui_preferences_v2');
    if (raw != null) data = jsonDecode(raw) as Json;
  } catch (_) {
    /* Recover with readable defaults if local settings are corrupt. */
  }
  AppDatabase? database;
  try {
    database = AppDatabase();
  } catch (e) {
    debugPrint('AppDatabase initialization notice: $e');
  }

  final app = AppController(
    catalog,
    preferences: data,
    auth: auth,
    syncService: syncService,
    connectivity: connectivity,
    contentSync: releaseService,
    databaseContent: databaseContent,
    database: database,
    writePreferences: (value) =>
        preferences.setString('atmadipa_ui_preferences_v2', jsonEncode(value)),
  );
  await app.restoreAiKey();
  if (app.keepAwake) app.setKeepAwake(true);
  return app;
}
