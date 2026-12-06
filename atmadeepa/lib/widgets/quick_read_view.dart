import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../content_catalog.dart';
import '../ui_components.dart';
import '../widgets/atma_skeletons.dart';

/// Book-like continuous Quick Read view for a verse-based scripture chapter.
///
/// Displays each verse's native-language meaning serially inside simple,
/// borderless containers consistent with the rest of the application.
class QuickReadView extends StatefulWidget {
  const QuickReadView({
    super.key,
    required this.app,
    required this.scripture,
    required this.chapters,
    required this.onOpenToc,
    required this.onBookmarkVerse,
    this.languageSwitcher,
    this.languageSwitcherHeight = 0,
  });

  final AppController app;
  final Scripture scripture;
  final List<ChapterInfo> chapters;
  final VoidCallback onOpenToc;
  final VoidCallback onBookmarkVerse;
  final Widget? languageSwitcher;
  final double languageSwitcherHeight;

  @override
  State<QuickReadView> createState() => QuickReadViewState();
}

class QuickReadViewState extends State<QuickReadView> {
  PageController? _chapterController;
  String _activeScriptureId = '';
  String _lastObservedVerseId = '';
  int _currentChapterIndex = 0;
  int _lastSettledChapterNumber = -1;
  String? _pendingVerseId;
  String? _scrollToVerseId;
  int _scrollRequestToken = 0;

  AppController get app => widget.app;

  String _chapterScrollOffsetKey(int chapterNumber) =>
      'quick-read:${widget.scripture.id}:chapter:$chapterNumber';

  @override
  void initState() {
    super.initState();
    _initController(scrollToCurrentVerse: true);
  }

  @override
  void dispose() {
    _chapterController?.dispose();
    super.dispose();
  }

