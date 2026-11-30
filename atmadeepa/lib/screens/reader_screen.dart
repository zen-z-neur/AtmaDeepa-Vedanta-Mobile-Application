import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../content_catalog.dart';
import '../services/dipti_credit_service.dart';
import '../ui_components.dart';
import '../widgets/access_notice.dart';
import '../widgets/ai_verse_study.dart';
import '../widgets/dipa_widgets.dart';
import '../widgets/quick_read_view.dart';
import '../widgets/reader_shared_ui.dart';
import '../widgets/scripture_approach_bar.dart';
import '../widgets/verse_note_section.dart';
import '../widgets/voice_engine_settings.dart';
import 'sangha_screens.dart';

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key, required this.app});
  final AppController app;
  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  // The fixture's broad thematic flag also marks many related teaching verses.
  // Reserve this badge for the four principal Upanishadic mahavakyas themselves.
  static const _classicalMahavakyaVerseIds = <String>{
    'aitareya_3_3',
    'brihadaranyaka_1_4_10',
    'chandogya_6_8_7',
    'mandukya_2',
  };

  final scaffold = GlobalKey<ScaffoldState>();
  final _quickReadKey = GlobalKey<QuickReadViewState>();
  final drawerSearch = TextEditingController();
  final readerIsScrolling = ValueNotifier<bool>(false);
  PageStorageBucket _sessionBucket = PageStorageBucket();
  PageController? _pageController;
  int _currentPageIndex = 0;
  bool _isAnimatingPage = false;
  String _activeScriptureId = '';
  String? _pendingVerseId;
  String _lastSettledVerseId = '';
  final Map<String, ScrollController> _verseScrollControllers = {};
  String lastId = '', drawerQuery = '';
  AppLanguage? lastLanguage;
  int? selectedWord;
  AppController get app => widget.app;

  @override
  void initState() {
    super.initState();
    lastId = widget.app.currentId;
    lastLanguage = widget.app.readingLanguage;
    _activeScriptureId = widget.app.currentScripture.id;
    final verses = widget.app.catalog.versesFor(_activeScriptureId);
    final idx = verses.indexWhere((v) => v.id == widget.app.currentId);
    _currentPageIndex = idx >= 0 ? idx : 0;
    _lastSettledVerseId = widget.app.currentId;
    _pendingVerseId = null;
    _pageController = PageController(initialPage: _currentPageIndex);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.app.fetchVerseForLanguage(
        widget.app.currentId,
        widget.app.readingLanguage.code,
      );
      widget.app.preloadAdjacentVerses(widget.app.currentId);
    });
  }

  @override
  void dispose() {
    readerIsScrolling.dispose();
    _pageController?.dispose();
    for (final controller in _verseScrollControllers.values) {
      controller.dispose();
    }
    _verseScrollControllers.clear();
    drawerSearch.dispose();
    widget.app.clearVerseScrollOffsets();
    super.dispose();
  }

  void _registerVerseScrollController(
    String verseId,
    ScrollController controller,
  ) {
    _verseScrollControllers[verseId] = controller;
  }

  void _unregisterVerseScrollController(String verseId) {
    _verseScrollControllers.remove(verseId);
  }

  void _scrollToNotes() {
    final currentController = _verseScrollControllers[app.currentId];
    if (currentController != null && currentController.hasClients) {
      currentController.animateTo(
        currentController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _toggleVerseBookmark(Passage verse) {
    if (app.isGuest) {
      showFeatureUnavailableSheet(
        context: context,
        app: app,
        feature: RestrictedFeature.saved,
      );
      return;
    }
    app.toggleSaved(verse.id);
    showMessage(
      context,
      app.savedIds.contains(verse.id) ? 'Verse saved' : 'Bookmark removed',
    );
  }

  void _onSelectApproachMode(ScriptureReadingMode mode) {
    if (mode == app.readerMode) return;
    if (mode == ScriptureReadingMode.granthaVaani) {
      app.openGranthaVaaniFromReader(
        scriptureId: app.current.scriptureId,
        verseId: app.currentId,
      );
      return;
    }
    if (mode == ScriptureReadingMode.verseReading) {
      final verses = app.catalog.versesFor(app.current.scriptureId);
      final idx = verses.indexWhere((v) => v.id == app.currentId);
      final safeIdx = idx >= 0 ? idx : 0;
      final oldController = _pageController;
      _currentPageIndex = safeIdx;
      _lastSettledVerseId = app.currentId;
      _pendingVerseId = null;
      _pageController = PageController(initialPage: safeIdx);
      if (oldController != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          oldController.dispose();
        });
      }
    }
    app.setReaderMode(mode);
  }

  void _goToAdjacentPage(int delta) {
    if (_pageController == null ||
        !_pageController!.hasClients ||
        _isAnimatingPage) {
      return;
    }
    final verses = app.catalog.versesFor(app.current.scriptureId);
    final target = _currentPageIndex + delta;
    if (target >= 0 && target < verses.length) {
      HapticFeedback.lightImpact();
      _isAnimatingPage = true;
      _currentPageIndex = target;
      final targetVerse = verses[target];
      _pendingVerseId = targetVerse.id;
      _pageController!
          .animateToPage(
            target,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
          )
          .whenComplete(() {
            if (mounted) {
              setState(() {
                _isAnimatingPage = false;
              });
            }
          });
    }
  }

  @override
  Widget build(BuildContext context) {
    final verse = app.current, scripture = app.currentScripture;
    final chapters = app.catalog.chaptersFor(scripture.id);
    final verses = app.catalog.versesFor(scripture.id);
    final currentIndex = verses.indexWhere((v) => v.id == verse.id);
    final safeIndex = currentIndex >= 0 ? currentIndex : 0;

    if (_pageController == null || _activeScriptureId != scripture.id) {
      final oldController = _pageController;
      _currentPageIndex = safeIndex;
      _activeScriptureId = scripture.id;
      _lastSettledVerseId = verse.id;
      _pendingVerseId = null;
      _pageController = PageController(initialPage: _currentPageIndex);
      _sessionBucket = PageStorageBucket();
      widget.app.clearVerseScrollOffsets();
      if (oldController != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          oldController.dispose();
        });
      }
    } else if (_pendingVerseId == null && _lastSettledVerseId != verse.id) {
      // Verse changed externally (e.g. chapter drawer, jump dialog, search, acharya).
      _lastSettledVerseId = verse.id;
      _currentPageIndex = safeIndex;
      if (_pageController!.hasClients && !_isAnimatingPage) {
        final current = _pageController!.page?.round() ?? _currentPageIndex;
        if (current != safeIndex) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || !_pageController!.hasClients || _isAnimatingPage) {
              return;
            }
            final current = _pageController!.page?.round() ?? _currentPageIndex;
            if (current != safeIndex) {
              _pageController!.jumpToPage(safeIndex);
            }
          });
        }
      }
    }

    if (lastId != verse.id || lastLanguage != app.readingLanguage) {
      final idChanged = lastId != verse.id;
      final targetVerseId = verse.id;
      final targetLangCode = app.readingLanguage.code;
      lastId = verse.id;
      lastLanguage = app.readingLanguage;
      if (idChanged) {
        selectedWord = null;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        app.fetchVerseForLanguage(targetVerseId, targetLangCode);
        app.preloadAdjacentVerses(targetVerseId);
      });
    }
    final toolbarHeight = math.max(
      60.0,
      MediaQuery.textScalerOf(context).scale(28) * 1.3 + 12,
    );

    final isQuickRead = app.readerMode == ScriptureReadingMode.quickRead;
    final showChapterDock = isQuickRead && chapters.length > 1;
    final languageOptions = _studyLanguageOptions(scripture);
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

    return PageStorage(
      bucket: _sessionBucket,
      child: AtmaToastInset(
        extraBottom: (isQuickRead && !showChapterDock) ? 74.0 : 122.0,
        child: Scaffold(
          key: scaffold,
          extendBody: true,
          onDrawerChanged: (open) {
            setState(() => app.readerDrawerOpen = open);
            app.closeReaderDrawer = () => scaffold.currentState?.closeDrawer();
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
              child: _tableOfContents(context, scripture, chapters),
            ),
          ),
          bottomNavigationBar: RepaintBoundary(
            child: SafeArea(
              minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ScriptureApproachBar(
                    current: app.readerMode == ScriptureReadingMode.granthaVaani
                        ? ScriptureReadingMode.verseReading
                        : app.readerMode,
                    onSelect: _onSelectApproachMode,
                  ),
                  if (!isQuickRead) ...[
                    const SizedBox(height: 8),
                    _verseNavigation(context, chapters.length),
                  ] else if (showChapterDock) ...[
                    const SizedBox(height: 8),
                    _chapterNavigation(context, chapters),
                  ],
                ],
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
                  child: _buildHeadingBar(context, scripture, toolbarHeight),
                ),
              ),
            ),
          ),
          body: SafeArea(
            top: false,
            bottom: false,
            child: isQuickRead
                ? QuickReadView(
                    key: _quickReadKey,
                    app: app,
                    scripture: scripture,
                    chapters: chapters,
                    onOpenToc: () => scaffold.currentState?.openDrawer(),
                    onBookmarkVerse: () => _toggleVerseBookmark(verse),
                    languageSwitcher: showLanguageSwitcher
                        ? _verseStudyLanguageSwitcher(
                            context,
                            scripture: scripture,
                          )
                        : null,
                    languageSwitcherHeight: showLanguageSwitcher
                        ? switcherHeaderHeight
                        : 0,
                  )
                : PageView.builder(
              key: ValueKey('reader_page_view_${scripture.id}'),
              controller: _pageController,
              itemCount: verses.length,
              physics: const PageScrollPhysics(parent: BouncingScrollPhysics()),
              onPageChanged: (newIndex) {
                _currentPageIndex = newIndex;
                if (newIndex >= 0 && newIndex < verses.length) {
                  final newVerse = verses[newIndex];
                  if (app.currentId != newVerse.id) {
                    _pendingVerseId = newVerse.id;
                    if (!_isAnimatingPage) {
                      HapticFeedback.lightImpact();
                    }
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!mounted) return;
                      if (_pendingVerseId == newVerse.id) {
                        _pendingVerseId = null;
                        _lastSettledVerseId = newVerse.id;
                        if (app.currentId != newVerse.id) {
                          app.openPassage(newVerse.id);
                        }
                      }
                    });
                  } else {
                    _pendingVerseId = null;
                    _lastSettledVerseId = newVerse.id;
                  }
                }
              },
              itemBuilder: (context, index) {
                final v = verses[index];
                final vChapter =
                    chapters.where((c) => c.number == v.chapter).firstOrNull ??
                    ChapterInfo(
                      v.chapter,
                      v.chapterTitle.isNotEmpty
                          ? v.chapterTitle
                          : 'Chapter ${v.chapter}',
                      '',
                      '',
                      [v],
                    );
                return _buildVersePage(
                  context,
                  v,
                  scripture,
                  chapters,
                  vChapter,
                  isCurrent: index == safeIndex,
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeadingBar(
    BuildContext context,
    Scripture scripture,
    double toolbarHeight,
  ) {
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
                  app.uiLanguage == AppLanguage.english
                      ? scripture.title
                      : scripture.sanskrit,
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
          tooltip: context.tr('Reader options'),
          icon: const Icon(Icons.more_vert_rounded),
          onSelected: (value) => _handleMenu(context, value),
          itemBuilder: (_) => [
            const PopupMenuItem(
              value: 'jump',
              child: _MenuLabel(Icons.auto_stories_outlined, 'Go to verse'),
            ),
            const PopupMenuItem(
              value: 'size',
              child: _MenuLabel(Icons.format_size_rounded, 'Shloka size'),
            ),
            const PopupMenuItem(
              value: 'font',
              child: _MenuLabel(Icons.font_download_outlined, 'Sanskrit font'),
            ),
            const PopupMenuItem(
              value: 'layout',
              child: _MenuLabel(Icons.tune_rounded, 'Customize Verse layout'),
            ),
            const PopupMenuItem(
              value: 'tts',
              child: _MenuLabel(
                Icons.record_voice_over_outlined,
                'Chant Setting',
              ),
            ),
            const PopupMenuItem(
              value: 'grantha_vaani',
              child: _MenuLabel(
                Icons.headphones_rounded,
                'Listen to Grantha Vaani',
              ),
            ),
            const PopupMenuItem(
              value: 'ask',
              child: _MenuLabel(Icons.auto_awesome_outlined, 'Ask Acharya'),
            ),
            const PopupMenuItem(
              value: 'share',
              child: _MenuLabel(Icons.ios_share_rounded, 'Share'),
            ),
            PopupMenuItem(
              value: 'fullscreen',
              child: _MenuLabel(
                app.fullscreen
                    ? Icons.fullscreen_exit_rounded
                    : Icons.fullscreen_rounded,
                app.fullscreen ? 'Exit full screen' : 'Enter full screen',
              ),
            ),
            const PopupMenuDivider(),
            const PopupMenuItem(
              value: 'settings',
              child: _MenuLabel(Icons.settings_outlined, 'All Settings'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildVersePage(
    BuildContext context,
    Passage verse,
    Scripture scripture,
    List<ChapterInfo> chapters,
    ChapterInfo chapter, {
    required bool isCurrent,
  }) {
    return RepaintBoundary(
      key: ValueKey('reader_verse_boundary_${verse.id}'),
      child: _VerseContentPage(
        key: ValueKey('reader_verse_page_${verse.id}'),
        verse: verse,
        isCurrent: isCurrent,
        app: app,
        onRegisterScrollController: _registerVerseScrollController,
        onUnregisterScrollController: _unregisterVerseScrollController,
        builder: (context, scrollController) {
          final hasRenderableContent = scripture.isCoreVedanta
              ? verse.original.trim().isNotEmpty
              : (verse.original.trim().isNotEmpty ||
                    !scripture.hasSanskrit ||
                    verse.meaningStrict(app.readingLanguage.code).isNotEmpty);
          if (!hasRenderableContent || chapters.isEmpty) {
            return _UniqueSacredVerseLoader(
              scriptureTitle: app.uiLanguage == AppLanguage.english
                  ? scripture.title
                  : scripture.sanskrit,
              verseLocation: chapters.length > 1
                  ? 'Chapter ${verse.chapter}, Verse ${verse.number}'
                  : 'Verse ${verse.number}',
            );
          }
          final languageOptions = _studyLanguageOptions(scripture);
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

          return KeyedSubtree(
            key: ValueKey('reader_verse_${verse.id}'),
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification.depth == 0) {
                  if (notification is ScrollStartNotification) {
                    readerIsScrolling.value = true;
                  }
                  if (notification is ScrollUpdateNotification) {
                    final px = notification.metrics.pixels;
                    if (px >= 0) {
                      app.saveScrollOffset('verse:${verse.id}', px);
                    }
                  }
                  if (notification is ScrollEndNotification) {
                    readerIsScrolling.value = false;
                    final px = notification.metrics.pixels;
                    if (px >= 0) {
                      app.saveScrollOffset('verse:${verse.id}', px);
                    }
                  }
                }
                return false;
              },
              child: Align(
                key: ValueKey('reader_content_list_${verse.id}'),
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 780),
                  child: CustomScrollView(
                    key: PageStorageKey<String>('verse_storage_${verse.id}'),
                    controller: scrollController,
                    scrollCacheExtent: const ScrollCacheExtent.pixels(400),
                    physics: AtmaScrollPhysics.elastic,
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Sub-header row immediately below AppBar
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    // Left aligned: <table of contents button> Chapter 1. Verse 1 only.
                                    Expanded(
                                      child: Tooltip(
                                        message: context.tr(
                                          'Table of contents',
                                        ),
                                        child: InkWell(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          onTap: () => scaffold.currentState
                                              ?.openDrawer(),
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
                                                    !chapter.isChapter
                                                        ? '${chapter.titleFor(app.readingLanguage)} · ${context.tr('Verse')} ${context.localizeNumbers(verse.number)}'
                                                        : (chapters
                                                                      .where(
                                                                        (c) => c
                                                                            .isChapter,
                                                                      )
                                                                      .length >
                                                                  1
                                                              ? 'Chapter ${chapter.effectiveChapterNumber}. Verse ${verse.number}'
                                                              : 'Verse ${verse.number}'),
                                                    translate: chapter.isChapter,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    maxLines: 1,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .titleMedium
                                                        ?.copyWith(
                                                          fontSize: 16.5,
                                                          fontWeight:
                                                              FontWeight.w800,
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
                                    // Right aligned: Note indicator & save bookmark button
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (app.hasVerseNote(verse.id))
                                          IconButton(
                                            tooltip: context.tr('My Notes'),
                                            onPressed: _scrollToNotes,
                                            icon: Icon(
                                              Icons.edit_note_rounded,
                                              color: AtmaTone.contemplation
                                                  .accent(context),
                                              size: 24,
                                            ),
                                          ),
                                        IconButton(
                                          tooltip:
                                              app.savedIds.contains(verse.id)
                                              ? context.tr('Remove bookmark')
                                              : context.tr('Bookmark verse'),
                                          onPressed: () =>
                                              _toggleVerseBookmark(verse),
                                          icon: Icon(
                                            app.savedIds.contains(verse.id)
                                                ? Icons.bookmark_rounded
                                                : Icons.bookmark_border_rounded,
                                            color:
                                                app.savedIds.contains(verse.id)
                                                ? Theme.of(context)
                                                      .colorScheme
                                                      .primary
                                                : null,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              AtmaText(
                                !chapter.isChapter
                                    ? chapter.titleFor(app.readingLanguage)
                                    : (chapter.title.isEmpty
                                          ? scripture.title
                                          : chapter.title),
                                translate: chapter.isChapter,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AtmaColors.headingContrast(context),
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 10),
                              if (app.visibleLayers.contains(
                                    VerseLayer.original,
                                  ) &&
                                  (scripture.isCoreVedanta ||
                                      (scripture.isLayerEnabled(
                                            VerseLayer.original,
                                          ) &&
                                          verse.original.trim().isNotEmpty))) ...[
                                _layer(context, VerseLayer.original, verse),
                                const SizedBox(height: 6),
                              ],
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
                            child: _verseStudyLanguageSwitcher(
                              context,
                              scripture: scripture,
                            ),
                          ),
                        ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 132),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final layer in app.layerOrder)
                                if (layer != VerseLayer.original &&
                                    app.visibleLayers.contains(layer) &&
                                    _shouldShowLayerForScripture(
                                      scripture,
                                      layer,
                                      verse,
                                    )) ...[
                                  if (!scripture.isCoreVedanta &&
                                      layer == VerseLayer.commentary)
                                    _OptionalVedanticExplanationCard(
                                      key: ValueKey(
                                        'non_vedantic_explanation_${verse.id}',
                                      ),
                                      commentaryText: verse.commentaryStrict(
                                        app.readingLanguage.code,
                                      ),
                                      app: app,
                                      verse: verse,
                                    )
                                  else
                                    _layer(context, layer, verse),
                                  const SizedBox(height: 12),
                                ],
                              if (verse.concepts.isNotEmpty) ...[
                                const SectionLabel(
                                  'Key concepts',
                                  padding: EdgeInsets.only(top: 22, bottom: 10),
                                ),
                                Wrap(
                                  spacing: 7,
                                  runSpacing: 5,
                                  children: [
                                    for (final concept in verse.concepts)
                                      ActionChip(
                                        side: BorderSide.none,
                                        backgroundColor:
                                            Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? Colors.white.withValues(
                                                alpha: 0.06,
                                              )
                                            : Colors.black.withValues(
                                                alpha: 0.04,
                                              ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                        label: AtmaText(concept),
                                        onPressed: () {
                                          if (app.isLimitedAccessMode) {
                                            app.go(
                                              Destination.search,
                                              id: concept,
                                            );
                                            return;
                                          }
                                          final match = app.catalog.concepts
                                              .where(
                                                (c) =>
                                                    (c['titleEnglish']
                                                            as String)
                                                        .toLowerCase() ==
                                                    concept.toLowerCase(),
                                              )
                                              .firstOrNull;
                                          if (match != null) {
                                            app.go(
                                              Destination.concept,
                                              id: match['id'] as String,
                                            );
                                          } else {
                                            app.go(
                                              Destination.search,
                                              id: concept,
                                            );
                                          }
                                        },
                                      ),
                                  ],
                                ),
                              ],
                              const SizedBox(height: 18),
                              VerseNoteSection(
                                key: ValueKey('verse_note_${verse.id}'),
                                app: app,
                                verse: verse,
                              ),
                              const SizedBox(height: 22),
                              Align(
                                alignment: Alignment.center,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    AtmaFilledButton.icon(
                                      key: const ValueKey(
                                        'nididhyasana_ask_acharya',
                                      ),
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
                                          id: verse.id,
                                        );
                                      },
                                      icon: const Icon(
                                        Icons.chat_bubble_outline_rounded,
                                        size: 18,
                                      ),
                                      label: const AtmaText('Ask Acharya'),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 32),
                              VerseSanghaButton(
                                key: ValueKey('verse_sangha_${verse.id}'),
                                app: app,
                                verse: verse,
                              ),
                            ],
                          ),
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
    );
  }

  Widget _verseNavigation(BuildContext context, int chapterCount) {
    final verses = app.catalog.versesFor(app.current.scriptureId);
    final index = _currentPageIndex >= 0 && _currentPageIndex < verses.length
        ? _currentPageIndex
        : verses.indexWhere((v) => v.id == app.currentId);
    final activeVerse = (index >= 0 && index < verses.length)
        ? verses[index]
        : app.current;
    final activeChapter = app.catalog.chapterFor(
      app.current.scriptureId,
      activeVerse.chapter,
    );
    final mainChaptersCount = app.catalog.mainChapterCountFor(
      app.current.scriptureId,
    );
    final isNonChapter = activeChapter != null && !activeChapter.isChapter;
    return _buildBottomNavDock(
      context,
      dockKey: const ValueKey('verse_navigation'),
      hasPrev: index > 0,
      hasNext: index < verses.length - 1,
      prevTooltip: context.tr('Previous verse'),
      nextTooltip: context.tr('Next verse'),
      onPrev: () => _goToAdjacentPage(-1),
      onNext: () => _goToAdjacentPage(1),
      onCenterTap: () => _jump(context),
      topLabel: isNonChapter
          ? activeChapter.titleFor(app.readingLanguage)
          : 'Current verse',
      mainLabel: isNonChapter
          ? 'Verse ${activeVerse.number}'
          : (mainChaptersCount > 1
                ? '${activeChapter?.effectiveChapterNumber ?? activeVerse.chapter}.${activeVerse.number}'
                : 'Verse ${activeVerse.number}'),
    );
  }

  Widget _chapterNavigation(BuildContext context, List<ChapterInfo> chapters) {
    final idx = chapters.indexWhere((c) => c.number == app.current.chapter);
    final safeIdx = idx >= 0 ? idx : 0;
    final chapter = chapters[safeIdx];
    final mainChaptersCount = chapters.where((c) => c.isChapter).length;
    final totalMain = mainChaptersCount > 0
        ? mainChaptersCount
        : chapters.length;
    final chapterLabel = !chapter.isChapter
        ? chapter.titleFor(app.readingLanguage)
        : '${context.localizeNumbers(chapter.effectiveChapterNumber)} / ${context.localizeNumbers(totalMain)}';
    return _buildBottomNavDock(
      context,
      dockKey: const ValueKey('quick_read_chapter_navigation'),
      hasPrev: safeIdx > 0,
      hasNext: safeIdx < chapters.length - 1,
      prevTooltip: context.tr('Previous chapter'),
      nextTooltip: context.tr('Next chapter'),
      onPrev: () => _quickReadKey.currentState?.goToChapterIndex(safeIdx - 1),
      onNext: () => _quickReadKey.currentState?.goToChapterIndex(safeIdx + 1),
      onCenterTap: () => scaffold.currentState?.openDrawer(),
      topLabel: chapter.isChapter ? 'Chapter' : '',
      mainLabel: chapterLabel,
      translateMainLabel: false,
    );
  }

  Widget _buildBottomNavDock(
    BuildContext context, {
    required Key dockKey,
    required bool hasPrev,
    required bool hasNext,
    required String prevTooltip,
    required String nextTooltip,
    required VoidCallback onPrev,
    required VoidCallback onNext,
    required VoidCallback onCenterTap,
    required String topLabel,
    required String mainLabel,
    bool translateMainLabel = true,
  }) => ReaderBottomNavDock(
    key: dockKey,
    hasPrev: hasPrev,
    hasNext: hasNext,
    prevTooltip: prevTooltip,
    nextTooltip: nextTooltip,
    onPrev: onPrev,
    onNext: onNext,
    onCenterTap: onCenterTap,
    topLabel: topLabel,
    mainLabel: mainLabel,
    translateMainLabel: translateMainLabel,
  );

  Widget _tableOfContents(
    BuildContext context,
    Scripture scripture,
    List<ChapterInfo> chapters,
  ) {
    final matches = drawerQuery.trim().isEmpty
        ? <Passage>[]
        : app.catalog
              .versesFor(scripture.id)
              .where((v) => v.matchesSearch(drawerQuery, scripture: scripture))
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
                        app.uiLanguage == AppLanguage.english
                            ? scripture.title
                            : scripture.sanskrit,
                        translate: false,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: context.tr('Close table of contents'),
                      onPressed: () => scaffold.currentState?.closeDrawer(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Builder(
                  builder: (context) {
                    final mainCh = app.catalog.mainChapterCountFor(
                      scripture.id,
                    );
                    final mainV = app.catalog.mainVerseCountFor(scripture.id);
                    final summary = mainCh > 0
                        ? '${context.localizeNumbers(mainCh)} ${context.tr(mainCh == 1 ? 'chapter' : 'chapters')} · ${context.localizeNumbers(mainV)} ${context.tr('verses')}'
                        : '${context.localizeNumbers(mainV)} ${context.tr('verses')}';
                    return AtmaText(
                      summary,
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
              controller: drawerSearch,
              onChanged: (v) => setState(() => drawerQuery = v),
              decoration: InputDecoration(
                hintText: context.tr('Filter verse number or word'),
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: drawerQuery.isEmpty
                    ? null
                    : IconButton(
                        tooltip: context.tr('Clear filter'),
                        onPressed: () {
                          drawerSearch.clear();
                          setState(() => drawerQuery = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                isDense: true,
              ),
            ),
          ),
          Expanded(
            child: drawerQuery.trim().isNotEmpty
                ? ListView(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 8,
                        ),
                        child: AtmaText(
                          '${matches.length} matching verses',
                          style: TextStyle(
                            fontSize: 12,
                            color: AtmaColors.muted(context),
                          ),
                        ),
                      ),
                      for (final v in matches) _drawerVerse(v),
                    ],
                  )
                : ListView.builder(
                    scrollCacheExtent: const ScrollCacheExtent.pixels(1000),
                    itemCount: chapters.length,
                    itemBuilder: (context, index) {
                      final chapter = chapters[index];
                      if (!chapter.isVerseChapterFor(scripture)) {
                        return ListTile(
                          leading: CircleAvatar(
                            radius: 17,
                            backgroundColor: AtmaColors.badgeMass(context),
                            foregroundColor: Theme.of(
                              context,
                            ).colorScheme.primary,
                            child: AtmaText(
                              chapter.shortTag(app.uiLanguage),
                              translate: false,
                              style: TextStyle(
                                fontSize: chapter.isChapter ? 12 : 9.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          title: AtmaText(
                            chapter.title.isEmpty
                                ? chapter.sectionLabel(app.uiLanguage)
                                : chapter.title,
                            translate: false,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: AtmaText(
                            chapter.isRitualChapterFor(scripture)
                                ? 'Ritual guide'
                                : 'Book chapter',
                            style: const TextStyle(fontSize: 11),
                          ),
                          trailing: Icon(
                            chapter.isRitualChapterFor(scripture)
                                ? Icons.spa_outlined
                                : Icons.menu_book_rounded,
                            size: 18,
                            color: AtmaColors.accent(context),
                          ),
                          onTap: () {
                            scaffold.currentState?.closeDrawer();
                            app.openChapter(scripture.id, chapter.number);
                          },
                        );
                      }
                      return ExpansionTile(
                        key: PageStorageKey<String>(
                          'toc_expansion_${scripture.id}_${chapter.number}',
                        ),
                        initiallyExpanded: false,
                        shape: const Border(),
                        collapsedShape: const Border(),
                        leading: chapter.isChapter
                            ? CircleAvatar(
                                radius: 17,
                                backgroundColor: AtmaColors.badgeMass(context),
                                foregroundColor: Theme.of(
                                  context,
                                ).colorScheme.primary,
                                child: AtmaText(
                                  chapter.shortTag(app.uiLanguage),
                                  translate: false,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              )
                            : CircleAvatar(
                                radius: 17,
                                backgroundColor: AtmaColors.badgeMass(context),
                                foregroundColor: Theme.of(
                                  context,
                                ).colorScheme.primary,
                                child: const Icon(
                                  Icons.auto_awesome_outlined,
                                  size: 16,
                                ),
                              ),
                        title: AtmaText(
                          chapter.titleFor(app.readingLanguage),
                          translate: false,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: AtmaText(
                          '${chapter.verses.length} verses',
                          style: const TextStyle(fontSize: 11),
                        ),
                        children: [
                          for (final v in chapter.verses) _drawerVerse(v),
                        ],
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: AtmaFilledButton.icon(
              onPressed: () {
                scaffold.currentState?.closeDrawer();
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

  Widget _drawerVerse(Passage verse) {
    final chapter = app.catalog.chapterFor(verse.scriptureId, verse.chapter);
    final displayLocation = chapter == null
        ? verse.location
        : (chapter.isChapter
              ? '${chapter.effectiveChapterNumber}.${verse.number}'
              : '§${verse.number}');
    return ListTile(
      selected: verse.id == app.currentId,
      selectedTileColor: Theme.of(
        context,
      ).colorScheme.primary.withValues(alpha: .08),
      contentPadding: const EdgeInsets.fromLTRB(19, 2, 14, 2),
      leading: AtmaText(
        displayLocation,
        translate: false,
        style: TextStyle(
        fontWeight: FontWeight.w600,
        fontSize: 12,
        color: Theme.of(context).colorScheme.primary,
      ),
    ),
    title: AtmaText(
      verse.original.replaceAll('\n', ' '),
      translate: false,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 13),
    ),
    trailing: verse.id == app.currentId
        ? const Icon(Icons.check_circle_rounded, size: 17)
        : null,
    onTap: () {
      FocusScope.of(context).unfocus();
      app.openPassage(verse.id);
      scaffold.currentState?.closeDrawer();
    },
  );
  }

  String _getLayerTitle(VerseLayer layer) {
    return switch (layer) {
      VerseLayer.original => 'Original Sanskrit Verse',
      VerseLayer.transliteration => 'Roman Transliteration (IAST)',
      VerseLayer.meaning => 'Meaning As It Is',
      VerseLayer.anvaya => 'Word Order & Translation',
      VerseLayer.words => 'Word-by-Word Breakdown',
      VerseLayer.commentary => 'Commentary & Vedantic Purport',
      VerseLayer.contemplation => 'Nididhyāsana',
    };
  }

  List<(AppLanguage, String, String)> _studyLanguageOptions(
    Scripture scripture,
  ) {
    const allOptions = [
      (AppLanguage.english, 'EN', 'English'),
      (AppLanguage.hindi, 'HI', 'Hindi · हिन्दी'),
      (AppLanguage.nepali, 'NE', 'Nepali · नेपाली'),
    ];
    if (scripture.isCoreVedanta) return allOptions;
    final filtered = allOptions
        .where((opt) => scripture.availableLanguages.contains(opt.$1.code))
        .toList();
    return filtered.isEmpty ? allOptions : filtered;
  }

  bool _shouldShowLayerForScripture(
    Scripture scripture,
    VerseLayer layer,
    Passage verse,
  ) {
    if (scripture.isCoreVedanta) return true;
    if (!scripture.isLayerEnabled(layer)) return false;
    final lang = app.readingLanguage.code;
    return switch (layer) {
      VerseLayer.original =>
        scripture.hasSanskrit && verse.original.trim().isNotEmpty,
      VerseLayer.transliteration => verse.transliteration.trim().isNotEmpty,
      VerseLayer.anvaya => verse.anvayaStrict(lang).isNotEmpty,
      VerseLayer.words =>
        verse.words.isNotEmpty && verse.hasWordsForLanguage(lang),
      VerseLayer.contemplation => verse.contemplationStrict(lang).isNotEmpty,
      VerseLayer.meaning || VerseLayer.commentary => true,
    };
  }

  Widget _verseStudyLanguageSwitcher(
    BuildContext context, {
    required Scripture scripture,
  }) => StudyLanguagePill(
    app: app,
    scripture: scripture,
    pillKey: const ValueKey('verse_study_language_switcher'),
    itemKeyPrefix: 'study_lang',
  );

  Widget _emptySectionPlaceholder(BuildContext context, [String? message]) {
    final placeholder =
        message ??
        switch (app.readingLanguage) {
          AppLanguage.english => 'No Content',
          AppLanguage.hindi => 'कोई सामग्री उपलब्ध नहीं है',
          AppLanguage.nepali => 'कुनै सामग्री उपलब्ध छैन',
        };
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      key: const ValueKey('empty_section_placeholder'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: dark
            ? const Color(0xFF261811).withValues(alpha: 0.35)
            : const Color(0xFFFFF7ED).withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        placeholder,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 14,
          fontStyle: FontStyle.italic,
          color: AtmaColors.muted(context),
        ),
      ),
    );
  }

  Widget _layer(BuildContext context, VerseLayer layer, Passage verse) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tone = switch (layer) {
      VerseLayer.original => AtmaTone.scripture,
      VerseLayer.transliteration ||
      VerseLayer.words ||
      VerseLayer.anvaya => AtmaTone.study,
      VerseLayer.meaning => AtmaTone.meaning,
      VerseLayer.commentary => AtmaTone.wisdom,
      VerseLayer.contemplation => AtmaTone.contemplation,
    };
    final accent = tone.accent(context);

    if (layer == VerseLayer.original) {
      return _KeepAliveLayer(
        key: ValueKey('keep_alive_verse_${verse.id}_${layer.id}'),
        child: RepaintBoundary(
          key: ValueKey('verse_layer_${layer.id}'),
          child: _divineSanskritVerseSection(context, verse, accent),
        ),
      );
    }

    final title = SectionLabel(
      _getLayerTitle(layer),
      padding: const EdgeInsets.only(top: 22, bottom: 8),
    );
    Widget body;
    switch (layer) {
      case VerseLayer.original:
        body = const SizedBox.shrink();
      case VerseLayer.transliteration:
        final text = verse.transliteration.trim();
        body = text.isEmpty
            ? _emptySectionPlaceholder(context)
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16.5,
                    height: 1.6,
                    fontStyle: FontStyle.italic,
                    color: dark
                        ? const Color(0xFFD4C2B8)
                        : const Color(0xFF5A4438),
                    letterSpacing: 0.2,
                  ),
                ),
              );
      case VerseLayer.meaning:
        final meaningText = verse.meaningStrict(app.readingLanguage.code);
        body = meaningText.isEmpty
            ? _emptySectionPlaceholder(context)
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Text(
                  meaningText,
                  style: TextStyle(
                    fontSize: 16.5,
                    height: 1.65,
                    color: dark
                        ? const Color(0xFFEDE0D6)
                        : const Color(0xFF261810),
                    letterSpacing: 0.15,
                  ),
                ),
              );
      case VerseLayer.anvaya:
        final anvayaText = verse.anvayaStrict(app.readingLanguage.code);
        body = anvayaText.isEmpty
            ? _emptySectionPlaceholder(context)
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Text(
                  anvayaText,
                  style: AtmaType.scripture(
                    size: 17.5,
                    height: 1.6,
                    color: dark
                        ? const Color(0xFFF5EBE1)
                        : const Color(0xFF1E1008),
                  ),
                ),
              );
      case VerseLayer.words:
        body =
            (verse.words.isEmpty ||
                !verse.hasWordsForLanguage(app.readingLanguage.code))
            ? _emptySectionPlaceholder(context)
            : _wordStudy(context, verse);
      case VerseLayer.commentary:
        final commentaryText = verse.commentaryStrict(app.readingLanguage.code);
        body = Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (commentaryText.isEmpty)
                _emptySectionPlaceholder(context)
              else
                CleanCommentaryView(
                  text: commentaryText,
                  fontSize: 16,
                  lineHeight: 1.65,
                ),
              const SizedBox(height: 16),
              AiVerseStudy(
                key: ValueKey(
                  'commentary:${verse.id}:${app.readingLanguage.code}:${app.provider}:${app.model}',
                ),
                app: app,
                verse: verse,
              ),
            ],
          ),
        );
      case VerseLayer.contemplation:
        final contemplationText = verse.contemplationStrict(
          app.readingLanguage.code,
        );
        body = Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (contemplationText.isEmpty)
                _emptySectionPlaceholder(context)
              else
                AtmaText(
                  contemplationText,
                  translate: false,
                  style: TextStyle(
                    fontSize: 16.5,
                    height: 1.65,
                    color: dark
                        ? const Color(0xFFEDE0D6)
                        : const Color(0xFF261810),
                  ),
                ),
              const SizedBox(height: 12),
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
              AiVerseStudy(
                key: ValueKey(
                  'practice:${verse.id}:${app.readingLanguage.code}:${app.provider}:${app.model}',
                ),
                app: app,
                verse: verse,
                contemplation: true,
              ),
            ],
          ),
        );
    }
    return RepaintBoundary(
      key: ValueKey('verse_layer_${layer.id}'),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [title, body],
        ),
      ),
    );
  }

  Widget _divineSanskritVerseSection(
    BuildContext context,
    Passage verse,
    Color accent,
  ) {
    if (verse.original.trim().isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: _emptySectionPlaceholder(context),
      );
    }
    final dark = Theme.of(context).brightness == Brightness.dark;
    final isEnglish = app.uiLanguage == AppLanguage.english;
    final headingColor = AtmaColors.headingContrast(context);
    final isMahavakya = _classicalMahavakyaVerseIds.contains(verse.id);

    return Container(
      key: const ValueKey('manuscript_verse_card'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? [const Color(0xFF381F15), const Color(0xFF26130B)]
              : [const Color(0xFFFFF1E5), const Color(0xFFF9D8C2)],
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 1. Standalone Sacred Devanagari OM in Contrasting Orange
          Text(
            'ॐ',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AtmaType.scriptureFamily,
              fontSize: 36,
              fontWeight: FontWeight.w700,
              color: headingColor,
            ),
          ),
          const SizedBox(height: 10),

          // 2. Original Verse Subtitle in Contrasting Orange Tone
          Text(
            isEnglish ? 'ORIGINAL VERSE' : 'मूल श्लोक',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: isEnglish
                  ? AtmaType.uiFamily
                  : AtmaType.devanagariFamily,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: isEnglish ? 2.2 : 0.8,
              color: AtmaColors.accent(context),
            ),
          ),

          // 3. Mahāvākya Tag (for principal Upanishadic Truths)
          if (isMahavakya) ...[
            const SizedBox(height: 12),
            Container(
              key: const ValueKey('mahavakya_tag'),
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width - 64,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: AtmaColors.accent(context)
                    .withValues(alpha: dark ? 0.30 : 0.16),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.star_rounded,
                    size: 15,
                    color: dark
                        ? AtmaColors.secondaryDark
                        : AtmaColors.accent(context),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      isEnglish
                          ? 'Mahāvākya · Supreme Upanishadic Truth'
                          : verse.mahavakya.isEmpty
                          ? 'महावाक्यम् · Mahāvākya'
                          : verse.mahavakya,
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                        color: dark
                            ? AtmaColors.secondaryDark
                            : AtmaColors.accent(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 22),

          // 4. Centered Canonical Sanskrit Verse in Deep Contrasting Ink
          Align(
            alignment: Alignment.center,
            child: SelectableText(
              _numbered(verse),
              key: const ValueKey('canonical_sanskrit_verse'),
              textAlign: TextAlign.center,
              scrollPhysics: const NeverScrollableScrollPhysics(),
              textHeightBehavior: const TextHeightBehavior(
                applyHeightToFirstAscent: false,
                applyHeightToLastDescent: false,
              ),
              style: AtmaType.scripture(
                fontName: app.sanskritFont,
                size: 21 * app.fontScale,
                weight: FontWeight.w600,
                height: 1.48,
                color: dark ? const Color(0xFFFFF6EE) : const Color(0xFF1E1008),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // 5. Solid Orange Gradient Chant Button
          AnimatedBuilder(
            animation: Listenable.merge([app.speechService, app]),
            builder: (context, _) {
              final isProcessing =
                  app.isChantProcessing &&
                  app.activeChantingVerseId == verse.id;
              final isPlaying =
                  app.isChanting && app.activeChantingVerseId == verse.id;
              final isActive = isPlaying || isProcessing;
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: const ValueKey('verse_chant_action'),
                        borderRadius: BorderRadius.circular(24),
                        onTap: () async {
                          if (isActive) {
                            await app.stopChant();
                          } else {
                            if (app.requiresDipaForChant) {
                              final ok = await confirmDipaOffering(
                                context: context,
                                app: app,
                                action: DiptiAction.shlokaRecitation,
                                onContinueWithDeviceTts: () async {
                                  final err = await app.playVerseWithDeviceTts(
                                    verse,
                                  );
                                  if (err != null && context.mounted) {
                                    showMessage(
                                      context,
                                      err,
                                      icon: Icons.volume_off_rounded,
                                    );
                                  }
                                },
                              );
                              if (!ok) return;
                            }
                            final err = await app.playVerseChant(verse);
                            if (err != null && context.mounted) {
                              showMessage(
                                context,
                                err,
                                icon: Icons.volume_off_rounded,
                              );
                            }
                          }
                        },
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                            decoration: ShapeDecoration(
                              gradient: isPlaying
                                  ? LinearGradient(
                                      colors: dark
                                          ? const [
                                              Color(0xFFE65100),
                                              Color(0xFFC2410C),
                                            ]
                                          : const [
                                              Color(0xFFF97316),
                                              Color(0xFFEA580C),
                                            ],
                                    )
                                  : AtmaColors.actionFill(context),
                              shape: const StadiumBorder(),
                              shadows: [
                                BoxShadow(
                                  color:
                                      (isPlaying
                                              ? const Color(0xFFF97316)
                                              : AtmaColors.accent(context))
                                          .withValues(
                                            alpha: dark ? 0.45 : 0.32,
                                          ),
                                  blurRadius: isPlaying ? 16 : 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isProcessing)
                                  const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AtmaColors.onAction,
                                    ),
                                  )
                                else if (isPlaying)
                                  const Icon(
                                    Icons.graphic_eq_rounded,
                                    size: 20,
                                    color: AtmaColors.onAction,
                                  )
                                else
                                  const Icon(
                                    Icons.play_arrow_rounded,
                                    size: 20,
                                    color: AtmaColors.onAction,
                                  ),
                                const SizedBox(width: 8),
                                Text(
                                  isProcessing
                                      ? 'Processing...'
                                      : isPlaying
                                      ? 'Chanting... · Stop'
                                      : 'Play chant',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AtmaColors.onAction,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  static final _trailingNumberPattern = RegExp(
    r'[॥|।]+\s*[0-9०-९\-–\s]+\s*[॥|।]+$',
  );
  static final _trailingPunctuationPattern = RegExp(r'[\s॥|।]+$');

  String _numbered(Passage verse) {
    if (_trailingNumberPattern.hasMatch(verse.original.trim())) {
      return verse.original;
    }
    final n = verse.number
        .toString()
        .split('')
        .map((d) => '०१२३४५६७८९'[int.parse(d)])
        .join();
    return '${verse.original.trim().replaceAll(_trailingPunctuationPattern, '')} ॥ $n ॥';
  }

  Widget _wordStudy(BuildContext context, Passage verse) {
    if (verse.words.isEmpty ||
        !verse.hasWordsForLanguage(app.readingLanguage.code)) {
      return _emptySectionPlaceholder(context);
    }
    final isCompact =
        MediaQuery.sizeOf(context).width < 320 ||
        MediaQuery.textScalerOf(context).scale(14) > 22;
    final accent = AtmaTone.study.accent(context);
    final word = selectedWord == null ? null : verse.words[selectedWord!];
    final selectedMeaning = selectedWord == null
        ? ''
        : verse.wordMeaningStrict(selectedWord!, app.readingLanguage.code);
    final selectedGrammar = selectedWord == null
        ? ''
        : verse.wordGrammarStrict(selectedWord!, app.readingLanguage.code);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AtmaText(
          'Tap a word to inspect its grammar and contextual meaning.',
          style: TextStyle(fontSize: 12, color: AtmaColors.muted(context)),
        ),
        if (word != null) ...[
          const SizedBox(height: 10),
          Container(
            key: const ValueKey('inspected_word_card'),
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xFF332018).withValues(alpha: 0.60)
                  : const Color(0xFFF7ECE1).withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AtmaText(
                  word['sanskritWord'] as String? ?? '',
                  translate: false,
                  style: AtmaType.scripture(
                    size: 22,
                    height: 1.4,
                    color: accent,
                  ),
                ),
                AtmaText(
                  word['transliteration'] as String? ?? '',
                  translate: false,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    fontStyle: FontStyle.italic,
                    color: AtmaColors.muted(context),
                  ),
                ),
                if (selectedMeaning.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  AtmaText(
                    selectedMeaning,
                    translate: false,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.45,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (selectedGrammar.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  AtmaText(
                    selectedGrammar,
                    translate: false,
                    style: TextStyle(fontSize: 12, color: accent),
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 10),
        for (final (index, item) in verse.words.indexed) ...[
          _WordMeaningRow(
            key: ValueKey('word_row_$index'),
            sanskrit: item['sanskritWord'] as String? ?? '',
            transliteration: item['transliteration'] as String? ?? '',
            meaning:
                verse
                    .wordMeaningStrict(index, app.readingLanguage.code)
                    .isNotEmpty
                ? verse.wordMeaningStrict(index, app.readingLanguage.code)
                : (app.readingLanguage == AppLanguage.english ? '' : '—'),
            grammar: verse.wordGrammarStrict(index, app.readingLanguage.code),
            selected: selectedWord == index,
            isCompact: isCompact,
            onTap: () => setState(
              () => selectedWord = selectedWord == index ? null : index,
            ),
          ),
          if (index < verse.words.length - 1) const SizedBox(height: 6),
        ],
      ],
    );
  }

  void _handleMenu(BuildContext context, String value) {
    switch (value) {
      case 'jump':
        _jump(context);
      case 'size':
        showSizePicker(context, app);
      case 'font':
        showSanskritFontPicker(context, app);
      case 'layout':
        showLayerEditor(context, app);
      case 'tts':
        TtsSettingsBottomSheet.show(context, app: app);
      case 'grantha_vaani':
        app.openGranthaVaani(
          scriptureId: app.current.scriptureId,
          verseId: app.currentId,
        );
      case 'note':
        _scrollToNotes();
      case 'ask':
        if (app.isLimitedAccessMode) {
          showFeatureUnavailableSheet(
            context: context,
            app: app,
            feature: RestrictedFeature.acharya,
          );
          return;
        }
        app.go(Destination.acharya, id: app.currentId);
      case 'share':
        sharePassage(
          context,
          app.current,
          readingLanguage: app.readingLanguage.code,
        );
      case 'fullscreen':
        app.setFullscreen(!app.fullscreen);
      case 'settings':
        app.go(Destination.profile, id: 'all_settings');
    }
  }

  void _pickScripture(BuildContext context) => showGlassBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => ReaderScripturePickerSheet(
      app: app,
      currentScriptureId: app.current.scriptureId,
    ),
  );
  void _jump(BuildContext context) => showGlassDialog<void>(
    context: context,
    builder: (_) => _JumpDialog(app: app),
  );
}

class _VerseContentPage extends StatefulWidget {
  const _VerseContentPage({
    super.key,
    required this.verse,
    required this.isCurrent,
    required this.app,
    required this.onRegisterScrollController,
    required this.onUnregisterScrollController,
    required this.builder,
  });

  final Passage verse;
  final bool isCurrent;
  final AppController app;
  final void Function(String verseId, ScrollController controller)
  onRegisterScrollController;
  final void Function(String verseId) onUnregisterScrollController;
  final Widget Function(BuildContext context, ScrollController scrollController)
  builder;

  @override
  State<_VerseContentPage> createState() => _VerseContentPageState();
}

class _VerseContentPageState extends State<_VerseContentPage>
    with AutomaticKeepAliveClientMixin {
  late final ScrollController _scrollController;
  bool _sawTop = false;
  bool _recordedRead = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final savedOffset = widget.app.getScrollOffset('verse:${widget.verse.id}');
    final initialOffset = savedOffset > 0 ? savedOffset : 0.0;
    _sawTop = initialOffset <= 48.0;
    _scrollController = ScrollController(initialScrollOffset: initialOffset);
    _scrollController.addListener(_checkScrollCompletion);
    widget.onRegisterScrollController(widget.verse.id, _scrollController);
  }

  @override
  void didUpdateWidget(covariant _VerseContentPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.verse.id != widget.verse.id) {
      _recordedRead = false;
      _sawTop =
          !_scrollController.hasClients ||
          _scrollController.position.pixels <=
              _scrollController.position.minScrollExtent + 48.0;
    } else if (!oldWidget.isCurrent && widget.isCurrent) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _checkScrollCompletion();
      });
    }
  }

  void _checkScrollCompletion() {
    if (!mounted || !widget.isCurrent || _recordedRead) return;
    if (widget.verse.original.trim().isEmpty) return;
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (!pos.hasContentDimensions) return;

    if (pos.pixels <= pos.minScrollExtent + 48.0) {
      _sawTop = true;
    }

    if (pos.maxScrollExtent > 4.0 &&
        _sawTop &&
        pos.pixels >= pos.maxScrollExtent - 24.0) {
      _recordedRead = true;
      widget.app.markVerseRead(widget.verse);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_checkScrollCompletion);
    widget.onUnregisterScrollController(widget.verse.id);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.builder(context, _scrollController);
  }
}

/// Source-style 42/58 word rows: the meaning is readable without selecting a
/// word. Inspection adds emphasis while retaining every row below it.
class _WordMeaningRow extends StatelessWidget {
  const _WordMeaningRow({
    super.key,
    required this.sanskrit,
    required this.transliteration,
    required this.meaning,
    required this.grammar,
    required this.selected,
    required this.onTap,
    this.isCompact = false,
  });

  final String sanskrit, transliteration, meaning, grammar;
  final bool selected;
  final bool isCompact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = AtmaTone.study.accent(context);
    final source = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          sanskrit,
          locale: const Locale('sa'),
          style: AtmaType.scripture(
            size: 17,
            height: 1.35,
            weight: FontWeight.w600,
            color: selected ? accent : Theme.of(context).colorScheme.onSurface,
          ),
        ),
        if (transliteration.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            transliteration,
            style: TextStyle(
              fontSize: 11.5,
              height: 1.35,
              color: AtmaColors.muted(context),
            ),
          ),
        ],
      ],
    );
    final explanation = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          meaning,
          style: const TextStyle(
            fontSize: 13.5,
            height: 1.4,
            fontWeight: FontWeight.w500,
          ),
        ),
        if (grammar.isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            grammar,
            style: TextStyle(
              fontSize: 11,
              height: 1.35,
              color: AtmaTone.scripture.accent(context),
            ),
          ),
        ],
      ],
    );
    final content = isCompact
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [source, const SizedBox(height: 8), explanation],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(flex: 42, child: source),
              const SizedBox(width: 10),
              Expanded(flex: 58, child: explanation),
            ],
          );
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected
            ? AtmaColors.tint(context)
            : (dark
                  ? Colors.white.withValues(alpha: 0.02)
                  : Colors.black.withValues(alpha: 0.015)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: content,
          ),
        ),
      ),
    );
  }
}

