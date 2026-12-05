import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../content_catalog.dart';
import '../services/dipti_credit_service.dart';
import '../ui_components.dart';
import '../widgets/access_notice.dart';
import '../widgets/atma_loading_indicator.dart';
import '../widgets/atma_skeletons.dart';
import '../widgets/ai_verse_study.dart';
import '../widgets/book_markup_view.dart';
import '../widgets/dipa_widgets.dart';
import '../widgets/reader_shared_ui.dart';
import '../widgets/scripture_approach_bar.dart';
import '../widgets/verse_note_section.dart';

/// Book-style continuous chapter reader for narrative and local scriptures
/// (such as Kathas, Lok Kathas, and prose Puranic/Itihasa texts).
///
/// Mirrors the visual hierarchy, floating language switcher, frosted bottom
/// navigation dock, TOC drawer, options menu, personal notes, Ask Acharya, and
/// full AI Vedantic explanation & Nididhyasana controls of [ReaderScreen],
/// without direct audio/listening controls.
class BookChapterScreen extends StatefulWidget {
  const BookChapterScreen({
    super.key,
    required this.app,
    required this.scriptureId,
  });

  final AppController app;
  final String scriptureId;

  @override
  State<BookChapterScreen> createState() => _BookChapterScreenState();
}

class _BookChapterScreenState extends State<BookChapterScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _drawerSearch = TextEditingController();
  final Map<int, ScrollController> _chapterScrollControllers = {};

  PageController? _pageController;
  int _currentPageIndex = 0;
  bool _isAnimatingPage = false;
  String _activeScriptureId = '';
  int _lastSettledChapterNum = 1;
  String _drawerQuery = '';
  final ValueNotifier<double> _readProgressNotifier = ValueNotifier<double>(0.0);

  AppController get app => widget.app;

  @override
  void initState() {
    super.initState();
    _initPageController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.scriptureId.isNotEmpty) {
        unawaited(app.ensureScriptureLoaded(widget.scriptureId));
      }
    });
  }

  @override
  void didUpdateWidget(covariant BookChapterScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scriptureId != widget.scriptureId) {
      _disposeScrollControllers();
      _drawerSearch.clear();
      _drawerQuery = '';
      _readProgressNotifier.value = 0.0;
      _initPageController();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.scriptureId.isNotEmpty) {
          unawaited(app.ensureScriptureLoaded(widget.scriptureId));
        }
      });
    }
  }

  @override
  void dispose() {
    _readProgressNotifier.dispose();
    _pageController?.dispose();
    _disposeScrollControllers();
    _drawerSearch.dispose();
    super.dispose();
  }

  void _initPageController() {
    _activeScriptureId = widget.scriptureId;
    final chapters = app.catalog.chaptersFor(widget.scriptureId);
    final activeNum = _resolveActiveChapterNum(chapters);
    final idx = chapters.indexWhere((c) => c.number == activeNum);
    _currentPageIndex = idx >= 0 ? idx : 0;
    _lastSettledChapterNum = activeNum;
    final old = _pageController;
    _pageController = PageController(initialPage: _currentPageIndex);
    if (old != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
  }

  void _disposeScrollControllers() {
    for (final c in _chapterScrollControllers.values) {
      c.dispose();
    }
    _chapterScrollControllers.clear();
  }

  void _registerScrollController(int chapterNum, ScrollController controller) {
    _chapterScrollControllers[chapterNum] = controller;
  }

  void _unregisterScrollController(int chapterNum) {
    _chapterScrollControllers.remove(chapterNum);
  }

  int _resolveActiveChapterNum(List<ChapterInfo> chapters) {
    if (chapters.isEmpty) return app.activeDirectChapterNumber;
    if (chapters.any((c) => c.number == app.activeDirectChapterNumber)) {
      return app.activeDirectChapterNumber;
    }
    return chapters.first.number;
  }

  void _syncExternalChapterChange(List<ChapterInfo> chapters) {
    if (chapters.isEmpty || _pageController == null) return;
    final activeNum = _resolveActiveChapterNum(chapters);
    if (activeNum == _lastSettledChapterNum) return;
    final targetIdx = chapters.indexWhere((c) => c.number == activeNum);
    if (targetIdx < 0) return;
    _lastSettledChapterNum = activeNum;
    _currentPageIndex = targetIdx;
    _readProgressNotifier.value = 0.0;
    if (_pageController!.hasClients && !_isAnimatingPage) {
      final current = _pageController!.page?.round() ?? _currentPageIndex;
      if (current != targetIdx) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_pageController!.hasClients || _isAnimatingPage) {
            return;
          }
          _pageController!.jumpToPage(targetIdx);
        });
      }
    }
  }

  void _goToChapterIndex(int targetIndex, List<ChapterInfo> chapters) {
    if (targetIndex < 0 || targetIndex >= chapters.length) return;
    final targetCh = chapters[targetIndex];
    HapticFeedback.lightImpact();
    _lastSettledChapterNum = targetCh.number;
    _currentPageIndex = targetIndex;
    _readProgressNotifier.value = 0.0;
    app.openBookChapter(widget.scriptureId, chapterNumber: targetCh.number);

    if (_pageController != null && _pageController!.hasClients) {
      _isAnimatingPage = true;
      _pageController!
          .animateToPage(
            targetIndex,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
          )
          .whenComplete(() {
            if (mounted) {
              setState(() => _isAnimatingPage = false);
            }
          });
    }
  }

  void _navigateToChapterNumber(int chapterNumber) {
    final chapters = app.catalog.chaptersFor(widget.scriptureId);
    final idx = chapters.indexWhere((c) => c.number == chapterNumber);
    if (idx >= 0) {
      _goToChapterIndex(idx, chapters);
    } else {
      app.openBookChapter(widget.scriptureId, chapterNumber: chapterNumber);
    }
  }

  void _scrollToNotes(int chapterNumber) {
    final ctrl = _chapterScrollControllers[chapterNumber];
    if (ctrl != null && ctrl.hasClients) {
      ctrl.animateTo(
        (ctrl.position.maxScrollExtent - 220).clamp(
          0.0,
          ctrl.position.maxScrollExtent,
        ),
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    }
  }

  String _effectiveReadingLanguage(Scripture scripture) {
    final preferred = app.readingLanguage.code;
    if (scripture.availableLanguages.contains(preferred)) return preferred;
    if (scripture.availableLanguages.contains(scripture.primaryLanguage)) {
      return scripture.primaryLanguage;
    }
    return scripture.availableLanguages.firstOrNull ?? preferred;
  }

  String _chapterBookmarkKey(Scripture scripture, int chapterNum) =>
      'direct:${scripture.id}:$chapterNum';

  void _toggleChapterBookmark(Scripture scripture, int chapterNum) {
    if (app.isGuest) {
      showFeatureUnavailableSheet(
        context: context,
        app: app,
        feature: RestrictedFeature.saved,
      );
      return;
    }
    final key = _chapterBookmarkKey(scripture, chapterNum);
    app.toggleSaved(key);
    showMessage(
      context,
      app.savedIds.contains(key) ? 'Chapter saved' : 'Bookmark removed',
    );
  }

  Future<void> _shareChapter(
    BuildContext context,
    Scripture scripture,
    ChapterInfo? chapter,
    String langCode,
    String rawBody,
  ) async {
    final readingLang = AppLanguage.values.firstWhere(
      (l) => l.code == langCode,
      orElse: () => app.readingLanguage,
    );
    final scTitle = scripture.titleFor(readingLang);
    final chTitle = chapter?.titleFor(readingLang) ?? '';
    final cleaned = rawBody
        .replaceAll(RegExp(r'</?[^>]+>'), ' ')
        .replaceAll(RegExp(r'\[/?SHLOKA\]', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final excerpt = cleaned.length > 280
        ? '${cleaned.substring(0, 280)}…'
        : cleaned;
    final box = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(
      ShareParams(
        text: [
          if (chTitle.isNotEmpty) '$scTitle · $chTitle' else scTitle,
          if (excerpt.isNotEmpty) excerpt,
          '— ĀtmaDīpa',
        ].join('\n\n'),
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  void _showReadingSizeSheet(BuildContext context) {
    showGlassBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => AnimatedBuilder(
        animation: app,
        builder: (context, _) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AtmaText(
                  'Reading Text Size',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 7),
                AtmaText(
                  'Adjusts book text and embedded shlokas.',
                  style: TextStyle(color: AtmaColors.muted(context)),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final size in const [
                      ('Small · लघु', .88),
                      ('Medium · मध्यम', 1.0),
                      ('Large · दीर्घ', 1.25),
                    ])
                      ChoiceChip(
                        label: AtmaText(size.$1),
                        selected: (app.fontScale - size.$2).abs() < .02,
                        onSelected: (_) => app.setFontScale(size.$2),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text('A', style: TextStyle(fontSize: 13)),
                    Expanded(
                      child: Slider(
                        value: app.fontScale.clamp(0.85, 1.45),
                        min: 0.85,
                        max: 1.45,
                        divisions: 6,
                        onChanged: app.setFontScale,
                      ),
                    ),
                    const Text(
                      'A',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _pickScripture(BuildContext context) => showGlassBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => ReaderScripturePickerSheet(
      app: app,
      currentScriptureId: widget.scriptureId,
    ),
  );

  void _jumpToChapterDialog(BuildContext context, List<ChapterInfo> chapters) {
    if (chapters.isEmpty) return;
    showGlassDialog<void>(
      context: context,
      builder: (_) => _BookJumpDialog(
        app: app,
        scriptureId: widget.scriptureId,
        chapters: chapters,
        activeChapterNum: _resolveActiveChapterNum(chapters),
        onSelectChapter: _navigateToChapterNumber,
      ),
    );
  }

  void _handleMenu(
    BuildContext context,
    String value, {
    required Scripture scripture,
    required List<ChapterInfo> chapters,
    required ChapterInfo? activeChapter,
    required int activeChapterNum,
    required String langCode,
    required String rawBody,
  }) {
    switch (value) {
      case 'jump':
        _jumpToChapterDialog(context, chapters);
      case 'listen':
        app.openBookGranthaVaani(
          scriptureId: scripture.id,
          chapterNumber: activeChapterNum,
        );
      case 'size':
        _showReadingSizeSheet(context);
      case 'font':
        showSanskritFontPicker(context, app);
      case 'note':
        _scrollToNotes(activeChapterNum);
      case 'ask':
        if (app.isLimitedAccessMode) {
          showFeatureUnavailableSheet(
            context: context,
            app: app,
            feature: RestrictedFeature.acharya,
          );
          return;
        }
        app.go(
          Destination.acharya,
          id: 'chapter:${scripture.id}:$activeChapterNum',
        );
      case 'share':
        unawaited(
          _shareChapter(context, scripture, activeChapter, langCode, rawBody),
        );
      case 'fullscreen':
        app.setFullscreen(!app.fullscreen);
      case 'settings':
        app.go(Destination.profile, id: 'all_settings');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final scripture = app.catalog.scriptures
            .where((s) => s.id == widget.scriptureId)
            .firstOrNull;
        if (scripture == null) {
          return Scaffold(
            appBar: PageHeader(title: 'Book Reader', onBack: app.back),
            body: const EmptyState(
              icon: Icons.menu_book_outlined,
              title: 'Scripture not available',
              message: 'Please select a text from the library.',
            ),
          );
        }

        final chapters = app.catalog.chaptersFor(scripture.id);
        if (_activeScriptureId != scripture.id) {
          _initPageController();
        } else {
          _syncExternalChapterChange(chapters);
        }

        final activeChapterNum = _resolveActiveChapterNum(chapters);
        final activeChapter = chapters
            .where((c) => c.number == activeChapterNum)
            .firstOrNull;
        final activeIndex = chapters.indexWhere(
          (c) => c.number == activeChapterNum,
        );
        final langCode = _effectiveReadingLanguage(scripture);
        final readingLang = AppLanguage.values.firstWhere(
          (l) => l.code == langCode,
          orElse: () => app.readingLanguage,
        );
        final rawBody = activeChapter?.bodyFor(langCode) ?? '';

        final toolbarHeight = math.max(
          60.0,
          MediaQuery.textScalerOf(context).scale(28) * 1.3 + 12,
        );
        final hasDock = chapters.isNotEmpty;
        final chapterShlokas = activeChapter == null
            ? const <Passage>[]
            : app.catalog.chapterShlokasFor(
                scripture.id,
                activeChapterNum,
                languageCode: langCode,
              );
        final hasChapterShlokas = chapterShlokas.isNotEmpty;

        return AtmaToastInset(
          extraBottom: hasDock ? (hasChapterShlokas ? 128.0 : 92.0) : 40.0,
          child: Scaffold(
            key: _scaffoldKey,
            extendBody: true,
            onDrawerChanged: (open) {
              setState(() => app.readerDrawerOpen = open);
              app.closeReaderDrawer = () =>
                  _scaffoldKey.currentState?.closeDrawer();
            },
            drawer: Drawer(
              backgroundColor: Theme.of(context).brightness == Brightness.dark
                  ? AtmaColors.surfaceDark
                  : AtmaColors.surfaceLight,
              elevation: 16,
              surfaceTintColor: Colors.transparent,
              width: math.min(MediaQuery.sizeOf(context).width * .91, 365),
              child: Container(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AtmaColors.surfaceDark
                    : AtmaColors.surfaceLight,
                child: _buildTocDrawer(
                  context,
                  scripture: scripture,
                  chapters: chapters,
                  activeChapterNum: activeChapterNum,
                  readingLang: readingLang,
                ),
              ),
            ),
            appBar: PreferredSize(
              preferredSize: Size.fromHeight(
                app.fullscreen ? 0.0 : toolbarHeight,
              ),
              child: AnimatedSlide(
                offset: app.fullscreen ? const Offset(0, -1.0) : Offset.zero,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOutCubic,
                child: AnimatedOpacity(
                  opacity: app.fullscreen ? 0.0 : 1.0,
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeInOut,
                  child: IgnorePointer(
                    ignoring: app.fullscreen,
                    child: _buildHeadingBar(
                      context,
                      scripture: scripture,
                      chapters: chapters,
                      activeChapter: activeChapter,
                      activeChapterNum: activeChapterNum,
                      langCode: langCode,
                      rawBody: rawBody,
                      toolbarHeight: toolbarHeight,
                      hasChapterShlokas: hasChapterShlokas,
                    ),
                  ),
                ),
              ),
            ),
            bottomNavigationBar: (hasDock || hasChapterShlokas)
                ? RepaintBoundary(
                    child: SafeArea(
                      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (hasChapterShlokas) ...[
                            BookApproachBar(
                              isGranthaVaani: false,
                              onSelectBookReading: () {},
                              onSelectGranthaVaani: () =>
                                  app.openBookGranthaVaani(
                                    scriptureId: scripture.id,
                                    chapterNumber: activeChapterNum,
                                  ),
                            ),
                            if (hasDock) const SizedBox(height: 8),
                          ],
                          if (hasDock)
                            _buildChapterNavDock(
                              context,
                              chapters: chapters,
                              activeIndex: activeIndex,
                              activeChapter: activeChapter,
                              activeChapterNum: activeChapterNum,
                              readingLang: readingLang,
                            ),
                        ],
                      ),
                    ),
                  )
                : null,
            body: SafeArea(
              top: false,
              bottom: false,
              child: chapters.isEmpty
                  ? (app.isScriptureLoading(scripture.id)
                        ? const SingleChildScrollView(
                            child: AtmaChapterSkeleton(),
                          )
                        : const EmptyState(
                            icon: Icons.auto_stories_outlined,
                            title: 'Chapter text coming soon',
                            message: 'The reading text for this scripture has not been added yet.',
                          ))
                  : PageView.builder(
                      key: ValueKey('book_page_view_${scripture.id}'),
                      controller: _pageController,
                      itemCount: chapters.length,
                      physics: const PageScrollPhysics(
                        parent: ClampingScrollPhysics(),
                      ),
                      onPageChanged: (newIndex) {
                        if (newIndex < 0 || newIndex >= chapters.length) return;
                        _currentPageIndex = newIndex;
                        final newCh = chapters[newIndex];
                        if (_lastSettledChapterNum != newCh.number) {
                          _lastSettledChapterNum = newCh.number;
                          _readProgressNotifier.value = 0.0;
                          if (!_isAnimatingPage) {
                            HapticFeedback.lightImpact();
                          }
                          app.openBookChapter(
                            scripture.id,
                            chapterNumber: newCh.number,
                          );
                        }
                      },
                      itemBuilder: (context, index) {
                        final ch = chapters[index];
                        return _BookChapterContentPage(
                          key: ValueKey(
                            'book_chapter_page_${scripture.id}_${ch.number}',
                          ),
                          app: app,
                          scripture: scripture,
                          chapter: ch,
                          chapters: chapters,
                          isCurrent: ch.number == activeChapterNum,
                          langCode: langCode,
                          readingLang: readingLang,
                          onRegisterScroll: _registerScrollController,
                          onUnregisterScroll: _unregisterScrollController,
                          onProgressChanged: (p) {
                            if (ch.number == activeChapterNum &&
                                (p - _readProgressNotifier.value).abs() >= 0.015) {
                              _readProgressNotifier.value = p;
                            }
                          },
                          onOpenToc: () =>
                              _scaffoldKey.currentState?.openDrawer(),
                          onScrollToNotes: () => _scrollToNotes(ch.number),
                          onToggleBookmark: () =>
                              _toggleChapterBookmark(scripture, ch.number),
                          onShare: () => _shareChapter(
                            context,
                            scripture,
                            ch,
                            langCode,
                            ch.bodyFor(langCode),
                          ),
                        );
                      },
                    ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeadingBar(
    BuildContext context, {
    required Scripture scripture,
    required List<ChapterInfo> chapters,
    required ChapterInfo? activeChapter,
    required int activeChapterNum,
    required String langCode,
    required String rawBody,
    required double toolbarHeight,
    required bool hasChapterShlokas,
  }) {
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
        onPressed: app.back,
      ),
      centerTitle: true,
      title: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => _pickScripture(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: AtmaText(
                  scripture.titleFor(app.uiLanguage),
                  translate: false,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
            ],
          ),
        ),
      ),
      actions: [
        PopupMenuButton<String>(
          key: const ValueKey('book_reader_options_menu'),
          tooltip: context.tr('Reader options'),
          icon: const Icon(Icons.more_vert_rounded),
          onSelected: (value) => _handleMenu(
            context,
            value,
            scripture: scripture,
            chapters: chapters,
            activeChapter: activeChapter,
            activeChapterNum: activeChapterNum,
            langCode: langCode,
            rawBody: rawBody,
          ),
          itemBuilder: (_) => [
            if (chapters.length > 1)
              const PopupMenuItem(
                value: 'jump',
                child: _BookMenuLabel(
                  Icons.auto_stories_outlined,
                  'Go to chapter',
                ),
              ),
            if (hasChapterShlokas)
              const PopupMenuItem(
                value: 'listen',
                child: _BookMenuLabel(
                  Icons.headphones_rounded,
                  'Listen to Shlokas',
                ),
              ),
            const PopupMenuItem(
              value: 'size',
              child: _BookMenuLabel(
                Icons.format_size_rounded,
                'Reading Text Size',
              ),
            ),
            if (scripture.hasShlokas || scripture.hasSanskrit)
              const PopupMenuItem(
                value: 'font',
                child: _BookMenuLabel(
                  Icons.font_download_outlined,
                  'Sanskrit font',
                ),
              ),
            const PopupMenuItem(
              value: 'note',
              child: _BookMenuLabel(Icons.edit_note_rounded, 'My Notes'),
            ),
            const PopupMenuItem(
              value: 'ask',
              child: _BookMenuLabel(Icons.auto_awesome_outlined, 'Ask Acharya'),
            ),
            const PopupMenuItem(
              value: 'share',
              child: _BookMenuLabel(Icons.ios_share_rounded, 'Share'),
            ),
            PopupMenuItem(
              value: 'fullscreen',
              child: _BookMenuLabel(
                app.fullscreen
                    ? Icons.fullscreen_exit_rounded
                    : Icons.fullscreen_rounded,
                app.fullscreen ? 'Exit full screen' : 'Enter full screen',
              ),
            ),
            const PopupMenuDivider(),
            const PopupMenuItem(
              value: 'settings',
              child: _BookMenuLabel(Icons.settings_outlined, 'All Settings'),
            ),
          ],
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(2),
        child: ValueListenableBuilder<double>(
          valueListenable: _readProgressNotifier,
          builder: (context, progress, _) => LinearProgressIndicator(
            value: progress,
            minHeight: 2,
            backgroundColor: AtmaColors.glassEdge(context)
                .withValues(alpha: 0.25),
            valueColor: AlwaysStoppedAnimation<Color>(AtmaColors.accent(context)),
          ),
        ),
      ),
    );
  }

  Widget _buildChapterNavDock(
    BuildContext context, {
    required List<ChapterInfo> chapters,
    required int activeIndex,
    required ChapterInfo? activeChapter,
    required int activeChapterNum,
    required AppLanguage readingLang,
  }) {
    final safeIdx = activeIndex >= 0 ? activeIndex : 0;
    final mainChaptersCount = chapters.where((c) => c.isChapter).length;
    final totalMain = mainChaptersCount > 0
        ? mainChaptersCount
        : chapters.length;
    final mainLabel = activeChapter != null && !activeChapter.isChapter
        ? activeChapter.titleFor(readingLang)
        : '${context.localizeNumbers(activeChapter?.effectiveChapterNumber ?? activeChapterNum)} / ${context.localizeNumbers(totalMain)}';

    return ReaderBottomNavDock(
      key: const ValueKey('book_chapter_navigation'),
      hasPrev: safeIdx > 0,
      hasNext: safeIdx < chapters.length - 1,
      prevTooltip: context.tr('Previous chapter'),
      nextTooltip: context.tr('Next chapter'),
      onPrev: () => _goToChapterIndex(safeIdx - 1, chapters),
      onNext: () => _goToChapterIndex(safeIdx + 1, chapters),
      onCenterTap: () => chapters.length > 1
          ? _jumpToChapterDialog(context, chapters)
          : _scaffoldKey.currentState?.openDrawer(),
      topLabel: activeChapter != null && !activeChapter.isChapter
          ? ''
          : 'Chapter',
      mainLabel: mainLabel,
      translateMainLabel: false,
    );
  }

  Widget _buildTocDrawer(
    BuildContext context, {
    required Scripture scripture,
    required List<ChapterInfo> chapters,
    required int activeChapterNum,
    required AppLanguage readingLang,
  }) {
    final query = _drawerQuery.trim().toLowerCase();
    final filtered = query.isEmpty
        ? chapters
        : chapters
              .where(
                (c) =>
                    c.titleFor(readingLang).toLowerCase().contains(query) ||
                    c.titleFor(app.uiLanguage).toLowerCase().contains(query) ||
                    c.summaryFor(readingLang).toLowerCase().contains(query) ||
                    c
                        .summaryFor(app.uiLanguage)
                        .toLowerCase()
                        .contains(query) ||
                    c
                        .sectionLabel(app.uiLanguage)
                        .toLowerCase()
                        .contains(query) ||
                    '${c.effectiveChapterNumber}'.contains(query) ||
                    c.verses.any(
                      (v) => v.matchesSearch(query, scripture: scripture),
                    ),
              )
              .toList();

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 13, 8, 16),
            color: AtmaColors.headerMass(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const BrandLogo(size: 35),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AtmaText(
                        scripture.titleFor(app.uiLanguage),
                        translate: false,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: context.tr('Close table of contents'),
                      onPressed: () => _scaffoldKey.currentState?.closeDrawer(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Builder(
                  builder: (context) {
                    final mainCount = chapters.where((c) => c.isChapter).length;
                    if (mainCount == 0) return const SizedBox.shrink();
                    return AtmaText(
                      '${context.localizeNumbers(mainCount)} ${context.tr(mainCount == 1 ? 'chapter' : 'chapters')}',
                      translate: false,
                      style: TextStyle(
                        fontSize: 12,
                        color: AtmaColors.muted(context),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: TextField(
              controller: _drawerSearch,
              onChanged: (v) => setState(() => _drawerQuery = v),
              decoration: InputDecoration(
                hintText: context.tr('Filter chapters or words'),
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _drawerQuery.isEmpty
                    ? null
                    : IconButton(
                        tooltip: context.tr('Clear filter'),
                        onPressed: () {
                          _drawerSearch.clear();
                          setState(() => _drawerQuery = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                isDense: true,
              ),
            ),
          ),
          if (query.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              child: AtmaText(
                '${filtered.length} ${context.tr(filtered.length == 1 ? 'matching chapter' : 'matching chapters')}',
                translate: false,
                style: TextStyle(
                  fontSize: 12,
                  color: AtmaColors.muted(context),
                ),
              ),
            ),
          Expanded(
            child: chapters.isEmpty && app.isScriptureLoading(scripture.id)
                ? const SingleChildScrollView(
                    child: AtmaChapterOutlineSkeleton(itemCount: 7),
                  )
                : ListView.builder(
              scrollCacheExtent: const ScrollCacheExtent.pixels(450),
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final ch = filtered[index];
                final selected = ch.number == activeChapterNum;
                final summary = ch.summaryFor(readingLang);
                return ListTile(
                  selected: selected,
                  selectedTileColor: Theme.of(context).colorScheme.primary
                      .withValues(alpha: .08),
                  leading: CircleAvatar(
                    radius: 17,
                    backgroundColor: AtmaColors.badgeMass(context),
                    foregroundColor: Theme.of(context).colorScheme.primary,
                    child: ch.isChapter
                        ? AtmaText(
                            ch.shortTag(app.uiLanguage),
                            translate: false,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          )
                        : const Icon(Icons.auto_awesome_outlined, size: 16),
                  ),
                  title: AtmaText(
                    ch.titleFor(readingLang),
                    translate: false,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: summary.isNotEmpty
                      ? AtmaText(
                          summary,
                          translate: false,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5),
                        )
                      : null,
                  trailing: selected
                      ? const Icon(Icons.check_circle_rounded, size: 18)
                      : null,
                  onTap: () {
                    FocusScope.of(context).unfocus();
                    _scaffoldKey.currentState?.closeDrawer();
                    _navigateToChapterNumber(ch.number);
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: AtmaFilledButton.icon(
              onPressed: () {
                _scaffoldKey.currentState?.closeDrawer();
                _pickScripture(context);
              },
              icon: const Icon(Icons.library_books_outlined),
              label: const AtmaText('Choose scripture'),
            ),
          ),
        ],
      ),
    );
  }
}

class _BookChapterContentPage extends StatefulWidget {
  const _BookChapterContentPage({
    super.key,
    required this.app,
    required this.scripture,
    required this.chapter,
    required this.chapters,
    required this.isCurrent,
    required this.langCode,
    required this.readingLang,
    required this.onRegisterScroll,
    required this.onUnregisterScroll,
    required this.onProgressChanged,
    required this.onOpenToc,
    required this.onScrollToNotes,
    required this.onToggleBookmark,
    required this.onShare,
  });

  final AppController app;
  final Scripture scripture;
  final ChapterInfo chapter;
  final List<ChapterInfo> chapters;
  final bool isCurrent;
  final String langCode;
  final AppLanguage readingLang;
  final void Function(int chapterNum, ScrollController controller)
  onRegisterScroll;
  final void Function(int chapterNum) onUnregisterScroll;
  final ValueChanged<double> onProgressChanged;
  final VoidCallback onOpenToc;
  final VoidCallback onScrollToNotes;
  final VoidCallback onToggleBookmark;
  final VoidCallback onShare;

  @override
  State<_BookChapterContentPage> createState() =>
      _BookChapterContentPageState();
}

class _BookChapterContentPageState extends State<_BookChapterContentPage>
    with AutomaticKeepAliveClientMixin {
  late final ScrollController _scrollController;
  Timer? _scrollDebounce;
  bool _isActivelyScrolling = false;
  bool _sawTop = false;
  bool _recordedRead = false;

  @override
  bool get wantKeepAlive => widget.isCurrent;

  String get _scrollOffsetKey =>
      'book:${widget.scripture.id}:ch${widget.chapter.number}';

  @override
  void initState() {
    super.initState();
    final savedOffset = widget.app.getScrollOffset(_scrollOffsetKey);
    final initialOffset = savedOffset > 0 ? savedOffset : 0.0;
    _sawTop = initialOffset <= 48.0;
    _scrollController = ScrollController(initialScrollOffset: initialOffset);
    widget.onRegisterScroll(widget.chapter.number, _scrollController);
    WidgetsBinding.instance.addPostFrameCallback((_) => _flushScrollState());
  }

  @override
  void didUpdateWidget(covariant _BookChapterContentPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isCurrent != widget.isCurrent) {
      updateKeepAlive();
    }
    if (oldWidget.chapter.number != widget.chapter.number ||
        oldWidget.scripture.id != widget.scripture.id) {
      _recordedRead = false;
      _scrollDebounce?.cancel();
      _sawTop =
          !_scrollController.hasClients ||
          _scrollController.position.pixels <=
              _scrollController.position.minScrollExtent + 48.0;
      WidgetsBinding.instance.addPostFrameCallback((_) => _flushScrollState());
    } else if (!oldWidget.isCurrent && widget.isCurrent) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _flushScrollState());
    }
  }

  @override
  void dispose() {
    _scrollDebounce?.cancel();
    if (_scrollController.hasClients) {
      final px = _scrollController.position.pixels;
      if (px >= 0) {
        widget.app.saveScrollOffset(_scrollOffsetKey, px);
      }
    }
    widget.onUnregisterScroll(widget.chapter.number);
    _scrollController.dispose();
    super.dispose();
  }

  void _scheduleScrollSettle() {
    _scrollDebounce?.cancel();
    _scrollDebounce = Timer(const Duration(milliseconds: 160), () {
      if (!mounted) return;
      _isActivelyScrolling = false;
      _flushScrollState();
    });
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification is ScrollStartNotification) {
      _isActivelyScrolling = true;
      _scrollDebounce?.cancel();
    } else if (notification is ScrollUpdateNotification) {
      _isActivelyScrolling = true;
      _scheduleScrollSettle();
    } else if (notification is ScrollEndNotification) {
      _isActivelyScrolling = false;
      _scrollDebounce?.cancel();
      _flushScrollState();
    }
    return false;
  }

  void _flushScrollState() {
    if (!mounted || !_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (!pos.hasContentDimensions) return;

    if (pos.pixels >= 0) {
      widget.app.saveScrollOffset(_scrollOffsetKey, pos.pixels);
    }

    final progress = pos.maxScrollExtent <= 0
        ? 1.0
        : (pos.pixels / pos.maxScrollExtent).clamp(0.0, 1.0);
    widget.onProgressChanged(progress);

    if (pos.pixels <= pos.minScrollExtent + 48.0) {
      _sawTop = true;
    }

    if (!widget.isCurrent || _recordedRead) return;
    final blocks = widget.app.catalog.readingBlocksForChapter(
      widget.scripture.id,
      widget.chapter.number,
    );
    final hasContent = blocks.isNotEmpty || widget.chapter.hasBodyText;
    if (!hasContent) return;

    if ((pos.maxScrollExtent <= 4.0 ||
        (_sawTop && pos.pixels >= pos.maxScrollExtent - 80.0))) {
      _recordedRead = true;
      widget.app.markDirectChapterRead(
        widget.scripture,
        widget.chapter.number,
        unitCount: math.max(1, blocks.length),
      );
    }
  }

  String _combinedExcerpt(String rawBody, List<ReadingBlock> blocks) {
    final buf = StringBuffer();
    if (rawBody.trim().isNotEmpty) {
      buf.writeln(rawBody.trim());
    }
    for (final b in blocks.take(8)) {
      final t = b.textFor(widget.langCode);
      if (t.trim().isNotEmpty) buf.writeln(t.trim());
    }
    return buf.toString().trim();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final app = widget.app;
    final scripture = widget.scripture;
    final chapter = widget.chapter;
    final langCode = widget.langCode;
    final readingLang = widget.readingLang;

    final rawBody = chapter.bodyFor(langCode);
    final bodySegments = parseBookMarkup(rawBody);
    final blocks = app.catalog.readingBlocksForChapter(
      scripture.id,
      chapter.number,
    );
    final chapterShlokas = app.catalog.chapterShlokasFor(
      scripture.id,
      chapter.number,
      languageCode: langCode,
    );


    void playShloka(Passage verse) {
      final isActive =
          (app.isChanting || app.isChantProcessing) &&
          app.activeChantingVerseId == verse.id;
      if (isActive) {
        unawaited(app.stopChant());
        return;
      }
      unawaited(() async {
        if (app.requiresDipaForChant) {
          final ok = await confirmDipaOffering(
            context: context,
            app: app,
            action: DiptiAction.shlokaRecitation,
            onContinueWithDeviceTts: () async {
              final error = await app.playVerseWithDeviceTts(verse);
              if (error != null && context.mounted) {
                showMessage(context, error, icon: Icons.volume_off_rounded);
              }
            },
          );
          if (!ok || !context.mounted) return;
        }
        final error = await app.playVerseChant(verse);
        if (error != null && context.mounted) {
          showMessage(context, error, icon: Icons.volume_off_rounded);
        }
      }());
    }

    final isLoading = app.isScriptureLoading(scripture.id);
    final noteId = 'book:${scripture.id}:ch${chapter.number}';
    final bookmarkKey = 'direct:${scripture.id}:${chapter.number}';
    final isBookmarked = app.savedIds.contains(bookmarkKey);
    final hasNote = app.hasVerseNote(noteId);

    final languageOptions = StudyLanguagePill.optionsFor(scripture);
    final showLanguageSwitcher =
        scripture.isCoreVedanta || languageOptions.length > 1;
    final switcherTopGap = app.fullscreen
        ? math.max(12.0, MediaQuery.paddingOf(context).top + 6.0)
        : 8.0;
    final pillHeight = math.max(
      38.0,
      MediaQuery.textScalerOf(context).scale(12.5) * 1.3 + 20.0,
    );
    final switcherHeaderHeight = switcherTopGap + pillHeight + 6.0;

    final mainChaptersCount = widget.chapters.where((c) => c.isChapter).length;
    final headerLabel = !chapter.isChapter
        ? chapter.titleFor(readingLang)
        : (mainChaptersCount > 1
              ? 'Chapter ${chapter.effectiveChapterNumber} of $mainChaptersCount'
              : 'Chapter ${chapter.effectiveChapterNumber}');

    final reflectionText = chapter.vedanticReflectionFor(langCode);
    final excerpt = _combinedExcerpt(rawBody, blocks);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780),
        child: NotificationListener<ScrollNotification>(
          onNotification: _handleScrollNotification,
          child: CustomScrollView(
            key: PageStorageKey<String>('book_storage_$noteId'),
            controller: _scrollController,
            scrollCacheExtent: const ScrollCacheExtent.pixels(500),
            physics: AtmaScrollPhysics.elastic,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Sub-header row immediately below AppBar (matches ReaderScreen)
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
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                      ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: AtmaText(
                                          headerLabel,
                                          translate: chapter.isChapter,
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
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (chapterShlokas.isNotEmpty)
                                IconButton(
                                  key: ValueKey(
                                    'book_listen_shlokas_ch${chapter.number}',
                                  ),
                                  tooltip: context.tr('Listen to Shlokas'),
                                  onPressed: () => app.openBookGranthaVaani(
                                    scriptureId: scripture.id,
                                    chapterNumber: chapter.number,
                                  ),
                                  icon: Icon(
                                    Icons.headphones_rounded,
                                    color: AtmaColors.accent(context),
                                    size: 23,
                                  ),
                                ),
                              if (hasNote)
                                IconButton(
                                  tooltip: context.tr('My Notes'),
                                  onPressed: widget.onScrollToNotes,
                                  icon: Icon(
                                    Icons.edit_note_rounded,
                                    color: AtmaTone.contemplation.accent(
                                      context,
                                    ),
                                    size: 24,
                                  ),
                                ),
                              IconButton(
                                tooltip: isBookmarked
                                    ? context.tr('Remove bookmark')
                                    : context.tr('Bookmark'),
                                onPressed: widget.onToggleBookmark,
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
                        ],
                      ),
                    ),
                    // Chapter Heading Card / Header
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 4,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AtmaText(
                            chapter.titleFor(readingLang),
                            translate: false,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  height: 1.32,
                                  color: AtmaColors.headingContrast(context),
                                ),
                          ),
                          if (chapter.summaryFor(readingLang).isNotEmpty) ...[
                            const SizedBox(height: 8),
                            AtmaText(
                              chapter.summaryFor(readingLang),
                              translate: false,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.55,
                                fontStyle: FontStyle.italic,
                                color: AtmaColors.muted(context),
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: Divider(
                                  color: AtmaColors.glassEdge(context),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Text(
                                  '✦',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AtmaColors.accent(context)
                                        .withValues(alpha: 0.75),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Divider(
                                  color: AtmaColors.glassEdge(context),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (showLanguageSwitcher)
              SliverPersistentHeader(
                pinned: true,
                delegate: PinnedLanguageSwitcherDelegate(
                  topGap: switcherTopGap,
                  height: switcherHeaderHeight,
                  child: StudyLanguagePill(
                    app: app,
                    scripture: scripture,
                    pillKey: ValueKey('book_study_language_switcher_$noteId'),
                    itemKeyPrefix: 'book_lang',
                  ),
                ),
              ),
            if (isLoading && bodySegments.isEmpty && blocks.isEmpty)
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(18, 12, 18, 48),
                sliver: SliverToBoxAdapter(child: AtmaChapterSkeleton()),
              )
            else if (bodySegments.isEmpty && blocks.isEmpty)
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(18, 12, 18, 48),
                sliver: SliverToBoxAdapter(
                  child: EmptyState(
                    icon: Icons.auto_stories_outlined,
                    title: 'Chapter text coming soon',
                    message: 'The reading text for this chapter has not been added yet.',
                  ),
                ),
              )
            else ...[
              () {
                final shlokaBuckets = <String, List<Passage>>{};
                for (final shloka in chapterShlokas) {
                  final key = shloka.original.trim();
                  if (key.isNotEmpty) {
                    (shlokaBuckets[key] ??= <Passage>[]).add(shloka);
                  }
                }
                final segmentVerses = <int, Passage?>{};
                final blockVerses = <int, Passage?>{};
                Passage? takeShloka(String text) {
                  final bucket = shlokaBuckets[text.trim()];
                  if (bucket == null || bucket.isEmpty) return null;
                  return bucket.removeAt(0);
                }
                Widget buildSegmentWidget(
                  BookContentSegment seg,
                  Passage? verse,
                ) {
                  final isVerse =
                      seg.kind == BookSegmentKind.shloka ||
                      seg.kind == BookSegmentKind.mantra;
                  final Widget child;
                  if (isVerse) {
                    child = AnimatedBuilder(
                      animation: Listenable.merge([app.speechService, app]),
                      builder: (context, _) {
                        final isPlaying =
                            verse != null &&
                            app.isChanting &&
                            app.activeChantingVerseId == verse.id;
                        final isProcessing =
                            verse != null &&
                            app.isChantProcessing &&
                            app.activeChantingVerseId == verse.id;
                        return BookSegmentWidget(
                          segment: seg,
                          fontScale: app.fontScale,
                          sanskritFont: app.sanskritFont,
                          isPlaying: isPlaying,
                          isProcessing: isProcessing,
                          onPlay: verse != null
                              ? () => playShloka(verse)
                              : null,
                        );
                      },
                    );
                  } else {
                    child = BookSegmentWidget(
                      segment: seg,
                      fontScale: app.fontScale,
                      sanskritFont: app.sanskritFont,
                    );
                  }
                  return Padding(
                    padding: EdgeInsets.only(bottom: isVerse ? 20 : 16),
                    child: RepaintBoundary(
                      child: AtmaSmoothReveal(
                        animate: !_isActivelyScrolling,
                        child: child,
                      ),
                    ),
                  );
                }

                return SliverMainAxisGroup(
                  slivers: [
                    if (bodySegments.isNotEmpty)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                        sliver: bodySegments.length <= 12
                            ? SliverToBoxAdapter(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    for (var i = 0; i < bodySegments.length; i++)
                                      buildSegmentWidget(
                                        bodySegments[i],
                                        segmentVerses.putIfAbsent(i, () {
                                          final seg = bodySegments[i];
                                          return (seg.kind ==
                                                      BookSegmentKind.shloka ||
                                                  seg.kind ==
                                                      BookSegmentKind.mantra)
                                              ? takeShloka(seg.text)
                                              : null;
                                        }),
                                      ),
                                  ],
                                ),
                              )
                            : SliverList.builder(
                                addAutomaticKeepAlives: false,
                                addRepaintBoundaries: true,
                                itemCount: bodySegments.length,
                                itemBuilder: (context, index) {
                                  final seg = bodySegments[index];
                                  final verse = segmentVerses.putIfAbsent(
                                    index,
                                    () => (seg.kind == BookSegmentKind.shloka ||
                                            seg.kind == BookSegmentKind.mantra)
                                        ? takeShloka(seg.text)
                                        : null,
                                  );
                                  return buildSegmentWidget(seg, verse);
                                },
                              ),
                      ),
                    if (blocks.isNotEmpty)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 0),
                        sliver: SliverList.builder(
                          addAutomaticKeepAlives: false,
                          addRepaintBoundaries: true,
                          itemCount: blocks.length,
                          itemBuilder: (context, index) {
                            final block = blocks[index];
                            final blockVerse = blockVerses.putIfAbsent(index, () {
                              final shlokaSourceText =
                                  (block.blockType == 'EMBEDDED_SHLOKA' ||
                                      block.blockType == 'PHALASHRUTI')
                                  ? (block.sanskritText.trim().isNotEmpty
                                        ? block.sanskritText
                                        : block.textFor(langCode))
                                  : block.sanskritText;
                              return shlokaSourceText.trim().isNotEmpty
                                  ? takeShloka(shlokaSourceText)
                                  : null;
                            });
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: RepaintBoundary(
                                child: AtmaSmoothReveal(
                                  animate: !_isActivelyScrolling,
                                  child: _BookReadingBlock(
                                    block: block,
                                    langCode: langCode,
                                    fontScale: app.fontScale,
                                    sanskritFont: app.sanskritFont,
                                    speechListenable: Listenable.merge([
                                      app.speechService,
                                      app,
                                    ]),
                                    shlokaVerse: blockVerse,
                                    isVersePlaying: (verse) =>
                                        app.isChanting &&
                                        app.activeChantingVerseId == verse.id,
                                    isVerseProcessing: (verse) =>
                                        app.isChantProcessing &&
                                        app.activeChantingVerseId == verse.id,
                                    onPlayVerse: playShloka,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                );
              }(),
            ],
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 132),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Text(
                        '॥ ॐ ॥',
                        style: TextStyle(
                          fontSize: 14,
                          letterSpacing: 2,
                          color: AtmaColors.accent(context)
                              .withValues(alpha: 0.65),
                        ),
                      ),
                    ),

                    // --- End-of-Chapter Vedantic Explanation + ALL AI Options ---
                    const SectionLabel(
                      'Commentary & Vedantic Purport',
                      tone: AtmaTone.wisdom,
                      padding: EdgeInsets.only(top: 26, bottom: 10),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (reflectionText.isNotEmpty) ...[
                            CleanCommentaryView(
                              text: reflectionText,
                              fontSize: 16,
                              lineHeight: 1.65,
                            ),
                            const SizedBox(height: 16),
                          ] else if (isLoading) ...[
                            const AtmaTextSkeleton(
                              lines: 3,
                              lastLineFraction: 0.72,
                            ),
                            const SizedBox(height: 16),
                          ],
                          AiVerseStudy.chapter(
                            key: ValueKey(
                              'book_commentary:$noteId:${app.readingLanguage.code}:${app.provider}:${app.model}',
                            ),
                            app: app,
                            scripture: scripture,
                            chapter: chapter,
                            chapterBodyExcerpt: excerpt,
                          ),
                        ],
                      ),
                    ),

                    // --- Nididhyāsana / Contemplation AI Section ---
                    const SectionLabel(
                      'Nididhyāsana',
                      tone: AtmaTone.contemplation,
                      padding: EdgeInsets.only(top: 24, bottom: 10),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AtmaText(
                            switch (app.readingLanguage) {
                              AppLanguage.english => 'शान्तेन चेतसा विचारय · Turn awareness within and abide as the silent witness.',
                              AppLanguage.hindi => 'शान्तेन चेतसा विचारय · जागरूकता को भीतर मोड़ें और मौन साक्षी रूप में स्थित रहें।',
                              AppLanguage.nepali => 'शान्तेन चेतसा विचारय · चेतनालाई भित्र फर्काउनुहोस् र मौन साक्षीका रूपमा स्थित रहनुहोस्।',
                            },
                            translate: false,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.5,
                              fontStyle: FontStyle.italic,
                              color: AtmaColors.muted(context),
                            ),
                          ),
                          const SizedBox(height: 16),
                          AiVerseStudy.chapter(
                            key: ValueKey(
                              'book_practice:$noteId:${app.readingLanguage.code}:${app.provider}:${app.model}',
                            ),
                            app: app,
                            scripture: scripture,
                            chapter: chapter,
                            chapterBodyExcerpt: excerpt,
                            contemplation: true,
                          ),
                        ],
                      ),
                    ),

                    // --- Personal Reflection Notes ---
                    const SizedBox(height: 18),
                    VerseNoteSection.chapter(
                      key: ValueKey('book_note_$noteId'),
                      app: app,
                      noteId: noteId,
                    ),

                    // --- Ask Acharya ---
                    const SizedBox(height: 22),
                    Align(
                      alignment: Alignment.center,
                      child: AtmaFilledButton.icon(
                        key: ValueKey('book_ask_acharya_$noteId'),
                        onPressed: () {
                          if (app.isLimitedAccessMode) {
                            showFeatureUnavailableSheet(
                              context: context,
                              app: app,
                              feature: RestrictedFeature.acharya,
                            );
                            return;
                          }
                          app.go(
                            Destination.acharya,
                            id: 'chapter:${scripture.id}:${chapter.number}',
                          );
                        },
                        icon: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 18,
                        ),
                        label: const AtmaText('Ask Acharya'),
                      ),
                    ),

                    // --- Share Chapter / Section ---
                    const SizedBox(height: 22),
                    OutlinedButton.icon(
                      key: ValueKey('book_share_$noteId'),
                      onPressed: widget.onShare,
                      icon: const Icon(Icons.ios_share_rounded, size: 19),
                      label: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: AtmaText(
                          chapter.isChapter ? 'Share Chapter' : 'Share Section',
                        ),
                      ),
                    ),
                  ],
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

class _BookReadingBlock extends StatefulWidget {
  const _BookReadingBlock({
    required this.block,
    required this.langCode,
    required this.fontScale,
    required this.sanskritFont,
    required this.speechListenable,
    required this.shlokaVerse,
    required this.isVersePlaying,
    required this.isVerseProcessing,
    required this.onPlayVerse,
  });

  final ReadingBlock block;
  final String langCode;
  final double fontScale;
  final String sanskritFont;
  final Listenable speechListenable;
  final Passage? shlokaVerse;
  final bool Function(Passage verse) isVersePlaying;
  final bool Function(Passage verse) isVerseProcessing;
  final ValueChanged<Passage> onPlayVerse;

  @override
  State<_BookReadingBlock> createState() => _BookReadingBlockState();
}

class _BookReadingBlockState extends State<_BookReadingBlock> {
  bool _noteExpanded = false;

  @override
  Widget build(BuildContext context) {
    final text = widget.block.textFor(widget.langCode);
    final note = widget.block.vedanticNoteFor(widget.langCode);
    final verse = widget.shlokaVerse;

    Widget mainWidget;
    switch (widget.block.blockType) {
      case 'HEADING':
        mainWidget = BookSegmentWidget(
          segment: BookContentSegment(BookSegmentKind.heading, text),
          fontScale: widget.fontScale,
          sanskritFont: widget.sanskritFont,
        );
      case 'EMBEDDED_SHLOKA':
      case 'PHALASHRUTI':
        final shlokaText = widget.block.sanskritText.trim().isNotEmpty
            ? widget.block.sanskritText
            : text;
        mainWidget = AnimatedBuilder(
          animation: widget.speechListenable,
          builder: (context, _) => BookSegmentWidget(
            segment: BookContentSegment(BookSegmentKind.shloka, shlokaText),
            transliteration: widget.block.transliteration,
            meaning: widget.block.sanskritText.trim().isNotEmpty ? text : '',
            fontScale: widget.fontScale,
            sanskritFont: widget.sanskritFont,
            isPlaying: verse != null && widget.isVersePlaying(verse),
            isProcessing: verse != null && widget.isVerseProcessing(verse),
            onPlay: verse != null ? () => widget.onPlayVerse(verse) : null,
          ),
        );
      case 'DIALOGUE':
        mainWidget = BookSegmentWidget(
          segment: BookContentSegment(BookSegmentKind.dialogue, text),
          fontScale: widget.fontScale,
          sanskritFont: widget.sanskritFont,
        );
      case 'MORAL':
        mainWidget = BookSegmentWidget(
          segment: BookContentSegment(
            BookSegmentKind.note,
            text,
            label: 'MORAL',
          ),
          fontScale: widget.fontScale,
          sanskritFont: widget.sanskritFont,
        );
      default:
        mainWidget = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.block.sanskritText.trim().isNotEmpty) ...[
              AnimatedBuilder(
                animation: widget.speechListenable,
                builder: (context, _) => BookSegmentWidget(
                  segment: BookContentSegment(
                    BookSegmentKind.shloka,
                    widget.block.sanskritText,
                  ),
                  transliteration: widget.block.transliteration,
                  fontScale: widget.fontScale,
                  sanskritFont: widget.sanskritFont,
                  isPlaying: verse != null && widget.isVersePlaying(verse),
                  isProcessing:
                      verse != null && widget.isVerseProcessing(verse),
                  onPlay: verse != null
                      ? () => widget.onPlayVerse(verse)
                      : null,
                ),
              ),
              if (text.trim().isNotEmpty) const SizedBox(height: 16),
            ],
            if (text.trim().isNotEmpty)
              BookMarkupView(
                rawText: text,
                fontScale: widget.fontScale,
                sanskritFont: widget.sanskritFont,
              ),
          ],
        );
    }

    if (note.isEmpty) return mainWidget;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        mainWidget,
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _noteExpanded = !_noteExpanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.auto_awesome_outlined,
                    size: 14,
                    color: AtmaColors.accent(context),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    _noteExpanded ? 'Hide Vedantic Note' : 'Vedantic Note',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AtmaColors.accent(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_noteExpanded)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: BookSegmentWidget(
              segment: BookContentSegment(BookSegmentKind.note, note),
              fontScale: widget.fontScale * 0.94,
              sanskritFont: widget.sanskritFont,
            ),
          ),
      ],
    );
  }
}

class _BookMenuLabel extends StatelessWidget {
  const _BookMenuLabel(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 19, color: Theme.of(context).colorScheme.primary),
      const SizedBox(width: 13),
      Flexible(child: AtmaText(label, style: const TextStyle(fontSize: 14))),
    ],
  );
}

class _BookJumpDialog extends StatefulWidget {
  const _BookJumpDialog({
    required this.app,
    required this.scriptureId,
    required this.chapters,
    required this.activeChapterNum,
    required this.onSelectChapter,
  });

  final AppController app;
  final String scriptureId;
  final List<ChapterInfo> chapters;
  final int activeChapterNum;
  final ValueChanged<int> onSelectChapter;

  @override
  State<_BookJumpDialog> createState() => _BookJumpDialogState();
}

class _BookJumpDialogState extends State<_BookJumpDialog> {
  late int selectedChapter = widget.activeChapterNum;

  @override
  Widget build(BuildContext context) {
    final scripture = widget.app.catalog.scripture(widget.scriptureId);
    final dialogLang = widget.app.uiLanguage != AppLanguage.english
        ? widget.app.uiLanguage
        : widget.app.readingLanguage;

    return AlertDialog(
      title: const AtmaText('Go to chapter'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AtmaText(
              scripture.titleFor(dialogLang),
              translate: false,
              style: TextStyle(color: AtmaColors.muted(context)),
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<int>(
              initialValue:
                  widget.chapters.any((c) => c.number == selectedChapter)
                  ? selectedChapter
                  : widget.chapters.first.number,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: widget.chapters.any((c) => !c.isChapter)
                    ? context.tr('Section')
                    : context.tr('Chapter'),
              ),
              items: widget.chapters
                  .map(
                    (c) => DropdownMenuItem(
                      value: c.number,
                      child: AtmaText(
                        c.isChapter
                            ? '${c.shortTag(dialogLang)} · ${c.titleFor(dialogLang)}'
                            : c.titleFor(dialogLang),
                        translate: false,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => selectedChapter = v);
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const AtmaText('Cancel'),
        ),
        AtmaFilledButton(
          onPressed: () {
            Navigator.pop(context);
            widget.onSelectChapter(selectedChapter);
          },
          child: const AtmaText('Go to chapter'),
        ),
      ],
    );
  }
}
