import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../content_catalog.dart';
import '../services/dipti_credit_service.dart';
import '../services/grantha_vaani_player.dart';
import '../ui_components.dart';
import '../widgets/access_notice.dart';
import '../widgets/atma_skeletons.dart';
import '../widgets/book_markup_view.dart';
import '../widgets/dipa_widgets.dart';
import '../widgets/scripture_approach_bar.dart';
import '../widgets/voice_engine_settings.dart';

/// Grantha Vaani (ग्रन्थ-वाणी) — Continuous scripture chant listening screen.
///
/// Displays each verse's Mūla Sanskritam and As It Is Meaning together inside a
/// single card stacked serially from top to bottom. Pressing "Start Listening"
/// magnetically locks and highlights the active verse, fades non-playing verses
/// above and below, loops the Tanpura drone continuously in the background,
/// and supports voice-only interruption via Next / Previous controls, a sleep
/// timer, and a target shloka count limit.
class GranthaVaaniScreen extends StatefulWidget {
  const GranthaVaaniScreen({super.key, required this.app, this.scriptureId});

  final AppController app;
  final String? scriptureId;

  @override
  State<GranthaVaaniScreen> createState() => _GranthaVaaniScreenState();
}

class _GranthaVaaniScreenState extends State<GranthaVaaniScreen>
    with SingleTickerProviderStateMixin {
  static const _classicalMahavakyaVerseIds = <String>{
    'aitareya_3_3',
    'brihadaranyaka_1_4_10',
    'chandogya_6_8_7',
    'mandukya_2',
  };

  static final _trailingNumberPattern = RegExp(
    r'[॥|।]+\s*[0-9०-९\-–\s]+\s*[॥|।]+$',
  );
  static final _trailingPunctuationPattern = RegExp(r'[\s॥|।]+$');

  static const int _initialReadyRadius = 4;
  static const int _maxReadyVerses = 160;
  static const int _maxViewportHydrationBatch = 8;

  final Map<int, ScrollController> _chapterScrollControllers = {};
  PageController? _chapterPageController;
  int _activeChapterPageIndex = 0;
  bool _isAnimatingChapterPage = false;
  final Map<String, GlobalKey> _itemKeys = {};
  final Map<String, double> _itemHeights = {};
  final Map<String, String> _numberedCache = {};
  List<Passage>? _cachedIndexVerses;
  Map<String, int> _cachedGlobalIndexByVerseId = const {};

  // Dynamic on-scroll progressive loading (LRU-bounded ready set + shimmer)
  final LinkedHashSet<String> _readyVerseIds = LinkedHashSet<String>();
  final Set<String> _revealedVerseCardIds = <String>{};
  final LinkedHashSet<int> _pendingHydrationIndices = LinkedHashSet<int>();
  final ValueNotifier<int> _hydrationVersion = ValueNotifier<int>(0);
  final ValueNotifier<int> _playerBottomVersion = ValueNotifier<int>(0);
  final ValueNotifier<int> _playerListStateVersion = ValueNotifier<int>(0);
  final ValueNotifier<int> _activeCardVoiceVersion = ValueNotifier<int>(0);
  bool _lastPlayerListening = false;
  Timer? _hydrationDebounceTimer;
  bool _isUserScrolling = false;
  late final AnimationController _shimmerController;

  GranthaVaaniPlayer get _player => app.granthaVaaniPlayer;
  late String _scriptureId;
  int _activeIndex = 0;
  int _lastBookChapterNum = 1;
  String _lastBookLangCode = 'en';

  bool _useDeviceTtsFallback = false;
  bool _lastTanpuraSetting = true;

  // Timer state (ValueNotifier isolates 1Hz countdown from ListView rebuilds)
  int? _timerTotalMinutes;
  final ValueNotifier<int> _timerRemainingNotifier = ValueNotifier<int>(0);
  int get _timerRemainingSeconds => _timerRemainingNotifier.value;
  set _timerRemainingSeconds(int value) =>
      _timerRemainingNotifier.value = value;
  Timer? _countdownTimer;

  bool get _isListening => _player.isListening;
  int? get _targetShlokaCount => _player.targetShlokaCount;
  int get _chantedShlokaCount => _player.chantedCount;

  AppController get app => widget.app;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    );
    _scriptureId = widget.scriptureId ?? app.lastScriptureId;
    _lastTanpuraSetting = app.tanpuraEnabled;
    _lastBookChapterNum = _activeBookChapterNumber;
    _lastBookLangCode = app.readingLanguage.code;
    _syncInitialActiveIndex();
    if (!_player.hasActiveSession) {
      _player.configureVerses(
        _verses,
        _activeIndex,
        scriptureId: _scriptureId,
      );
    }
    _markRangeReadyImmediately(
      _activeIndex - _initialReadyRadius,
      _activeIndex + _initialReadyRadius,
    );
    if (_verses.isEmpty) {
      unawaited(
        app.ensureScriptureLoaded(_scriptureId).then((_) {
          if (!mounted) return;
          final hydratedVerses = _verses;
          if (!_player.hasActiveSession && hydratedVerses.isNotEmpty) {
            _syncInitialActiveIndex();
            _player.configureVerses(
              hydratedVerses,
              _activeIndex,
              scriptureId: _scriptureId,
            );
            _markRangeReadyImmediately(
              _activeIndex - _initialReadyRadius,
              _activeIndex + _initialReadyRadius,
            );
          }
          setState(() {});
        }),
      );
    }
    _player.onAutoAdvanceToIndex = _onPlayerAutoAdvance;
    _player.onSessionCompleted = (message) {
      _countdownTimer?.cancel();
      _countdownTimer = null;
      if (!app.keepAwake) {
        unawaited(WakelockPlus.disable().catchError((_) {}));
      }
      if (mounted) {
        setState(() {});
        showMessage(
          context,
          message,
          translate: false,
          icon: Icons.check_circle_outline_rounded,
        );
      }
    };
    _player.onError = (error) {
      _countdownTimer?.cancel();
      _countdownTimer = null;
      if (!app.keepAwake) {
        unawaited(WakelockPlus.disable().catchError((_) {}));
      }
      if (mounted) {
        setState(() {});
        showMessage(context, error, icon: Icons.volume_off_rounded);
      }
    };
    _player.onInsufficientDipa = (verse) {
      _countdownTimer?.cancel();
      _countdownTimer = null;
      if (!app.keepAwake) {
        unawaited(WakelockPlus.disable().catchError((_) {}));
      }
      if (mounted) {
        setState(() {});
        unawaited(
          showInsufficientDipaDialog(
            context: context,
            app: app,
            action: DiptiAction.shlokaRecitation,
            title: 'Dipas Finished',
            message:
                'Next verse is ready, but ${DiptiAction.shlokaRecitation.cost} Dipas are needed to continue listening.',
            onContinueWithDeviceTts: () {
              unawaited(_resumeWithDeviceTts());
            },
          ),
        );
      }
    };
    app.addListener(_onAppSettingsChanged);
    _lastPlayerListening = _player.isListening;
    _player.addListener(_onPlayerChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _hydrateActiveAndAdjacent();
      if (!_hasSavedActiveChapterScrollOffset) {
        _scrollToIndex(_activeIndex, animated: true);
      }
    });
  }

  void _onPlayerAutoAdvance(int nextIndex) {
    if (!mounted) return;
    final verses = _verses;
    if (nextIndex < 0 || nextIndex >= verses.length) return;
    final nextVerse = verses[nextIndex];
    final chapters = _chapters;
    final nextChapterPage = chapters.indexWhere(
      (c) => c.number == nextVerse.chapter,
    );
    final chapterChanged =
        nextChapterPage >= 0 && nextChapterPage != _activeChapterPageIndex;

    _markRangeReadyImmediately(
      nextIndex - _initialReadyRadius,
      nextIndex + _initialReadyRadius,
    );
    setState(() {
      _activeIndex = nextIndex;
      if (nextChapterPage >= 0) {
        _activeChapterPageIndex = nextChapterPage;
      }
    });
    _recordActivePosition(nextVerse);
    _hydrateActiveAndAdjacent();
    if (chapterChanged) {
      unawaited(
        _animateToChapterPage(nextChapterPage).then((_) {
          if (mounted) _scrollToIndex(nextIndex, animated: false);
        }),
      );
    } else {
      _scrollToIndex(nextIndex);
    }
  }

  Future<void> _animateToChapterPage(int targetPage) async {
    final controller = _chapterPageController;
    if (controller == null || !controller.hasClients) return;
    if (controller.page?.round() == targetPage) return;
    _isAnimatingChapterPage = true;
    try {
      await controller.animateToPage(
        targetPage,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeInOutCubic,
      );
    } catch (_) {
      // Ignore if disposed mid-animation
    } finally {
      _isAnimatingChapterPage = false;
    }
  }

  void _jumpToChapterPage(int targetPage) {
    final chapters = _chapters;
    if (targetPage < 0 || targetPage >= chapters.length) return;
    _onChapterPageChanged(targetPage);
    unawaited(_animateToChapterPage(targetPage));
  }

  void _onChapterPageChanged(int newPageIndex) {
    if (!mounted || _isAnimatingChapterPage) return;
    final chapters = _chapters;
    if (newPageIndex < 0 || newPageIndex >= chapters.length) return;
    if (newPageIndex == _activeChapterPageIndex) return;

    HapticFeedback.selectionClick();
    final targetChapter = chapters[newPageIndex];
    final scripture = _scripture;
    final isBookOnly = _isBookOnlyChapter(targetChapter, scripture);

    if (isBookOnly || targetChapter.verses.isEmpty) {
      if (_isListening) {
        unawaited(_stopListening(fadeOut: true));
      }
      setState(() {
        _activeChapterPageIndex = newPageIndex;
      });
      app.lastScriptureId = _scriptureId;
      app.positions[_scriptureId] = '${targetChapter.number}';
      app.positionTimestamps[_scriptureId] =
          DateTime.now().millisecondsSinceEpoch;
      return;
    }

    final firstVerse = targetChapter.verses.first;
    final globalIdx = _verses.indexWhere((v) => v.id == firstVerse.id);
    if (globalIdx < 0) {
      setState(() {
        _activeChapterPageIndex = newPageIndex;
      });
      return;
    }

    _markRangeReadyImmediately(
      globalIdx - _initialReadyRadius,
      globalIdx + _initialReadyRadius,
    );
    setState(() {
      _activeChapterPageIndex = newPageIndex;
      _activeIndex = globalIdx;
    });
    _recordActivePosition(firstVerse);
    _hydrateActiveAndAdjacent();
    if (_isListening) {
      unawaited(_player.jumpToIndex(globalIdx));
    } else {
      _player.setActiveIndexIdle(globalIdx);
    }
  }

  ScrollController _scrollControllerForChapter(int chapterNumber) =>
      _chapterScrollControllers.putIfAbsent(chapterNumber, () {
        final offsetKey = _chapterScrollOffsetKey(chapterNumber);
        final controller = ScrollController(
          initialScrollOffset: app.getScrollOffset(offsetKey),
        );
        controller.addListener(() {
          if (controller.hasClients) {
            app.saveScrollOffset(offsetKey, controller.offset);
          }
        });
        return controller;
      });

  String _chapterScrollOffsetKey(int chapterNumber) =>
      'grantha-vaani:$_scriptureId:chapter:$chapterNumber';

  bool get _hasSavedActiveChapterScrollOffset {
    final chapterNumber = _activeVerse?.chapter ?? _activeBookChapterNumber;
    return app.pageScrollOffsets.containsKey(
      _chapterScrollOffsetKey(chapterNumber),
    );
  }

  void _disposeChapterScrollControllers() {
    for (final entry in _chapterScrollControllers.entries) {
      final controller = entry.value;
      if (controller.hasClients) {
        app.saveScrollOffset(
          _chapterScrollOffsetKey(entry.key),
          controller.offset,
        );
      }
      controller.dispose();
    }
    _chapterScrollControllers.clear();
  }

  @override
  void didUpdateWidget(covariant GranthaVaaniScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextScripture = widget.scriptureId ?? app.lastScriptureId;
    final nextBookChapter = _activeBookChapterNumber;
    final chapterChanged =
        _isBookShlokaMode && nextBookChapter != _lastBookChapterNum;
    if (nextScripture != _scriptureId || chapterChanged) {
      unawaited(_stopListening(fadeOut: false));
      _disposeChapterScrollControllers();
      _scriptureId = nextScripture;
      _lastBookChapterNum = nextBookChapter;
      _lastBookLangCode = app.readingLanguage.code;
      _itemKeys.clear();
      _itemHeights.clear();
      _numberedCache.clear();
      _readyVerseIds.clear();
      _revealedVerseCardIds.clear();
      _pendingHydrationIndices.clear();
      _hydrationDebounceTimer?.cancel();
      _syncInitialActiveIndex();
      _chapterPageController?.dispose();
      _chapterPageController = PageController(
        initialPage: _activeChapterPageIndex,
      );
      _markRangeReadyImmediately(
        _activeIndex - _initialReadyRadius,
        _activeIndex + _initialReadyRadius,
      );
      _player.configureVerses(_verses, _activeIndex);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _hydrateActiveAndAdjacent();
        if (!_hasSavedActiveChapterScrollOffset) {
          _scrollToIndex(_activeIndex, animated: false);
        }
      });
    }
  }

  void _syncInitialActiveIndex() {
    final verses = _verses;
    final chapters = _chapters;
    if (verses.isEmpty) {
      _activeIndex = 0;
      final savedChNum = int.tryParse(app.positions[_scriptureId] ?? '');
      final chIdx = savedChNum != null
          ? chapters.indexWhere((c) => c.number == savedChNum)
          : 0;
      _activeChapterPageIndex = chIdx >= 0 ? chIdx : 0;
      _chapterPageController ??= PageController(
        initialPage: _activeChapterPageIndex,
      );
      return;
    }
    if (_isBookShlokaMode) {
      if ((_player.hasActiveSession || app.isGranthaVaaniSessionActive) &&
          _player.scriptureId == _scriptureId) {
        _activeIndex = _player.activeIndex.clamp(0, verses.length - 1);
      } else {
        _activeIndex = 0;
      }
      _activeChapterPageIndex = 0;
      _chapterPageController ??= PageController(initialPage: 0);
      return;
    }
    if ((_player.hasActiveSession || app.isGranthaVaaniSessionActive) &&
        _player.scriptureId == _scriptureId) {
      _activeIndex = _player.activeIndex.clamp(0, verses.length - 1);
    } else {
      final rememberedId = app.current.scriptureId == _scriptureId
          ? app.currentId
          : (app.positions[_scriptureId] ?? verses.first.id);
      final idx = verses.indexWhere((v) => v.id == rememberedId);
      _activeIndex = idx >= 0 ? idx : 0;
    }
    final activeChNum = verses[_activeIndex].chapter;
    final chIdx = chapters.indexWhere((c) => c.number == activeChNum);
    _activeChapterPageIndex = chIdx >= 0 ? chIdx : 0;
    _chapterPageController ??= PageController(
      initialPage: _activeChapterPageIndex,
    );
  }

  void _onAppSettingsChanged() {
    if (!mounted) return;
    if (_isListening && _lastTanpuraSetting != app.tanpuraEnabled) {
      _lastTanpuraSetting = app.tanpuraEnabled;
      unawaited(_player.syncTanpuraEnabled(app.tanpuraEnabled));
    } else {
      _lastTanpuraSetting = app.tanpuraEnabled;
    }
    if (_isBookShlokaMode &&
        !_isListening &&
        (_lastBookChapterNum != _activeBookChapterNumber ||
            _lastBookLangCode != app.readingLanguage.code)) {
      _lastBookChapterNum = _activeBookChapterNumber;
      _lastBookLangCode = app.readingLanguage.code;
      _readyVerseIds.clear();
      _syncInitialActiveIndex();
      _markRangeReadyImmediately(
        _activeIndex - _initialReadyRadius,
        _activeIndex + _initialReadyRadius,
      );
      _player.configureVerses(_verses, _activeIndex);
    }
  }

  void _onPlayerChanged() {
    if (!mounted) return;
    _playerBottomVersion.value++;
    _activeCardVoiceVersion.value++;
    final listeningNow = _player.isListening;
    if (listeningNow != _lastPlayerListening) {
      _lastPlayerListening = listeningNow;
      _playerListStateVersion.value++;
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _hydrationDebounceTimer?.cancel();
    _shimmerController.dispose();
    _hydrationVersion.dispose();
    _playerBottomVersion.dispose();
    _playerListStateVersion.dispose();
    _activeCardVoiceVersion.dispose();
    _timerRemainingNotifier.dispose();
    app.removeListener(_onAppSettingsChanged);
    _player.removeListener(_onPlayerChanged);
    // Detach UI callbacks only — keep Grantha Vaani chanting alive in background
    // so the floating chant head can control it while browsing other screens.
    _player.onAutoAdvanceToIndex = null;
    _player.onSessionCompleted = null;
    _player.onError = null;
    _player.onInsufficientDipa = null;
    if (!app.keepAwake) {
      unawaited(WakelockPlus.disable().catchError((_) {}));
    }
    _chapterPageController?.dispose();
    _disposeChapterScrollControllers();
    super.dispose();
  }

  bool get _isBookShlokaMode => _scripture.isDirectReading;

  int get _activeBookChapterNumber {
    if (app.activeDirectScriptureId == _scriptureId) {
      return app.activeDirectChapterNumber;
    }
    final saved = int.tryParse(app.positions[_scriptureId] ?? '');
    if (saved != null) return saved;
    return app.catalog.chaptersFor(_scriptureId).firstOrNull?.number ?? 1;
  }

  List<Passage> get _verses {
    if (_isBookShlokaMode) {
      return app.catalog.chapterShlokasFor(
        _scriptureId,
        _activeBookChapterNumber,
        languageCode: app.readingLanguage.code,
      );
    }
    return app.catalog.versesFor(_scriptureId);
  }

  List<ChapterInfo> get _chapters {
    final all = app.catalog.chaptersFor(_scriptureId);
    if (_isBookShlokaMode && all.isNotEmpty) {
      final activeNum = _activeBookChapterNumber;
      final matched = all.where((c) => c.number == activeNum).toList();
      if (matched.isNotEmpty) return matched;
    }
    return all;
  }

  Scripture get _scripture => app.catalog.scripture(_scriptureId);

  int get _totalMainChapters =>
      app.catalog.chaptersFor(_scriptureId).where((c) => c.isChapter).length;

  void _returnToBookChapter() {
    app.openBookChapter(
      _scriptureId,
      chapterNumber: _activeBookChapterNumber,
    );
  }

  bool _isBookOnlyChapter(ChapterInfo chapter, Scripture scripture) {
    if (_isBookShlokaMode && _verses.isNotEmpty) return false;
    if (chapter.isBookChapterFor(scripture)) return true;
    if (chapter.verses.isEmpty && !chapter.isRitualChapterFor(scripture)) {
      return chapter.hasBodyText ||
          app.catalog
              .readingBlocksForChapter(scripture.id, chapter.number)
              .isNotEmpty;
    }
    return false;
  }

  Passage? get _activeVerse {
    final verses = _verses;
    if (verses.isEmpty) return null;
    final safeIdx = _activeIndex.clamp(0, verses.length - 1);
    return verses[safeIdx];
  }

  GlobalKey _keyForVerse(String verseId) =>
      _itemKeys.putIfAbsent(verseId, () => GlobalKey());

  bool _touchReadyVerse(String verseId) {
    final isNew = !_readyVerseIds.remove(verseId);
    _readyVerseIds.add(verseId);
    return isNew;
  }

  void _pruneReadyCache() {
    if (_readyVerseIds.length <= _maxReadyVerses) return;
    final verses = _verses;
    final protectedIds = <String>{};
    if (verses.isNotEmpty) {
      final start = (_activeIndex - 3).clamp(0, verses.length - 1);
      final end = (_activeIndex + 3).clamp(0, verses.length - 1);
      for (var i = start; i <= end; i++) {
        protectedIds.add(verses[i].id);
      }
    }
    final toRemove = <String>[];
    var excess = _readyVerseIds.length - _maxReadyVerses;
    for (final id in _readyVerseIds) {
      if (excess <= 0) break;
      if (!protectedIds.contains(id)) {
        toRemove.add(id);
        excess--;
      }
    }
    for (final id in toRemove) {
      _readyVerseIds.remove(id);
    }
  }

  /// Immediately marks a range of verses ready and triggers DB hydration for
  /// any unhydrated localized meanings (used on init, auto-advance, and jump).
  void _markRangeReadyImmediately(int start, int end) {
    final verses = _verses;
    if (verses.isEmpty) return;
    final safeStart = start.clamp(0, verses.length - 1);
    final safeEnd = end.clamp(0, verses.length - 1);
    final langCode = app.readingLanguage.code;
    for (var i = safeStart; i <= safeEnd; i++) {
      final verseId = verses[i].id;
      _touchReadyVerse(verseId);
      if (!_isBookShlokaMode &&
          !app.isVerseMeaningHydrated(verseId, langCode) &&
          !app.hasAttemptedVerseFetch(verseId, langCode)) {
        unawaited(
          app.fetchVerseForLanguage(
            verseId,
            langCode,
            notify: false,
            requireCommentary: false,
          ),
        );
      }
    }
    _pruneReadyCache();
  }

  /// Queues an unloaded verse card in the current viewport for true
  /// debounced hydration once scrolling pauses.
  void _enqueueVerseHydration(int index) {
    _pendingHydrationIndices.remove(index);
    _pendingHydrationIndices.add(index);
    while (_pendingHydrationIndices.length > _maxViewportHydrationBatch) {
      _pendingHydrationIndices.remove(_pendingHydrationIndices.first);
    }
    if (!_isUserScrolling && !_shimmerController.isAnimating) {
      _shimmerController.repeat();
    }
    _scheduleHydrationDebounce();
  }

  void _scheduleHydrationDebounce() {
    _hydrationDebounceTimer?.cancel();
    final delay = _isUserScrolling
        ? const Duration(milliseconds: 180)
        : const Duration(milliseconds: 36);
    _hydrationDebounceTimer = Timer(delay, () {
      if (!mounted) return;
      if (_isUserScrolling) {
        _scheduleHydrationDebounce();
        return;
      }
      _flushPendingHydration();
    });
  }

  void _flushPendingHydration() {
    _hydrationDebounceTimer?.cancel();
    _hydrationDebounceTimer = null;
    if (!mounted || _pendingHydrationIndices.isEmpty) {
      if (_shimmerController.isAnimating) _shimmerController.stop();
      return;
    }
    if (_isUserScrolling) {
      _scheduleHydrationDebounce();
      return;
    }

    final verses = _verses;
    if (verses.isEmpty) {
      _pendingHydrationIndices.clear();
      if (_shimmerController.isAnimating) _shimmerController.stop();
      return;
    }

    final batch = _pendingHydrationIndices.toList()..sort();
    _pendingHydrationIndices.clear();

    // Expand by ±1 immediate neighbor around visible viewport batch only.
    final expanded = <int>{};
    for (final idx in batch) {
      for (var d = -1; d <= 1; d++) {
        final target = idx + d;
        if (target >= 0 && target < verses.length) {
          expanded.add(target);
        }
      }
    }

    final langCode = app.readingLanguage.code;
    final needFetch = <Passage>[];
    var changed = false;
    for (final idx in expanded) {
      final verse = verses[idx];
      final readyInRam =
          _isBookShlokaMode ||
          app.isVerseMeaningHydrated(verse.id, langCode) ||
          app.hasAttemptedVerseFetch(verse.id, langCode);
      if (readyInRam) {
        if (_touchReadyVerse(verse.id)) {
          changed = true;
        }
      } else {
        needFetch.add(verse);
      }
    }
    _pruneReadyCache();

    if (needFetch.isEmpty &&
        _pendingHydrationIndices.isEmpty &&
        _shimmerController.isAnimating) {
      _shimmerController.stop();
    }
    if (changed) {
      _hydrationVersion.value++;
    }

    if (needFetch.isNotEmpty) {
      unawaited(
        Future.wait([
          for (final verse in needFetch)
            app.fetchVerseForLanguage(
              verse.id,
              langCode,
              notify: false,
              requireCommentary: false,
            ),
        ]).then((_) {
          if (!mounted) return;
          var fetchedChanged = false;
          for (final verse in needFetch) {
            if (_touchReadyVerse(verse.id)) {
              fetchedChanged = true;
            }
          }
          _pruneReadyCache();
          if (_pendingHydrationIndices.isEmpty &&
              _shimmerController.isAnimating) {
            _shimmerController.stop();
          }
          if (fetchedChanged && !_isUserScrolling) {
            _hydrationVersion.value++;
          }
        }),
      );
    }
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification is ScrollStartNotification) {
      _isUserScrolling = true;
      _hydrationDebounceTimer?.cancel();
      if (_shimmerController.isAnimating) {
        _shimmerController.stop();
      }
    } else if (notification is ScrollUpdateNotification) {
      _isUserScrolling = true;
      if (_pendingHydrationIndices.isNotEmpty) {
        _scheduleHydrationDebounce();
      }
    } else if (notification is ScrollEndNotification) {
      _isUserScrolling = false;
      _hydrationDebounceTimer?.cancel();
      if (_pendingHydrationIndices.isNotEmpty) {
        _flushPendingHydration();
      }
    }
    return false;
  }

  void _hydrateActiveAndAdjacent() {
    if (_isBookShlokaMode) return;
    final verse = _activeVerse;
    if (verse == null) return;
    app.fetchVerseForLanguage(verse.id, app.readingLanguage.code);
    app.preloadAdjacentVerses(verse.id);
  }

  void _recordActivePosition(Passage verse) {
    app.lastScriptureId = verse.scriptureId;
    app.positionTimestamps[verse.scriptureId] =
        DateTime.now().millisecondsSinceEpoch;
    if (_isBookShlokaMode || verse.id.startsWith('book_shloka:')) {
      app.positions[verse.scriptureId] = '${verse.chapter}';
      return;
    }
    app.currentId = verse.id;
    app.positions[verse.scriptureId] = verse.id;
  }

  void _scrollToIndex(
    int index, {
    bool animated = true,
    int retryCount = 0,
  }) {
    if (!mounted) return;
    final verses = _verses;
    if (verses.isEmpty || index < 0 || index >= verses.length) return;
    final targetVerse = verses[index];

    // Wait for the current frame's setState layout so card scale/font changes
    // are reflected in the RenderBox before centering.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _itemKeys[targetVerse.id]?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.44,
          duration: animated
              ? const Duration(milliseconds: 420)
              : Duration.zero,
          curve: Curves.easeOutCubic,
        );
        return;
      }

      final chapterController = _chapterScrollControllers[targetVerse.chapter];
      if (chapterController == null || !chapterController.hasClients) {
        if (retryCount < 5) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _scrollToIndex(
              index,
              animated: animated,
              retryCount: retryCount + 1,
            );
          });
        }
        return;
      }
      final chapterVerses = verses
          .where((v) => v.chapter == targetVerse.chapter)
          .toList(growable: false);
      final localIdx = chapterVerses.indexWhere((v) => v.id == targetVerse.id);
      if (localIdx < 0) return;

      final viewportHeight = chapterController.position.viewportDimension;
      final topPadding = MediaQuery.sizeOf(context).height * 0.28;
      var itemTop = topPadding;
      for (var i = 0; i < localIdx; i++) {
        itemTop += (_itemHeights[chapterVerses[i].id] ?? 240.0) + 14.0;
      }
      final itemHeight = _itemHeights[targetVerse.id] ?? 240.0;
      final targetOffset = itemTop + (itemHeight / 2) - (viewportHeight * 0.44);
      final maxScroll = chapterController.position.maxScrollExtent;
      final clamped = targetOffset.clamp(0.0, maxScroll);
      chapterController.jumpTo(clamped);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final postCtx = _itemKeys[targetVerse.id]?.currentContext;
        if (postCtx != null) {
          Scrollable.ensureVisible(
            postCtx,
            alignment: 0.44,
            duration: animated
                ? const Duration(milliseconds: 320)
                : Duration.zero,
            curve: Curves.easeOutCubic,
          );
        } else if (retryCount < 4) {
          _scrollToIndex(
            index,
            animated: animated,
            retryCount: retryCount + 1,
          );
        }
      });
    });
  }

  Future<void> _startListening() async {
    final verses = _verses;
    if (verses.isEmpty) return;
    _useDeviceTtsFallback = false;

    if (app.requiresDipaForGranthaVaani) {
      final engineLabel = app.isVagdhenuSelected
          ? 'Vagdhenu TTS'
          : 'AI Powered TTS';
      final cost = DiptiAction.shlokaRecitation.cost;
      final ok = await confirmDipaOffering(
        context: context,
        app: app,
        action: DiptiAction.shlokaRecitation,
        alwaysConfirm: true,
        customTitle: 'Grantha Vaani · $cost Dipas / Verse',
        customNote:
            'Each verse played with $engineLabel uses $cost Dipas. Dipas are only deducted when a verse starts playing.',
        confirmLabel: 'Continue Listening',
        onContinueWithDeviceTts: () {
          _useDeviceTtsFallback = true;
        },
      );
      if (!mounted) return;
      if (!ok && !_useDeviceTtsFallback) return;
    }

    setState(() {
      if (_timerTotalMinutes != null && _timerRemainingSeconds <= 0) {
        _timerRemainingSeconds = _timerTotalMinutes! * 60;
      }
    });

    if (_timerTotalMinutes != null) {
      _startCountdownTimer();
    }

    unawaited(WakelockPlus.enable().catchError((_) {}));
    _recordActivePosition(verses[_activeIndex]);
    _hydrateActiveAndAdjacent();
    _scrollToIndex(_activeIndex);

    await _player.startSession(
      verses: verses,
      startIndex: _activeIndex,
      forceDeviceTts: _useDeviceTtsFallback,
    );
  }

  Future<void> _resumeWithDeviceTts() async {
    final verses = _verses;
    if (verses.isEmpty || !mounted) return;
    _useDeviceTtsFallback = true;
    setState(() {
      if (_timerTotalMinutes != null && _timerRemainingSeconds <= 0) {
        _timerRemainingSeconds = _timerTotalMinutes! * 60;
      }
    });
    if (_timerTotalMinutes != null) {
      _startCountdownTimer();
    }
    unawaited(WakelockPlus.enable().catchError((_) {}));
    _recordActivePosition(verses[_activeIndex]);
    _hydrateActiveAndAdjacent();
    _scrollToIndex(_activeIndex);
    await _player.startSession(
      verses: verses,
      startIndex: _activeIndex,
      forceDeviceTts: true,
    );
  }

  Future<void> _stopListening({bool fadeOut = true}) async {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    await _player.stopSession(fadeOutTanpura: fadeOut);
    if (!app.keepAwake) {
      unawaited(WakelockPlus.disable().catchError((_) {}));
    }
    if (mounted) setState(() {});
  }

  void _startCountdownTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || !_isListening) {
        timer.cancel();
        return;
      }
      if (_timerRemainingSeconds <= 1) {
        timer.cancel();
        _countdownTimer = null;
        _timerRemainingSeconds = 0;
        // Wait for the currently playing verse to finish naturally before stopping.
        _player.requestStopAfterCurrentVerse();
        return;
      }
      _timerRemainingSeconds--;
    });
  }

  Future<void> _selectVerseIndex(
    int targetIndex, {
    bool interruptIfListening = true,
  }) async {
    final verses = _verses;
    if (verses.isEmpty) return;
    final clamped = targetIndex.clamp(0, verses.length - 1);
    if (clamped == _activeIndex && !_isListening) {
      _scrollToIndex(clamped);
      return;
    }
    HapticFeedback.lightImpact();
    final targetVerse = verses[clamped];
    final chapters = _chapters;
    final targetPage = chapters.indexWhere(
      (c) => c.number == targetVerse.chapter,
    );
    final chapterChanged =
        targetPage >= 0 && targetPage != _activeChapterPageIndex;

    _markRangeReadyImmediately(
      clamped - _initialReadyRadius,
      clamped + _initialReadyRadius,
    );
    setState(() {
      _activeIndex = clamped;
      if (targetPage >= 0) {
        _activeChapterPageIndex = targetPage;
      }
    });
    _recordActivePosition(targetVerse);
    _hydrateActiveAndAdjacent();
    if (chapterChanged) {
      unawaited(
        _animateToChapterPage(targetPage).then((_) {
          if (mounted) _scrollToIndex(clamped, animated: false);
        }),
      );
    } else {
      _scrollToIndex(clamped);
    }

    if (_isListening && interruptIfListening) {
      // Interrupt ONLY the voice — background Tanpura keeps looping seamlessly!
      await _player.jumpToIndex(clamped);
    } else {
      _player.setActiveIndexIdle(clamped);
    }
  }

  String _formatCountdown(int totalSeconds) {
    final mins = totalSeconds ~/ 60;
    final secs = totalSeconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  String _numbered(Passage verse) {
    return _numberedCache.putIfAbsent(verse.id, () {
      if (_trailingNumberPattern.hasMatch(verse.original.trim())) {
        return verse.original;
      }
      final n = verse.number
          .toString()
          .split('')
          .map((d) => '०१२३४५६७८९'[int.parse(d)])
          .join();
      return '${verse.original.trim().replaceAll(_trailingPunctuationPattern, '')} ॥ $n ॥';
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final verses = _verses;
        final scripture = _scripture;
        final chapters = _chapters;
        final mainChapterCount = _totalMainChapters;
        final safePageIdx = chapters.isEmpty
            ? 0
            : _activeChapterPageIndex.clamp(0, chapters.length - 1);
        final activeChapter = chapters.isEmpty ? null : chapters[safePageIdx];
        final isActiveBookPage =
            activeChapter != null &&
            _isBookOnlyChapter(activeChapter, scripture);
        final activeVerse = isActiveBookPage ? null : _activeVerse;
        final toolbarHeight =
            (MediaQuery.textScalerOf(context).scale(28) * 1.3 + 16).clamp(
              62.0,
              92.0,
            );

        // Cache verseId -> global index in _verses across rebuilds
        if (!identical(_cachedIndexVerses, verses) ||
            _cachedGlobalIndexByVerseId.length != verses.length) {
          _cachedIndexVerses = verses;
          _cachedGlobalIndexByVerseId = <String, int>{
            for (var i = 0; i < verses.length; i++) verses[i].id: i,
          };
        }
        final globalIndexByVerseId = _cachedGlobalIndexByVerseId;

        return Scaffold(
          extendBody: true,
          appBar: _buildAppBar(context, toolbarHeight),
          bottomNavigationBar: RepaintBoundary(
            child: SafeArea(
              minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: ValueListenableBuilder<int>(
                valueListenable: _playerBottomVersion,
                builder: (context, _, _) => _buildBottomControls(
                  context,
                  verses: verses,
                  activeVerse: activeVerse,
                  activeChapter: activeChapter,
                  isBookPage: isActiveBookPage,
                  chapterCount: chapters.length,
                  activeChapterPageIndex: safePageIdx,
                ),
              ),
            ),
          ),
          body: (verses.isEmpty && chapters.isEmpty)
              ? (app.isScriptureLoading(_scriptureId)
                    ? const SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(16, 28, 16, 24),
                        child: AtmaListSkeleton(itemCount: 4),
                      )
                    : const Center(
                        child: EmptyState(
                          icon: Icons.headphones_rounded,
                          title: 'No verses loaded yet',
                          message:
                              'Please choose another scripture or try again.',
                        ),
                      ))
              : Column(
                  children: [
                    _buildScriptureHeaderBar(
                      context,
                      scripture: scripture,
                      activeChapter: activeChapter,
                      activeVerse: activeVerse,
                      isBookPage: isActiveBookPage,
                      chapterCount: chapters.length,
                      activeChapterPageIndex: safePageIdx,
                    ),
                    Expanded(
                      child: PageView.builder(
                        key: ValueKey('grantha_vaani_pager_$_scriptureId'),
                        controller: _chapterPageController,
                        itemCount: chapters.isNotEmpty ? chapters.length : 1,
                        onPageChanged: _onChapterPageChanged,
                        itemBuilder: (context, pageIndex) {
                          if (chapters.isEmpty) {
                            return _buildVerseChapterPage(
                              context,
                              chapterNumber: 1,
                              chapterVerses: verses,
                              globalIndexByVerseId: globalIndexByVerseId,
                              chapterCount: 1,
                            );
                          }
                          final chapter = chapters[pageIndex];
                          if (_isBookOnlyChapter(chapter, scripture)) {
                            return _buildMinimalBookChapterPage(
                              context,
                              scripture: scripture,
                              chapter: chapter,
                            );
                          }
                          return _buildVerseChapterPage(
                            context,
                            chapter: chapter,
                            chapterNumber: chapter.number,
                            chapterVerses: _isBookShlokaMode
                                ? verses
                                : chapter.verses,
                            globalIndexByVerseId: globalIndexByVerseId,
                            chapterCount: chapters.length,
                            mainChapterCount: mainChapterCount,
                          );
                        },
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildVerseChapterPage(
    BuildContext context, {
    ChapterInfo? chapter,
    required int chapterNumber,
    required List<Passage> chapterVerses,
    required Map<String, int> globalIndexByVerseId,
    required int chapterCount,
    int? mainChapterCount,
  }) {
    if (chapterVerses.isEmpty) {
      if (app.isScriptureLoading(_scriptureId)) {
        return const SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 28, 16, 24),
          child: AtmaListSkeleton(itemCount: 4),
        );
      }
      return const Center(
        child: EmptyState(
          icon: Icons.headphones_rounded,
          title: 'No verses in this chapter',
          message: 'Swipe left or right to browse other chapters.',
        ),
      );
    }

    final chapterScrollCtrl = _scrollControllerForChapter(chapterNumber);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780),
        child: NotificationListener<ScrollNotification>(
          onNotification: _handleScrollNotification,
          child: AnimatedBuilder(
            animation: Listenable.merge([
              _hydrationVersion,
              _playerListStateVersion,
            ]),
            builder: (context, _) {
              return ListView.builder(
                key: ValueKey(
                  'grantha_vaani_list_${_scriptureId}_ch$chapterNumber',
                ),
                controller: chapterScrollCtrl,
                physics: AtmaScrollPhysics.elastic,
                addAutomaticKeepAlives: false,
                addRepaintBoundaries: true,
                scrollCacheExtent: const ScrollCacheExtent.pixels(350),
                padding: EdgeInsets.fromLTRB(
                  16,
                  MediaQuery.sizeOf(context).height * 0.24,
                  16,
                  MediaQuery.sizeOf(context).height * 0.40,
                ),
                itemCount: chapterVerses.length,
                itemBuilder: (context, localIdx) {
                  final verse = chapterVerses[localIdx];
                  final globalIdx = globalIndexByVerseId[verse.id] ?? localIdx;
                  final isSelected = globalIdx == _activeIndex;
                  final isReady =
                      isSelected || _readyVerseIds.contains(verse.id);

                  if (!isReady) {
                    _enqueueVerseHydration(globalIdx);
                    return Padding(
                      key: ValueKey('grantha_vaani_skeleton_${verse.id}'),
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _GranthaVaaniSkeletonCard(
                        shimmer: _shimmerController,
                        showMeaning: app.granthaVaaniShowMeaning,
                        isListening: _isListening,
                      ),
                    );
                  }

                  final animateReveal = _revealedVerseCardIds.add(
                    '${verse.id}:${app.readingLanguage.code}',
                  );
                  Widget buildVerseCard({
                    required bool isChantProcessing,
                    required bool isChantPlaying,
                  }) {
                    return _GranthaVaaniVerseBox(
                      animateTransitions: !_isUserScrolling,
                      verse: verse,
                      chapter: chapter,
                      chapterCount: chapterCount,
                      mainChapterCount: mainChapterCount ?? chapterCount,
                      isActive: isSelected,
                      isListening: _isListening,
                      isProcessing: isChantProcessing,
                      isPlaying: isChantPlaying,
                      showMeaning: app.granthaVaaniShowMeaning,
                      readingLanguage: app.readingLanguage,
                      uiLanguage: app.uiLanguage,
                      sanskritFont: app.sanskritFont,
                      fontScale: app.fontScale,
                      numberedText: _numbered(verse),
                      isMahavakya: _classicalMahavakyaVerseIds.contains(
                        verse.id,
                      ),
                      isBookShloka: _isBookShlokaMode,
                      isSaved: app.savedIds.contains(verse.id),
                      onTap: () => _selectVerseIndex(globalIdx),
                      onOpenInReader: () {
                        if (_isBookShlokaMode) {
                          _returnToBookChapter();
                          return;
                        }
                        app.openPassage(verse.id);
                      },
                      onToggleSave: () {
                        if (app.isGuest) {
                          showFeatureUnavailableSheet(
                            context: context,
                            app: app,
                            feature: RestrictedFeature.saved,
                          );
                          return;
                        }
                        app.toggleSaved(verse.id);
                      },
                    );
                  }

                  return _MeasuredVerseItem(
                    key: _keyForVerse(verse.id),
                    measurementToken: Object.hash(
                      verse.id,
                      isSelected,
                      app.granthaVaaniShowMeaning,
                      app.fontScale,
                      app.readingLanguage.code,
                      _isListening,
                    ),
                    onHeightMeasured: (height) {
                      _itemHeights[verse.id] = height;
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: RepaintBoundary(
                        child: AtmaSmoothReveal(
                          animate: animateReveal,
                          child: isSelected
                              ? ValueListenableBuilder<int>(
                                  valueListenable: _activeCardVoiceVersion,
                                  builder: (context, _, _) => buildVerseCard(
                                    isChantProcessing:
                                        _isListening &&
                                        _player.isProcessingVoice &&
                                        _player.activeVerseId == verse.id,
                                    isChantPlaying:
                                        _isListening &&
                                        _player.isSpeakingVoice &&
                                        _player.activeVerseId == verse.id,
                                  ),
                                )
                              : buildVerseCard(
                                  isChantProcessing: false,
                                  isChantPlaying: false,
                                ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildMinimalBookChapterPage(
    BuildContext context, {
    required Scripture scripture,
    required ChapterInfo chapter,
  }) {
    final preferred = app.readingLanguage.code;
    final langCode = scripture.availableLanguages.contains(preferred)
        ? preferred
        : (scripture.availableLanguages.contains(scripture.primaryLanguage)
              ? scripture.primaryLanguage
              : (scripture.availableLanguages.firstOrNull ?? preferred));
    final readingLang = AppLanguage.values.firstWhere(
      (l) => l.code == langCode,
      orElse: () => app.readingLanguage,
    );
    final rawBody = chapter.bodyFor(langCode);
    final blocks = app.catalog.readingBlocksForChapter(
      scripture.id,
      chapter.number,
    );
    final segments = parseBookMarkup(rawBody);
    final scrollCtrl = _scrollControllerForChapter(chapter.number);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: ListView(
          key: ValueKey(
            'grantha_vaani_book_${scripture.id}_ch${chapter.number}',
          ),
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 136),
          children: [
            if (chapter.isChapter) ...[
              Center(
                child: Text(
                  chapter.sectionLabel(readingLang).toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.3,
                    fontWeight: FontWeight.w700,
                    color: AtmaColors.accent(context),
                  ),
                ),
              ),
              const SizedBox(height: 6),
            ],
            AtmaText(
              chapter.titleFor(readingLang),
              translate: false,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (chapter.summaryFor(readingLang).isNotEmpty) ...[
              const SizedBox(height: 8),
              AtmaText(
                chapter.summaryFor(readingLang),
                translate: false,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.5,
                  fontStyle: FontStyle.italic,
                  color: AtmaColors.muted(context),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Divider(color: AtmaColors.glassEdge(context)),
            const SizedBox(height: 18),
            if (segments.isEmpty && blocks.isEmpty)
              const EmptyState(
                icon: Icons.auto_stories_outlined,
                title: 'Chapter text coming soon',
                message: 'The reading text for this chapter is not added yet.',
              )
            else ...[
              for (final seg in segments) ...[
                BookSegmentWidget(segment: seg, fontScale: app.fontScale),
                SizedBox(
                  height: seg.kind == BookSegmentKind.shloka ? 20 : 16,
                ),
              ],
              for (final block in blocks) ...[
                if (block.sanskritText.trim().isNotEmpty) ...[
                  BookSegmentWidget(
                    segment: BookContentSegment(
                      BookSegmentKind.shloka,
                      block.sanskritText,
                    ),
                    transliteration: block.transliteration,
                    meaning: block.isEmbeddedShloka ? block.textFor(langCode) : '',
                    fontScale: app.fontScale,
                  ),
                  const SizedBox(height: 16),
                ],
                if (!block.isEmbeddedShloka &&
                    block.textFor(langCode).trim().isNotEmpty) ...[
                  if (block.blockType == 'HEADING')
                    BookSegmentWidget(
                      segment: BookContentSegment(
                        BookSegmentKind.heading,
                        block.textFor(langCode),
                      ),
                      fontScale: app.fontScale,
                    )
                  else if (block.blockType == 'DIALOGUE')
                    BookSegmentWidget(
                      segment: BookContentSegment(
                        BookSegmentKind.dialogue,
                        block.textFor(langCode),
                      ),
                      fontScale: app.fontScale,
                    )
                  else if (block.blockType == 'MORAL' ||
                      block.blockType == 'PHALASHRUTI')
                    BookSegmentWidget(
                      segment: BookContentSegment(
                        BookSegmentKind.note,
                        block.textFor(langCode),
                      ),
                      fontScale: app.fontScale,
                    )
                  else
                    BookMarkupView(
                      rawText: block.textFor(langCode),
                      fontScale: app.fontScale,
                    ),
                  const SizedBox(height: 16),
                ],
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildScriptureHeaderBar(
    BuildContext context, {
    required Scripture scripture,
    required ChapterInfo? activeChapter,
    required Passage? activeVerse,
    required bool isBookPage,
    required int chapterCount,
    required int activeChapterPageIndex,
  }) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final mainChapterCount = _totalMainChapters;
    String positionLabel = '';
    if (isBookPage && activeChapter != null) {
      positionLabel = !activeChapter.isChapter
          ? '${activeChapter.titleFor(app.readingLanguage)} · ${context.tr('Reading')}'
          : (mainChapterCount > 1
                ? '${activeChapter.sectionLabel(app.uiLanguage)} · ${context.tr('Reading')}'
                : context.tr('Reading'));
    } else if (activeVerse != null) {
      final chVerses = _isBookShlokaMode
          ? _verses
          : (activeChapter?.verses ?? const <Passage>[]);
      final localPos = chVerses.indexWhere((v) => v.id == activeVerse.id);
      if (activeChapter != null && !activeChapter.isChapter && localPos >= 0) {
        positionLabel =
            '${activeChapter.titleFor(app.readingLanguage)} · ${context.localizeNumbers(localPos + 1)}/${context.localizeNumbers(chVerses.length)}';
      } else if (mainChapterCount > 1 && localPos >= 0) {
        positionLabel =
            '${context.tr('Ch.')} ${context.localizeNumbers(activeChapter?.effectiveChapterNumber ?? activeVerse.chapter)} · ${context.localizeNumbers(localPos + 1)}/${context.localizeNumbers(chVerses.length)}';
      } else {
        positionLabel =
            '${context.localizeNumbers(activeVerse.number)} / ${context.localizeNumbers(chVerses.isNotEmpty ? chVerses.length : _verses.length)}';
      }
    }

    return Container(
      key: const ValueKey('grantha_vaani_scripture_bar'),
      width: double.infinity,
      decoration: BoxDecoration(
        color: dark
            ? Theme.of(context).colorScheme.surface.withValues(alpha: 0.45)
            : Theme.of(context).colorScheme.surface.withValues(alpha: 0.72),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: InkWell(
            onTap: () => _pickScripture(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    Icons.auto_stories_outlined,
                    size: 17,
                    color: AtmaColors.accent(context),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: AtmaText(
                      scripture.titleFor(app.uiLanguage),
                      translate: false,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 15.5,
                      ),
                    ),
                  ),
                  if (positionLabel.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    Text(
                      positionLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AtmaColors.muted(context),
                      ),
                    ),
                  ],
                  const SizedBox(width: 4),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: AtmaColors.muted(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, double toolbarHeight) {
    final isEnglish = app.uiLanguage == AppLanguage.english;
    return AppBar(
      automaticallyImplyLeading: false,
      flexibleSpace: const AtmaGlass(
        radius: 0,
        border: false,
        shadow: false,
        child: SizedBox.expand(),
      ),
      toolbarHeight: toolbarHeight,
      leading: IconButton(
        tooltip: context.tr('Back'),
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: () => app.back(),
      ),
      centerTitle: true,
      title: AtmaText(
        isEnglish ? 'Grantha Vaani' : 'ग्रन्थ-वाणी',
        translate: false,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
      actions: [
        PopupMenuButton<String>(
          key: const ValueKey('grantha_vaani_menu'),
          tooltip: context.tr('Grantha Vaani settings'),
          icon: const Icon(Icons.more_vert_rounded),
          onSelected: (value) => _handleMenu(context, value),
          itemBuilder: (_) => [
            PopupMenuItem(
              value: 'timer',
              child: _GranthaMenuLabel(
                Icons.timer_outlined,
                _timerTotalMinutes == null
                    ? 'Listening Timer'
                    : '${context.tr('Listening Timer')} (${_formatCountdown(_timerRemainingSeconds)})',
              ),
            ),
            PopupMenuItem(
              value: 'shloka_count',
              child: _GranthaMenuLabel(
                Icons.format_list_numbered_rounded,
                _targetShlokaCount == null
                    ? 'Number of Shlokas'
                    : '${context.tr('Number of Shlokas')} (${context.localizeNumbers(_targetShlokaCount!)})',
              ),
            ),
            const PopupMenuItem(
              value: 'tts',
              child: _GranthaMenuLabel(
                Icons.record_voice_over_outlined,
                'Chant Setting',
              ),
            ),
            PopupMenuItem(
              value: 'pause_gap',
              child: _GranthaMenuLabel(
                Icons.air_rounded,
                '${context.tr('Pause Between Shlokas')} (${context.localizeNumbers(app.granthaVaaniPauseSeconds)}s)',
              ),
            ),
            const PopupMenuItem(
              value: 'meaning',
              child: _GranthaMenuLabel(
                Icons.translate_rounded,
                'Meaning & Language',
              ),
            ),
            const PopupMenuItem(
              value: 'size',
              child: _GranthaMenuLabel(
                Icons.format_size_rounded,
                'Shloka size',
              ),
            ),
            const PopupMenuItem(
              value: 'font',
              child: _GranthaMenuLabel(
                Icons.font_download_outlined,
                'Sanskrit font',
              ),
            ),
            const PopupMenuDivider(),
            const PopupMenuItem(
              value: 'jump',
              child: _GranthaMenuLabel(
                Icons.auto_stories_outlined,
                'Go to verse',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBottomControls(
    BuildContext context, {
    required List<Passage> verses,
    required Passage? activeVerse,
    required ChapterInfo? activeChapter,
    required bool isBookPage,
    required int chapterCount,
    required int activeChapterPageIndex,
  }) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    // For Book-type chapter body: no chanting controls — keep reading minimal!
    if (isBookPage) {
      final hasPrevChapter = activeChapterPageIndex > 0;
      final hasNextChapter = activeChapterPageIndex < chapterCount - 1;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (chapterCount > 1) ...[
                _QuickSettingPill(
                  key: const ValueKey('grantha_vaani_book_prev_ch'),
                  icon: Icons.chevron_left_rounded,
                  label: context.tr('Prev Ch.'),
                  active: false,
                  onTap: hasPrevChapter
                      ? () => _jumpToChapterPage(activeChapterPageIndex - 1)
                      : () {},
                ),
                const SizedBox(width: 8),
              ],
              _QuickSettingPill(
                key: const ValueKey('grantha_vaani_lang_pill'),
                icon: Icons.translate_rounded,
                label: app.readingLanguage.shortLabel,
                active: false,
                onTap: () => _showMeaningLanguageSheet(context),
              ),
              if (chapterCount > 1) ...[
                const SizedBox(width: 8),
                _QuickSettingPill(
                  key: const ValueKey('grantha_vaani_book_next_ch'),
                  icon: Icons.chevron_right_rounded,
                  label: context.tr('Next Ch.'),
                  active: false,
                  onTap: hasNextChapter
                      ? () => _jumpToChapterPage(activeChapterPageIndex + 1)
                      : () {},
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          ScriptureApproachBar(
            current: ScriptureReadingMode.granthaVaani,
            onSelect: (mode) {
              if (mode == ScriptureReadingMode.granthaVaani) return;
              if (activeChapter != null) {
                app.openChapter(_scriptureId, activeChapter.number);
                return;
              }
              final targetVerseId = verses.isNotEmpty ? verses.first.id : null;
              app.openReaderModeFromGranthaVaani(
                mode,
                scriptureId: _scriptureId,
                verseId: targetVerseId,
              );
            },
          ),
        ],
      );
    }

    final hasPrev = _activeIndex > 0;
    final hasNext = _activeIndex < verses.length - 1;
    final isProcessing =
        _isListening &&
        _player.isProcessingVoice &&
        activeVerse != null &&
        _player.activeVerseId == activeVerse.id;

    final timerActive = _timerTotalMinutes != null;
    final countActive = _targetShlokaCount != null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Minimal Quick Pills above the main control cradle
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ValueListenableBuilder<int>(
                valueListenable: _timerRemainingNotifier,
                builder: (context, remainingSec, _) => _QuickSettingPill(
                  key: const ValueKey('grantha_vaani_timer_pill'),
                  icon: Icons.timer_outlined,
                  label: _player.isStoppingAfterCurrentVerse
                      ? context.tr('Finishing…')
                      : timerActive
                      ? _formatCountdown(remainingSec)
                      : context.tr('Timer'),
                  active: timerActive || _player.isStoppingAfterCurrentVerse,
                  onTap: () => _showTimerSheet(context),
                ),
              ),
              const SizedBox(width: 8),
              _QuickSettingPill(
                key: const ValueKey('grantha_vaani_count_pill'),
                icon: Icons.format_list_numbered_rounded,
                label: countActive
                    ? '$_chantedShlokaCount/$_targetShlokaCount ${context.tr('Shlokas')}'
                    : context.tr('All Shlokas'),
                active: countActive,
                onTap: () => _showShlokaCountSheet(context),
              ),
              const SizedBox(width: 8),
              _QuickSettingPill(
                key: const ValueKey('grantha_vaani_lang_pill'),
                icon: Icons.translate_rounded,
                label: app.readingLanguage.shortLabel,
                active: false,
                onTap: () => _showMeaningLanguageSheet(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        if (_isBookShlokaMode)
          BookApproachBar(
            isGranthaVaani: true,
            onSelectBookReading: _returnToBookChapter,
            onSelectGranthaVaani: () {},
          )
        else
          ScriptureApproachBar(
            current: ScriptureReadingMode.granthaVaani,
            onSelect: (mode) {
              if (mode == ScriptureReadingMode.granthaVaani) return;
              final targetVerseId =
                  activeVerse?.id ??
                  (verses.isNotEmpty ? verses.first.id : null);
              app.openReaderModeFromGranthaVaani(
                mode,
                scriptureId: _scriptureId,
                verseId: targetVerseId,
              );
            },
          ),
        const SizedBox(height: 6),

        // Main Bottom Bar with Prev, Center Start Listening, Next
        // Crisp frosted tint without live BackdropFilter blur over the
        // scrolling verse list (avoids per-frame GPU texture copies).
        Container(
          key: const ValueKey('grantha_vaani_bottom_bar'),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: dark
                ? const Color(0xFF231610).withValues(alpha: 0.94)
                : Colors.white.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: AtmaColors.glassEdge(
                context,
              ).withValues(alpha: dark ? 0.28 : 0.45),
            ),
          ),
          child: Row(
            children: [
              // Previous Verse Button
              Container(
                decoration: ShapeDecoration(
                  gradient: hasPrev ? AtmaColors.actionFill(context) : null,
                  color: hasPrev
                      ? null
                      : (dark
                            ? Colors.white.withValues(alpha: 0.04)
                            : Colors.black.withValues(alpha: 0.03)),
                  shape: const CircleBorder(),
                ),
                child: IconButton(
                  key: const ValueKey('grantha_vaani_prev_button'),
                  style: IconButton.styleFrom(
                    foregroundColor: AtmaColors.onAction,
                    disabledForegroundColor:
                        (dark ? Colors.white : Colors.black).withValues(
                          alpha: 0.25,
                        ),
                    shape: const CircleBorder(),
                    minimumSize: const Size(44, 44),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: EdgeInsets.zero,
                  ),
                  tooltip: context.tr('Previous verse'),
                  onPressed: hasPrev
                      ? () => _selectVerseIndex(_activeIndex - 1)
                      : null,
                  icon: const Icon(Icons.arrow_back_rounded, size: 20),
                ),
              ),
              const SizedBox(width: 8),

              // Center Start Listening / Pause Listening Button
              Expanded(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: const ValueKey('grantha_vaani_start_stop_button'),
                    borderRadius: BorderRadius.circular(26),
                    onTap: verses.isEmpty
                        ? null
                        : () {
                            HapticFeedback.mediumImpact();
                            if (_isListening) {
                              unawaited(_stopListening(fadeOut: true));
                            } else {
                              unawaited(_startListening());
                            }
                          },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: ShapeDecoration(
                            color: AtmaColors.actionColors[
                                Theme.of(context).brightness]!.first,
                        shape: const StadiumBorder(),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (isProcessing)
                            const SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AtmaColors.onAction,
                              ),
                            )
                          else
                            Icon(
                              _isListening
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              size: 21,
                              color: AtmaColors.onAction,
                            ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: AtmaText(
                              _isListening ? 'Pause' : 'Start Listening',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AtmaColors.onAction,
                                height: 1.15,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Next Verse Button
              Container(
                decoration: ShapeDecoration(
                  gradient: hasNext ? AtmaColors.actionFill(context) : null,
                  color: hasNext
                      ? null
                      : (dark
                            ? Colors.white.withValues(alpha: 0.04)
                            : Colors.black.withValues(alpha: 0.03)),
                  shape: const CircleBorder(),
                ),
                child: IconButton(
                  key: const ValueKey('grantha_vaani_next_button'),
                  style: IconButton.styleFrom(
                    foregroundColor: AtmaColors.onAction,
                    disabledForegroundColor:
                        (dark ? Colors.white : Colors.black).withValues(
                          alpha: 0.25,
                        ),
                    shape: const CircleBorder(),
                    minimumSize: const Size(44, 44),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: EdgeInsets.zero,
                  ),
                  tooltip: context.tr('Next verse'),
                  onPressed: hasNext
                      ? () => _selectVerseIndex(_activeIndex + 1)
                      : null,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 20),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _handleMenu(BuildContext context, String value) {
    switch (value) {
      case 'timer':
        _showTimerSheet(context);
      case 'shloka_count':
        _showShlokaCountSheet(context);
      case 'tts':
        TtsSettingsBottomSheet.show(context, app: app);
      case 'pause_gap':
        _showPauseGapSheet(context);
      case 'meaning':
        _showMeaningLanguageSheet(context);
      case 'size':
        showSizePicker(context, app);
      case 'font':
        showSanskritFontPicker(context, app);
      case 'jump':
        _showJumpDialog(context);
    }
  }

  Future<void> _showTimerSheet(BuildContext context) {
    return showGlassBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => StatefulBuilder(
        builder: (context, setSheetState) {
          const presets = [5, 10, 15, 30, 45, 60];
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.timer_outlined,
                        color: AtmaColors.accent(context),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AtmaText(
                          'Listening Timer',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        tooltip: context.tr('Close'),
                        onPressed: () => Navigator.pop(sheet),
                        icon: const Icon(Icons.close_rounded, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  AtmaText(
                    'Waits for the current verse to finish when the timer ends.',
                    style: TextStyle(color: AtmaColors.muted(context)),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const AtmaText('Off (Continuous)'),
                        selected: _timerTotalMinutes == null,
                        onSelected: (_) {
                          _countdownTimer?.cancel();
                          setState(() {
                            _timerTotalMinutes = null;
                            _timerRemainingSeconds = 0;
                          });
                          setSheetState(() {});
                        },
                      ),
                      for (final mins in presets)
                        ChoiceChip(
                          label: Text('$mins min'),
                          selected: _timerTotalMinutes == mins,
                          onSelected: (_) {
                            setState(() {
                              _timerTotalMinutes = mins;
                              _timerRemainingSeconds = mins * 60;
                            });
                            if (_isListening) _startCountdownTimer();
                            setSheetState(() {});
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Panel(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const AtmaText(
                                'Custom duration',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                _timerTotalMinutes == null
                                    ? 'No timer limit'
                                    : '${_formatCountdown(_timerRemainingSeconds)} remaining',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AtmaColors.muted(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton.filledTonal(
                          tooltip: '-5 min',
                          onPressed: () {
                            final current = _timerTotalMinutes ?? 5;
                            final next = (current - 5).clamp(1, 180);
                            setState(() {
                              _timerTotalMinutes = next;
                              _timerRemainingSeconds = next * 60;
                            });
                            if (_isListening) _startCountdownTimer();
                            setSheetState(() {});
                          },
                          icon: const Icon(Icons.remove_rounded, size: 18),
                        ),
                        const SizedBox(width: 6),
                        IconButton.filledTonal(
                          tooltip: '+5 min',
                          onPressed: () {
                            final current = _timerTotalMinutes ?? 0;
                            final next = (current + 5).clamp(5, 180);
                            setState(() {
                              _timerTotalMinutes = next;
                              _timerRemainingSeconds = next * 60;
                            });
                            if (_isListening) _startCountdownTimer();
                            setSheetState(() {});
                          },
                          icon: const Icon(Icons.add_rounded, size: 18),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showShlokaCountSheet(BuildContext context) {
    final verses = _verses;
    final activeVerse = _activeVerse;
    final remainingInChapter = activeVerse == null
        ? 0
        : verses
              .skip(_activeIndex)
              .takeWhile((v) => v.chapter == activeVerse.chapter)
              .length;

    return showGlassBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => StatefulBuilder(
        builder: (context, setSheetState) {
          const presets = [3, 5, 7, 11, 21, 51, 108];
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.format_list_numbered_rounded,
                        color: AtmaColors.accent(context),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AtmaText(
                          'Number of Shlokas',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        tooltip: context.tr('Close'),
                        onPressed: () => Navigator.pop(sheet),
                        icon: const Icon(Icons.close_rounded, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  AtmaText(
                    'Chant a set number of shlokas starting from the active verse.',
                    style: TextStyle(color: AtmaColors.muted(context)),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const AtmaText('Until Scripture Ends'),
                        selected: _targetShlokaCount == null,
                        onSelected: (_) {
                          _player.setTargetShlokaCount(null);
                          setState(() {});
                          setSheetState(() {});
                        },
                      ),
                      if (remainingInChapter > 0)
                        ChoiceChip(
                          label: Text('Rest of Chapter ($remainingInChapter)'),
                          selected: _targetShlokaCount == remainingInChapter,
                          onSelected: (_) {
                            _player.setTargetShlokaCount(remainingInChapter);
                            setState(() {});
                            setSheetState(() {});
                          },
                        ),
                      for (final count in presets)
                        ChoiceChip(
                          label: Text('$count Shlokas'),
                          selected: _targetShlokaCount == count,
                          onSelected: (_) {
                            _player.setTargetShlokaCount(count);
                            setState(() {});
                            setSheetState(() {});
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Panel(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const AtmaText(
                                'Custom shloka count',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                _targetShlokaCount == null
                                    ? 'Chants until end of scripture'
                                    : '$_chantedShlokaCount of $_targetShlokaCount chanted',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AtmaColors.muted(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton.filledTonal(
                          tooltip: '-1 shloka',
                          onPressed: () {
                            final current = _targetShlokaCount ?? 1;
                            final next = (current - 1).clamp(1, 700);
                            _player.setTargetShlokaCount(next);
                            setState(() {});
                            setSheetState(() {});
                          },
                          icon: const Icon(Icons.remove_rounded, size: 18),
                        ),
                        const SizedBox(width: 6),
                        IconButton.filledTonal(
                          tooltip: '+1 shloka',
                          onPressed: () {
                            final current = _targetShlokaCount ?? 0;
                            final next = (current + 1).clamp(1, 700);
                            _player.setTargetShlokaCount(next);
                            setState(() {});
                            setSheetState(() {});
                          },
                          icon: const Icon(Icons.add_rounded, size: 18),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showPauseGapSheet(BuildContext context) {
    return showGlassBottomSheet<void>(
      context: context,
      builder: (sheet) => AnimatedBuilder(
        animation: app,
        builder: (context, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.air_rounded, color: AtmaColors.accent(context)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AtmaText(
                        'Pause Between Shlokas',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: context.tr('Close'),
                      onPressed: () => Navigator.pop(sheet),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                AtmaText(
                  'Silent breathing space while Tanpura continues before the next verse.',
                  style: TextStyle(color: AtmaColors.muted(context)),
                ),
                const SizedBox(height: 16),
                for (final option in const [
                  (1, '1s · Flowing'),
                  (2, '2s · Balanced (Default)'),
                  (4, '4s · Contemplative'),
                  (6, '6s · Deep Reflection'),
                ]) ...[
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    title: AtmaText(option.$2),
                    trailing: Icon(
                      app.granthaVaaniPauseSeconds == option.$1
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: app.granthaVaaniPauseSeconds == option.$1
                          ? Theme.of(context).colorScheme.primary
                          : null,
                    ),
                    onTap: () {
                      app.setGranthaVaaniPauseSeconds(option.$1);
                      Navigator.pop(sheet);
                    },
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showMeaningLanguageSheet(BuildContext context) {
    return showGlassBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => AnimatedBuilder(
        animation: app,
        builder: (context, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.translate_rounded,
                      color: AtmaColors.accent(context),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AtmaText(
                        'Meaning & Language',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: context.tr('Close'),
                      onPressed: () => Navigator.pop(sheet),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const AtmaText('Show Meaning As It Is'),
                  subtitle: AtmaText(
                    'Display translation alongside Mūla Sanskritam in each box.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AtmaColors.muted(context),
                    ),
                  ),
                  value: app.granthaVaaniShowMeaning,
                  onChanged: app.setGranthaVaaniShowMeaning,
                ),
                const SizedBox(height: 10),
                for (final lang in AppLanguage.values) ...[
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    title: AtmaText(
                      lang.labelFor(app.uiLanguage),
                      translate: false,
                    ),
                    subtitle: AtmaText(switch (lang) {
                      AppLanguage.english => 'English As It Is meaning',
                      AppLanguage.hindi => 'हिन्दी यथार्थ भावार्थ',
                      AppLanguage.nepali => 'नेपाली यथार्थ भावार्थ',
                    }, translate: false),
                    trailing: Icon(
                      app.readingLanguage == lang
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: app.readingLanguage == lang
                          ? Theme.of(context).colorScheme.primary
                          : null,
                    ),
                    onTap: () {
                      app.setReadingLanguage(lang);
                      _hydrateActiveAndAdjacent();
                    },
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _pickScripture(BuildContext context) {
    var query = '';
    showGlassBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => StatefulBuilder(
        builder: (context, setSheetState) => SizedBox(
          height: sheetHeight(context),
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: AtmaText(
                          'Choose scripture',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        tooltip: context.tr('Close'),
                        onPressed: () => Navigator.pop(sheet),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    onChanged: (v) => setSheetState(() => query = v),
                    decoration: InputDecoration(
                      hintText: context.tr('Search scriptures'),
                      prefixIcon: const Icon(Icons.search_rounded),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    children: [
                      for (final s in app.catalog.scriptures.where(
                        (s) =>
                            s.contentEngine == ContentEngine.shlokaStudy &&
                            s.matchesSearch(query),
                      ))
                        ListTile(
                          leading: BookThumbnail(
                            assetPath: s.coverAssetPath,
                            width: 34,
                            height: 48,
                            elevation: 2.5,
                            fallbackSymbol: s.symbol,
                            fallbackTitle: s.latinMonogram,
                          ),
                          title: AtmaText(
                            s.titleFor(
                              app.uiLanguage != AppLanguage.english
                                  ? app.uiLanguage
                                  : app.readingLanguage,
                            ),
                            translate: false,
                          ),
                          subtitle: s.sanskrit.isNotEmpty
                              ? AtmaText(s.sanskrit, translate: false)
                              : null,
                          trailing: s.id == _scriptureId
                              ? const Icon(Icons.check_rounded)
                              : null,
                          onTap: () {
                            Navigator.pop(sheet);
                            if (s.id != _scriptureId) {
                              unawaited(_stopListening(fadeOut: false));
                              app.openGranthaVaani(scriptureId: s.id);
                            }
                          },
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showJumpDialog(BuildContext context) {
    final activeVerse = _activeVerse;
    var chapter = activeVerse?.chapter ?? 1;
    final numberController = TextEditingController(
      text: '${activeVerse?.number ?? 1}',
    );
    String? error;

    showGlassDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final chapters = app.catalog.chaptersFor(_scriptureId);
          final dialogLang = app.uiLanguage != AppLanguage.english
              ? app.uiLanguage
              : app.readingLanguage;
          return AlertDialog(
            title: AtmaText(_isBookShlokaMode ? 'Go to shloka' : 'Go to verse'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_isBookShlokaMode) ...[
                    AtmaText(
                      _scripture.titleFor(dialogLang),
                      translate: false,
                      style: TextStyle(color: AtmaColors.muted(context)),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: numberController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: context.tr('Shloka'),
                        errorText: error,
                      ),
                    ),
                  ] else ...[
                    AtmaText(
                      _scripture.titleFor(dialogLang),
                      translate: false,
                      style: TextStyle(color: AtmaColors.muted(context)),
                    ),
                    const SizedBox(height: 16),
                    if (chapters.isNotEmpty)
                      DropdownButtonFormField<int>(
                        initialValue: chapter,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: chapters.any((c) => !c.isChapter)
                              ? context.tr('Section')
                              : context.tr('Chapter'),
                        ),
                        items: chapters
                            .map(
                              (c) => DropdownMenuItem(
                                value: c.number,
                                child: AtmaText(
                                  c.isChapter
                                      ? (dialogLang == AppLanguage.english
                                            ? '${c.effectiveChapterNumber} · ${c.title.isEmpty ? 'Chapter ${c.effectiveChapterNumber}' : c.title}'
                                            : '${c.effectiveChapterNumber} · ${c.titleFor(dialogLang)}')
                                      : c.titleFor(dialogLang),
                                  translate: false,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setDialogState(() {
                          chapter = v!;
                          error = null;
                        }),
                      ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: numberController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: context.tr('Verse number'),
                        errorText: error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const AtmaText('Cancel'),
              ),
              AtmaFilledButton(
                onPressed: () {
                  final parsed = int.tryParse(numberController.text.trim());
                  final verses = _verses;
                  final idx = verses.indexWhere(
                    (v) => _isBookShlokaMode
                        ? v.number == parsed
                        : (v.chapter == chapter && v.number == parsed),
                  );
                  if (idx < 0) {
                    setDialogState(
                      () => error = _isBookShlokaMode
                          ? 'Enter an available shloka number.'
                          : 'Enter an available verse number.',
                    );
                    return;
                  }
                  Navigator.pop(dialogContext);
                  unawaited(_selectVerseIndex(idx));
                },
                child: AtmaText(
                  _isBookShlokaMode ? 'Go to shloka' : 'Go to verse',
                ),
              ),
            ],
          );
        },
      ),
    ).whenComplete(numberController.dispose);
  }
}

class _GranthaMenuLabel extends StatelessWidget {
  const _GranthaMenuLabel(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 19, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 13),
        Flexible(child: AtmaText(label, style: const TextStyle(fontSize: 14))),
      ],
    );
  }
}

class _QuickSettingPill extends StatelessWidget {
  const _QuickSettingPill({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = AtmaColors.accent(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: active
                ? accent.withValues(alpha: dark ? 0.25 : 0.14)
                : (dark
                      ? const Color(0xFF261811).withValues(alpha: 0.78)
                      : Colors.white.withValues(alpha: 0.82)),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: dark ? 0.20 : 0.045),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14,
                color: active ? accent : AtmaColors.muted(context),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                  color: active
                      ? accent
                      : (dark ? Colors.white70 : Colors.black87),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MeasuredVerseItem extends StatefulWidget {
  const _MeasuredVerseItem({
    super.key,
    required this.measurementToken,
    required this.child,
    required this.onHeightMeasured,
  });

  final int measurementToken;
  final Widget child;
  final ValueChanged<double> onHeightMeasured;

  @override
  State<_MeasuredVerseItem> createState() => _MeasuredVerseItemState();
}

class _MeasuredVerseItemState extends State<_MeasuredVerseItem> {
  double? _lastHeight;
  int? _lastMeasuredToken;

  @override
  Widget build(BuildContext context) {
    if (_lastMeasuredToken != widget.measurementToken &&
        !(Scrollable.maybeOf(context) != null &&
            Scrollable.recommendDeferredLoadingForContext(context))) {
      final token = widget.measurementToken;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final renderObject = context.findRenderObject();
        if (renderObject is RenderBox &&
            renderObject.hasSize &&
            !renderObject.debugNeedsLayout) {
          _lastMeasuredToken = token;
          final h = renderObject.size.height;
          if (h > 0 && h != _lastHeight) {
            _lastHeight = h;
            widget.onHeightMeasured(h);
          }
        }
      });
    }
    return widget.child;
  }
}

class _GranthaVaaniVerseBox extends StatelessWidget {
  const _GranthaVaaniVerseBox({
    required this.verse,
    this.chapter,
    required this.chapterCount,
    this.mainChapterCount,
    required this.isActive,
    required this.isListening,
    required this.isProcessing,
    required this.isPlaying,
    required this.showMeaning,
    required this.readingLanguage,
    required this.uiLanguage,
    required this.sanskritFont,
    required this.fontScale,
    required this.numberedText,
    required this.isMahavakya,
    this.isBookShloka = false,
    required this.isSaved,
    this.animateTransitions = true,
    required this.onTap,
    required this.onOpenInReader,
    required this.onToggleSave,
  });

  final Passage verse;
  final ChapterInfo? chapter;
  final int chapterCount;
  final int? mainChapterCount;
  final bool isActive;
  final bool isListening;
  final bool isProcessing;
  final bool isPlaying;
  final bool showMeaning;
  final AppLanguage readingLanguage;
  final AppLanguage uiLanguage;
  final String sanskritFont;
  final double fontScale;
  final String numberedText;
  final bool isMahavakya;
  final bool isBookShloka;
  final bool isSaved;
  final bool animateTransitions;
  final VoidCallback onTap;
  final VoidCallback onOpenInReader;
  final VoidCallback onToggleSave;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = AtmaColors.accent(context);
    final meaningText = verse.meaningFor(readingLanguage.code).trim();

    final opacity = isActive ? 1.0 : (isListening ? 0.30 : 0.45);
    final scale = isActive ? 1.0 : 0.96;
    final animDuration = animateTransitions
        ? const Duration(milliseconds: 320)
        : Duration.zero;

    final effectiveMainCount = mainChapterCount ?? chapterCount;
    final isChapterSection = chapter?.isChapter ?? true;
    final unitWord = context.tr(isBookShloka ? 'Shloka' : 'Verse');
    final locationLabel = !isChapterSection
        ? '${chapter!.titleFor(readingLanguage)} · $unitWord ${context.localizeNumbers(verse.number)}'
        : (effectiveMainCount > 1
              ? '${context.tr('Chapter')} ${context.localizeNumbers(chapter?.effectiveChapterNumber ?? verse.chapter)} · $unitWord ${context.localizeNumbers(verse.number)}'
              : '$unitWord ${context.localizeNumbers(verse.number)}');

    return AnimatedOpacity(
      key: ValueKey('grantha_vaani_opacity_${verse.id}'),
      opacity: opacity,
      duration: animDuration,
      curve: Curves.easeOutCubic,
      child: AnimatedScale(
        scale: scale,
        duration: animDuration,
        curve: Curves.easeOutCubic,
        child: GestureDetector(
          key: ValueKey('grantha_vaani_card_${verse.id}'),
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AtmaTokens.radiusLg),
              color: isActive
                  ? (dark
                        ? AtmaColors.accentTintDark
                        : AtmaColors.accentTintLight)
                  : (dark ? AtmaColors.surfaceDark : AtmaColors.surfaceLight),
            ),
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Minimal top metadata row
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isActive
                            ? accent.withValues(alpha: dark ? 0.26 : 0.14)
                            : AtmaColors.badgeMass(context),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        locationLabel,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                    ),
                    if (isMahavakya) ...[
                      const SizedBox(width: 6),
                      Icon(Icons.star_rounded, size: 15, color: accent),
                    ],
                    const Spacer(),
                    if (isActive && isListening)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          gradient: AtmaColors.actionFill(context),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isProcessing)
                              const SizedBox(
                                width: 11,
                                height: 11,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.8,
                                  color: AtmaColors.onAction,
                                ),
                              )
                            else
                              const Icon(
                                Icons.graphic_eq_rounded,
                                size: 13,
                                color: AtmaColors.onAction,
                              ),
                            const SizedBox(width: 4),
                            Text(
                              isProcessing
                                  ? context.tr('Preparing...')
                                  : context.tr('Chanting'),
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AtmaColors.onAction,
                              ),
                            ),
                          ],
                        ),
                      ),
                    IconButton(
                      key: ValueKey('grantha_vaani_open_reader_${verse.id}'),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      tooltip: context.tr('Read in context'),
                      onPressed: onOpenInReader,
                      icon: Icon(
                        Icons.menu_book_outlined,
                        size: 18.5,
                        color: isActive ? accent : AtmaColors.muted(context),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      tooltip: isSaved
                          ? context.tr('Remove bookmark')
                          : context.tr('Bookmark verse'),
                      onPressed: onToggleSave,
                      icon: Icon(
                        isSaved
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        size: 19,
                        color: isSaved ? accent : AtmaColors.muted(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Mūla Sanskritam
                Text(
                  numberedText,
                  textAlign: TextAlign.center,
                  textHeightBehavior: const TextHeightBehavior(
                    applyHeightToFirstAscent: false,
                    applyHeightToLastDescent: false,
                  ),
                  style: AtmaType.scripture(
                    fontName: sanskritFont,
                    size: (isActive ? 20.5 : 19.0) * fontScale,
                    weight: FontWeight.w600,
                    height: 1.5,
                    color: dark
                        ? const Color(0xFFFFF6EE)
                        : const Color(0xFF1E1008),
                  ),
                ),

                // As It Is Meaning in the same box
                if (showMeaning && meaningText.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Center(
                    child: Container(
                      width: 44,
                      height: 1,
                      color: accent.withValues(alpha: dark ? 0.35 : 0.28),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    meaningText,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14.5,
                      height: 1.55,
                      color: dark
                          ? const Color(0xFFEDE0D6)
                          : const Color(0xFF2D1D14),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Facebook-style shimmer skeleton placeholder rendered dynamically while
/// scrolling into verses that have not yet been hydrated from the database.
/// Shares a single [Animation<double>] controller across all visible skeletons.
class _GranthaVaaniSkeletonCard extends StatelessWidget {
  const _GranthaVaaniSkeletonCard({
    required this.shimmer,
    required this.showMeaning,
    required this.isListening,
  });

  final Animation<double> shimmer;
  final bool showMeaning;
  final bool isListening;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final cardAlpha = isListening ? 0.36 : 0.65;
    final baseColor = (dark ? const Color(0xFF2B1D16) : const Color(0xFFEBE1D6))
        .withValues(alpha: cardAlpha);
    final highlightColor =
        (dark ? const Color(0xFF422E23) : const Color(0xFFF8F2EB))
            .withValues(alpha: cardAlpha);

    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Transform.scale(
      scale: 0.96,
      child: RepaintBoundary(
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            color: (dark ? AtmaColors.surfaceDark : AtmaColors.surfaceLight)
                .withValues(alpha: (dark ? 0.65 : 0.78) * cardAlpha),
          ),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: AnimatedBuilder(
            animation: shimmer,
            builder: (context, _) {
              final slide = disableAnimations
                  ? 0.0
                  : (shimmer.value * 2.4) - 0.7;
              final gradient = disableAnimations
                  ? null
                  : LinearGradient(
                      begin: Alignment(slide - 0.6, -0.2),
                      end: Alignment(slide + 0.6, 0.2),
                      colors: [baseColor, highlightColor, baseColor],
                      stops: const [0.1, 0.5, 0.9],
                    );

              Widget bar(
                double widthFactor,
                double height, {
                double radius = 8,
              }) {
                return FractionallySizedBox(
                  widthFactor: widthFactor,
                  child: Container(
                    height: height,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(radius),
                      color: gradient == null ? baseColor : null,
                      gradient: gradient,
                    ),
                  ),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 96,
                        height: 22,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: gradient == null ? baseColor : null,
                          gradient: gradient,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: gradient == null ? baseColor : null,
                          gradient: gradient,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: gradient == null ? baseColor : null,
                          gradient: gradient,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Center(child: bar(0.84, 18, radius: 9)),
                  const SizedBox(height: 10),
                  Center(child: bar(0.68, 18, radius: 9)),
                  if (showMeaning) ...[
                    const SizedBox(height: 16),
                    Center(
                      child: Container(width: 44, height: 1, color: baseColor),
                    ),
                    const SizedBox(height: 16),
                    Center(child: bar(0.92, 13, radius: 7)),
                    const SizedBox(height: 8),
                    Center(child: bar(0.76, 13, radius: 7)),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