class _OptionalVedanticExplanationCard extends StatefulWidget {
  const _OptionalVedanticExplanationCard({
    super.key,
    required this.commentaryText,
    required this.app,
    required this.verse,
  });

  final String commentaryText;
  final AppController app;
  final Passage verse;

  @override
  State<_OptionalVedanticExplanationCard> createState() =>
      _OptionalVedanticExplanationCardState();
}

class _OptionalVedanticExplanationCardState
    extends State<_OptionalVedanticExplanationCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: AtmaGlass(
        radius: 16,
        dense: true,
        shadow: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              key: ValueKey('vedantic_toggle_${widget.verse.id}'),
              borderRadius: BorderRadius.circular(16),
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_outlined,
                      size: 18,
                      color: AtmaColors.accent(context),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const AtmaText(
                            'Vedantic Explanation (Optional)',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          AtmaText(
                            _expanded
                                ? 'Inner spiritual & Advaita purport'
                                : 'Tap to explore the Vedantic perspective',
                            style: TextStyle(
                              fontSize: 12,
                              color: AtmaColors.muted(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      _expanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: AtmaColors.muted(context),
                    ),
                  ],
                ),
              ),
            ),
            if (_expanded)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    if (widget.commentaryText.isNotEmpty) ...[
                      CleanCommentaryView(
                        text: widget.commentaryText,
                        fontSize: 15.5,
                        lineHeight: 1.65,
                      ),
                      const SizedBox(height: 14),
                    ],
                    AiVerseStudy(
                      key: ValueKey(
                        'commentary:${widget.verse.id}:${widget.app.readingLanguage.code}:${widget.app.provider}:${widget.app.model}',
                      ),
                      app: widget.app,
                      verse: widget.verse,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MenuLabel extends StatelessWidget {
  const _MenuLabel(this.icon, this.label);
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

class _JumpDialog extends StatefulWidget {
  const _JumpDialog({required this.app});
  final AppController app;
  @override
  State<_JumpDialog> createState() => _JumpDialogState();
}

class _JumpDialogState extends State<_JumpDialog> {
  late int chapter = widget.app.current.chapter;
  late final number = TextEditingController(
    text: '${widget.app.current.number}',
  );
  String? error;
  @override
  void dispose() {
    number.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chapters = widget.app.catalog.chaptersFor(
      widget.app.current.scriptureId,
    );
    final dialogLang = widget.app.uiLanguage != AppLanguage.english
        ? widget.app.uiLanguage
        : widget.app.readingLanguage;
    return AlertDialog(
      title: const AtmaText('Go to verse'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AtmaText(
              widget.app.currentScripture.titleFor(dialogLang),
              translate: false,
              style: TextStyle(color: AtmaColors.muted(context)),
            ),
            const SizedBox(height: 20),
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
                                  ? '${c.shortTag(dialogLang)} · ${c.title.isEmpty ? c.sectionLabel(dialogLang) : c.title}'
                                  : '${c.shortTag(dialogLang)} · ${c.titleFor(dialogLang)}')
                            : c.titleFor(dialogLang),
                        translate: false,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() {
                chapter = v!;
                error = null;
              }),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: number,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: context.tr('Verse number'),
                errorText: error,
              ),
              onSubmitted: (_) => _open(context),
            ),
            const SizedBox(height: 10),
            AtmaText(
              '${chapters.firstWhere((c) => c.number == chapter).verses.length} available verses in this chapter',
              style: const TextStyle(fontSize: 12),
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
          onPressed: () => _open(context),
          child: const AtmaText('Go to verse'),
        ),
      ],
    );
  }

  void _open(BuildContext context) {
    final target = widget.app.catalog
        .versesFor(widget.app.current.scriptureId)
        .where(
          (v) => v.chapter == chapter && v.number == int.tryParse(number.text),
        )
        .firstOrNull;
    if (target == null) {
      setState(() => error = 'Enter an available verse number.');
      return;
    }
    widget.app.openPassage(target.id);
    Navigator.pop(context);
  }
}