  void _initController({bool scrollToCurrentVerse = false}) {
    final chapters = widget.chapters;
    final currentVerse = app.current;
    final idx = chapters.indexWhere((c) => c.number == currentVerse.chapter);
    _currentChapterIndex = idx >= 0 ? idx : 0;
    _activeScriptureId = widget.scripture.id;
    _lastObservedVerseId = currentVerse.id;
    _lastSettledChapterNumber = chapters.isNotEmpty
        ? chapters[_currentChapterIndex].number
        : currentVerse.chapter;
    _pendingVerseId = null;
    _scrollToVerseId = null;
    final hasSavedScrollOffset =
        chapters.isNotEmpty &&
        app.pageScrollOffsets.containsKey(
          _chapterScrollOffsetKey(chapters[_currentChapterIndex].number),
        );
    if (scrollToCurrentVerse && !hasSavedScrollOffset) {
      _scrollToVerseId = currentVerse.id;
      _scrollRequestToken++;
    }
    final old = _chapterController;
    _chapterController = PageController(initialPage: _currentChapterIndex);
    if (old != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
  }

  void goToChapterIndex(int index) {
    if (_chapterController == null ||
        !_chapterController!.hasClients ||
        index < 0 ||
        index >= widget.chapters.length) {
      return;
    }
    final targetChapter = widget.chapters[index];
    _currentChapterIndex = index;
    _lastSettledChapterNumber = targetChapter.number;
    if (targetChapter.verses.isNotEmpty) {
      _pendingVerseId = targetChapter.verses.first.id;
    }
    _chapterController!
        .animateToPage(
          index,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        )
        .whenComplete(() {
          if (!mounted) return;
          if (_pendingVerseId != null) {
            final targetId = _pendingVerseId!;
            _pendingVerseId = null;
            _lastObservedVerseId = targetId;
            if (app.currentId != targetId) {
              app.selectVerseInPlace(targetId);
            }
          }
          setState(() {});
        });
  }

  @override
  void didUpdateWidget(covariant QuickReadView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_activeScriptureId != widget.scripture.id ||
        _chapterController == null) {
      _initController(scrollToCurrentVerse: true);
      return;
    }

    final currentVerse = app.current;
    final verseChanged = _lastObservedVerseId != currentVerse.id;
    _lastObservedVerseId = currentVerse.id;

    final targetIdx = widget.chapters.indexWhere(
      (c) => c.number == currentVerse.chapter,
    );
    if (_pendingVerseId == null &&
        targetIdx >= 0 &&
        currentVerse.chapter != _lastSettledChapterNumber) {
      _lastSettledChapterNumber = currentVerse.chapter;
      _currentChapterIndex = targetIdx;
      _scrollToVerseId = currentVerse.id;
      _scrollRequestToken++;
      if (_chapterController!.hasClients) {
        final currentPage =
            _chapterController!.page?.round() ?? _currentChapterIndex;
        if (currentPage != targetIdx) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || !_chapterController!.hasClients) return;
            _chapterController!.jumpToPage(targetIdx);
          });
        }
      }
    } else if (verseChanged && _pendingVerseId == null) {
      // Verse selected from Table of Contents or Go-to-verse within the same chapter.
      _scrollToVerseId = currentVerse.id;
      _scrollRequestToken++;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.chapters.isEmpty) {
      if (app.isScriptureLoading(widget.scripture.id) ||
          app.pendingReaderScriptureId == widget.scripture.id) {
        return const SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 20, 16, 24),
          child: AtmaVerseSkeleton(),
        );
      }
      return const SizedBox.shrink();
    }

    return PageView.builder(
      key: ValueKey('quick_read_page_view_${widget.scripture.id}'),
      controller: _chapterController,
      itemCount: widget.chapters.length,
      physics: const PageScrollPhysics(parent: ClampingScrollPhysics()),
      onPageChanged: (newIndex) {
        if (newIndex < 0 || newIndex >= widget.chapters.length) return;
        _currentChapterIndex = newIndex;
        final chapter = widget.chapters[newIndex];
        _lastSettledChapterNumber = chapter.number;
        if (chapter.verses.isNotEmpty) {
          final firstVerse = chapter.verses.first;
          if (app.current.chapter != chapter.number) {
            _pendingVerseId = firstVerse.id;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              if (_pendingVerseId == firstVerse.id) {
                _pendingVerseId = null;
                _lastObservedVerseId = firstVerse.id;
                if (app.currentId != firstVerse.id) {
                  app.selectVerseInPlace(firstVerse.id);
                }
              }
            });
          } else {
            _pendingVerseId = null;
          }
        }
      },
      itemBuilder: (context, index) {
        final chapter = widget.chapters[index];
        final isCurrentChapter = index == _currentChapterIndex;
        final hasNextChapter = index < widget.chapters.length - 1;
        final mainChaptersCount = widget.chapters
            .where((c) => c.isChapter)
            .length;
        final nextChapter = hasNextChapter ? widget.chapters[index + 1] : null;
        return _QuickReadChapterPage(
          key: ValueKey(
            'quick_read_chapter_${widget.scripture.id}_${chapter.number}',
          ),
          app: app,
          scripture: widget.scripture,
          chapter: chapter,
          totalChapters: mainChaptersCount,
          hasNextChapter: hasNextChapter,
          nextChapter: nextChapter,
          onOpenToc: widget.onOpenToc,
          onBookmarkVerse: widget.onBookmarkVerse,
          languageSwitcher: widget.languageSwitcher,
          languageSwitcherHeight: widget.languageSwitcherHeight,
          scrollToVerseId: isCurrentChapter ? _scrollToVerseId : null,
          scrollRequestToken: isCurrentChapter ? _scrollRequestToken : 0,
          onNextChapter: hasNextChapter
              ? () => goToChapterIndex(index + 1)
              : null,
        );
      },
    );
  }
}

class _QuickReadChapterPage extends StatefulWidget {
  const _QuickReadChapterPage({
    super.key,
    required this.app,
    required this.scripture,
    required this.chapter,
    required this.totalChapters,
    required this.hasNextChapter,
    this.nextChapter,
    required this.onOpenToc,
    required this.onBookmarkVerse,
    this.languageSwitcher,
    this.languageSwitcherHeight = 0,
    this.scrollToVerseId,
    this.scrollRequestToken = 0,
    this.onNextChapter,
  });

  final AppController app;
  final Scripture scripture;
  final ChapterInfo chapter;
  final int totalChapters;
  final bool hasNextChapter;
  final ChapterInfo? nextChapter;
  final VoidCallback onOpenToc;
  final VoidCallback onBookmarkVerse;
  final Widget? languageSwitcher;
  final double languageSwitcherHeight;
  final String? scrollToVerseId;
  final int scrollRequestToken;
  final VoidCallback? onNextChapter;

