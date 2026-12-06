import 'dart:async';
import 'dart:convert';
import 'dart:math' show Random;

import 'package:cloud_firestore/cloud_firestore.dart'
    show FieldValue, FirebaseFirestore;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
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
import 'services/cloud_asset_manager.dart';
import 'services/connectivity_service.dart';
import 'services/content_release_service.dart';
import 'services/database_content_service.dart';
import 'services/dipti_credit_service.dart';
import 'services/atma_calendar_repository.dart';
import 'services/atma_calendar_service.dart';
import 'services/nepali_date_service.dart';
import 'services/notification_planner.dart';
import 'services/notification_service.dart';
import 'services/notification_background_service.dart';
import 'services/grantha_vaani_player.dart';
import 'services/sadhana_experience_repository.dart';
import 'services/sadhana_music.dart';
import 'services/sanskrit_speech_service.dart';
import 'services/speech_recognition_service.dart';
import 'database/database.dart' show AppDatabase;
import 'sangha/sangha_repository.dart';
import 'sangha/sangha_service.dart';
import 'sangha/circle_practice.dart';

export 'services/atma_calendar_service.dart' show CulturalRegion;
export 'services/nepali_date_service.dart'
    show AppDateScript, NepaliDateService, FormattedDateTime;
export 'services/notification_planner.dart'
    show
        NotificationCadence,
        NotificationKind,
        NotificationPayload,
        NotificationSettings,
        NotificationWindow,
        PlannedNotification,
        RecentNotificationItem;
export 'services/sanskrit_speech_service.dart' show SanskritReciterVoice;

enum StartupStage {
  splash,
  language,
  onboarding,
  welcome,
  auth,
  preparingSanctuary,
  ready,
}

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
  bookReader,
  directReader,
  granthaVaani,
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
  sadhana,
  sadhanaGuided,
  sadhanaExperiences,
  streak,
  explore,
  calendar,
}

enum NavDirection { forward, back, tabLeft, tabRight, modalUp, modalDown }

enum ScriptureReadingMode { verseReading, granthaVaani, quickRead }

class HeritageFilterPrefs {
  const HeritageFilterPrefs({
    this.showCanonicalShastric = true,
    this.showTraditionalParampara = true,
    this.showFolkCultural = true,
    this.showMoralWisdom = true,
    this.includeShlokaTexts = true,
    this.includeDirectReading = true,
    this.includeRitualVidhi = true,
    this.includeLocalized = true,
    this.regionFilter = 'ALL',
  });

  final bool showCanonicalShastric;
  final bool showTraditionalParampara;
  final bool showFolkCultural;
  final bool showMoralWisdom;
  final bool includeShlokaTexts;
  final bool includeDirectReading;
  final bool includeRitualVidhi;
  final bool includeLocalized;
  final String regionFilter;

  bool get isDefault =>
      showCanonicalShastric &&
      showTraditionalParampara &&
      showFolkCultural &&
      showMoralWisdom &&
      includeShlokaTexts &&
      includeDirectReading &&
      includeRitualVidhi &&
      includeLocalized &&
      regionFilter == 'ALL';

  int get activeFilterCount {
    var count = 0;
    if (!showCanonicalShastric) count++;
    if (!showTraditionalParampara) count++;
    if (!showFolkCultural) count++;
    if (!showMoralWisdom) count++;
    if (!includeShlokaTexts) count++;
    if (!includeDirectReading) count++;
    if (!includeRitualVidhi) count++;
    if (!includeLocalized) count++;
    if (regionFilter != 'ALL') count++;
    return count;
  }

  bool matchesHeritageScripture(Scripture s) {
    final tierOk = switch (s.authenticityTier) {
      AuthenticityTier.canonicalShastric => showCanonicalShastric,
      AuthenticityTier.traditionalParampara => showTraditionalParampara,
      AuthenticityTier.folkCultural => showFolkCultural,
      AuthenticityTier.moralWisdom => showMoralWisdom,
    };
    if (!tierOk) return false;

    final engineOk = switch (s.contentEngine) {
      ContentEngine.shlokaStudy => includeShlokaTexts,
      ContentEngine.directReading => includeDirectReading,
      ContentEngine.ritualVidhi => includeRitualVidhi,
    };
    if (!engineOk) return false;

    if (s.isLocalized && !includeLocalized) return false;
    if (regionFilter != 'ALL' && s.regionOrigin != regionFilter) return false;
    return true;
  }

  HeritageFilterPrefs copyWith({
    bool? showCanonicalShastric,
    bool? showTraditionalParampara,
    bool? showFolkCultural,
    bool? showMoralWisdom,
    bool? includeShlokaTexts,
    bool? includeDirectReading,
    bool? includeRitualVidhi,
    bool? includeLocalized,
    String? regionFilter,
  }) {
    return HeritageFilterPrefs(
      showCanonicalShastric:
          showCanonicalShastric ?? this.showCanonicalShastric,
      showTraditionalParampara:
          showTraditionalParampara ?? this.showTraditionalParampara,
      showFolkCultural: showFolkCultural ?? this.showFolkCultural,
      showMoralWisdom: showMoralWisdom ?? this.showMoralWisdom,
      includeShlokaTexts: includeShlokaTexts ?? this.includeShlokaTexts,
      includeDirectReading: includeDirectReading ?? this.includeDirectReading,
      includeRitualVidhi: includeRitualVidhi ?? this.includeRitualVidhi,
      includeLocalized: includeLocalized ?? this.includeLocalized,
      regionFilter: regionFilter ?? this.regionFilter,
    );
  }

  Json toJson() => {
    'showCanonicalShastric': showCanonicalShastric,
    'showTraditionalParampara': showTraditionalParampara,
    'showFolkCultural': showFolkCultural,
    'showMoralWisdom': showMoralWisdom,
    'includeShlokaTexts': includeShlokaTexts,
    'includeDirectReading': includeDirectReading,
    'includeRitualVidhi': includeRitualVidhi,
    'includeLocalized': includeLocalized,
    'regionFilter': regionFilter,
  };

