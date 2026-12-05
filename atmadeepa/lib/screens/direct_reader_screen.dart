import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../content_catalog.dart';
import '../ui_components.dart';
import '../widgets/access_notice.dart';
import '../widgets/atma_loading_indicator.dart';
import '../widgets/atma_skeletons.dart';

/// Minimalist continuous-scroll reader for Direct-Reading texts (Kathas,
/// Lok Kathas, prose Puranas/Itihasa) and step-by-step Ritual Vidhi guides.
class DirectReaderScreen extends StatefulWidget {
  const DirectReaderScreen({
    super.key,
    required this.app,
    required this.scriptureId,
  });

  final AppController app;
  final String scriptureId;

  @override
  State<DirectReaderScreen> createState() => _DirectReaderScreenState();
}

class _DirectReaderScreenState extends State<DirectReaderScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ScrollController _scrollController = ScrollController();
  Timer? _scrollDebounce;
  bool _isActivelyScrolling = false;
  String? _markedChapterKey;

  AppController get app => widget.app;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.scriptureId.isNotEmpty) {
        unawaited(app.ensureScriptureLoaded(widget.scriptureId));
      }
      _checkScrollCompletion();
    });
  }

  @override
  void dispose() {
    _scrollDebounce?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _scheduleScrollCompletion() {
    _scrollDebounce?.cancel();
    _scrollDebounce = Timer(const Duration(milliseconds: 160), () {
      if (!mounted) return;
      _isActivelyScrolling = false;
      _checkScrollCompletion();
    });
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification is ScrollStartNotification) {
      _isActivelyScrolling = true;
      _scrollDebounce?.cancel();
    } else if (notification is ScrollUpdateNotification) {
      _isActivelyScrolling = true;
      _scheduleScrollCompletion();
    } else if (notification is ScrollEndNotification) {
      _isActivelyScrolling = false;
      _scrollDebounce?.cancel();
      _checkScrollCompletion();
    }
    return false;
  }

  void _checkScrollCompletion() {
    if (!mounted || !_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.maxScrollExtent <= 0 || pos.pixels >= pos.maxScrollExtent - 80) {
      final scripture = app.catalog.scriptures
          .where((s) => s.id == widget.scriptureId)
          .firstOrNull;
      if (scripture == null) return;
      final chapters = app.catalog.chaptersFor(scripture.id);
      final activeChapterNum = chapters.isEmpty
          ? app.activeDirectChapterNumber
          : (chapters.any((c) => c.number == app.activeDirectChapterNumber)
                ? app.activeDirectChapterNumber
                : chapters.first.number);
      final blocks = app.catalog.readingBlocksForChapter(
        scripture.id,
        activeChapterNum,
      );
      final steps = app.catalog.vidhiStepsForChapter(
        scripture.id,
        activeChapterNum,
      );
      final count = blocks.length + steps.length;
      if (count <= 0) return;
      final key = '${scripture.id}:$activeChapterNum';
      if (_markedChapterKey == key) return;
      _markedChapterKey = key;
      app.markDirectChapterRead(scripture, activeChapterNum, unitCount: count);
    }
  }

  void _selectChapter(int chapterNumber) {
    HapticFeedback.selectionClick();
    _markedChapterKey = null;
    app.openChapter(widget.scriptureId, chapterNumber);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _checkScrollCompletion(),
    );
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
            appBar: PageHeader(title: 'Scripture', onBack: app.back),
            body: const EmptyState(
              icon: Icons.menu_book_outlined,
              title: 'Scripture not available',
              message: 'Please select a text from the library.',
            ),
          );
        }

        final chapters = app.catalog.chaptersFor(scripture.id);
        final activeChapterNum = chapters.isEmpty
            ? app.activeDirectChapterNumber
            : (chapters.any((c) => c.number == app.activeDirectChapterNumber)
                  ? app.activeDirectChapterNumber
                  : chapters.first.number);
        final activeChapter = chapters
            .where((c) => c.number == activeChapterNum)
            .firstOrNull;
        final activeChapterIndex = chapters.indexWhere(
          (c) => c.number == activeChapterNum,
        );

        final langCode = _effectiveReadingLanguage(scripture);
        final blocks = app.catalog.readingBlocksForChapter(
          scripture.id,
          activeChapterNum,
        );
        final steps = app.catalog.vidhiStepsForChapter(
          scripture.id,
          activeChapterNum,
        );
        final isLoading = app.isScriptureLoading(scripture.id);
        final bookmarkKey = 'direct:${scripture.id}:$activeChapterNum';
        final isBookmarked = app.savedIds.contains(bookmarkKey);
        final dark = Theme.of(context).brightness == Brightness.dark;
        final toolbarHeight = math.max(
          60.0,
          MediaQuery.textScalerOf(context).scale(24) * 1.3 + 12,
        );

        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: dark ? Colors.transparent : AtmaColors.canvasLight,
          drawer: chapters.length > 1
              ? Drawer(
                  backgroundColor: dark
                      ? AtmaColors.surfaceDark
                      : AtmaColors.surfaceLight,
                  width: math.min(MediaQuery.sizeOf(context).width * 0.88, 350),
                  child: SafeArea(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
                          child: AtmaText(
                            scripture.localizedTitle(app.uiLanguage),
                            translate: false,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const Divider(height: 1),
                        Expanded(
                          child: ListView.builder(
                            itemCount: chapters.length,
                            itemBuilder: (context, index) {
                              final ch = chapters[index];
                              final selected = ch.number == activeChapterNum;
                              return ListTile(
                                selected: selected,
                                leading: AtmaText(
                                  ch.shortTag(app.uiLanguage),
                                  translate: false,
                                  style: TextStyle(
                                    fontSize: ch.isChapter ? 14 : 11,
                                    fontWeight: FontWeight.w700,
                                    color: selected
                                        ? AtmaColors.accent(context)
                                        : AtmaColors.muted(context),
                                  ),
                                ),
                                title: AtmaText(
                                  ch.titleFor(app.readingLanguage),
                                  translate: false,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                onTap: () {
                                  Navigator.pop(context);
                                  _selectChapter(ch.number);
                                },
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : null,
          appBar: AppBar(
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
            title: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AtmaText(
                  scripture.localizedTitle(app.uiLanguage),
                  translate: false,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  _subtitleLabel(scripture),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: AtmaColors.muted(context),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            actions: [
              if (chapters.length > 1)
                IconButton(
                  tooltip: context.tr('Chapters'),
                  icon: const Icon(Icons.toc_rounded),
                  onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                ),
              IconButton(
                tooltip: isBookmarked
                    ? context.tr('Remove bookmark')
                    : context.tr('Bookmark'),
                icon: Icon(
                  isBookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: isBookmarked ? AtmaColors.accent(context) : null,
                ),
                onPressed: () {
                  if (app.isGuest) {
                    showFeatureUnavailableSheet(
                      context: context,
                      app: app,
                      feature: RestrictedFeature.saved,
                    );
                    return;
                  }
                  app.toggleSaved(bookmarkKey);
                  showMessage(
                    context,
                    app.savedIds.contains(bookmarkKey)
                        ? 'Chapter saved'
                        : 'Bookmark removed',
                  );
                },
              ),
            ],
          ),
          bottomNavigationBar: chapters.length > 1
              ? SafeArea(
                  minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: _ChapterNavDock(
                    label: activeChapter == null || activeChapter.isChapter
                        ? 'Chapter ${activeChapter?.effectiveChapterNumber ?? activeChapterNum} of ${chapters.where((c) => c.isChapter).isNotEmpty ? chapters.where((c) => c.isChapter).length : chapters.length}'
                        : activeChapter.titleFor(
                            AppLanguage.values.firstWhere(
                              (l) => l.code == langCode,
                              orElse: () => app.readingLanguage,
                            ),
                          ),
                    hasPrev: activeChapterIndex > 0,
                    hasNext:
                        activeChapterIndex >= 0 &&
                        activeChapterIndex < chapters.length - 1,
                    onPrev: () =>
                        _selectChapter(chapters[activeChapterIndex - 1].number),
                    onNext: () =>
                        _selectChapter(chapters[activeChapterIndex + 1].number),
                    onPickChapter: () =>
                        _scaffoldKey.currentState?.openDrawer(),
                  ),
                )
              : null,
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 780),
              child: NotificationListener<ScrollNotification>(
                onNotification: _handleScrollNotification,
                child: CustomScrollView(
                  key: ValueKey(
                    'direct_reader_${scripture.id}_ch$activeChapterNum',
                  ),
                  controller: _scrollController,
                  scrollCacheExtent: const ScrollCacheExtent.pixels(350),
                  physics: AtmaScrollPhysics.elastic,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (scripture.availableLanguages.length > 1) ...[
                            _DirectLanguageSwitcher(
                              app: app,
                              availableCodes: scripture.availableLanguages,
                            ),
                            const SizedBox(height: 14),
                          ],
                          if (scripture.hasChapters &&
                              activeChapter != null) ...[
                            AtmaText(
                              activeChapter.titleFor(
                                AppLanguage.values.firstWhere(
                                  (l) => l.code == langCode,
                                  orElse: () => app.readingLanguage,
                                ),
                              ),
                              translate: false,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            if (activeChapter.summary.trim().isNotEmpty) ...[
                              const SizedBox(height: 6),
                              AtmaText(
                                activeChapter.summary,
                                translate: false,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  height: 1.5,
                                  color: AtmaColors.muted(context),
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            const Divider(height: 1),
                            const SizedBox(height: 18),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (isLoading && blocks.isEmpty && steps.isEmpty)
                    const SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: 18),
                      sliver: SliverToBoxAdapter(child: AtmaChapterSkeleton()),
                    )
                  else if (scripture.isRitualVidhi)
                    (steps.isEmpty
                        ? const SliverPadding(
                            padding: EdgeInsets.symmetric(horizontal: 18),
                            sliver: SliverToBoxAdapter(
                              child: EmptyState(
                                icon: Icons.spa_outlined,
                                title: 'Ritual steps coming soon',
                                message:
                                    'Steps for this guide have not been added yet.',
                              ),
                            ),
                          )
                        : SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            sliver: SliverList.builder(
                              addAutomaticKeepAlives: false,
                              addRepaintBoundaries: true,
                              itemCount: steps.length,
                              itemBuilder: (context, index) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: RepaintBoundary(
                                  child: AtmaSmoothReveal(
                                    animate: !_isActivelyScrolling,
                                    child: _VidhiStepCard(
                                      step: steps[index],
                                      langCode: langCode,
                                      fontScale: app.fontScale,
                                      sanskritFont: app.sanskritFont,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ))
                  else if (blocks.isEmpty)
                    const SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: 18),
                      sliver: SliverToBoxAdapter(
                        child: EmptyState(
                          icon: Icons.auto_stories_outlined,
                          title: 'Story content coming soon',
                          message:
                              'Narrative blocks for this chapter are not available yet.',
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      sliver: SliverList.builder(
                        addAutomaticKeepAlives: false,
                        addRepaintBoundaries: true,
                        itemCount: blocks.length,
                        itemBuilder: (context, index) => Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: RepaintBoundary(
                            child: AtmaSmoothReveal(
                              animate: !_isActivelyScrolling,
                              child: _ReadingBlockView(
                                block: blocks[index],
                                langCode: langCode,
                                fontScale: app.fontScale,
                                sanskritFont: app.sanskritFont,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      18,
                      10,
                      18,
                      chapters.length > 1 ? 96 : 36,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: !scripture.isCoreVedanta
                          ? _OptionalChapterVedanticPerspective(
                              key: ValueKey(
                                'direct_vedantic_${scripture.id}_$activeChapterNum',
                              ),
                              reflectionText:
                                  activeChapter?.vedanticReflectionFor(
                                    langCode,
                                  ) ??
                                  '',
                              onAskAcharya: () {
                                if (app.isLimitedAccessMode) {
                                  showFeatureUnavailableSheet(
                                    context: context,
                                    app: app,
                                    feature: RestrictedFeature.acharya,
                                  );
                                  return;
                                }
                                app.go(Destination.acharya);
                              },
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  String _effectiveReadingLanguage(Scripture scripture) {
    final preferred = app.readingLanguage.code;
    if (scripture.availableLanguages.contains(preferred)) return preferred;
    if (scripture.availableLanguages.contains(scripture.primaryLanguage)) {
      return scripture.primaryLanguage;
    }
    return scripture.availableLanguages.firstOrNull ?? preferred;
  }

  String _subtitleLabel(Scripture s) {
    final parts = <String>[s.authenticityTier.label];
    if (s.isLocalized && s.regionOrigin != 'UNIVERSAL') {
      parts.add(s.regionOrigin[0] + s.regionOrigin.substring(1).toLowerCase());
    }
    return parts.join(' · ');
  }
}

class _DirectLanguageSwitcher extends StatelessWidget {
  const _DirectLanguageSwitcher({
    required this.app,
    required this.availableCodes,
  });

  final AppController app;
  final List<String> availableCodes;

  @override
  Widget build(BuildContext context) {
    const allOptions = [
      (AppLanguage.english, 'EN'),
      (AppLanguage.hindi, 'HI'),
      (AppLanguage.nepali, 'NE'),
    ];
    final options = allOptions
        .where((opt) => availableCodes.contains(opt.$1.code))
        .toList();
    if (options.length <= 1) return const SizedBox.shrink();

    final current = options.any((o) => o.$1 == app.readingLanguage)
        ? app.readingLanguage
        : options.first.$1;

    final selectedBg =
        AtmaColors.actionColors[Theme.of(context).brightness]!.first;
    return Center(
      child: Container(
        key: const ValueKey('direct_reader_language_switcher'),
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: AtmaColors.subtleSurface(context),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (lang, label) in options)
              InkWell(
                key: ValueKey('direct_lang_${lang.code}'),
                borderRadius: BorderRadius.circular(AtmaTokens.radiusSm),
                onTap: () {
                  if (current != lang) {
                    HapticFeedback.selectionClick();
                    app.setReadingLanguage(lang);
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: current == lang ? selectedBg : null,
                    borderRadius: BorderRadius.circular(AtmaTokens.radiusSm),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: current == lang
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: current == lang
                          ? AtmaColors.onAction
                          : AtmaColors.muted(context),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ReadingBlockView extends StatefulWidget {
  const _ReadingBlockView({
    required this.block,
    required this.langCode,
    required this.fontScale,
    this.sanskritFont,
  });

  final ReadingBlock block;
  final String langCode;
  final double fontScale;
  final String? sanskritFont;

  @override
  State<_ReadingBlockView> createState() => _ReadingBlockViewState();
}

class _ReadingBlockViewState extends State<_ReadingBlockView> {
  bool _noteExpanded = false;

  @override
  Widget build(BuildContext context) {
    final text = widget.block.textFor(widget.langCode);
    final note = widget.block.vedanticNoteFor(widget.langCode);

    Widget content;
    switch (widget.block.blockType) {
      case 'HEADING':
        content = Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 2),
          child: Text(
            text,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: AtmaColors.headingContrast(context),
            ),
          ),
        );
      case 'EMBEDDED_SHLOKA':
      case 'PHALASHRUTI':
        content = Panel(
          tinted: true,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.block.sanskritText.trim().isNotEmpty) ...[
                Text(
                  widget.block.sanskritText.trim(),
                  locale: const Locale('sa'),
                  textAlign: TextAlign.center,
                  style: AtmaType.scripture(
                    fontName: widget.sanskritFont,
                    size: 18 * widget.fontScale,
                    height: 1.65,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                if (widget.block.transliteration.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    widget.block.transliteration.trim(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5 * widget.fontScale,
                      fontStyle: FontStyle.italic,
                      color: AtmaColors.muted(context),
                    ),
                  ),
                ],
                if (text.isNotEmpty) const SizedBox(height: 10),
              ],
              if (text.isNotEmpty)
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 15 * widget.fontScale,
                    height: 1.65,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
            ],
          ),
        );
      case 'DIALOGUE':
        content = Container(
          padding: const EdgeInsets.only(left: 14),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: AtmaColors.accent(context).withValues(alpha: 0.5),
                width: 2.5,
              ),
            ),
          ),
          child: Text(
            text,
            style: TextStyle(
              fontSize: 16 * widget.fontScale,
              height: 1.75,
              fontStyle: FontStyle.italic,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        );
      case 'MORAL':
        content = Panel(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.lightbulb_outline_rounded,
                size: 18,
                color: AtmaColors.accent(context),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 15 * widget.fontScale,
                    height: 1.6,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      default:
        content = Text(
          text,
          style: TextStyle(
            fontSize: 16.5 * widget.fontScale,
            height: 1.78,
            letterSpacing: 0.12,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        );
    }

    if (note.isEmpty) return content;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        content,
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
            child: Panel(
              tinted: true,
              padding: const EdgeInsets.all(12),
              child: Text(
                note,
                style: TextStyle(fontSize: 14 * widget.fontScale, height: 1.6),
              ),
            ),
          ),
      ],
    );
  }
}

class _VidhiStepCard extends StatefulWidget {
  const _VidhiStepCard({
    required this.step,
    required this.langCode,
    required this.fontScale,
    this.sanskritFont,
  });

  final VidhiStep step;
  final String langCode;
  final double fontScale;
  final String? sanskritFont;

  @override
  State<_VidhiStepCard> createState() => _VidhiStepCardState();
}

class _VidhiStepCardState extends State<_VidhiStepCard> {
  bool _symbolismOpen = false;

  @override
  Widget build(BuildContext context) {
    final title = widget.step.titleFor(widget.langCode);
    final instruction = widget.step.instructionFor(widget.langCode);
    final symbolism = widget.step.vedanticSymbolismFor(widget.langCode);
    return Panel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Tag('${widget.step.number}. ${widget.step.stepType}'),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (instruction.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              instruction,
              style: TextStyle(fontSize: 15.5 * widget.fontScale, height: 1.68),
            ),
          ],
          if (widget.step.mantraSanskrit.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AtmaColors.tint(context),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    widget.step.mantraSanskrit.trim(),
                    locale: const Locale('sa'),
                    textAlign: TextAlign.center,
                    style: AtmaType.scripture(
                      fontName: widget.sanskritFont,
                      size: 17 * widget.fontScale,
                      height: 1.6,
                    ),
                  ),
                  if (widget.step.mantraTransliteration.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      widget.step.mantraTransliteration.trim(),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13 * widget.fontScale,
                        fontStyle: FontStyle.italic,
                        color: AtmaColors.muted(context),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (symbolism.isNotEmpty) ...[
            const SizedBox(height: 8),
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() => _symbolismOpen = !_symbolismOpen),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _symbolismOpen
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: AtmaColors.accent(context),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Vedantic Symbolism (Optional)',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AtmaColors.accent(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_symbolismOpen)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  symbolism,
                  style: TextStyle(
                    fontSize: 14 * widget.fontScale,
                    height: 1.6,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _OptionalChapterVedanticPerspective extends StatefulWidget {
  const _OptionalChapterVedanticPerspective({
    super.key,
    required this.reflectionText,
    required this.onAskAcharya,
  });

  final String reflectionText;
  final VoidCallback onAskAcharya;

  @override
  State<_OptionalChapterVedanticPerspective> createState() =>
      _OptionalChapterVedanticPerspectiveState();
}

class _OptionalChapterVedanticPerspectiveState
    extends State<_OptionalChapterVedanticPerspective> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return AtmaGlass(
      radius: 16,
      dense: true,
      shadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            key: const ValueKey('direct_vedantic_toggle'),
            borderRadius: BorderRadius.circular(16),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                          _expanded ? 'Inner Advaita & spiritual essence' : 'Tap to explore the deeper Vedantic perspective',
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
                  if (widget.reflectionText.isNotEmpty)
                    Text(
                      widget.reflectionText,
                      style: const TextStyle(fontSize: 15, height: 1.68),
                    )
                  else
                    AtmaText(
                      'Reflect on the inner symbol of this story through Self-awareness and ask Acharya for a Vedantic insight.',
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.6,
                        color: AtmaColors.muted(context),
                      ),
                    ),
                  const SizedBox(height: 14),
                  AtmaFilledButton.tonalIcon(
                    onPressed: widget.onAskAcharya,
                    icon: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 17,
                    ),
                    label: const AtmaText('Ask Acharya'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ChapterNavDock extends StatelessWidget {
  const _ChapterNavDock({
    required this.label,
    required this.hasPrev,
    required this.hasNext,
    required this.onPrev,
    required this.onNext,
    required this.onPickChapter,
  });

  final String label;
  final bool hasPrev, hasNext;
  final VoidCallback onPrev, onNext, onPickChapter;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AtmaGlass(
      radius: 28,
      dense: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: [
            IconButton(
              tooltip: context.tr('Previous chapter'),
              onPressed: hasPrev ? onPrev : null,
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: onPickChapter,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AtmaText(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: dark ? Colors.white : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: context.tr('Next chapter'),
              onPressed: hasNext ? onNext : null,
              icon: const Icon(Icons.arrow_forward_rounded),
            ),
          ],
        ),
      ),
    );
  }
}