class _UniqueSacredVerseLoader extends StatefulWidget {
  const _UniqueSacredVerseLoader({
    required this.scriptureTitle,
    this.verseLocation,
  });
  final String scriptureTitle;
  final String? verseLocation;

  @override
  State<_UniqueSacredVerseLoader> createState() =>
      _UniqueSacredVerseLoaderState();
}

class _UniqueSacredVerseLoaderState extends State<_UniqueSacredVerseLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final headingColor = AtmaColors.headingContrast(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: _pulseController,
              builder: (context, _) {
                final scale = 1.0 + (_pulseController.value * 0.08);
                final glowOpacity = 0.25 + (_pulseController.value * 0.40);
                return Transform.scale(
                  scale: scale,
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AtmaColors.accent(context)
                              .withValues(alpha: glowOpacity),
                          AtmaColors.accent(context).withValues(alpha: 0.0),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AtmaColors.accent(context)
                              .withValues(alpha: glowOpacity * 0.5),
                          blurRadius: 28,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        'ॐ',
                        style: TextStyle(
                          fontFamily: AtmaType.scriptureFamily,
                          fontSize: 44,
                          fontWeight: FontWeight.w600,
                          color: AtmaColors.accent(context),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 28),
            Text(
              'ज्ञानप्रवाहः समागम्यते',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AtmaType.devanagariFamily,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: headingColor,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.verseLocation != null
                  ? 'Unfolding sacred verse ${widget.verseLocation} of ${widget.scriptureTitle}…'
                  : 'Unfolding sacred manuscript for ${widget.scriptureTitle}…',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                color: AtmaColors.muted(context),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: 140,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  minHeight: 3,
                  backgroundColor: dark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.06),
                  valueColor: AlwaysStoppedAnimation<Color>(headingColor),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AsyncManuscriptLoadingIndicator extends StatefulWidget {
  const _AsyncManuscriptLoadingIndicator({required this.title});
  final String title;

  @override
  State<_AsyncManuscriptLoadingIndicator> createState() =>
      _AsyncManuscriptLoadingIndicatorState();
}

class _AsyncManuscriptLoadingIndicatorState
    extends State<_AsyncManuscriptLoadingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final primary = AtmaColors.headingContrast(context);

    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        final shimmer = 0.35 + (_anim.value * 0.35);
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          decoration: BoxDecoration(
            color: (dark ? const Color(0xFF261811) : const Color(0xFFFFF9F3))
                .withValues(alpha: 0.50),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.auto_awesome_rounded,
                    size: 15,
                    color: primary.withValues(alpha: shimmer + 0.2),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${widget.title} · Retrieving…',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: primary.withValues(alpha: shimmer + 0.2),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Shimmer bars mimicking ancient palm-leaf manuscript lines
              Container(
                height: 10,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(5),
                  color: (dark ? Colors.white : Colors.black).withValues(
                    alpha: shimmer * 0.12,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: 0.65,
                child: Container(
                  height: 10,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(5),
                    color: (dark ? Colors.white : Colors.black).withValues(
                      alpha: shimmer * 0.08,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _KeepAliveLayer extends StatefulWidget {
  const _KeepAliveLayer({super.key, required this.child});
  final Widget child;

  @override
  State<_KeepAliveLayer> createState() => _KeepAliveLayerState();
}

class _KeepAliveLayerState extends State<_KeepAliveLayer>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