  factory HeritageFilterPrefs.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const HeritageFilterPrefs();
    return HeritageFilterPrefs(
      showCanonicalShastric: json['showCanonicalShastric'] as bool? ?? true,
      showTraditionalParampara:
          json['showTraditionalParampara'] as bool? ?? true,
      showFolkCultural: json['showFolkCultural'] as bool? ?? true,
      showMoralWisdom: json['showMoralWisdom'] as bool? ?? true,
      includeShlokaTexts: json['includeShlokaTexts'] as bool? ?? true,
      includeDirectReading: json['includeDirectReading'] as bool? ?? true,
      includeRitualVidhi: json['includeRitualVidhi'] as bool? ?? true,
      includeLocalized: json['includeLocalized'] as bool? ?? true,
      regionFilter: (json['regionFilter'] as String? ?? 'ALL')
          .trim()
          .toUpperCase(),
    );
  }
}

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
    SadhanaExperienceRepository? sadhanaExperienceRepository,
    AppNotificationGateway? notifications,
    SanskritSpeechService? speechService,
    this.database,
  }) : auth = auth ?? AuthService(),
       syncService = syncService ?? CloudSyncService(),
       connectivity = connectivity ?? ConnectivityService(),
       contentSync = contentSync ?? ContentReleaseService(),
       acharya = acharya ?? AcharyaService(),
       aiKeyStore = aiKeyStore ?? SecureAiKeyStore(),
       databaseContent = databaseContent ?? DatabaseContentService(),
       notifications = notifications ?? NotificationService.instance,
       sadhanaExperiences =
           sadhanaExperienceRepository ??
           FirestoreSadhanaExperienceRepository() {
    final p = preferences ?? {};
    languageSelected =
        p['languageSelected'] == true ||
        p['onboarding'] == true ||
        p['welcome'] == true;
    firstLaunchCompleted =
        p['firstLaunchCompleted'] == true || languageSelected;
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
    notificationSettings = NotificationSettings.fromJson(
      p['notifications'] is Map
          ? Map<String, dynamic>.from(p['notifications'] as Map)
          : null,
    );
    _notificationSalt =
        (p['notificationSalt'] as num?)?.toInt() ??
        (100000 + Random().nextInt(899999));
    for (final raw in p['notificationInbox'] as List? ?? const []) {
      final item = NotificationBackgroundService.decodeEntry(raw);
      if (item != null) _pushedNotifications.add(item);
    }
    _lastNotificationsSeenEpoch =
        (p['lastNotificationsSeenEpoch'] as num?)?.toInt() ?? 0;
    if (p['dismissedNotificationIds'] is List) {
      _dismissedNotificationIds.addAll(
        (p['dismissedNotificationIds'] as List).whereType<String>(),
      );
    }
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
    final rawChatHistory =
        ownerData['chatHistoryRecords'] as List? ??
        p['chatHistoryRecords'] as List? ??
        const [];
    for (final item in rawChatHistory) {
      if (item is Map) {
        chatHistoryRecords.add(Map<String, dynamic>.from(item));
      }
    }
    _loadSadhanaLog(ownerData['sadhanaLog'] ?? p['sadhanaLog']);
    if (ownerData['userCalendarEvents'] is Map) {
      final restoredEvents = _parseUserCalendarEvents(
        ownerData['userCalendarEvents'],
      );
      unawaited(
        AtmaCalendarRepository.instance.replaceUserEvents(restoredEvents, null),
      );
    }
    lastScriptureId = p['lastScripture'] as String? ?? 'tattvabodha';
    if (catalog.passages.isNotEmpty) {
      if (catalog.versesFor(lastScriptureId).isEmpty) {
        lastScriptureId = catalog.passages.first.scriptureId;
      }
      final remembered = catalog.findPassage(positions[lastScriptureId] ?? '');
      currentId = remembered?.scriptureId == lastScriptureId
          ? remembered!.id
          : catalog.versesFor(lastScriptureId).first.id;
    } else {
      currentId = positions[lastScriptureId] ?? '';
    }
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
    final savedSpeech =
        p['speechEngine'] as String? ?? SanskritSpeechService.engineVagdhenu;
    speechEngine = SanskritSpeechService.normalizeEngineName(savedSpeech);
    speechVoice = SanskritReciterVoice.normalizeId(p['speechVoice'] as String?);
    final savedVagdhenuUrl = (p['vagdhenuBaseUrl'] as String? ?? '').trim();
    vagdhenuBaseUrl = savedVagdhenuUrl.isEmpty
        ? SanskritSpeechService.defaultVagdhenuBaseUrl
        : savedVagdhenuUrl;
    vagdhenuVoice = VagdhenuVoice.normalizeId(p['vagdhenuVoice'] as String?);
    useVagdhenuCloudflareUrl = p['useVagdhenuCloudflareUrl'] as bool? ?? true;
    useOnlineAtmadeepAudio = p['useOnlineAtmadeepAudio'] as bool? ?? true;
    tanpuraEnabled = p['tanpuraEnabled'] as bool? ?? true;
    if (p['sadhanaSound'] is Map) {
      sadhanaSoundSettings = SadhanaSoundSettings.fromJson(
        Map<String, dynamic>.from(p['sadhanaSound'] as Map),
      );
    }
    granthaVaaniShowMeaning = p['granthaVaaniShowMeaning'] as bool? ?? true;
    granthaVaaniPauseSeconds =
        ((p['granthaVaaniPauseSeconds'] as num?)?.toInt() ?? 2).clamp(1, 10);
    heritageFilters = HeritageFilterPrefs.fromJson(
      p['heritageFilters'] is Map
          ? Map<String, dynamic>.from(p['heritageFilters'] as Map)
          : null,
    );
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
    culturalRegion = CulturalRegion.fromCode(p['culturalRegion'] as String?);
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
    if (this.auth.isAuthenticated) {
      dipti.recordReflectionCount(verseNotes.length);
      dipti.syncSadhanaCompletions(totalSadhanaCompletions);
    }
    this.speechService = speechService ?? SanskritSpeechService();
    granthaVaaniPlayer = GranthaVaaniPlayer(
      app: this,
      enableBackgroundTanpura: this.speechService.enableBackgroundTanpura,
    );
    speechRecognition = SpeechRecognitionService();
    sangha = SanghaService(
      this.auth,
      sanghaRepository ?? FirestoreSanghaRepository(),
      connectivity: this.connectivity,
    );
    this.auth.addListener(_onIdentityChanged);
    dipti.addListener(_onDipaChanged);
    sangha.addListener(_syncPracticeWhenReady);
    _wasOnline = this.connectivity.isOnline;
    this.connectivity.addListener(_onConnectivityChanged);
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
  final AppNotificationGateway notifications;
  final AppDatabase? database;
  late final SanghaService sangha;
  final SadhanaExperienceRepository sadhanaExperiences;

  bool get isGuest => !auth.isAuthenticated;
  bool get isOffline => connectivity.isOffline;
  bool get isOnline => !isOffline;
  bool get isLimitedAccessMode => isOffline || isGuest;
  final AcharyaService acharya;
  final AiKeyStore aiKeyStore;
  late final SanskritSpeechService speechService;
  late final GranthaVaaniPlayer granthaVaaniPlayer;
  late final SpeechRecognitionService speechRecognition;
  late final DiptiCreditService dipti;
  AiAccessMode aiAccessMode = AiAccessMode.diptiCredits;
  String managedApiKey = '';
  final Future<void> Function(Json)? writePreferences;
  Future<void> _pendingWrite = Future.value();
  Timer? _preferenceDebounce;
  final Map<String, Future<void>> _verseFetches = {};
  final Set<String> _attemptedVerseHydrations = {};
  String? persistenceError;
  String? displayError;
  bool _disposed = false;
  StartupStage stage = StartupStage.splash;
  bool languageSelected = false;
  bool firstLaunchCompleted = false;
  bool firstLaunchOfflineBlocked = false;
  bool get isFirstTimeLaunch => !firstLaunchCompleted;
  bool onboardingCompleted = false, welcomeCompleted = false;
  bool authSkipped = false, authCompleted = false;
  ScriptureCategory? _pendingWelcomeCategory;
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
  HeritageFilterPrefs heritageFilters = const HeritageFilterPrefs();
  String? activeDirectScriptureId;
  int activeDirectChapterNumber = 1;
  final Map<String, int> sadhanaPracticeCounts = {};
  final Map<String, String> sadhanaLastPracticedDay = {};
  final List<Json> chatHistoryRecords = [];
  final Map<String, dynamic> _privateAccounts = {};
  final Map<String, double> _pageScrollOffsets = {};
  Map<String, double> get pageScrollOffsets =>
      Map.unmodifiable(_pageScrollOffsets);
  String _dataOwner = 'guest';
  int _settingsNavigationEpoch = 0;
  int get settingsNavigationEpoch => _settingsNavigationEpoch;

  /// Master toggle controlling visibility of developer settings, debug tools,
  /// and simulators across the app.
  bool get showDeveloperSettings => AtmaAiConfig.enableDeveloperSettings;

  late NotificationSettings notificationSettings;
  late int _notificationSalt;
  bool _notificationsInitialized = false;
  NotificationPayload? _pendingNotificationTap;
  Timer? _notificationSyncTimer;
  Future<void> _notificationRefreshTail = Future.value();
  NotificationDeliveryStatus notificationDelivery =
      const NotificationDeliveryStatus();
  String? notificationError;

  List<PlannedNotification> _scheduledNotifications = const [];
  List<PlannedNotification> get scheduledNotifications =>
      List.unmodifiable(_scheduledNotifications);

  int _lastNotificationsSeenEpoch = 0;
  int get lastNotificationsSeenEpoch => _lastNotificationsSeenEpoch;
  final Set<String> _dismissedNotificationIds = {};
  final List<RecentNotificationItem> _pushedNotifications = [];

  /// Genuine recent notifications shown in the minimal bell popup panel.
  List<RecentNotificationItem> get recentNotifications {
    final items = <RecentNotificationItem>[];
    final seenIds = <String>{};

    for (final item in _pushedNotifications) {
      if (item.timestamp.isAfter(DateTime.now()) ||
          item.timestamp.isBefore(
            DateTime.now().subtract(const Duration(days: 14)),
          )) {
        continue;
      }
      if (_dismissedNotificationIds.contains(item.id)) continue;
      if (seenIds.add(item.id)) {
        items.add(item);
      }
    }

    final generated = NotificationPlanner.buildRecentInbox(
      notificationSettings.copyWith(enabled: true),
      buildNotificationSnapshot(),
    );
    for (final item in generated) {
      if (_dismissedNotificationIds.contains(item.id)) continue;
      if (seenIds.add(item.id)) {
        items.add(item);
      }
    }

    items.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return List.unmodifiable(items);
  }

  /// Returns unseen notification count for the top bar bell badge.
  int get unseenNotificationCount {
    final items = recentNotifications;
    if (items.isEmpty) return 0;
    if (_lastNotificationsSeenEpoch <= 0) {
      return items.length.clamp(0, 99);
    }
    var count = 0;
    for (final item in items) {
      if (item.timestamp.millisecondsSinceEpoch > _lastNotificationsSeenEpoch) {
        count++;
      }
    }
    return count.clamp(0, 99);
  }

  void markNotificationsAsSeen() {
    _lastNotificationsSeenEpoch = DateTime.now().millisecondsSinceEpoch;
    changed();
    _commitPreferenceWrite();
  }

  /// Removes a notification from the recent notifications panel (via swipe or cross).
  void dismissNotification(String id) {
    _dismissedNotificationIds.add(id);
    _pushedNotifications.removeWhere((item) => item.id == id);
    if (_dismissedNotificationIds.length > 60) {
      final keep = _dismissedNotificationIds.skip(
        _dismissedNotificationIds.length - 40,
      );
      _dismissedNotificationIds
        ..clear()
        ..addAll(keep);
    }
    changed();
    _commitPreferenceWrite();
  }

  /// Clears all currently visible notifications from the recent notifications panel.
  void clearAllNotifications() {
    final current = recentNotifications;
    if (current.isEmpty) return;
    for (final item in current) {
      _dismissedNotificationIds.add(item.id);
    }
    _pushedNotifications.clear();
    if (_dismissedNotificationIds.length > 60) {
      final keep = _dismissedNotificationIds.skip(
        _dismissedNotificationIds.length - 40,
      );
      _dismissedNotificationIds
        ..clear()
        ..addAll(keep);
    }
    changed();
    _commitPreferenceWrite();
  }

  void _onIdentityChanged() {
    final owner = auth.isAuthenticated ? auth.currentUser!.id : 'guest';
    if (owner != _dataOwner) {
      _publishedPractice = null;
      _switchPrivateOwner(owner);
      if (owner != 'guest') {
        unawaited(recordDailyAppOpen());
        unawaited(triggerCloudSync(force: true));
      }
      changed();
    }
  }

  void _onDipaChanged() {
    if (_applyingCloud || _switchingOwner) return;
    changed();
  }

  Map<String, dynamic> get _practiceSummary {
    final streak = dipti.streak;
    final dates = dipti.badgeDates;
    return {
      'streak': streak.count,
      'best': streak.best,
      'lastDay': streak.lastVisit == null
          ? ''
          : DiptiCreditService.dateKey(streak.lastVisit!),
      'badges': dates.length,
      'latest': dipti.latestBadgeId ?? '',
    };
  }

  String? _publishedPractice;
  bool _publishingPractice = false, _practiceSyncRequested = false;
  void _syncPracticeWhenReady() => unawaited(syncCirclePractice());

  Future<void> syncCirclePractice({bool reportError = false}) async {
    if (_disposed ||
        _switchingOwner ||
        _applyingCloud ||
        !connectivity.isOnline ||
        sangha.uid != _dataOwner ||
        !sangha.ready) {
      return;
    }
    final owner = _dataOwner;
    final circles = sangha.practiceCircles.keys.toList()..sort();
    final summary = _practiceSummary;
    final signature = jsonEncode([owner, circles, summary]);
    if (_publishedPractice == signature) return;
    if (_publishingPractice) {
      _practiceSyncRequested = true;
      return;
    }
    _practiceSyncRequested = false;
    _publishingPractice = true;
    var success = false;
    try {
      await sangha.repository.syncCirclePractice(owner, circles, summary);
      if (!_disposed && _dataOwner == owner) _publishedPractice = signature;
      success = true;
    } catch (_) {
      if (reportError) rethrow;
    } finally {
      _publishingPractice = false;
      if (_practiceSyncRequested || success || _dataOwner != owner) {
        _syncPracticeWhenReady();
      }
    }
  }

  Future<void> shareCircleMilestone(
    String owner,
    String circle,
    SharedMilestone card,
  ) async {
    final earned = card.period.isEmpty
        ? dipti.badgeDates[card.badge.id] == card.date
        : dipti.streak.milestones.any(
            (m) =>
                m.date == card.date &&
                m.days == card.badge.target &&
                m.reward == card.badge.reward,
          );
    if (!earned ||
        owner != _dataOwner ||
        sangha.uid != owner ||
        !sangha.practiceCircles.containsKey(circle)) {
      throw StateError('Choose a joined circle.');
    }
    await triggerCloudSync();
    if (sangha.uid != owner) throw StateError('Please sign in again.');
    await sangha.repository.syncCirclePractice(
      owner,
      [circle],
      _practiceSummary,
      share: card,
    );
  }

  bool _applyingCloud = false, _switchingOwner = false;
  Timer? _privateSyncTimer;
  String? _lastSyncSnapshot;
  void _schedulePrivateSync() {
    if (!auth.isAuthenticated ||
        connectivity.isOffline ||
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
  late bool _wasOnline;

  void _onConnectivityChanged() {
    if (_disposed) return;
    final online = connectivity.isOnline;
    final becameOnline = !_wasOnline && online;
    _wasOnline = online;
    notifyListeners();
    if (becameOnline) {
      _onConnectivityForStreak();
    }
  }

  /// A seeker who opened the app offline still earns today's streak day and
  /// resumes background syncs as soon as the connection returns.
  void _onConnectivityForStreak() {
    if (_disposed || !connectivity.isOnline) return;
    if (_startupSyncStarted) {
      _checkedScriptureDeltas.clear();
      unawaited(syncDatabaseScriptures());
      if (contentSync.status == ScriptureSyncStatus.offline ||
          (contentSync.status == ScriptureSyncStatus.error &&
              !contentSync.isRetryBlocked) ||
          contentSync.status == ScriptureSyncStatus.idle ||
          contentSync.downloadedVersion == null) {
        unawaited(
          contentSync.checkForUpdates(
            silent: contentSync.downloadedVersion != null,
          ),
        );
      }
    }
    if (!auth.isAuthenticated || _dataOwner == 'guest') return;
    sangha.start();
    _syncPracticeWhenReady();
    unawaited(triggerCloudSync(force: false));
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
    if (connectivity.isOnline) sangha.start();
    // Wait for cloud hydration before recording today's streak locally on a
    // fresh install so we never overwrite a cloud streak/wallet before reading it.
    if (connectivity.isOnline && !syncService.hasConfirmedOwner(_dataOwner)) {
      await triggerCloudSync(force: false);
      if (_disposed ||
          !auth.isAuthenticated ||
          _dataOwner == 'guest' ||
          !syncService.hasConfirmedOwner(_dataOwner)) {
        return;
      }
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
    dipaHubInitialTab = initialTab.clamp(0, 1);
    if (route.destination == Destination.dipaHub) {
      changed();
      return;
    }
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
      'sadhanaLog': _serializeSadhanaLog(),
      'userCalendarEvents': _serializedUserCalendarEvents(),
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
    final nextEvents = _parseUserCalendarEvents(next['userCalendarEvents']);
    if (AtmaCalendarRepository.instance.userEvents.isNotEmpty ||
        next.containsKey('userCalendarEvents')) {
      unawaited(
        AtmaCalendarRepository.instance.replaceUserEvents(nextEvents, database),
      );
    }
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
    verseNotes.clear();
    chatHistoryRecords
      ..clear()
      ..addAll(
        (next['chatHistoryRecords'] as List? ?? const []).whereType<Map>().map(
          (e) => Map<String, dynamic>.from(e),
        ),
      );
    sadhanaPracticeCounts.clear();
    sadhanaLastPracticedDay.clear();
    _loadSadhanaLog(next['sadhanaLog']);
    dipti.quizRewardsEnabled = owner != 'guest';
    _developerDipaOverride = false;
    dipti.loadFromJson(
      next['dipti'] is Map
          ? Map<String, dynamic>.from(next['dipti'] as Map)
          : {'balance': owner == 'guest' ? 0 : AtmaAiConfig.initialDiptiGift},
    );
    dipti.recordReflectionCount(verseNotes.length);
    dipti.syncSadhanaCompletions(totalSadhanaCompletions);
    syncService.reset();
    _switchingOwner = false;
  }

  bool _developerDipaOverride = false;
  late String currentId;
  late String lastScriptureId;
  List<VerseLayer> layerOrder = VerseLayer.values.toList();
  Set<VerseLayer> visibleLayers = VerseLayer.values.toSet();
  String speechEngine = SanskritSpeechService.engineVagdhenu,
      speechVoice = SanskritReciterVoice.defaultId,
      vagdhenuBaseUrl = SanskritSpeechService.defaultVagdhenuBaseUrl,
      vagdhenuVoice = VagdhenuVoice.defaultId,
      pace = 'Quick';
  bool tanpuraEnabled = true;
  SadhanaSoundSettings sadhanaSoundSettings = const SadhanaSoundSettings();

  void setSadhanaSoundSettings(SadhanaSoundSettings next) {
    sadhanaSoundSettings = next;
    changed();
  }

  Map<String, dynamic> _serializedUserCalendarEvents() => {
    for (final ev in AtmaCalendarRepository.instance.userEvents)
      ev.id: ev.toJson(),
  };

  List<AtmaUserCalendarEvent> _parseUserCalendarEvents(dynamic raw) {
    if (raw is! Map) return const [];
    final parsed = <AtmaUserCalendarEvent>[];
    for (final value in raw.values) {
      final event = AtmaUserCalendarEvent.fromJson(value);
      if (event != null) parsed.add(event);
    }
    return parsed;
  }

  Future<void> onUserCalendarEventsChanged() async {
    changed();
    await refreshNotificationSchedule();
  }

  bool useVagdhenuCloudflareUrl = true;
  bool useOnlineAtmadeepAudio = true;

  String get effectiveVagdhenuBaseUrl => useVagdhenuCloudflareUrl
      ? SanskritSpeechService.defaultVagdhenuCloudflareUrl
      : vagdhenuBaseUrl;

  String get activeVagdhenuSourceLabel {
    if (useOnlineAtmadeepAudio) {
      return SanskritSpeechService.sourceOnlineAtmadeep;
    }
    if (useVagdhenuCloudflareUrl) {
      return 'Cloudflare Tunnel (${SanskritSpeechService.defaultVagdhenuCloudflareUrl})';
    }
    return vagdhenuBaseUrl;
  }

  bool granthaVaaniShowMeaning = true;
  int granthaVaaniPauseSeconds = 2;
  ScriptureReadingMode readerMode = ScriptureReadingMode.verseReading;
  String provider = 'Gemini',
      model = AtmaAiConfig.managedModel,
      language = 'Auto';
  AppLanguage uiLanguage = AppLanguage.english;
  AppLanguage readingLanguage = AppLanguage.english;
  AppDateScript dateScript = AppDateScript.nepali;
  CulturalRegion culturalRegion = CulturalRegion.nepal;
  String apiKeyDraft = '';

  void setDateScript(AppDateScript script) {
    if (dateScript != script) {
      dateScript = script;
      changed();
    }
  }

  void setCulturalRegion(CulturalRegion region) {
    if (culturalRegion != region) {
      culturalRegion = region;
      changed();
      unawaited(refreshNotificationSchedule());
    }
  }

  bool get isGranthaVaaniSessionActive =>
      granthaVaaniPlayer.hasActiveSession ||
      (_chantHeadPinned &&
          _lastChantWasGranthaVaani &&
          granthaVaaniPlayer.activePassage != null);
  bool get isChanting =>
      speechService.isPlaying ||
      (granthaVaaniPlayer.isListening && !granthaVaaniPlayer.isProcessingVoice);
  bool get isChantProcessing =>
      speechService.isProcessing ||
      (granthaVaaniPlayer.isListening && granthaVaaniPlayer.isProcessingVoice);
  bool get isChantPaused =>
      speechService.isPaused || granthaVaaniPlayer.isPaused;
  bool get hasActiveChantSession =>
      speechService.hasActiveSession ||
      isGranthaVaaniSessionActive ||
      (_chantHeadPinned &&
          (_activeChantingPassage != null || _chantOriginRoute != null));
  String? get activeChantingVerseId =>
      speechService.activeVerseId ??
      granthaVaaniPlayer.activeVerseId ??
      (isGranthaVaaniSessionActive
          ? granthaVaaniPlayer.activePassage?.id
          : null) ??
      (_chantHeadPinned ? _activeChantingPassage?.id : null);
  String? get activeEngineUsed => speechService.activeEngineUsed;

  bool _chantHeadPinned = false;
  bool _lastChantWasGranthaVaani = false;
  Passage? _activeChantingPassage;
  AppRoute? _chantOriginRoute;
  int? _chantOriginChapter;

  void markGranthaVaaniChantPinned() {
    _chantHeadPinned = true;
    _lastChantWasGranthaVaani = true;
    _activeChantingPassage = granthaVaaniPlayer.activePassage;
    _chantOriginRoute = AppRoute(
      Destination.granthaVaani,
      id: granthaVaaniPlayer.scriptureId,
    );
    _chantOriginChapter = null;
    notifyListeners();
  }

  Passage? get activeChantingPassage {
    if (isGranthaVaaniSessionActive) {
      return granthaVaaniPlayer.activePassage;
    }
    final activeId = activeChantingVerseId;
    if (activeId == null) {
      return _chantHeadPinned ? _activeChantingPassage : null;
    }
    if (_activeChantingPassage?.id == activeId) return _activeChantingPassage;
    return catalog.findPassage(activeId) ??
        (_chantHeadPinned ? _activeChantingPassage : null);
  }

  AppRoute? get chantOriginRoute => _chantOriginRoute;

  void _captureChantOrigin({Passage? passage}) {
    _chantOriginRoute = route;
    _chantOriginChapter =
        (route.destination == Destination.bookReader ||
            route.destination == Destination.directReader)
        ? (passage?.chapter ?? activeDirectChapterNumber)
        : null;
  }

  /// Whether the user is currently viewing the exact screen/verse where the
  /// active chant was initiated (so the floating chant head should stay hidden).
  bool get isViewingChantOrigin {
    final dest = route.destination;
    if (dest == Destination.sadhanaGuided) return true;
    if (isGranthaVaaniSessionActive) {
      return dest == Destination.granthaVaani;
    }
    final activeId = activeChantingVerseId;
    if (activeId == null) return true;
    if (dest == Destination.granthaVaani) {
      return true;
    }
    if ((dest == Destination.reader || dest == Destination.verseDetail) &&
        currentId == activeId) {
      return true;
    }
    final origin = _chantOriginRoute;
    if (origin == null) return false;
    if (dest != origin.destination) return false;
    if (dest == Destination.reader || dest == Destination.verseDetail) {
      return currentId == activeId;
    }
    if (dest == Destination.bookReader || dest == Destination.directReader) {
      final originScripture = origin.id ?? activeChantingPassage?.scriptureId;
      final currentScripture = route.id ?? activeDirectScriptureId;
      final targetChapter =
          activeChantingPassage?.chapter ?? _chantOriginChapter;
      return originScripture == currentScripture &&
          (targetChapter == null || activeDirectChapterNumber == targetChapter);
    }
    return route.id == origin.id && route.category == origin.category;
  }

  /// Returns the adjacent verse (`delta = -1` for previous, `+1` for next)
  /// within the active chanting verse's scripture or book chapter.
  Passage? adjacentChantingPassage(int delta) {
    final current = activeChantingPassage;
    if (current == null) return null;
    final scriptureVerses = catalog.versesFor(current.scriptureId);
    if (scriptureVerses.isNotEmpty) {
      final index = scriptureVerses.indexWhere((p) => p.id == current.id);
      if (index >= 0) {
        final target = index + delta;
        if (target >= 0 && target < scriptureVerses.length) {
          return scriptureVerses[target];
        }
        return null;
      }
    }
    final chapterShlokas = catalog.chapterShlokasFor(
      current.scriptureId,
      current.chapter,
      languageCode: readingLanguage.code,
    );
    if (chapterShlokas.isNotEmpty) {
      final index = chapterShlokas.indexWhere((p) => p.id == current.id);
      if (index >= 0) {
        final target = index + delta;
        if (target >= 0 && target < chapterShlokas.length) {
          return chapterShlokas[target];
        }
      }
    }
    return null;
  }

  bool get canPlayPreviousChant => isGranthaVaaniSessionActive
      ? granthaVaaniPlayer.canJumpPrevious
      : adjacentChantingPassage(-1) != null;

  bool get canPlayNextChant => isGranthaVaaniSessionActive
      ? granthaVaaniPlayer.canJumpNext
      : adjacentChantingPassage(1) != null;

  Future<void> pauseChant() async {
    if (isGranthaVaaniSessionActive) {
      await granthaVaaniPlayer.pauseSession();
      return;
    }
    await speechService.pause();
  }

  Future<void> resumeChant() async {
    if (isGranthaVaaniSessionActive) {
      await granthaVaaniPlayer.resumeSession();
      return;
    }
    await speechService.resume();
  }

  Future<void> toggleChantPause() async {
    if (isGranthaVaaniSessionActive) {
      if (granthaVaaniPlayer.isListening) {
        await granthaVaaniPlayer.pauseSession();
      } else {
        await granthaVaaniPlayer.resumeSession();
      }
      return;
    }
    if (isChantPaused) {
      await resumeChant();
    } else if (isChanting) {
      await pauseChant();
    } else if (_activeChantingPassage != null) {
      await playVerseChant(_activeChantingPassage!, preserveOrigin: true);
    }
  }

  Future<String?> playAdjacentChant(int delta) async {
    if (isGranthaVaaniSessionActive) {
      final targetIndex = granthaVaaniPlayer.activeIndex + delta;
      await granthaVaaniPlayer.jumpToIndex(targetIndex, resumeIfPaused: true);
      return null;
    }
    final target = adjacentChantingPassage(delta);
    if (target == null) return null;
    return playVerseChant(target, preserveOrigin: true);
  }

  /// Stops whichever chanting session is active and explicitly dismisses the
  /// floating chant head (invoked when dragging down to the bottom cross).
  Future<void> stopActiveChantSession() async {
    _chantHeadPinned = false;
    _lastChantWasGranthaVaani = false;
    _activeChantingPassage = null;
    _chantOriginRoute = null;
    _chantOriginChapter = null;
    if (granthaVaaniPlayer.hasActiveSession) {
      await granthaVaaniPlayer.stopSession(fadeOutTanpura: true);
    }
    await speechService.stop();
    notifyListeners();
  }

  /// Navigates back to the exact page from which the active chant started.
  void openChantOrigin() {
    if (isGranthaVaaniSessionActive) {
      openGranthaVaani(
        scriptureId: granthaVaaniPlayer.scriptureId,
        verseId:
            granthaVaaniPlayer.activeVerseId ??
            granthaVaaniPlayer.activePassage?.id,
      );
      return;
    }

    final activeId = activeChantingVerseId;
    final passage = activeChantingPassage;
    final origin = _chantOriginRoute;

    if (origin != null) {
      switch (origin.destination) {
        case Destination.reader:
        case Destination.verseDetail:
          if (activeId != null && catalog.findPassage(activeId) != null) {
            openPassage(activeId);
            return;
          }
          break;
        case Destination.bookReader:
          final scriptureId = origin.id ?? passage?.scriptureId;
          final chapter = passage?.chapter ?? _chantOriginChapter ?? 1;
          if (scriptureId != null && scriptureId.isNotEmpty) {
            openBookChapter(scriptureId, chapterNumber: chapter);
            return;
          }
          break;
        case Destination.directReader:
          final scriptureId = origin.id ?? passage?.scriptureId;
          final chapter = passage?.chapter ?? _chantOriginChapter ?? 1;
          if (scriptureId != null && scriptureId.isNotEmpty) {
            openDirectScripture(scriptureId, chapterNumber: chapter);
            return;
          }
          break;
        default:
          go(origin.destination, id: origin.id, category: origin.category);
          return;
      }
    }

    if (activeId != null && catalog.findPassage(activeId) != null) {
      openPassage(activeId);
    }
  }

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
      SanskritSpeechService.normalizeEngineName(speechEngine) ==
      SanskritSpeechService.engineAi;

  bool get isVagdhenuSelected =>
      SanskritSpeechService.normalizeEngineName(speechEngine) ==
      SanskritSpeechService.engineVagdhenu;

  bool get requiresDipaForChant =>
      isAiVoiceSelected && aiAccessMode == AiAccessMode.diptiCredits;

  /// In Grantha Vaani, both AI Powered TTS (Gemini) and Vāgdhenu TTS use
  /// [DiptiAction.shlokaRecitation.cost] Dipas per played verse when in Dipa Credits mode.
  bool get requiresDipaForGranthaVaani =>
      isAiVoiceSelected && aiAccessMode == AiAccessMode.diptiCredits;

  bool get canPlayAiChant =>
      !requiresDipaForChant ||
      ((auth.isAuthenticated || _developerDipaOverride) &&
          dipti.hasEnough(DiptiAction.shlokaRecitation));

  Future<String?> playVerseWithDeviceTts(
    Passage verse, {
    bool keepTanpuraAlive = false,
    bool preserveOrigin = false,
  }) async {
    if (granthaVaaniPlayer.hasActiveSession) {
      await granthaVaaniPlayer.stopSession(fadeOutTanpura: false);
    }
    _lastChantWasGranthaVaani = false;
    _activeChantingPassage = verse;
    _chantHeadPinned = true;
    if (!preserveOrigin) {
      _captureChantOrigin(passage: verse);
    }
    final ok = await speechService.speakVerse(
      verseId: verse.id,
      sanskritText: verse.original,
      speechEngine: SanskritSpeechService.engineDevice,
      speechVoice: speechVoice,
      pace: pace,
      tanpuraEnabled: tanpuraEnabled,
      keepTanpuraAlive: keepTanpuraAlive,
    );
    return ok ? null : speechService.lastError;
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
    var pooledKey = GeminiKeyPool.instance.getNextKey();
    if (pooledKey == null || pooledKey.isEmpty) {
      await GeminiKeyPool.instance.syncFromFirestore();
      pooledKey = GeminiKeyPool.instance.getNextKey();
    }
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

  Future<String?> playVerseChant(
    Passage verse, {
    bool forceDeviceTts = false,
    bool keepTanpuraAlive = false,
    bool preserveOrigin = false,
  }) async {
    if (forceDeviceTts) {
      return playVerseWithDeviceTts(
        verse,
        keepTanpuraAlive: keepTanpuraAlive,
        preserveOrigin: preserveOrigin,
      );
    }

    final isGeminiVoice = isAiVoiceSelected;
    if (isGeminiVoice) {
      if (isOffline) {
        return 'No internet connection. Please connect to the internet or switch TTS in settings.';
      }
      if (!auth.isAuthenticated) {
        return 'Please sign in to use AI powered TTS, or switch TTS in settings.';
      }
    }

    final key = isGeminiVoice ? await effectiveAiKey : '';

    if (isGeminiVoice &&
        aiAccessMode == AiAccessMode.diptiCredits &&
        key.isNotEmpty) {
      if (!dipti.hasEnough(DiptiAction.shlokaRecitation)) {
        return 'AI Chanting requires ${DiptiAction.shlokaRecitation.cost} Dipas.';
      }
    }

    if (granthaVaaniPlayer.hasActiveSession) {
      await granthaVaaniPlayer.stopSession(fadeOutTanpura: false);
    }
    _lastChantWasGranthaVaani = false;
    _activeChantingPassage = verse;
    _chantHeadPinned = true;
    if (!preserveOrigin) {
      _captureChantOrigin(passage: verse);
    }

    final ok = await speechService.speakVerse(
      verseId: verse.id,
      sanskritText: verse.original,
      speechEngine: speechEngine,
      speechVoice: speechVoice,
      pace: pace,
      apiKey: key,
      vagdhenuBaseUrl: effectiveVagdhenuBaseUrl,
      vagdhenuVoice: vagdhenuVoice,
      scriptureId: verse.scriptureId,
      chapterNumber: verse.chapter,
      verseNumber: verse.number,
      useOnlineAtmadeep: useOnlineAtmadeepAudio,
      tanpuraEnabled: tanpuraEnabled,
      keepTanpuraAlive: keepTanpuraAlive,
    );

    if (!ok) {
      return speechService.lastError ??
          'Unable to play recitation right now. Please check TTS settings.';
    }

    // If Gemini TTS was used and succeeded, consume Dipti & track Sankalpa progress
    if (isGeminiVoice &&
        speechService.activeEngineUsed == SanskritSpeechService.engineAi) {
      if (aiAccessMode == AiAccessMode.diptiCredits) {
        dipti.consume(
          DiptiAction.shlokaRecitation,
          note: 'Chant: ${verse.location}',
        );
      }
      dipti.recordAiChantPlayed();
      changed();
    }
    return null;
  }

  /// Pre-generates the audio file for [verse] in the background for seamless
  /// continuous chanting in Grantha Vaani without deducting Dipas.
  /// Dipas are only deducted when the verse actually begins playing.
  Future<void> prefetchVerseChant(Passage verse) async {
    if (isAiVoiceSelected) {
      if (isOffline || !auth.isAuthenticated) return;
      final key = await effectiveAiKey;
      if (key.isEmpty) return;
      await speechService.prefetchVerse(
        verseId: verse.id,
        sanskritText: verse.original,
        speechEngine: speechEngine,
        speechVoice: speechVoice,
        pace: pace,
        apiKey: key,
      );
    } else if (isVagdhenuSelected) {
      if (useOnlineAtmadeepAudio) return;
      await speechService.prefetchVerse(
        verseId: verse.id,
        sanskritText: verse.original,
        speechEngine: speechEngine,
        speechVoice: speechVoice,
        pace: pace,
        vagdhenuBaseUrl: effectiveVagdhenuBaseUrl,
        vagdhenuVoice: vagdhenuVoice,
        useOnlineAtmadeep: useOnlineAtmadeepAudio,
      );
    }
  }

  /// Speaks a Sanskrit word using Google's Devanagari (Sanskrit) device TTS
  /// directly (never invoking AI TTS).
  Future<void> speakText(String text, {String? id}) async {
    if (granthaVaaniPlayer.hasActiveSession) {
      await granthaVaaniPlayer.stopSession(fadeOutTanpura: false);
    }
    _lastChantWasGranthaVaani = false;
    _activeChantingPassage = null;
    _chantHeadPinned = true;
    _captureChantOrigin();
    notifyListeners();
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
    if (granthaVaaniPlayer.hasActiveSession) {
      await granthaVaaniPlayer.stopSession(fadeOutTanpura: false);
    }
    _lastChantWasGranthaVaani = false;
    _activeChantingPassage = null;
    _chantHeadPinned = true;
    _captureChantOrigin();
    await speechService.speakProse(
      text: text,
      languageCode: uiLanguage.code,
      id: messageId,
      pace: pace,
    );
    notifyListeners();
  }

  /// Stops active single-verse speech playback while keeping the floating
  /// chant head pinned to the last chanted verse until dismissed via the
  /// bottom close target.
  Future<void> stopChant() async {
    await speechService.stop();
  }

  void setApiKey(String key) {
    apiKeyDraft = key;
    changed();
  }

  final Map<String, String> aiStudyResults = {};
  bool satsangSending = false;
  int satsangRetryAttempt = 0;
  int satsangMaxRetries = 3;
  String? satsangChatError;
  AcharyaFailureKind? satsangFailure;
  bool innerSending = false;
  int innerRetryAttempt = 0;
  int innerMaxRetries = 3;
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
      satsangRetryAttempt = 0;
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
      innerRetryAttempt = 0;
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

  bool _syncingAiKeys = false;

  /// Ensures managed AI keys are synced from Firestore and notifies listeners
  /// when keys become available so `aiReady` updates immediately.
  Future<void> ensureAiKeysSynced() async {
    if (_disposed || _syncingAiKeys || GeminiKeyPool.instance.hasKeys) return;
    _syncingAiKeys = true;
    try {
      await GeminiKeyPool.instance.syncFromFirestore();
      if (!_disposed && GeminiKeyPool.instance.hasKeys) {
        notifyListeners();
      }
    } finally {
      _syncingAiKeys = false;
    }
  }

  bool get aiReady {
    if (isOffline) return false;
    if (aiAccessMode == AiAccessMode.customKey) {
      return apiKeyDraft.trim().isNotEmpty && model.trim().isNotEmpty;
    }
    // In Dipa Credits mode, seeker must be authenticated and have Dipas
    if (!auth.isAuthenticated) return false;
    final hasKey =
        managedApiKey.trim().isNotEmpty ||
        GeminiKeyPool.instance.hasKeys ||
        AtmaAiConfig.hasManagedKeys ||
        apiKeyDraft.trim().isNotEmpty;
    if (!hasKey) {
      unawaited(ensureAiKeysSynced());
    }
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
    bool expectJson = false,
    void Function(int attempt, int maxRetries)? onRetry,
  }) async {
    final key = await effectiveAiKey;
    final useManagedGemini =
        aiAccessMode == AiAccessMode.diptiCredits &&
        (managedApiKey.isNotEmpty ||
            GeminiKeyPool.instance.hasKeys ||
            AtmaAiConfig.hasManagedKeys);
    return acharya.generate(
      provider: useManagedGemini
          ? AiProvider.named(AtmaAiConfig.managedProvider)
          : selectedAiProvider,
      model: useManagedGemini ? AtmaAiConfig.managedModel : model,
      key: key,
      instruction: instruction,
      messages: messages,
      maxTokens: maxTokens,
      expectJson: expectJson,
      onRetry: onRetry,
    );
  }

  /// Tracks AI response IDs flagged by the seeker during the current session.
  final Set<String> reportedAiResponseIds = {};

  /// Local queue for AI reports submitted while offline or unauthenticated.
  final List<Map<String, dynamic>> pendingAiReports = [];

  /// Optional test hook invoked when an AI response is reported.
  Future<void> Function(Map<String, dynamic> report)? onAiReportSubmit;

  static String _clipReportText(String value, int maxLength) {
    final trimmed = value.trim();
    if (trimmed.length <= maxLength) return trimmed;
    return trimmed.substring(0, maxLength);
  }

  /// Records a seeker's report on an AI-generated response to Firestore (`aiReports`)
  /// when authenticated, or invokes [onAiReportSubmit] in tests.
  ///
  /// Returns `true` when uploaded (or handled by [onAiReportSubmit]) and `false`
  /// when queued locally on the device (e.g. offline or guest session).
  Future<bool> reportAiResponse({
    required String surface,
    required String messageId,
    required String reason,
    String userDetails = '',
    String promptExcerpt = '',
    String responseExcerpt = '',
    String referenceId = '',
    String? language,
    String? model,
  }) async {
    final trimmedId = messageId.trim();
    if (trimmedId.isNotEmpty) {
      reportedAiResponseIds.add(trimmedId);
      notifyListeners();
    }
    final cleanDetails = _clipReportText(userDetails, 1000);
    final cleanPrompt = _clipReportText(promptExcerpt, 600);
    final cleanResponse = _clipReportText(responseExcerpt, 600);
    final cleanReference = _clipReportText(referenceId, 160);
    final resolvedModel = _clipReportText(
      model ??
          (aiAccessMode == AiAccessMode.diptiCredits
              ? AtmaAiConfig.managedModel
              : this.model),
      120,
    );
    final resolvedProvider = _clipReportText(
      aiAccessMode == AiAccessMode.diptiCredits
          ? AtmaAiConfig.managedProvider
          : provider,
      60,
    );
    final resolvedLanguage = _clipReportText(language ?? uiLanguage.code, 16);

    final payload = <String, dynamic>{
      'surface': surface,
      'messageId': trimmedId.isEmpty
          ? 'unknown'
          : _clipReportText(trimmedId, 160),
      'reason': reason,
      if (cleanDetails.isNotEmpty) 'userDetails': cleanDetails,
      if (cleanPrompt.isNotEmpty) 'promptExcerpt': cleanPrompt,
      'responseExcerpt': cleanResponse,
      if (cleanReference.isNotEmpty) 'referenceId': cleanReference,
      if (resolvedLanguage.isNotEmpty) 'language': resolvedLanguage,
      if (resolvedProvider.isNotEmpty) 'provider': resolvedProvider,
      'model': resolvedModel,
      'status': 'open',
    };
    if (onAiReportSubmit != null) {
      await onAiReportSubmit!(payload);
      return true;
    }
    final uid = auth.currentUser?.id;
    if (Firebase.apps.isNotEmpty &&
        auth.isAuthenticated &&
        uid != null &&
        uid.isNotEmpty) {
      try {
        await FirebaseFirestore.instance
            .collection('aiReports')
            .doc()
            .set({
              ...payload,
              'reporterId': uid,
              'createdAt': FieldValue.serverTimestamp(),
            })
            .timeout(const Duration(seconds: 12));
        return true;
      } catch (e) {
        debugPrint('AI report upload deferred: $e');
      }
    }
    pendingAiReports.add({
      ...payload,
      'queuedAt': DateTime.now().toIso8601String(),
    });
    if (writePreferences == null) {
      try {
        await SharedPreferencesAsync().setString(
          'atmadipa_pending_ai_reports',
          jsonEncode(pendingAiReports),
        );
      } catch (_) {}
    }
    return false;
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

    final action = quizFollowUp
        ? DiptiAction.quizFollowUp
        : DiptiAction.acharyaChat;

    if (aiAccessMode == AiAccessMode.diptiCredits) {
      if (!auth.isAuthenticated) {
        satsangChatError = 'Please sign in to converse with Acharya-AI.';
        notifyListeners();
        return false;
      }
      if (!dipti.hasEnough(action)) {
        satsangChatError =
            'You need at least ${action.cost} Dipa offerings to converse with Acharya-AI. Kindle more in Dipa Hub.';
        notifyListeners();
        return false;
      }
    }

    final thisInquiryId = ++_inquirySeq;
    _activeSatsangInquiryId = thisInquiryId;
    satsangSending = true;
    satsangRetryAttempt = 0;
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
            .split(RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true))
            .where((t) => t.length > 2)
            .toSet();
        bool inScope(Passage p) =>
            scriptureScope == 'all' ||
            p.scriptureId == scriptureScope ||
            catalog.scripture(p.scriptureId).category.name == scriptureScope;
        final scriptureTitles = {
          for (final s in catalog.scriptures)
            s.id:
                '${s.title} ${s.titleFor(targetLang)} ${s.titleFor(AppLanguage.hindi)} ${s.titleFor(AppLanguage.nepali)}'
                    .toLowerCase(),
        };
        final scores = <String, int>{};
        for (final p in catalog.passages) {
          final scText = scriptureTitles[p.scriptureId] ?? p.scriptureId;
          final text =
              '$scText ${p.reference} ${p.location} ${NepaliDateService.toDevanagariDigits(p.location)} ${p.original} ${p.meaningFor(targetLang.code)} ${p.meaningFor('en')}'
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
        expectJson: !quizFollowUp,
        onRetry: (attempt, maxRetries) {
          if (_disposed ||
              requestOwner != _dataOwner ||
              _activeSatsangInquiryId != thisInquiryId) {
            return;
          }
          satsangRetryAttempt = attempt;
          satsangMaxRetries = maxRetries;
          notifyListeners();
        },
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
      if (shouldDeductDipa && dipti.hasEnough(action)) {
        dipti.consume(
          action,
          note: quizFollowUp
              ? 'Quiz AI Explanation'
              : (verse != null
                    ? 'Verse ${verse.location}'
                    : 'Acharya Dialogue'),
        );
      }
      dipti.recordAcharyaStudy(
        dialogueDepth: conversation
            .where((message) => message['isUser'] == true)
            .length,
      );

      final structuredJson = structured.toJson();
      final responseTimestamp = DateTime.now();
      final timestamp = responseTimestamp.toIso8601String();
      final offeredCost = shouldDeductDipa ? action.cost : 0;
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
      satsangRetryAttempt = 0;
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
      satsangRetryAttempt = 0;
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
    pendingInnerStateInquiry = initialInquiry?.trim().isNotEmpty == true
        ? initialInquiry!.trim()
        : null;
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
      if (!dipti.hasEnough(DiptiAction.innerGuidance)) {
        innerChatError =
            'You need at least ${DiptiAction.innerGuidance.cost} Dipa offerings for Inner-State Guidance. Kindle more in Dipa Hub.';
        notifyListeners();
        return false;
      }
    }

    final thisInquiryId = ++_inquirySeq;
    _activeInnerInquiryId = thisInquiryId;
    innerSending = true;
    innerRetryAttempt = 0;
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

      final answer = await generateAcharyaResponse(
        instruction: instruction,
        messages: recentMessages,
        maxTokens: 2048,
        onRetry: (attempt, maxRetries) {
          if (_disposed ||
              requestOwner != _dataOwner ||
              _activeInnerInquiryId != thisInquiryId) {
            return;
          }
          innerRetryAttempt = attempt;
          innerMaxRetries = maxRetries;
          notifyListeners();
        },
      );

      if (_disposed ||
          requestOwner != _dataOwner ||
          _activeInnerInquiryId != thisInquiryId) {
        return false;
      }
      final shouldDeductDipa = aiAccessMode == AiAccessMode.diptiCredits;
      if (shouldDeductDipa && dipti.hasEnough(DiptiAction.innerGuidance)) {
        dipti.consume(
          DiptiAction.innerGuidance,
          note:
              'Inner Guidance: ${topicTitle ?? activeInnerStateTopicTitle ?? "Self-Inquiry"}',
        );
      }
      dipti.recordAcharyaStudy(innerGuidance: true);

      final responseTimestamp = DateTime.now();
      final timestamp = responseTimestamp.toIso8601String();
      final offeredCost = shouldDeductDipa ? DiptiAction.innerGuidance.cost : 0;
      innerStateConversation.add({
        'id': 'inner_acharya_${responseTimestamp.microsecondsSinceEpoch}',
        'isUser': false,
        'text': answer,
        'timestamp': timestamp,
        'topic': topicTitle ?? activeInnerStateTopicTitle ?? '',
        'dipaOffered': offeredCost,
        'dipaRemaining': diptiBalance,
      });

      recordChatHistoryExchange({
        'id': 'inner_guidance_${DateTime.now().millisecondsSinceEpoch}',
        'timestamp': timestamp,
        'question': trimmed,
        'language': targetLang.code,
        'mode': 'inner_state_guidance',
        'topic': topicTitle ?? activeInnerStateTopicTitle ?? '',
        'dipaOffered': offeredCost,
        'dipaRemaining': diptiBalance,
      });

      _activeInnerInquiryId = null;
      innerSending = false;
      innerRetryAttempt = 0;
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
      innerRetryAttempt = 0;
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

  final List<AppRoute> _routes = [const AppRoute(Destination.home)];
  AppRoute get route => _routes.last;
  List<AppRoute> get routes => List.unmodifiable(_routes);
  NavDirection navDirection = NavDirection.forward;
  int navigationEpoch = 0;
  int? pendingReaderChapterNumber;
  String? pendingReaderScriptureId;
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
        'chapterNumber': 1,
        'verseNumber': 1,
        'sanskritVerse': '',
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
      if (!_disposed) {
        _runStartupSync();
        unawaited(_onSanctuaryReadyNotifications());
      }
    });
  }

  Future<void> initNotifications() async {
    if (_disposed) return;
    try {
      await notifications.initialize(
        onTap: (payload) {
          unawaited(handleNotificationTap(payload));
        },
      );
      _notificationsInitialized = true;
    } catch (error) {
      notificationError = error.toString();
      return;
    }
    final launchPayload = notifications.takeInitialLaunchPayload();
    if (launchPayload != null) {
      _pendingNotificationTap = launchPayload;
    }
    if (stage == StartupStage.ready && _pendingNotificationTap != null) {
      final pending = _pendingNotificationTap!;
      _pendingNotificationTap = null;
      await handleNotificationTap(pending);
    }
  }

  Future<void> _onSanctuaryReadyNotifications() async {
    if (_disposed) return;
    if (!_notificationsInitialized) {
      await initNotifications();
    }
    if (_disposed) return;
    if (notificationSettings.enabled &&
        !notificationSettings.hasPromptedPermission) {
      notificationSettings = notificationSettings.copyWith(
        hasPromptedPermission: true,
      );
      if (notifications.isSupported) {
        await notifications.requestPermissions();
      }
      if (writePreferences != null) {
        _commitPreferenceWrite();
      }
    }
    final pending = _pendingNotificationTap;
    if (pending != null) {
      _pendingNotificationTap = null;
      await handleNotificationTap(pending);
    }
    await refreshNotificationSchedule();
  }

  void _scheduleNotificationRefresh() {
    if (_disposed ||
        !_notificationsInitialized ||
        !notifications.isSupported ||
        stage != StartupStage.ready) {
      return;
    }
    _notificationSyncTimer?.cancel();
    _notificationSyncTimer = Timer(const Duration(milliseconds: 500), () {
      if (!_disposed) {
        unawaited(refreshNotificationSchedule());
      }
    });
  }

  NotificationContextSnapshot buildNotificationSnapshot([DateTime? now]) {
    final clockNow = now ?? DateTime.now();
    final todayIncomplete = <String>[];
    if (auth.isAuthenticated) {
      final progresses = dipti.sankalpa.todayProgressList(
        dipti.completedChallenges,
      );
      for (final p in progresses) {
        if (!p.isCompleted && !p.isClaimed) {
          todayIncomplete.add(p.challenge.title);
        }
      }
    }
    final todayKey = DiptiCreditService.dateKey(clockNow);
    final sadhanaDoneToday = <String>{
      for (final entry in sadhanaLastPracticedDay.entries)
        if (entry.value == todayKey) entry.key,
    };

    return NotificationContextSnapshot(
      now: clockNow,
      uiLanguage: uiLanguage,
      readingLanguage: readingLanguage,
      isAuthenticated: auth.isAuthenticated,
      isOffline: isOffline,
      catalog: catalog,
      lastScriptureId: lastScriptureId,
      positions: Map<String, String>.from(positions),
      positionTimestamps: Map<String, int>.from(positionTimestamps),
      streakCount: dipti.streak.count,
      visitedToday: dipti.streak.visitedToday,
      claimedToday: dipti.streak.claimedToday,
      quizTodayComplete: dipti.quiz.todayComplete,
      incompleteSankalpaTitles: todayIncomplete,
      sadhanaDoneTodayIds: sadhanaDoneToday,
      deviceSalt: _notificationSalt,
      culturalRegion: culturalRegion,
    );
  }

  Future<void> refreshNotificationSchedule([DateTime? now]) {
    _notificationSyncTimer?.cancel();
    _notificationSyncTimer = null;
    // Setting changes and lifecycle callbacks must never cancel each other's
    // alarms midway through a refresh. Read the newest settings inside the queue.
    final next = _notificationRefreshTail.then((_) async {
      if (_disposed) return;
      notificationError = null;
      try {
        if (!_notificationsInitialized) await initNotifications();
        if (_disposed) return;
        if (!_notificationsInitialized) {
          throw StateError('Notifications could not be initialized.');
        }
        final snapshot = buildNotificationSnapshot(now);
        final planned = NotificationPlanner.planUpcoming(
          notificationSettings,
          snapshot,
        );
        if (notifications is NotificationService && notifications.isSupported) {
          final history = await NotificationBackgroundService.synchronize(
            notificationSettings,
            snapshot,
            planned,
            notifications,
          );
          final byId = {
            for (final item in [..._pushedNotifications, ...history])
              item.id: item,
          };
          _pushedNotifications
            ..clear()
            ..addAll(byId.values);
          _pushedNotifications.removeWhere(
            (n) => n.timestamp.isBefore(
              snapshot.now.subtract(const Duration(days: 14)),
            ),
          );
        } else if (!notificationSettings.enabled ||
            !notificationSettings.hasAnyCategoryEnabled) {
          await notifications.cancelAllScheduled();
        } else {
          await notifications.syncSchedule(planned);
        }
        _scheduledNotifications = planned;
        notificationDelivery = await notifications.inspectDelivery();
        if (writePreferences != null && !_disposed) _commitPreferenceWrite();
      } catch (error) {
        notificationError = error.toString();
        debugPrint('Reminder refresh failed: $error');
        try {
          notificationDelivery = await notifications.inspectDelivery();
        } catch (_) {}
      }
      if (!_disposed) notifyListeners();
    });
    _notificationRefreshTail = next;
    return next;
  }

  Future<bool> setNotificationsEnabled(bool enabled) async {
    var granted = true;
    if (enabled) {
      if (!_notificationsInitialized) {
        await initNotifications();
      }
      final alreadyEnabled = await notifications.areNotificationsEnabled();
      if (alreadyEnabled == false ||
          !notificationSettings.hasPromptedPermission) {
        granted = await notifications.requestPermissions();
      } else {
        granted = alreadyEnabled ?? true;
      }
    }
    notificationSettings = notificationSettings.copyWith(
      enabled: enabled,
      hasPromptedPermission:
          notificationSettings.hasPromptedPermission || enabled,
    );
    changed();
    await refreshNotificationSchedule();
    return granted;
  }

  void updateNotificationSettings(NotificationSettings next) {
    if (notificationSettings == next) return;
    notificationSettings = next;
    changed();
    unawaited(refreshNotificationSchedule());
  }

  Future<bool> sendTestNotification({bool delayed = false}) async {
    if (!notifications.isSupported) return false;
    notificationError = null;
    if (!_notificationsInitialized) {
      await initNotifications();
    }
    final enabled = await notifications.areNotificationsEnabled();
    if (enabled != true) {
      final granted = await notifications.requestPermissions();
      if (!granted) {
        notificationSettings = notificationSettings.copyWith(
          hasPromptedPermission: true,
        );
        changed();
        return false;
      }
    }
    final sample = NotificationPlanner.buildSample(
      notificationSettings,
      buildNotificationSnapshot(),
    );
    try {
      if (delayed) {
        await notifications.scheduleTest(
          PlannedNotification(
            id: NotificationPlanner.baseId + 100,
            scheduledAt: DateTime.now().add(const Duration(seconds: 30)),
            kind: sample.kind,
            channelId: sample.channelId,
            channelName: sample.channelName,
            channelDescription: sample.channelDescription,
            title: sample.title,
            body: sample.body,
            expandedBody: sample.expandedBody,
            payload: sample.payload,
          ),
        );
        notificationDelivery = await notifications.inspectDelivery();
        notifyListeners();
        return true;
      }
      await notifications.showNow(sample);
      final status = await notifications.inspectDelivery();
      notificationDelivery = status;
      if (status.blockedChannelIds.contains(sample.channelId)) return false;
    } catch (error) {
      notificationError = error.toString();
      if (!_disposed) notifyListeners();
      return false;
    }
    final now = DateTime.now();
    final pushedTime = now.millisecondsSinceEpoch <= _lastNotificationsSeenEpoch
        ? DateTime.fromMillisecondsSinceEpoch(_lastNotificationsSeenEpoch + 1)
        : now;
    _pushedNotifications.insert(
      0,
      RecentNotificationItem(
        id: 'sample_${pushedTime.microsecondsSinceEpoch}',
        title: sample.title,
        body: sample.body,
        timestamp: pushedTime,
        payload: sample.payload,
      ),
    );
    changed();
    return true;
  }

  Future<void> handleNotificationTap(NotificationPayload payload) async {
    if (_disposed) return;
    if (stage != StartupStage.ready) {
      _pendingNotificationTap = payload;
      return;
    }
    switch (payload.destination) {
      case 'reader':
        final targetId = payload.id;
        if (targetId != null && targetId.isNotEmpty) {
          if (findLoadedPassage(targetId) == null &&
              payload.scriptureId != null &&
              payload.scriptureId!.isNotEmpty) {
            await ensureScriptureLoaded(payload.scriptureId!);
          }
          if (findLoadedPassage(targetId) != null) {
            openPassage(targetId);
          } else {
            resumeReading();
          }
        } else {
          resumeReading();
        }
      case 'scripture':
        final scId = payload.scriptureId ?? payload.id;
        if (scId != null && scId.isNotEmpty) {
          openScripture(scId);
        } else {
          go(Destination.calendar);
        }
      case 'calendar':
        go(Destination.calendar);
      case 'streak':
        if (!isLimitedAccessMode) {
          go(Destination.streak);
        } else {
          home();
        }
      case 'dipaHub':
        if (!isLimitedAccessMode) {
          openDipaHub();
        } else {
          home();
        }
      case 'sankalpa':
        if (!isLimitedAccessMode) {
          go(Destination.sankalpa);
        } else {
          home();
        }
      case 'dailyQuiz':
        if (!isLimitedAccessMode) {
          go(Destination.dailyQuiz);
        } else {
          home();
        }
      case 'sadhana':
        if (!isLimitedAccessMode) {
          go(Destination.sadhana, id: payload.id);
        } else {
          home();
        }
      case 'concept':
        if (!isLimitedAccessMode) {
          go(Destination.concept, id: payload.id);
        } else {
          home();
        }
      case 'settings':
        openSettings(section: payload.id ?? 'notifications');
      default:
        home();
    }
  }

  void _handleScripturesRemoved(Set<String> removedIds) {
    if (_disposed || removedIds.isEmpty) return;
    _verseRamCache.removeWhere((_, p) => removedIds.contains(p.scriptureId));
    _checkedScriptureDeltas.removeAll(removedIds);
    _recoverSelectionAfterDeletion(removedIds);
  }

  void _recoverSelectionAfterDeletion(Set<String> removedIds) {
    if (catalog.passages.isEmpty) return;
    final activePassage = catalog.findPassage(currentId);
    if (activePassage == null ||
        removedIds.contains(activePassage.scriptureId) ||
        removedIds.contains(lastScriptureId)) {
      if (catalog.scriptures.isNotEmpty) {
        final fallback = catalog.scriptures.first;
        lastScriptureId = fallback.id;
        final fallbackVerses = catalog.versesFor(fallback.id);
        if (fallbackVerses.isNotEmpty) {
          currentId = fallbackVerses.first.id;
        } else {
          currentId = catalog.passages.first.id;
        }
      }
    }
  }

  /// Drops legacy duplicated corpus tables from Drift SQLite so offline
  /// scripture reading uses one single source of truth while user bookmarks,
  /// reflections, reading positions, and calendar events stay in SQLite intact.
  void _purgeLegacySqliteCorpusIfNeeded() {
    final db = database;
    if (db == null || _disposed) return;
    unawaited(() async {
      try {
        if (await db.countScriptures() > 0) {
          await db.clearCorpusCacheTables();
        }
      } catch (e) {
        debugPrint('Legacy SQLite corpus cleanup notice: $e');
      }
    }());
  }

  void _runStartupSync() {
    if (_disposed) return;
    _purgeLegacySqliteCorpusIfNeeded();
    if (catalog is LocalCatalog) {
      final localCatalog = catalog as LocalCatalog;
      unawaited(() async {
        if (localCatalog.isSplitCatalog) {
          await localCatalog.ensureScriptureHydrated(lastScriptureId);
        }
        final installedVer = contentSync.installedVersion;
        if (installedVer != null && installedVer.isNotEmpty) {
          await databaseContent.reconcileWithAuthoritativeCatalog(
            localCatalog,
            releaseVersion: installedVer,
          );
        }
        await databaseContent.restoreCachedContent(localCatalog);
        if (connectivity.isOnline) {
          await syncDatabaseScriptures();
          databaseContent.watchScriptures(
            localCatalog,
            onUpdated: notifyContentUpdated,
            onScripturesRemoved: _handleScripturesRemoved,
          );
        }
      }());
    }
    if (auth.isAuthenticated && connectivity.isOnline) {
      unawaited(triggerCloudSync());
    }
    contentSync.start();
  }

  StartupStage get _sanctuaryOrReadyStage =>
      !CloudAssetManager.instance.isStartupContentCached
      ? StartupStage.preparingSanctuary
      : StartupStage.ready;

  void finishSplash() {
    if (isFirstTimeLaunch && connectivity.isOffline) {
      firstLaunchOfflineBlocked = true;
      stage = StartupStage.splash;
      notifyListeners();
      return;
    }
    firstLaunchOfflineBlocked = false;
    final nextStage = !languageSelected
        ? StartupStage.language
        : !onboardingCompleted
        ? StartupStage.onboarding
        : !welcomeCompleted
        ? StartupStage.welcome
        : (!authCompleted && !authSkipped && !auth.isAuthenticated)
        ? StartupStage.auth
        : _sanctuaryOrReadyStage;
    stage = nextStage;
    if (nextStage == StartupStage.ready) {
      triggerStartupSync();
    }
    notifyListeners();
  }

  /// Checks internet connectivity during the splash screen on first-time
  /// launch after install. Subsequent launches may enter Guest Mode offline.
  Future<void> checkFirstLaunchAndFinishSplash() async {
    if (isFirstTimeLaunch) {
      final online = await connectivity.checkConnection();
      if (!online) {
        firstLaunchOfflineBlocked = true;
        stage = StartupStage.splash;
        notifyListeners();
        return;
      }
    }
    finishSplash();
  }

  /// Retries the internet check on the first-launch splash offline gate.
  Future<bool> retryFirstLaunchConnection() async {
    final online = await connectivity.checkConnection();
    if (online) {
      firstLaunchOfflineBlocked = false;
      finishSplash();
      return true;
    }
    firstLaunchOfflineBlocked = true;
    stage = StartupStage.splash;
    notifyListeners();
    return false;
  }

  void completeLanguageSelection(AppLanguage language) {
    languageSelected = true;
    firstLaunchCompleted = true;
    uiLanguage = language;
    readingLanguage = language;
    stage = !onboardingCompleted
        ? StartupStage.onboarding
        : !welcomeCompleted
        ? StartupStage.welcome
        : (!authCompleted && !authSkipped && !auth.isAuthenticated)
        ? StartupStage.auth
        : _sanctuaryOrReadyStage;
    if (stage == StartupStage.ready) {
      triggerStartupSync();
    }
    if (auth.isAuthenticated) {
      unawaited(triggerCloudSync(force: true));
    }
    changed();
  }

  void completeOnboarding() {
    onboardingCompleted = true;
    welcomeCompleted = true;
    if (!authCompleted && !authSkipped && !auth.isAuthenticated) {
      stage = StartupStage.auth;
    } else {
      stage = _sanctuaryOrReadyStage;
      if (stage == StartupStage.ready) {
        triggerStartupSync();
      }
    }
    changed();
  }

  void completeWelcome(ScriptureCategory? category) {
    welcomeCompleted = true;
    if (!authCompleted && !authSkipped && !auth.isAuthenticated) {
      stage = StartupStage.auth;
    } else {
      stage = _sanctuaryOrReadyStage;
      _routes
        ..clear()
        ..add(const AppRoute(Destination.home));
      if (category != null) {
        final match = catalog.scriptures
            .where((s) => s.category == category)
            .firstOrNull;
        if (match != null) {
          openScripture(match.id);
        } else {
          _pendingWelcomeCategory = category;
        }
      }
      if (stage == StartupStage.ready) {
        triggerStartupSync();
      }
    }
    changed();
  }

  void completeAuth(UserModel user, {bool preserveRoute = false}) {
    _switchPrivateOwner(user.id);
    authCompleted = true;
    authSkipped = false;
    stage = _sanctuaryOrReadyStage;
    if (!preserveRoute) {
      _routes
        ..clear()
        ..add(const AppRoute(Destination.home));
    }
    if (stage == StartupStage.ready) {
      triggerStartupSync();
    }
    if (auth.isAuthenticated) {
      unawaited(triggerCloudSync(force: true));
    }
    changed();
  }

  void skipAuth({bool preserveRoute = false}) {
    authSkipped = true;
    stage = _sanctuaryOrReadyStage;
    if (!preserveRoute) {
      _routes
        ..clear()
        ..add(const AppRoute(Destination.home));
    }
    unawaited(auth.continueAsGuest());
    if (stage == StartupStage.ready) {
      triggerStartupSync();
    }
    changed();
  }

  /// Reloads [LocalCatalog] after [PreparingSanctuaryScreen] caches the
  /// essential startup scripture assets.
  Future<void> reloadCatalogFromAppData() async {
    if (_disposed) return;
    if (catalog.passages.isNotEmpty) {
      if (_pendingWelcomeCategory != null) {
        final match = catalog.scriptures
            .where((s) => s.category == _pendingWelcomeCategory)
            .firstOrNull;
        _pendingWelcomeCategory = null;
        if (match != null) openScripture(match.id);
      }
      return;
    }
    try {
      final loaded = await LocalCatalog.load();
      if (loaded.isSplitCatalog &&
          loaded.scriptures.any(
            (scripture) => scripture.id == lastScriptureId,
          )) {
        await loaded.ensureScriptureHydrated(lastScriptureId);
      }
      if (_disposed || loaded.passages.isEmpty) return;
      catalog = loaded;
      if (catalog.versesFor(lastScriptureId).isEmpty) {
        lastScriptureId = catalog.passages.first.scriptureId;
      }
      final remembered = catalog.findPassage(positions[lastScriptureId] ?? '');
      currentId = remembered?.scriptureId == lastScriptureId
          ? remembered!.id
          : catalog.versesFor(lastScriptureId).first.id;
      if (_pendingWelcomeCategory != null) {
        final match = catalog.scriptures
            .where((s) => s.category == _pendingWelcomeCategory)
            .firstOrNull;
        _pendingWelcomeCategory = null;
        if (match != null) openScripture(match.id);
      }
      _purgeLegacySqliteCorpusIfNeeded();
      unawaited(
        AtmaCalendarRepository.instance
            .initialize(database)
            .then((_) {
              return AtmaCalendarRepository.instance.syncFromFirestore(
                database,
              );
            })
            .then((updated) {
              if (updated) notifyListeners();
            })
            .catchError((Object e) {
              debugPrint('Calendar init/sync notice: $e');
            }),
      );
      notifyListeners();
    } catch (e) {
      debugPrint('Reload catalog from App Data notice: $e');
    }
  }

  void completeSanctuaryPreparation() {
    stage = StartupStage.ready;
    if (_routes.isEmpty) {
      _routes.add(const AppRoute(Destination.home));
    }
    triggerStartupSync();
    changed();
  }

  Future<void> signOut({bool preserveRoute = false}) async {
    if (auth.isAuthenticated) {
      await triggerCloudSync().timeout(
        const Duration(seconds: 10),
        onTimeout: () => SyncResult.error('Sign-out sync timed out.'),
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

  /// Permanently deletes the signed-in account, purges cloud & local user data,
  /// and resets the session to Guest mode.
  Future<void> deleteAccount({String? password}) async {
    final deletedOwner = _dataOwner;
    await auth.deleteAccount(password: password);
    savedIds.clear();
    favoriteScriptureIds.clear();
    verseNotes.clear();
    chatHistoryRecords.clear();
    conversation.clear();
    innerStateConversation.clear();
    aiStudyResults.clear();
    reportedAiResponseIds.clear();
    dipti.loadFromJson({'balance': 0});
    if (writePreferences == null &&
        deletedOwner.isNotEmpty &&
        deletedOwner != 'guest') {
      try {
        await SharedPreferencesAsync().remove(
          'atmadipa_private_owner_$deletedOwner',
        );
      } catch (_) {}
    }
    clearAllScrollOffsets();
    _switchPrivateOwner('guest');
    authCompleted = false;
    authSkipped = true;
    syncService.reset();
    changed();
  }

  Future<SyncResult> triggerCloudSync({bool force = true}) async {
    if (!auth.isAuthenticated || _disposed) {
      return SyncResult.guest();
    }
    _privateSyncTimer?.cancel();
    if (database != null && !AtmaCalendarRepository.instance.isInitialized) {
      await AtmaCalendarRepository.instance.initialize(database);
      if (!auth.isAuthenticated || _disposed) {
        return SyncResult.guest();
      }
    }
    if (_dataOwner != auth.currentUser!.id) {
      _switchPrivateOwner(auth.currentUser!.id);
    }
    Set<String> combinedIds() => {
      ...savedIds,
      ...favoriteScriptureIds.map((id) => '$_favoritePrefix$id'),
    };
    var before = combinedIds();
    var beforePositions = Map<String, String>.from(positions);
    var beforeSettings = _buildSettingsSnapshot();
    var hadConfirmedOwner = syncService.hasConfirmedOwner(_dataOwner);
    var snapshotSignature = jsonEncode([
      before.toList()..sort(),
      beforePositions,
      beforeSettings,
    ]);
    if (!force &&
        !syncService.isSyncing &&
        _lastSyncSnapshot == snapshotSignature &&
        syncService.status == SyncStatus.synced) {
      return SyncResult.success(
        count: before.length + beforePositions.length,
        at: syncService.lastSyncedAt ?? DateTime.now(),
      );
    }
    final result = await syncService.syncUserData(
      auth: auth,
      savedIds: before,
      positions: beforePositions,
      settingsSnapshot: beforeSettings,
      captureLatest: () {
        if (_dataOwner != auth.currentUser!.id && auth.isAuthenticated) {
          _switchPrivateOwner(auth.currentUser!.id);
        }
        hadConfirmedOwner = syncService.hasConfirmedOwner(_dataOwner);
        before = combinedIds();
        beforePositions = Map<String, String>.from(positions);
        beforeSettings = _buildSettingsSnapshot();
        snapshotSignature = jsonEncode([
          before.toList()..sort(),
          beforePositions,
          beforeSettings,
        ]);
        return (
          savedIds: before,
          positions: beforePositions,
          settingsSnapshot: beforeSettings,
        );
      },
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
          if (!hadConfirmedOwner && entry.key == 'dipa') {
            continue;
          }
          if (jsonEncode(entry.value) !=
              jsonEncode(beforeSettings[entry.key])) {
            cloud[entry.key] = entry.value;
          }
        }
        // Apply recognized profile, study, and app preferences from the cloud
        // account (secrets like BYOK API keys and dev host overrides stay local).
        final size = cloud['fontScale'];
        if (size is num && size.isFinite && size >= .5 && size <= 3) {
          fontScale = size.toDouble();
        }
        for (final entry in cloud.entries) {
          if (entry.value is! String || (entry.value as String).length > 100) {
            continue;
          }
          switch (entry.key) {
            case 'sanskritFont':
              sanskritFont = entry.value as String;
            case 'speechEngine':
              speechEngine = SanskritSpeechService.normalizeEngineName(
                entry.value as String,
              );
            case 'speechVoice':
              speechVoice = SanskritReciterVoice.normalizeId(
                entry.value as String,
              );
            case 'vagdhenuVoice':
              vagdhenuVoice = VagdhenuVoice.normalizeId(entry.value as String);
            case 'pace':
              pace = entry.value as String;
          }
        }
        if (cloud['tanpuraEnabled'] is bool) {
          tanpuraEnabled = cloud['tanpuraEnabled'] as bool;
        }
        if (cloud['granthaVaaniShowMeaning'] is bool) {
          granthaVaaniShowMeaning = cloud['granthaVaaniShowMeaning'] as bool;
        }
        final gvPause = cloud['granthaVaaniPauseSeconds'];
        if (gvPause is num && gvPause.isFinite) {
          granthaVaaniPauseSeconds = gvPause.toInt().clamp(1, 10);
        }
        if (cloud['heritageFilters'] is Map) {
          heritageFilters = HeritageFilterPrefs.fromJson(
            Map<String, dynamic>.from(cloud['heritageFilters'] as Map),
          );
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
        String? cloudDisplayName;
        final prefsMap = cloud['preferences'] is Map
            ? Map<String, dynamic>.from(cloud['preferences'] as Map)
            : <String, dynamic>{};
        final cloudTheme = prefsMap['theme'] ?? cloud['theme'];
        if (cloudTheme is String) {
          themeMode =
              ThemeMode.values.where((t) => t.name == cloudTheme).firstOrNull ??
              themeMode;
        }
        final cloudUiLang = prefsMap['uiLanguage'] ?? cloud['uiLanguage'];
        if (cloudUiLang is String) {
          uiLanguage =
              AppLanguage.values
                  .where((l) => l.code == cloudUiLang)
                  .firstOrNull ??
              uiLanguage;
        }
        final cloudKeepAwake = prefsMap['keepAwake'] ?? cloud['keepAwake'];
        if (cloudKeepAwake is bool) {
          keepAwake = cloudKeepAwake;
          unawaited(WakelockPlus.toggle(enable: keepAwake).catchError((_) {}));
        }
        if (prefsMap.isNotEmpty) {
          final cloudDateScript = prefsMap['dateScript'];
          if (cloudDateScript is String) {
            dateScript =
                AppDateScript.values
                    .where((s) => s.id == cloudDateScript)
                    .firstOrNull ??
                dateScript;
          }
          final cloudRegion = prefsMap['culturalRegion'];
          if (cloudRegion is String && cloudRegion.isNotEmpty) {
            culturalRegion = CulturalRegion.fromCode(cloudRegion);
          }
          if (prefsMap['autoOfferDipa'] is bool) {
            autoOfferDipa = prefsMap['autoOfferDipa'] as bool;
          }
          final cloudAiLang = prefsMap['aiLanguage'];
          if (cloudAiLang is String &&
              cloudAiLang.isNotEmpty &&
              cloudAiLang.length <= 40) {
            language = cloudAiLang;
          }
          final cloudAiMode = prefsMap['aiAccessMode'];
          if (cloudAiMode is String) {
            aiAccessMode = cloudAiMode == 'customKey'
                ? AiAccessMode.customKey
                : AiAccessMode.diptiCredits;
          }
          final cloudLastScripture = prefsMap['lastScripture'];
          if (cloudLastScripture is String &&
              cloudLastScripture.isNotEmpty &&
              cloudLastScripture.length <= 100) {
            if (catalog.passages.isEmpty ||
                catalog.versesFor(cloudLastScripture).isNotEmpty) {
              lastScriptureId = cloudLastScripture;
              final remembered = catalog.findPassage(
                positions[lastScriptureId] ?? '',
              );
              if (remembered != null &&
                  remembered.scriptureId == lastScriptureId) {
                currentId = remembered.id;
              }
            }
          }
          if (prefsMap['positionTimestamps'] is Map) {
            for (final ts in (prefsMap['positionTimestamps'] as Map).entries) {
              final k = ts.key.toString();
              final val = (ts.value as num?)?.toInt();
              if (val != null && val > (positionTimestamps[k] ?? 0)) {
                positionTimestamps[k] = val;
              }
            }
          }
          if (prefsMap['notifications'] is Map) {
            notificationSettings = NotificationSettings.fromJson(
              Map<String, dynamic>.from(prefsMap['notifications'] as Map),
            );
          }
          if (prefsMap['sadhanaSound'] is Map) {
            sadhanaSoundSettings = SadhanaSoundSettings.fromJson(
              Map<String, dynamic>.from(prefsMap['sadhanaSound'] as Map),
            );
            unawaited(SadhanaSoundStore().save(sadhanaSoundSettings));
          }
          final rawName = prefsMap['displayName'];
          if (rawName is String &&
              rawName.trim().isNotEmpty &&
              rawName.trim().length <= 100 &&
              rawName.trim() != 'Seeker' &&
              rawName.trim() != 'Guest Seeker') {
            cloudDisplayName = rawName.trim();
          }
        }
        if (auth.isAuthenticated) {
          final currentUser = auth.currentUser;
          final cloudSeekerTitle = cloud['seekerTitle'];
          final cloudSpiritualIntent = cloud['spiritualIntent'];
          final cloudAvatarUrl = cloud['avatarUrl'];
          final cloudGender = cloud['gender'];
          final cloudAge = cloud['age'];
          final cloudOccupation = cloud['occupation'];
          final newDisplayName =
              cloudDisplayName != null &&
                  cloudDisplayName != currentUser?.displayName
              ? cloudDisplayName
              : null;
          final newTitle =
              cloudSeekerTitle is String &&
                  cloudSeekerTitle.length <= 100 &&
                  cloudSeekerTitle != currentUser?.seekerTitle
              ? cloudSeekerTitle
              : null;
          final newIntent =
              cloudSpiritualIntent is String &&
                  cloudSpiritualIntent.length <= 300 &&
                  cloudSpiritualIntent != currentUser?.spiritualIntent
              ? cloudSpiritualIntent
              : null;
          final newAvatar =
              cloudAvatarUrl is String &&
                  (AuthService.isPictureData(cloudAvatarUrl) ||
                      cloudAvatarUrl.startsWith('preset:')) &&
                  cloudAvatarUrl != currentUser?.avatarUrl
              ? cloudAvatarUrl
              : null;
          final newGender =
              cloudGender is String &&
                  cloudGender.isNotEmpty &&
                  cloudGender != currentUser?.gender
              ? cloudGender
              : null;
          final newAge =
              cloudAge is String &&
                  cloudAge.length <= 16 &&
                  cloudAge != currentUser?.age
              ? cloudAge
              : null;
          final newOccupation =
              cloudOccupation is String &&
                  cloudOccupation.length <= 100 &&
                  cloudOccupation != currentUser?.occupation
              ? cloudOccupation
              : null;
          if (newDisplayName != null ||
              newTitle != null ||
              newIntent != null ||
              newAvatar != null ||
              newGender != null ||
              newAge != null ||
              newOccupation != null) {
            unawaited(
              auth.updateProfile(
                displayName: newDisplayName,
                seekerTitle: newTitle,
                spiritualIntent: newIntent,
                avatarUrl: newAvatar,
                gender: newGender,
                age: newAge,
                occupation: newOccupation,
              ),
            );
          }
        }
        if (cloud['verseNotes'] is Map) {
          verseNotes
            ..clear()
            ..addEntries(
              (cloud['verseNotes'] as Map).entries
                  .where(
                    (e) =>
                        e.value is String &&
                        (e.value as String).trim().isNotEmpty,
                  )
                  .map((e) => MapEntry(e.key.toString(), e.value as String)),
            );
        }
        if (cloud['userCalendarEvents'] is Map) {
          final cloudEvents = _parseUserCalendarEvents(
            cloud['userCalendarEvents'],
          );
          unawaited(
            AtmaCalendarRepository.instance
                .replaceUserEvents(cloudEvents, database)
                .then((_) {
                  if (!_disposed) {
                    notifyListeners();
                    unawaited(refreshNotificationSchedule());
                  }
                })
                .catchError((Object e) {
                  debugPrint('Apply cloud calendar events notice: $e');
                }),
          );
        }
        if (cloud['sadhanaLog'] is Map) {
          sadhanaPracticeCounts.clear();
          sadhanaLastPracticedDay.clear();
          _loadSadhanaLog(cloud['sadhanaLog']);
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
        }
        changed();
        _applyingCloud = false;
        dipti.recordReflectionCount(verseNotes.length);
        dipti.syncSadhanaCompletions(totalSadhanaCompletions);
      },
    );
    if (result.success) {
      connectivity.setOnline();
      _syncPracticeWhenReady();
      _lastSyncSnapshot = snapshotSignature;
    } else if (result.status == SyncStatus.offline) {
      unawaited(connectivity.checkConnection());
    }
    return result;
  }

  /// All account-portable user data and settings synced to Cloud Firestore so
  /// they follow the seeker across reinstalls, logins, and devices. Only
  /// device secrets (BYOK API keys) and developer host overrides stay local.
  Map<String, dynamic> _buildSettingsSnapshot() {
    final user = auth.currentUser;
    return {
      'fontScale': fontScale,
      'sanskritFont': sanskritFont,
      'layerOrder': layerOrder.map((l) => l.id).toList(),
      'visibleLayers': visibleLayers.map((l) => l.id).toList(),
      'speechEngine': speechEngine,
      'speechVoice': speechVoice,
      'vagdhenuVoice': vagdhenuVoice,
      'tanpuraEnabled': tanpuraEnabled,
      'granthaVaaniShowMeaning': granthaVaaniShowMeaning,
      'granthaVaaniPauseSeconds': granthaVaaniPauseSeconds,
      'heritageFilters': heritageFilters.toJson(),
      'pace': pace,
      'dipa': dipti.toJson(),
      'verseNotes': Map<String, String>.from(verseNotes),
      'userCalendarEvents': _serializedUserCalendarEvents(),
      if (sadhanaPracticeCounts.isNotEmpty ||
          sadhanaLastPracticedDay.isNotEmpty)
        'sadhanaLog': _serializeSadhanaLog(),
      'chatHistory': List<Json>.from(chatHistoryRecords),
      'preferences': {
        'theme': themeMode.name,
        'uiLanguage': uiLanguage.code,
        'dateScript': dateScript.id,
        'culturalRegion': culturalRegion.code,
        'keepAwake': keepAwake,
        'autoOfferDipa': autoOfferDipa,
        'lastScripture': lastScriptureId,
        'positionTimestamps': Map<String, int>.from(positionTimestamps),
        'notifications': notificationSettings.toJson(),
        'sadhanaSound': sadhanaSoundSettings.toJson(),
        'aiLanguage': language,
        'aiAccessMode': aiAccessMode.id,
        if (user?.displayName != null &&
            user!.displayName.trim().isNotEmpty &&
            user.displayName.trim() != 'Seeker' &&
            user.displayName.trim() != 'Guest Seeker')
          'displayName': user.displayName.trim(),
      },
      if (user?.seekerTitle != null && user!.seekerTitle!.isNotEmpty)
        'seekerTitle': user.seekerTitle,
      if (user?.spiritualIntent != null && user!.spiritualIntent!.isNotEmpty)
        'spiritualIntent': user.spiritualIntent,
      if (user?.avatarUrl != null && user!.avatarUrl!.isNotEmpty)
        'avatarUrl': user.avatarUrl,
      if (user?.gender != null && user!.gender!.isNotEmpty)
        'gender': user.gender,
      if (user?.age != null && user!.age!.isNotEmpty) 'age': user.age,
      if (user?.occupation != null && user!.occupation!.isNotEmpty)
        'occupation': user.occupation,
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
    if (destination != Destination.dipaHub) {
      dipaHubInitialTab = 0;
    }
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
      dipaHubInitialTab = 0;
      final popped = _routes.removeLast();
      if (popped.destination == Destination.acharya) {
        navDirection = NavDirection.modalDown;
        acharyaSessionState = null;
      } else {
        navDirection = NavDirection.back;
      }
      navigationEpoch++;
      _pageScrollOffsets.remove(popped.routeKey);
      changed();
      return true;
    }
    return false;
  }

  void home() {
    FocusManager.instance.primaryFocus?.unfocus();
    setFullscreen(false);
    dipaHubInitialTab = 0;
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

  void _syncGranthaVaaniPosition({String? scriptureId, String? verseId}) {
    if (verseId != null) {
      final passage = findLoadedPassage(verseId);
      if (passage != null) {
        currentId = passage.id;
        lastScriptureId = passage.scriptureId;
        positions[passage.scriptureId] = passage.id;
        positionTimestamps[passage.scriptureId] =
            DateTime.now().millisecondsSinceEpoch;
      }
    } else if (scriptureId != null) {
      lastScriptureId = scriptureId;
      final verses = catalog.versesFor(scriptureId);
      if (verses.isNotEmpty) {
        final remembered = catalog.findPassage(positions[scriptureId] ?? '');
        currentId = remembered?.scriptureId == scriptureId
            ? remembered!.id
            : verses.first.id;
      } else {
        final openEpoch = navigationEpoch;
        unawaited(
          ensureScriptureLoaded(scriptureId).then((_) {
            if (_disposed || navigationEpoch != openEpoch) return;
            final loaded = catalog.versesFor(scriptureId);
            if (loaded.isNotEmpty && lastScriptureId == scriptureId) {
              final remembered = catalog.findPassage(
                positions[scriptureId] ?? '',
              );
              currentId = remembered?.scriptureId == scriptureId
                  ? remembered!.id
                  : loaded.first.id;
              changed();
            }
          }),
        );
      }
    }
  }

  void openGranthaVaani({
    String? scriptureId,
    String? verseId,
    int? chapterNumber,
  }) {
    if (scriptureId != null) {
      final sc = catalog.scriptures
          .where((s) => s.id == scriptureId)
          .firstOrNull;
      if (sc != null && sc.isDirectReading) {
        final targetCh =
            chapterNumber ??
            int.tryParse(positions[sc.id] ?? '') ??
            (catalog.chaptersFor(sc.id).firstOrNull?.number ?? 1);
        final shlokas = catalog.chapterShlokasFor(
          sc.id,
          targetCh,
          languageCode: readingLanguage.code,
        );
        if (shlokas.isNotEmpty) {
          openBookGranthaVaani(scriptureId: sc.id, chapterNumber: targetCh);
        } else {
          openBookChapter(sc.id, chapterNumber: targetCh);
        }
        return;
      }
      if (sc != null && sc.isRitualVidhi) {
        openScripture(sc.id);
        return;
      }
    }
    _syncGranthaVaaniPosition(scriptureId: scriptureId, verseId: verseId);
    go(Destination.granthaVaani, id: lastScriptureId);
  }

  /// Opens Grantha Vaani scoped to the embedded shlokas in a Book-type
  /// chapter so they can be chanted sequentially one by one.
  void openBookGranthaVaani({required String scriptureId, int? chapterNumber}) {
    final targetCh =
        chapterNumber ??
        (activeDirectScriptureId == scriptureId
            ? activeDirectChapterNumber
            : int.tryParse(positions[scriptureId] ?? '') ??
                  (catalog.chaptersFor(scriptureId).firstOrNull?.number ?? 1));
    activeDirectScriptureId = scriptureId;
    activeDirectChapterNumber = targetCh < 1 ? 1 : targetCh;
    lastScriptureId = scriptureId;
    positions[scriptureId] = '$activeDirectChapterNumber';
    positionTimestamps[scriptureId] = DateTime.now().millisecondsSinceEpoch;
    if (_routes.isNotEmpty &&
        _routes.last.destination == Destination.bookReader) {
      FocusManager.instance.primaryFocus?.unfocus();
      if (fullscreen) setFullscreen(false);
      navDirection = NavDirection.forward;
      navigationEpoch++;
      _routes[_routes.length - 1] = AppRoute(
        Destination.granthaVaani,
        id: scriptureId,
      );
      changed();
      return;
    }
    go(Destination.granthaVaani, id: scriptureId);
  }

  void setReaderMode(ScriptureReadingMode mode) {
    if (readerMode == mode) return;
    readerMode = mode;
    changed();
  }

  void selectVerseInPlace(String id) {
    final verse = _verseRamCache[id] ?? catalog.findPassage(id);
    if (verse == null) return;
    currentId = id;
    lastScriptureId = verse.scriptureId;
    positions[verse.scriptureId] = id;
    positionTimestamps[verse.scriptureId] =
        DateTime.now().millisecondsSinceEpoch;
    changed();
    unawaited(
      fetchVerseForLanguage(id, readingLanguage.code).then((_) {
        preloadAdjacentVerses(id);
      }),
    );
  }

  void openGranthaVaaniFromReader({String? scriptureId, String? verseId}) {
    _syncGranthaVaaniPosition(scriptureId: scriptureId, verseId: verseId);
    if (_routes.isNotEmpty &&
        (_routes.last.destination == Destination.reader ||
            _routes.last.destination == Destination.verseDetail)) {
      FocusManager.instance.primaryFocus?.unfocus();
      if (fullscreen) setFullscreen(false);
      navDirection = NavDirection.forward;
      navigationEpoch++;
      _routes[_routes.length - 1] = AppRoute(
        Destination.granthaVaani,
        id: lastScriptureId,
      );
      changed();
      return;
    }
    go(Destination.granthaVaani, id: lastScriptureId);
  }

  void openReaderModeFromGranthaVaani(
    ScriptureReadingMode mode, {
    String? scriptureId,
    String? verseId,
  }) {
    readerMode = mode == ScriptureReadingMode.granthaVaani
        ? ScriptureReadingMode.verseReading
        : mode;
    final targetId = verseId ?? positions[scriptureId ?? lastScriptureId];
    if (targetId != null) {
      final passage = _verseRamCache[targetId] ?? catalog.findPassage(targetId);
      if (passage != null) {
        currentId = passage.id;
        lastScriptureId = passage.scriptureId;
        positions[passage.scriptureId] = passage.id;
        positionTimestamps[passage.scriptureId] =
            DateTime.now().millisecondsSinceEpoch;
      }
    }
    if (_routes.isNotEmpty &&
        _routes.last.destination == Destination.granthaVaani) {
      FocusManager.instance.primaryFocus?.unfocus();
      if (fullscreen) setFullscreen(false);
      navDirection = NavDirection.back;
      navigationEpoch++;
      _routes[_routes.length - 1] = const AppRoute(Destination.reader);
      changed();
      unawaited(
        fetchVerseForLanguage(currentId, readingLanguage.code).then((_) {
          preloadAdjacentVerses(currentId);
        }),
      );
      return;
    }
    if (targetId != null && findLoadedPassage(targetId) != null) {
      openPassage(targetId);
    } else if (scriptureId != null) {
      openScripture(scriptureId);
    }
  }

  void setGranthaVaaniShowMeaning(bool value) {
    if (granthaVaaniShowMeaning == value) return;
    granthaVaaniShowMeaning = value;
    changed();
  }

  void setGranthaVaaniPauseSeconds(int seconds) {
    final clamped = seconds.clamp(1, 10);
    if (granthaVaaniPauseSeconds == clamped) return;
    granthaVaaniPauseSeconds = clamped;
    changed();
  }

  void updateHeritageFilters(HeritageFilterPrefs next) {
    heritageFilters = next;
    changed();
  }

  void openBookChapter(String scriptureId, {int chapterNumber = 1}) {
    activeDirectScriptureId = scriptureId;
    activeDirectChapterNumber = chapterNumber < 1 ? 1 : chapterNumber;
    lastScriptureId = scriptureId;
    positions[scriptureId] = '$activeDirectChapterNumber';
    positionTimestamps[scriptureId] = DateTime.now().millisecondsSinceEpoch;
    if (_routes.isNotEmpty &&
        _routes.last.destination == Destination.granthaVaani) {
      FocusManager.instance.primaryFocus?.unfocus();
      if (fullscreen) setFullscreen(false);
      navDirection = NavDirection.back;
      navigationEpoch++;
      _routes[_routes.length - 1] = AppRoute(
        Destination.bookReader,
        id: scriptureId,
      );
      changed();
      unawaited(ensureScriptureLoaded(scriptureId));
      return;
    }
    go(Destination.bookReader, id: scriptureId);
    changed();
    unawaited(ensureScriptureLoaded(scriptureId));
  }

  void openDirectScripture(String scriptureId, {int chapterNumber = 1}) {
    final sc = catalog.scriptures.where((s) => s.id == scriptureId).firstOrNull;
    final ch = catalog.chapterFor(scriptureId, chapterNumber);
    if (sc != null &&
        (ch != null ? ch.isBookChapterFor(sc) : sc.isDirectReading)) {
      openBookChapter(scriptureId, chapterNumber: chapterNumber);
      return;
    }
    activeDirectScriptureId = scriptureId;
    activeDirectChapterNumber = chapterNumber < 1 ? 1 : chapterNumber;
    lastScriptureId = scriptureId;
    positions[scriptureId] = '$activeDirectChapterNumber';
    positionTimestamps[scriptureId] = DateTime.now().millisecondsSinceEpoch;
    go(Destination.directReader, id: scriptureId);
    changed();
    unawaited(ensureScriptureLoaded(scriptureId));
  }

  /// Opens a specific chapter using its effective reading mode:
  /// - `SHLOKA_STUDY` -> Verse Study Reader (`ReaderScreen`)
  /// - `DIRECT_READING` -> Book Chapter Body Reader (`BookChapterScreen`)
  /// - `RITUAL_VIDHI` -> Ritual Vidhi Guide (`DirectReaderScreen`)
  void openChapter(String scriptureId, int chapterNumber) {
    final sc = catalog.scriptures.where((s) => s.id == scriptureId).firstOrNull;
    if (sc == null) return;
    final ch = catalog.chapterFor(scriptureId, chapterNumber);
    final engine = ch?.effectiveEngineFor(sc) ?? sc.contentEngine;

    if (engine == ContentEngine.directReading) {
      openBookChapter(scriptureId, chapterNumber: chapterNumber);
      return;
    }
    if (engine == ContentEngine.ritualVidhi) {
      activeDirectScriptureId = scriptureId;
      activeDirectChapterNumber = chapterNumber < 1 ? 1 : chapterNumber;
      lastScriptureId = scriptureId;
      positions[scriptureId] = '$activeDirectChapterNumber';
      positionTimestamps[scriptureId] = DateTime.now().millisecondsSinceEpoch;
      go(Destination.directReader, id: scriptureId);
      changed();
      unawaited(ensureScriptureLoaded(scriptureId));
      return;
    }

    // SHLOKA_STUDY chapter
    final chVerses =
        ch?.verses ??
        catalog
            .versesFor(scriptureId)
            .where((v) => v.chapter == chapterNumber)
            .toList();
    if (chVerses.isNotEmpty) {
      pendingReaderScriptureId = null;
      pendingReaderChapterNumber = null;
      openPassage(chVerses.first.id);
      return;
    }
    // Navigate immediately and show content-shaped skeletons while hydrating.
    lastScriptureId = scriptureId;
    pendingReaderScriptureId = scriptureId;
    pendingReaderChapterNumber = chapterNumber;
    if ((catalog.findPassage(currentId)?.scriptureId ?? '') != scriptureId) {
      currentId = '';
    }
    go(Destination.reader);
    final openEpoch = navigationEpoch;
    unawaited(
      ensureScriptureLoaded(scriptureId).then((_) {
        if (_disposed ||
            navigationEpoch != openEpoch ||
            route.destination != Destination.reader ||
            lastScriptureId != scriptureId) {
          return;
        }
        pendingReaderScriptureId = null;
        pendingReaderChapterNumber = null;
        final reloadedCh = catalog.chapterFor(scriptureId, chapterNumber);
        final reloadedVerses =
            reloadedCh?.verses ??
            catalog
                .versesFor(scriptureId)
                .where((v) => v.chapter == chapterNumber)
                .toList();
        if (reloadedCh != null && reloadedCh.isBookChapterFor(sc)) {
          openBookChapter(scriptureId, chapterNumber: chapterNumber);
        } else if (reloadedCh != null &&
            reloadedCh.effectiveEngineFor(sc) == ContentEngine.ritualVidhi) {
          openDirectScripture(scriptureId, chapterNumber: chapterNumber);
        } else if (reloadedVerses.isNotEmpty) {
          selectVerseInPlace(reloadedVerses.first.id);
        } else {
          changed();
        }
      }),
    );
  }

  void openScripture(String id) {
    final sc = catalog.scriptures.where((s) => s.id == id).firstOrNull;
    final chapters = catalog.chaptersFor(id);
    if (sc != null) {
      final pos = positions[id] ?? '';
      final rememberedVerse = catalog.findPassage(pos);
      if (rememberedVerse != null && rememberedVerse.scriptureId == id) {
        pendingReaderScriptureId = null;
        pendingReaderChapterNumber = null;
        openPassage(rememberedVerse.id);
        return;
      }
      final rememberedChapter = int.tryParse(pos);
      if (rememberedChapter != null && chapters.isNotEmpty) {
        openChapter(id, rememberedChapter);
        return;
      }
      if (chapters.isNotEmpty) {
        openChapter(id, chapters.first.number);
        return;
      }
      if (sc.isDirectReading) {
        openBookChapter(id, chapterNumber: rememberedChapter ?? 1);
        return;
      }
      if (sc.isRitualVidhi) {
        openDirectScripture(id, chapterNumber: rememberedChapter ?? 1);
        return;
      }
    }
    final verses = catalog.versesFor(id);
    if (verses.isEmpty) {
      final savedPos = positions[id] ?? '';
      lastScriptureId = id;
      pendingReaderScriptureId = id;
      pendingReaderChapterNumber = int.tryParse(savedPos);
      currentId = savedPos;
      go(Destination.reader);
      final openEpoch = navigationEpoch;
      unawaited(
        ensureScriptureLoaded(id).then((_) {
          if (_disposed ||
              navigationEpoch != openEpoch ||
              route.destination != Destination.reader ||
              lastScriptureId != id) {
            return;
          }
          pendingReaderScriptureId = null;
          pendingReaderChapterNumber = null;
          final remembered = catalog.findPassage(positions[id] ?? '');
          if (remembered != null && remembered.scriptureId == id) {
            selectVerseInPlace(remembered.id);
            return;
          }
          final loadedChapters = catalog.chaptersFor(id);
          if (loadedChapters.isNotEmpty) {
            final savedChapter = int.tryParse(positions[id] ?? '');
            final targetChapter = savedChapter ?? loadedChapters.first.number;
            final reloadedCh = catalog.chapterFor(id, targetChapter);
            final targetVerses =
                reloadedCh?.verses ??
                catalog
                    .versesFor(id)
                    .where((v) => v.chapter == targetChapter)
                    .toList();
            if (sc != null &&
                reloadedCh != null &&
                reloadedCh.isBookChapterFor(sc)) {
              openBookChapter(id, chapterNumber: targetChapter);
              return;
            }
            if (targetVerses.isNotEmpty) {
              selectVerseInPlace(targetVerses.first.id);
              return;
            }
          }
          final loaded = catalog.versesFor(id);
          if (loaded.isNotEmpty) {
            selectVerseInPlace(loaded.first.id);
          } else {
            changed();
          }
        }),
      );
      return;
    }
    pendingReaderScriptureId = null;
    pendingReaderChapterNumber = null;
    final remembered = catalog.findPassage(positions[id] ?? '');
    openPassage(remembered?.id ?? verses.first.id);
  }

  /// Marks a verse as read in the Sankalpa tracker once the reader has
  /// scrolled completely from top to bottom.
  void markVerseRead(Passage verse) {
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

  /// Marks a chapter in Direct Reader (Kathā, Itihāsa, Purāṇa, or Ritual Vidhi)
  /// as read once scrolled to completion.
  void markDirectChapterRead(
    Scripture scripture,
    int chapterNumber, {
    int unitCount = 1,
  }) {
    final units = unitCount.clamp(1, 5);
    for (var i = 0; i < units; i++) {
      dipti.recordVerseRead(
        verseId: 'direct:${scripture.id}:ch$chapterNumber:$i',
        scriptureId: scripture.id,
        categoryName: scripture.category.name,
        totalScriptureVerses: scripture.totalVerses > 0
            ? scripture.totalVerses
            : null,
      );
    }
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
      go(Destination.reader);
    }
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

  DateTime? _lastResumeLiveSyncAt;

  /// Refreshes Studio asset and live text deltas into App Data when the app
  /// returns to the foreground online (throttled to avoid rapid switches).
  Future<void> syncLiveUpdatesOnResume() async {
    if (_disposed || connectivity.isOffline) return;
    final now = DateTime.now();
    if (_lastResumeLiveSyncAt != null &&
        now.difference(_lastResumeLiveSyncAt!) < const Duration(minutes: 3)) {
      return;
    }
    _lastResumeLiveSyncAt = now;
    _checkedScriptureDeltas.clear();
    _attemptedVerseHydrations.clear();
    await syncDatabaseScriptures();
    if (_disposed || catalog is! LocalCatalog) return;
    final activeId = activeDirectScriptureId ?? lastScriptureId;
    if (activeId.isNotEmpty && _checkedScriptureDeltas.add(activeId)) {
      final ok = await databaseContent.syncScriptureUpdates(
        activeId,
        catalog as LocalCatalog,
        onUpdated: changed,
      );
      if (!ok) _checkedScriptureDeltas.remove(activeId);
    }
  }

  Future<void> syncDatabaseScriptures() async {
    if (connectivity.isOffline) return;
    AssetSyncResult assetResult = const AssetSyncResult();
    final tasks = <Future<void>>[
      CloudAssetManager.instance
          .syncAssetsFromManifest(
            cachedAssetsOnly: true,
            onAssetsChanged: notifyListeners,
          )
          .then((result) {
            assetResult = result;
          }),
    ];
    if (catalog is LocalCatalog) {
      tasks.add(
        databaseContent.syncScriptures(
          catalog as LocalCatalog,
          onUpdated: notifyListeners,
          onScripturesRemoved: _handleScripturesRemoved,
        ),
      );
    }
    await Future.wait(tasks);
    if (_disposed || catalog is! LocalCatalog) return;

    final localCatalog = catalog as LocalCatalog;
    if (assetResult.changedKeys.isNotEmpty) {
      const prefix = 'assets/content/scriptures/';
      const suffix = '.json.gz';
      final updatedSplitIds = <String>[
        for (final key in assetResult.changedKeys)
          if (key.startsWith(prefix) && key.endsWith(suffix))
            key.substring(prefix.length, key.length - suffix.length),
      ];
      if (updatedSplitIds.isNotEmpty) {
        localCatalog.invalidateSplitScriptures(updatedSplitIds);
        _attemptedVerseHydrations.clear();
        final activeId = activeDirectScriptureId ?? lastScriptureId;
        if (updatedSplitIds.contains(activeId)) {
          _checkedScriptureDeltas.remove(activeId);
          await ensureScriptureLoaded(activeId);
        }
        notifyListeners();
      }
    }
  }

  final Map<String, Future<void>> _scriptureFetches = {};
  final Set<String> _checkedScriptureDeltas = {};

  bool isVerseLoading(String verseId, [String? languageCode]) {
    final lang = languageCode ?? readingLanguage.code;
    return _verseFetches.containsKey('$verseId:$lang');
  }

  bool isScriptureLoading(String scriptureId) =>
      _scriptureFetches.containsKey(scriptureId);

  bool get isCurrentVerseLoading => isVerseLoading(currentId);

  bool hasAttemptedVerseFetch(String verseId, [String? languageCode]) {
    if (verseId.startsWith('book_shloka:')) return true;
    final lang = languageCode ?? readingLanguage.code;
    return _attemptedVerseHydrations.contains('$verseId:$lang');
  }

  bool isVerseMeaningHydrated(String verseId, [String? languageCode]) {
    if (verseId.startsWith('book_shloka:')) return true;
    final lang = languageCode ?? readingLanguage.code;
    final verse = _verseRamCache[verseId] ?? catalog.findPassage(verseId);
    if (verse == null) return false;
    return verse.meaningStrict(lang).isNotEmpty;
  }

  bool isVerseHydrated(
    String verseId, [
    String? languageCode,
    bool requireCommentary = true,
  ]) {
    if (verseId.startsWith('book_shloka:')) return true;
    final lang = languageCode ?? readingLanguage.code;
    final verse = _verseRamCache[verseId] ?? catalog.findPassage(verseId);
    if (verse == null) return false;
    if (verse.meaningStrict(lang).isEmpty) return false;
    return !requireCommentary || verse.commentaryStrict(lang).isNotEmpty;
  }

  Future<void> fetchVerseForLanguage(
    String verseId,
    String languageCode, {
    bool notify = true,
    bool requireCommentary = true,
  }) async {
    if (verseId.startsWith('book_shloka:')) return;
    if (catalog is! LocalCatalog) return;
    if (isVerseHydrated(verseId, languageCode, requireCommentary)) {
      final cached = catalog.findPassage(verseId);
      if (cached != null) _verseRamCache[verseId] = cached;
      return;
    }

    final key = '$verseId:$languageCode';
    if (_attemptedVerseHydrations.contains(key)) return;

    // If the scripture's split bundle is already in RAM, never fire per-verse
    // Firestore document reads during scroll/swipe. Trigger at most one
    // batch delta sync for the scripture if online and unchecked.
    final localCatalog = catalog as LocalCatalog;
    final ramPassage =
        _verseRamCache[verseId] ?? localCatalog.findPassage(verseId);
    if (ramPassage != null &&
        localCatalog.isScriptureHydrated(ramPassage.scriptureId)) {
      if (connectivity.isOnline &&
          !_checkedScriptureDeltas.contains(ramPassage.scriptureId) &&
          !_scriptureFetches.containsKey(ramPassage.scriptureId)) {
        await ensureScriptureLoaded(ramPassage.scriptureId);
      }
      _attemptedVerseHydrations.add(key);
      return;
    }

    final existing = _verseFetches[key];
    if (existing != null) return existing;

    final offline = connectivity.isOffline;
    var loadedUpdate = false;
    final request = databaseContent
        .fetchVerseInLanguage(
          verseId,
          languageCode,
          localCatalog,
          onUpdated: notify
              ? () {
                  loadedUpdate = true;
                  changed();
                }
              : null,
          offlineOnly: offline,
        )
        .then<void>((passage) {
          _attemptedVerseHydrations.add(key);
          if (passage != null) {
            _verseRamCache[verseId] = passage;
            loadedUpdate = true;
          }
        })
        .whenComplete(() {
          _verseFetches.remove(key);
          if ((notify || verseId == currentId) && loadedUpdate) {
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

    for (final offset in const [-1, 1]) {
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
    final existing = _scriptureFetches[scriptureId];
    if (existing != null) return existing;

    Future<void> run() async {
      if (catalog is LocalCatalog) {
        final localCatalog = catalog as LocalCatalog;
        if (!localCatalog.isScriptureHydrated(scriptureId)) {
          final hydrated = await localCatalog.ensureScriptureHydrated(
            scriptureId,
            downloadIfMissing: connectivity.isOnline,
          );
          if (hydrated) changed();
        }
      }
      final sc = catalog.scriptures
          .where((s) => s.id == scriptureId)
          .firstOrNull;
      final expectedChapters = sc?.totalChapters ?? 0;
      final loadedChapters = catalog.chaptersFor(scriptureId).length;
      final hasAllExpectedChapters =
          expectedChapters <= 0 || loadedChapters >= expectedChapters;
      final hasAnyUnits =
          catalog.versesFor(scriptureId).isNotEmpty ||
          catalog.readingBlocksFor(scriptureId).isNotEmpty ||
          catalog.vidhiStepsFor(scriptureId).isNotEmpty;
      if (hasAnyUnits && hasAllExpectedChapters) {
        if (catalog is LocalCatalog &&
            connectivity.isOnline &&
            _checkedScriptureDeltas.add(scriptureId)) {
          unawaited(
            databaseContent
                .syncScriptureUpdates(
                  scriptureId,
                  catalog as LocalCatalog,
                  onUpdated: changed,
                )
                .then((ok) {
                  if (!ok) _checkedScriptureDeltas.remove(scriptureId);
                }),
          );
        }
        return;
      }
      if (catalog is LocalCatalog) {
        await databaseContent.fetchScripturePassages(
          scriptureId,
          catalog as LocalCatalog,
          onUpdated: changed,
          offlineOnly: connectivity.isOffline,
        );
      }
    }

    final future = run().whenComplete(() {
      _scriptureFetches.remove(scriptureId);
      changed();
    });
    _scriptureFetches[scriptureId] = future;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_disposed) changed();
      });
    } else {
      changed();
    }
    await future;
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

  bool toggleSaved(String id) {
    if (!auth.isAuthenticated) return false;
    if (!savedIds.add(id)) savedIds.remove(id);
    if (auth.isAuthenticated && connectivity.isOnline) {
      unawaited(triggerCloudSync());
    }
    changed();
    return true;
  }

  bool isFavoriteScripture(String scriptureId) =>
      favoriteScriptureIds.contains(scriptureId);

  /// Adds or removes a scripture from the seeker's favourites (My Books).
  /// Persists locally at once and, for signed-in seekers, syncs to the cloud.
  void toggleFavoriteScripture(String scriptureId) {
    if (!favoriteScriptureIds.add(scriptureId)) {
      favoriteScriptureIds.remove(scriptureId);
    }
    if (auth.isAuthenticated && connectivity.isOnline) {
      unawaited(triggerCloudSync());
    }
    changed();
  }

  static const String _favoritePrefix = 'fav:';

  String getVerseNote(String verseId) => verseNotes[verseId] ?? '';

  bool hasVerseNote(String verseId) =>
      (verseNotes[verseId] ?? '').trim().isNotEmpty;

  Future<bool> saveVerseNote(String verseId, String note) async {
    if (!auth.isAuthenticated) {
      return false;
    }
    if (note.length > 10000) {
      throw ArgumentError('Notes are limited to 10,000 characters.');
    }
    final trimmed = note.trim();
    if (trimmed.isEmpty) {
      return deleteVerseNote(verseId);
    }
    final previous = verseNotes[verseId];
    verseNotes[verseId] = trimmed;
    dipti.recordReflectionCount(verseNotes.length);
    dipti.recordReflectionWritten(verseId);
    changed();
    final result = await triggerCloudSync(force: true);
    if (!result.success) {
      if (previous == null) {
        verseNotes.remove(verseId);
      } else {
        verseNotes[verseId] = previous;
      }
      dipti.recordReflectionCount(verseNotes.length);
      changed();
      return false;
    }
    return true;
  }

  Future<bool> deleteVerseNote(String verseId) async {
    if (!auth.isAuthenticated) return false;
    final previous = verseNotes.remove(verseId);
    if (previous == null) return true;
    dipti.recordReflectionCount(verseNotes.length);
    changed();
    final result = await triggerCloudSync(force: true);
    if (!result.success) {
      verseNotes[verseId] = previous;
      dipti.recordReflectionCount(verseNotes.length);
      changed();
      return false;
    }
    return true;
  }

  void _loadSadhanaLog(dynamic raw) {
    if (raw is! Map) return;
    for (final entry in raw.entries) {
      final id = entry.key.toString();
      final val = entry.value;
      if (val is! Map) continue;
      final count = (val['count'] as num?)?.toInt() ?? 0;
      final lastDay = val['lastDay'] as String? ?? '';
      if (count > 0) sadhanaPracticeCounts[id] = count;
      if (lastDay.isNotEmpty) sadhanaLastPracticedDay[id] = lastDay;
    }
  }

  Map<String, dynamic> _serializeSadhanaLog() {
    final ids = {
      ...sadhanaPracticeCounts.keys,
      ...sadhanaLastPracticedDay.keys,
    };
    return {
      for (final id in ids)
        id: {
          'count': sadhanaPracticeCounts[id] ?? 0,
          'lastDay': sadhanaLastPracticedDay[id] ?? '',
        },
    };
  }

  int sadhanaCountFor(String practiceId) =>
      sadhanaPracticeCounts[practiceId] ?? 0;

  bool isSadhanaDoneToday(String practiceId) =>
      sadhanaLastPracticedDay[practiceId] ==
      DiptiCreditService.dateKey(DateTime.now());

  int get totalSadhanaCompletions =>
      sadhanaPracticeCounts.values.fold<int>(0, (sum, n) => sum + n);

  int get sadhanaDoneTodayCount {
    final today = DiptiCreditService.dateKey(DateTime.now());
    return sadhanaLastPracticedDay.values.where((d) => d == today).length;
  }

  void recordSadhanaCompleted(String practiceId) {
    sadhanaPracticeCounts[practiceId] =
        (sadhanaPracticeCounts[practiceId] ?? 0) + 1;
    sadhanaLastPracticedDay[practiceId] = DiptiCreditService.dateKey(
      DateTime.now(),
    );
    dipti.recordSadhanaCompleted();
    changed();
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
        route.destination == Destination.verseDetail ||
        route.destination == Destination.granthaVaani) {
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
    speechEngine = SanskritSpeechService.engineVagdhenu;
    speechVoice = SanskritReciterVoice.defaultId;
    vagdhenuVoice = VagdhenuVoice.defaultId;
    useVagdhenuCloudflareUrl = true;
    useOnlineAtmadeepAudio = true;
    tanpuraEnabled = true;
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
    dipti.recordReflectionCount(0);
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
      'sadhanaLog': _serializeSadhanaLog(),
      'dipti': dipti.toJson(),
      'chatHistoryRecords': List<Json>.from(chatHistoryRecords),
    };
    notifyListeners();
    if (!_applyingCloud) _schedulePrivateSync();
    _scheduleNotificationRefresh();
    if (writePreferences == null) return;
    _preferenceDebounce?.cancel();
    _preferenceDebounce = Timer(
      const Duration(milliseconds: 160),
      _commitPreferenceWrite,
    );
  }

  Json _preferenceSnapshot() => <String, dynamic>{
    'languageSelected': languageSelected,
    'firstLaunchCompleted': firstLaunchCompleted,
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
      'sadhanaLog': _serializeSadhanaLog(),
      'userCalendarEvents': _serializedUserCalendarEvents(),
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
    'vagdhenuVoice': vagdhenuVoice,
    'vagdhenuBaseUrl': vagdhenuBaseUrl,
    'useVagdhenuCloudflareUrl': useVagdhenuCloudflareUrl,
    'useOnlineAtmadeepAudio': useOnlineAtmadeepAudio,
    'tanpuraEnabled': tanpuraEnabled,
    'sadhanaSound': sadhanaSoundSettings.toJson(),
    'granthaVaaniShowMeaning': granthaVaaniShowMeaning,
    'granthaVaaniPauseSeconds': granthaVaaniPauseSeconds,
    'heritageFilters': heritageFilters.toJson(),
    'pace': pace,
    'provider': provider,
    'model': model,
    'language': language,
    'uiLanguage': uiLanguage.code,
    'readingLanguage': readingLanguage.code,
    'dateScript': dateScript.id,
    'culturalRegion': culturalRegion.code,
    'aiAccessMode': aiAccessMode.id,
    'managedApiKey': managedApiKey,
    'autoOfferDipa': autoOfferDipa,
    'notifications': notificationSettings.toJson(),
    'notificationInbox': _pushedNotifications
        .take(100)
        .map(
          (n) => {
            'id': n.id,
            'title': n.title,
            'body': n.body,
            'at': n.timestamp.toIso8601String(),
            'payload': n.payload.encode(),
          },
        )
        .toList(),
    'notificationSalt': _notificationSalt,
    'lastNotificationsSeenEpoch': _lastNotificationsSeenEpoch,
    if (_dismissedNotificationIds.isNotEmpty)
      'dismissedNotificationIds': _dismissedNotificationIds.toList(),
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
        route.destination == Destination.verseDetail ||
        route.destination == Destination.granthaVaani) {
      return;
    }
    final next = contentSync.pendingCatalog;
    if (next != null) {
      final prevIds = catalog.scriptures.map((s) => s.id).toSet();
      final nextIds = next.scriptures.map((s) => s.id).toSet();
      final removedIds = prevIds.difference(nextIds);
      catalog = next;
      contentSync.markApplied();
      final appliedVer = contentSync.installedVersion;
      if (removedIds.isNotEmpty) {
        _verseRamCache.removeWhere(
          (_, p) => removedIds.contains(p.scriptureId),
        );
        _checkedScriptureDeltas.removeAll(removedIds);
        _recoverSelectionAfterDeletion(removedIds);
      }
      unawaited(
        databaseContent
            .reconcileWithAuthoritativeCatalog(next, releaseVersion: appliedVer)
            .catchError((Object e) {
              debugPrint('Live cache reconcile notice: $e');
            }),
      );
      _purgeLegacySqliteCorpusIfNeeded();
      if (next.isSplitCatalog) {
        unawaited(
          next
              .ensureScriptureHydrated(lastScriptureId)
              .then((hydrated) {
                if (hydrated) notifyContentUpdated();
              })
              .catchError((Object e) {
                debugPrint('Active scripture hydration notice: $e');
                return null;
              }),
        );
      }
      notifyListeners();
    }
  }

  @override
  void dispose() {
    if (_preferenceDebounce != null) _commitPreferenceWrite();
    _disposed = true;
    _privateSyncTimer?.cancel();
    _notificationSyncTimer?.cancel();
    clearAllScrollOffsets();
    syncService.reset();
    databaseContent.dispose();
    auth.removeListener(_onIdentityChanged);
    sangha.removeListener(_syncPracticeWhenReady);
    sangha.dispose();
    dipti.removeListener(_onDipaChanged);
    dipti.dispose();
    granthaVaaniPlayer.dispose();
    speechService.dispose();
    speechRecognition.dispose();
    contentSync.dispose();
    acharya.dispose();
    connectivity.removeListener(_onConnectivityChanged);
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

Future<AppController> loadApplication({Future<void>? startupReady}) async {
  final preferences = SharedPreferencesAsync();
  final releaseService = ContentReleaseService();
  final databaseContent = DatabaseContentService(prefs: preferences);

  final auth = AuthService(prefs: preferences);
  final syncService = CloudSyncService(prefs: preferences);
  String? rawPreferences;
  late final ContentCatalog catalog;

  // Overlap release bundle loading, sync init, and preference read with any
  // remaining native startup initializers (assets/covers/Firebase).
  await Future.wait([
    ?startupReady,
    releaseService.load().then((loaded) {
      catalog = loaded;
    }),
    syncService.init(),
    preferences
        .getString('atmadipa_ui_preferences_v2')
        .then((raw) {
          rawPreferences = raw;
        })
        .catchError((Object error) {
          debugPrint('Initial app preferences load notice: $error');
        }),
  ]);

  await auth.init();

  final connectivity = ConnectivityService();
  connectivity.startMonitoring();

  Json data = {};
  try {
    if (rawPreferences != null) data = jsonDecode(rawPreferences!) as Json;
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
  // Defer timezone & platform notification channel setup so it never holds splash.
  unawaited(app.initNotifications());
  if (app.keepAwake) app.setKeepAwake(true);
  return app;
}