  @override
  State<_QuickReadChapterPage> createState() => _QuickReadChapterPageState();
}

class _QuickReadChapterPageState extends State<_QuickReadChapterPage> {
  static const int _maxReadyVerses = 28;
  static const int _initialReadyWindow = 7;
  static const int _maxViewportHydrationBatch = 10;

  late final ScrollController _scrollController;
  GlobalKey? _jumpTargetKey;
  String? _jumpTargetVerseId;
  final LinkedHashSet<String> _readyVerseIds = LinkedHashSet<String>();
  final LinkedHashSet<int> _pendingHydrationIndices = LinkedHashSet<int>();
  final Set<String> _revealedPanelIds = {};
  final ValueNotifier<int> _hydrationVersion = ValueNotifier<int>(0);
  Timer? _hydrationDebounce;
  bool _isActivelyScrolling = false;
  int _handledScrollToken = -1;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController(
      initialScrollOffset: widget.app.getScrollOffset(_chapterScrollOffsetKey),
    )..addListener(_saveScrollOffset);
    _seedInitialReadyVerses();
    _maybeScrollToTarget();
  }

  String get _chapterScrollOffsetKey =>
      'quick-read:${widget.scripture.id}:chapter:${widget.chapter.number}';

  void _saveScrollOffset() {
    if (_scrollController.hasClients) {
      widget.app.saveScrollOffset(
        _chapterScrollOffsetKey,
        _scrollController.offset,
      );
    }
  }

  @override
  void didUpdateWidget(covariant _QuickReadChapterPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final chapterChanged =
        oldWidget.chapter.number != widget.chapter.number ||
        oldWidget.scripture.id != widget.scripture.id;
    final langChanged = oldWidget.app.readingLanguage != widget.app.readingLanguage;
    if (chapterChanged || langChanged) {
      _readyVerseIds.clear();
      _pendingHydrationIndices.clear();
      _revealedPanelIds.clear();
      _hydrationDebounce?.cancel();
      _hydrationDebounce = null;
      _seedInitialReadyVerses();
    }
    _maybeScrollToTarget();
  }

  @override
  void dispose() {
    _hydrationDebounce?.cancel();
    _hydrationVersion.dispose();
    _saveScrollOffset();
    _scrollController.removeListener(_saveScrollOffset);
    _scrollController.dispose();
    super.dispose();
  }

  void _touchReadyVerse(String verseId) {
    _readyVerseIds.remove(verseId);
    _readyVerseIds.add(verseId);
    while (_readyVerseIds.length > _maxReadyVerses) {
      _readyVerseIds.remove(_readyVerseIds.first);
    }
  }

  void _seedInitialReadyVerses() {
    final verses = widget.chapter.verses;
    if (verses.isEmpty) return;
    final targetId = widget.scrollToVerseId ?? widget.app.currentId;
    var anchorIdx = verses.indexWhere((v) => v.id == targetId);
    if (anchorIdx < 0) anchorIdx = 0;
    final start = math.max(0, anchorIdx - 3);
    final end = math.min(verses.length - 1, anchorIdx + _initialReadyWindow);
    for (var i = start; i <= end; i++) {
      _touchReadyVerse(verses[i].id);
    }
  }

  void _maybeScrollToTarget() {
    final targetId = widget.scrollToVerseId;
    if (targetId == null ||
        widget.scrollRequestToken == 0 ||
        widget.scrollRequestToken == _handledScrollToken) {
      return;
    }
    _handledScrollToken = widget.scrollRequestToken;
    final idx = widget.chapter.verses.indexWhere((v) => v.id == targetId);
    if (idx < 0) return;

    if (_jumpTargetVerseId != targetId) {
      _jumpTargetVerseId = targetId;
      _jumpTargetKey = GlobalKey();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToVerseIndex(targetId, idx, attempt: 0);
    });
  }

  void _scrollToVerseIndex(
    String targetId,
    int targetIdx, {
    required int attempt,
  }) {
    if (!mounted || !_scrollController.hasClients) return;

    if (targetIdx == 0) {
      _scrollController.animateTo(
        0.0,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
      return;
    }

    final existingCtx =
        _jumpTargetVerseId == targetId ? _jumpTargetKey?.currentContext : null;
    if (existingCtx != null) {
      Scrollable.ensureVisible(
        existingCtx,
        alignment: 0.14,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
      return;
    }

    if (attempt >= 8) return;

    final pos = _scrollController.position;
    final maxExtent = pos.maxScrollExtent;
    final nextOffset = attempt == 0
        ? (targetIdx * 136.0).clamp(0.0, maxExtent)
        : (pos.pixels + 300.0).clamp(0.0, maxExtent);

    _scrollController.jumpTo(nextOffset);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToVerseIndex(targetId, targetIdx, attempt: attempt + 1);
    });
  }

  void _enqueueViewportVerse(int index, Passage verse, String langCode) {
    if (_jumpTargetVerseId == verse.id || widget.app.currentId == verse.id) {
      _touchReadyVerse(verse.id);
    }
    final needsReady = !_readyVerseIds.contains(verse.id);
    final needsHydration =
        !widget.app.isVerseMeaningHydrated(verse.id, langCode) &&
        !widget.app.hasAttemptedVerseFetch(verse.id, langCode);
    if (!needsReady && !needsHydration) return;

    _pendingHydrationIndices.remove(index);
    _pendingHydrationIndices.add(index);
    // Keep only the latest viewport window so fast flings never load verses
    // that scrolled offscreen before deceleration.
    while (_pendingHydrationIndices.length > _maxViewportHydrationBatch) {
      _pendingHydrationIndices.remove(_pendingHydrationIndices.first);
    }
    if (_isActivelyScrolling) return;
    _scheduleHydrationFlush(langCode);
  }

  void _scheduleHydrationFlush(String langCode) {
    // True debounce: reset timer on every scroll/build update so zero API calls
    // or rebuilds run while scrolling is still active.
    _hydrationDebounce?.cancel();
    final delay = _isActivelyScrolling
        ? const Duration(milliseconds: 180)
        : const Duration(milliseconds: 36);
    _hydrationDebounce = Timer(delay, () {
      if (!mounted) return;
      if (_isActivelyScrolling) {
        _scheduleHydrationFlush(langCode);
        return;
      }
      _flushHydrationBatch(langCode);
    });
  }

  void _flushHydrationBatch(String langCode) {
    _hydrationDebounce?.cancel();
    _hydrationDebounce = null;
    if (!mounted || _pendingHydrationIndices.isEmpty || _isActivelyScrolling) {
      return;
    }
    final verses = widget.chapter.verses;
    if (verses.isEmpty) {
      _pendingHydrationIndices.clear();
      return;
    }
    final batchIndices = _pendingHydrationIndices.toList()..sort();
    _pendingHydrationIndices.clear();

    final expanded = <int>{};
    for (final idx in batchIndices) {
      for (var d = -1; d <= 1; d++) {
        final target = idx + d;
        if (target >= 0 && target < verses.length) {
          expanded.add(target);
        }
      }
    }

    final needFetch = <Passage>[];
    var listChanged = false;
    for (final idx in expanded) {
      final verse = verses[idx];
      final wasReady = _readyVerseIds.contains(verse.id);
      _touchReadyVerse(verse.id);
      if (!wasReady) listChanged = true;
      if (!widget.app.isVerseMeaningHydrated(verse.id, langCode) &&
          !widget.app.hasAttemptedVerseFetch(verse.id, langCode)) {
        needFetch.add(verse);
      }
    }

    if (listChanged) {
      _hydrationVersion.value++;
    }
    if (needFetch.isEmpty) return;

    unawaited(
      Future.wait([
        for (final verse in needFetch)
          widget.app.fetchVerseForLanguage(
            verse.id,
            langCode,
            notify: false,
            requireCommentary: false,
          ),
      ]).then((_) {
        if (!mounted || _isActivelyScrolling) return;
        _hydrationVersion.value++;
      }),
    );
  }

  bool _handleScrollNotification(ScrollNotification notification, String langCode) {
    if (notification is ScrollStartNotification) {
      _isActivelyScrolling = true;
      _hydrationDebounce?.cancel();
    } else if (notification is ScrollUpdateNotification) {
      _isActivelyScrolling = true;
      if (_pendingHydrationIndices.isNotEmpty) {
        _scheduleHydrationFlush(langCode);
      }
    } else if (notification is ScrollEndNotification) {
      _isActivelyScrolling = false;
      _hydrationDebounce?.cancel();
      if (_pendingHydrationIndices.isNotEmpty) {
        _flushHydrationBatch(langCode);
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final chapter = widget.chapter;
    final verses = chapter.verses;
    final langCode = app.readingLanguage.code;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final isBookmarked = app.savedIds.contains(app.currentId);
    final multiChapter = widget.totalChapters > 1;
    final chapterTitle = chapter.titleFor(app.readingLanguage).trim();

    final switcherTopGap = app.fullscreen
        ? math.max(12.0, MediaQuery.paddingOf(context).top + 6.0)
        : 8.0;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780),
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) => _handleScrollNotification(n, langCode),
          child: CustomScrollView(
            key: ValueKey(
              'quick_read_scroll_${widget.scripture.id}_${chapter.number}',
            ),
            controller: _scrollController,
            scrollCacheExtent: const ScrollCacheExtent.pixels(350),
            physics: AtmaScrollPhysics.elastic,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Tooltip(
                                message: context.tr('Table of contents'),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: widget.onOpenToc,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 6,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.toc_rounded,
                                          size: 26,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.primary,
                                        ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: AtmaText(
                                            chapter.isChapter && multiChapter
                                                ? '${context.tr('Chapter')} ${context.localizeNumbers(chapter.effectiveChapterNumber)}'
                                              : widget.scripture.localizedTitle(
                                                        app.uiLanguage,
                                                      ),
                                            translate: false,
                                            overflow: TextOverflow.ellipsis,
                                            maxLines: 1,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium
                                                ?.copyWith(
                                                  fontSize: 16.5,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: 0.2,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: isBookmarked
                                  ? context.tr('Remove bookmark')
                                  : context.tr('Bookmark verse'),
                              onPressed: widget.onBookmarkVerse,
                              icon: Icon(
                                isBookmarked
                                    ? Icons.bookmark_rounded
                                    : Icons.bookmark_border_rounded,
                                color: isBookmarked
                                    ? Theme.of(context).colorScheme.primary
                                    : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (chapterTitle.isNotEmpty) ...[
                              Text(
                                chapterTitle,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      height: 1.35,
                                      color: dark
                                          ? const Color(0xFFF5EAE0)
                                          : const Color(0xFF21140D),
                                    ),
                              ),
                              const SizedBox(height: 4),
                            ],
                            Text(
                              '${context.localizeNumbers(verses.length)} ${context.tr(verses.length == 1 ? 'verse' : 'verses')}',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: AtmaColors.muted(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (widget.languageSwitcher != null &&
                  widget.languageSwitcherHeight > 0)
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _QuickReadLanguageHeaderDelegate(
                    topGap: switcherTopGap,
                    height: widget.languageSwitcherHeight,
                    child: widget.languageSwitcher!,
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 138),
                sliver: AnimatedBuilder(
                  animation: _hydrationVersion,
                  builder: (context, _) => SliverList.builder(
                    addAutomaticKeepAlives: false,
                    addRepaintBoundaries: true,
                    itemCount: verses.length + (widget.hasNextChapter ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index >= verses.length) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 10, bottom: 8),
                          child: Center(
                            child: Panel(
                              tone: AtmaTone.meaning,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 11,
                              ),
                              onTap: widget.onNextChapter,
                              child: Row(
                                key: const ValueKey(
                                  'quick_read_next_chapter_inline',
                                ),
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    widget.nextChapter != null &&
                                            !widget.nextChapter!.isChapter
                                        ? widget.nextChapter!.titleFor(
                                            app.readingLanguage,
                                          )
                                        : context.tr('Continue to Chapter'),
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: AtmaColors.accent(context),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 16,
                                    color: AtmaColors.accent(context),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }

                      final verse = verses[index];
                      final deferItem =
                          _isActivelyScrolling ||
                        Scrollable.recommendDeferredLoadingForContext(context);
                      final isReady =
                          _readyVerseIds.contains(verse.id) ||
                          _jumpTargetVerseId == verse.id ||
                          app.currentId == verse.id;
                      if (!isReady ||
                          (!app.isVerseMeaningHydrated(verse.id, langCode) &&
                            !app.hasAttemptedVerseFetch(verse.id, langCode))) {
                        _enqueueViewportVerse(index, verse, langCode);
                      }

                      final verseHeading =
                          (chapter.isChapter && multiChapter
                                  ? '${context.tr('Verse')} ${context.localizeNumbers(chapter.effectiveChapterNumber)}.${context.localizeNumbers(verse.number)}'
                                  : '${context.tr('Verse')} ${context.localizeNumbers(verse.number)}')
                              .toUpperCase();

                      if (!isReady && deferItem) {
                        return Padding(
                        key: _jumpTargetVerseId == verse.id ? _jumpTargetKey : null,
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Panel(
                            key: ValueKey('quick_read_skeleton_${verse.id}'),
                            tone: AtmaTone.meaning,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 16,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  verseHeading,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                    color: AtmaColors.headingContrast(context),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const AtmaTextSkeleton(
                                  lines: 3,
                                  lineHeight: 13,
                                  gap: 9,
                                  lastLineFraction: 0.66,
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      final strict = verse.meaningStrict(langCode).trim();
                      final meaning = strict.isNotEmpty
                          ? strict
                          : verse.meaningFor(langCode).trim();
                      final isHydrating =
                          !app.isVerseMeaningHydrated(verse.id, langCode) &&
                          (app.isVerseLoading(verse.id, langCode) ||
                              app.isScriptureLoading(widget.scripture.id) ||
                              !app.hasAttemptedVerseFetch(verse.id, langCode));
                      final animatePanel =
                          !deferItem &&
                          meaning.isNotEmpty &&
                          _revealedPanelIds.add('${verse.id}:$langCode');

                      return Padding(
                      key: _jumpTargetVerseId == verse.id ? _jumpTargetKey : null,
                        padding: const EdgeInsets.only(bottom: 12),
                        child: RepaintBoundary(
                          child: AtmaSmoothReveal(
                          key: ValueKey('quick_read_reveal_${verse.id}_$langCode'),
                            animate: animatePanel,
                            child: Panel(
                              key: ValueKey('quick_read_verse_${verse.id}'),
                              tone: AtmaTone.meaning,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 16,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    verseHeading,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                    color: AtmaColors.headingContrast(context),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  if (meaning.isNotEmpty)
                                    Text(
                                      meaning,
                                      style: TextStyle(
                                        fontSize: 16 * app.fontScale,
                                        height: 1.68,
                                        letterSpacing: 0.1,
                                        color: dark
                                            ? const Color(0xFFEDE0D6)
                                            : const Color(0xFF241710),
                                      ),
                                    )
                                  else if (isHydrating)
                                    const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 4),
                                      child: AtmaTextSkeleton(
                                        lines: 3,
                                        lineHeight: 13,
                                        gap: 9,
                                        lastLineFraction: 0.66,
                                      ),
                                    )
                                  else
                                    Text(
                                      switch (app.readingLanguage) {
                                        AppLanguage.english => 'No Content',
                                        AppLanguage.hindi =>
                                          'कोई सामग्री उपलब्ध नहीं है',
                                        AppLanguage.nepali =>
                                          'कुनै सामग्री उपलब्ध छैन',
                                      },
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontStyle: FontStyle.italic,
                                        color: AtmaColors.muted(context),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickReadLanguageHeaderDelegate extends SliverPersistentHeaderDelegate {
  _QuickReadLanguageHeaderDelegate({
    required this.child,
    required this.topGap,
    required this.height,
  });

  final Widget child;
  final double topGap;
  final double height;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return SizedBox(
      height: height,
      child: Padding(
        padding: EdgeInsets.only(top: topGap, bottom: 6),
        child: Center(child: child),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _QuickReadLanguageHeaderDelegate oldDelegate) {
    return oldDelegate.height != height ||
        oldDelegate.topGap != topGap ||
        oldDelegate.child != child;
  }
}
