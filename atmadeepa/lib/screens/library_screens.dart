import 'dart:io' as io;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../content_catalog.dart';
import '../services/cloud_asset_manager.dart';
import '../ui_components.dart';
import '../widgets/access_notice.dart';
import '../widgets/dipa_widgets.dart';

/// The twelve principal Upanishads (Daśopaniṣad + Śvetāśvatara & Kaivalya).
const Set<String> _principalUpanishadIds = {
  'isha',
  'kena',
  'katha',
  'prashna',
  'mundaka',
  'mandukya',
  'taittiriya',
  'aitareya',
  'chandogya',
  'brihadaranyaka',
  'shvetashvatara',
  'kaivalya',
};

/// Splits image-heavy grids into independent top-level list rows. A [Wrap]
/// makes every cover part of one very tall render object, so Flutter must lay
/// out and raster-cache the entire bookshelf even when most rows are offscreen.
/// These rows remain lazy children of the surrounding [ContentList].
List<Widget> _lazyGridRows({
  required BuildContext context,
  required int itemCount,
  required String keyPrefix,
  required Widget Function(BuildContext context, int index, double width)
  itemBuilder,
  double spacing = 12,
  double wideBreakpoint = 600,
}) {
  if (itemCount == 0) return const <Widget>[];

  final viewportWidth = MediaQuery.sizeOf(context).width;
  final contentWidth = (viewportWidth - 32).clamp(0.0, 780.0);
  final columns = contentWidth >= wideBreakpoint ? 3 : 2;
  final rowCount = (itemCount / columns).ceil();

  return [
    for (var row = 0; row < rowCount; row++)
      KeyedSubtree(
        key: ValueKey('${keyPrefix}_row_$row'),
        child: Padding(
          padding: EdgeInsets.only(bottom: spacing),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth =
                  (constraints.maxWidth - spacing * (columns - 1)) / columns;
              final firstIndex = row * columns;
              final lastIndex = (firstIndex + columns).clamp(0, itemCount);
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var index = firstIndex; index < lastIndex; index++) ...[
                    if (index > firstIndex) SizedBox(width: spacing),
                    SizedBox(
                      width: itemWidth,
                      child: itemBuilder(context, index, itemWidth),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
  ];
}

class DarshanamScreen extends StatefulWidget {
  const DarshanamScreen({super.key, required this.app});
  final AppController app;

  @override
  State<DarshanamScreen> createState() => _DarshanamScreenState();
}

class _DarshanamScreenState extends State<DarshanamScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _upanishadsSectionKey = GlobalKey();
  TabController? _tabController;
  String _searchQuery = '';
  ScriptureRealm _activeRealm = ScriptureRealm.coreVedanta;
  String _selectedFilter =
      'all'; // all, prasthana, prakarana, upanishads, gita, sutras
  String _heritageCategoryFilter = 'all';
  String _upanishadGroup = 'theme'; // 'theme' or 'veda'
  final Set<String> _expandedDrawers = {'principal'};

  AppController get app => widget.app;

  TabController _ensureTabController() {
    return _tabController ??= TabController(
      length: 2,
      vsync: this,
      initialIndex: _activeRealm == ScriptureRealm.coreVedanta ? 0 : 1,
    )..addListener(_handleRealmTabChange);
  }

  /// Adds/removes a scripture from favourites (My Books) and shows feedback.
  void _toggleFavorite(String scriptureId) {
    final wasFavorite = app.isFavoriteScripture(scriptureId);
    app.toggleFavoriteScripture(scriptureId);
    if (!mounted) return;
    setState(() {});
    final title = app.catalog.scripture(scriptureId).titleEnglish;
    showMessage(
      context,
      wasFavorite
          ? '$title removed from your favourites'
          : '$title added to your favourites',
      translate: false,
      duration: const Duration(milliseconds: 1600),
    );
  }

  @override
  void initState() {
    super.initState();
    _ensureTabController();
  }

  void _handleRealmTabChange() {
    final controller = _tabController;
    if (controller == null) return;
    final nextRealm = controller.index == 0
        ? ScriptureRealm.coreVedanta
        : ScriptureRealm.sacredHeritage;
    if (nextRealm != _activeRealm && mounted) {
      setState(() => _activeRealm = nextRealm);
    }
  }

  @override
  void dispose() {
    _tabController?.removeListener(_handleRealmTabChange);
    _tabController?.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToUpanishads() {
    final targetContext = _upanishadsSectionKey.currentContext;
    if (targetContext != null) {
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
      );
    } else if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  void _askAcharya(String topicPrompt) {
    if (app.isLimitedAccessMode) {
      showFeatureUnavailableSheet(
        context: context,
        app: app,
        feature: RestrictedFeature.acharya,
      );
      return;
    }
    app.go(Destination.acharya);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final allScriptures = app.catalog.scriptures;

    // Filtered scriptures if searching
    final matchingScriptures = _searchQuery.trim().isEmpty
        ? const <Scripture>[]
        : allScriptures.where((s) => s.matchesSearch(_searchQuery)).toList();

    // Scriptures for major Core Vedanta categories only (never Sacred Heritage)
    final vedantaScriptures = allScriptures
        .where((s) => s.isCoreVedanta)
        .toList();
    final gitaScriptures = vedantaScriptures
        .where((s) => s.category == ScriptureCategory.gita)
        .toList();
    final sutrasScriptures = vedantaScriptures
        .where((s) => s.category == ScriptureCategory.sutras)
        .toList();
    final upanishadScriptures = vedantaScriptures
        .where((s) => s.category == ScriptureCategory.upanishads)
        .toList();
    final prakaranaScriptures = vedantaScriptures
        .where((s) => s.category == ScriptureCategory.prakarana)
        .toList();

    // My Books: the scriptures the seeker has starred as favourites.
    final myBooks = allScriptures
        .where((s) => app.isFavoriteScripture(s.id))
        .toList();

    // Recent reading passages for "Continue Reading"
    final recentVerses = <({Scripture scripture, Passage verse})>[];
    if (app.current.id.isNotEmpty) {
      recentVerses.add((scripture: app.currentScripture, verse: app.current));
    }
    // Add additional landmark passages if needed
    for (final id in const [
      'brihadaranyaka_1_4_10',
      'mandukya_2',
      'gita_2_47',
    ]) {
      final p = app.catalog.findPassage(id);
      if (p != null && p.id != app.current.id) {
        recentVerses.add((
          scripture: app.catalog.scripture(p.scriptureId),
          verse: p,
        ));
      }
    }

    return Scaffold(
      appBar: PageHeader(
        title: app.uiLanguage == AppLanguage.english
            ? 'Scriptures'
            : 'ग्रन्थाः',
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: DipaBalancePill(
              app: app,
              compact: true,
              onTap: () {
                if (app.isLimitedAccessMode) {
                  showFeatureUnavailableSheet(
                    context: context,
                    app: app,
                    feature: RestrictedFeature.dipa,
                  );
                  return;
                }
                app.openDipaHub();
              },
            ),
          ),
          _TopProfileAvatar(app: app),
          const SizedBox(width: 8),
        ],
      ),
      body: _searchQuery.trim().isNotEmpty
          ? ContentList(
              controller: _scrollController,
              cacheExtent: 900,
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 110),
              children: [
                _buildSearchField(context, dark),
                const SizedBox(height: 20),
                SectionLabel('Search Results (${matchingScriptures.length})'),
                const SizedBox(height: 12),
                if (matchingScriptures.isEmpty)
                  const EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'No scriptures found',
                    message: 'Try another sacred title or Sanskrit term.',
                  )
                else
                  ..._buildThumbnailGridRows(
                    context,
                    matchingScriptures,
                    keyPrefix: 'search',
                  ),
              ],
            )
          : NestedScrollView(
              controller: _scrollController,
              physics: AtmaScrollPhysics.elastic,
              headerSliverBuilder: (headerContext, innerBoxIsScrolled) {
                final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                final tabBarHeight = (48 * textScale).clamp(48.0, 64.0);
                final chipsHeight = (40 * textScale).clamp(40.0, 56.0);
                final pinnedExtent = 6 + tabBarHeight + 10 + chipsHeight + 10;
                return [
                  SliverToBoxAdapter(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 780),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 1. Search Sacred Texts Input Bar
                              _buildSearchField(context, dark),
                              const SizedBox(height: 18),

                              // 2. Continue Reading Section
                              if (recentVerses.isNotEmpty) ...[
                                const SectionLabel('Continue Reading'),
                                const SizedBox(height: 10),
                                SizedBox(
                                  height:
                                      164 +
                                      MediaQuery.textScalerOf(
                                        context,
                                      ).scale(110) -
                                      110,
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    clipBehavior: Clip.none,
                                    scrollCacheExtent:
                                        const ScrollCacheExtent.pixels(600),
                                    itemCount: recentVerses.length,
                                    separatorBuilder: (_, index) =>
                                        const SizedBox(width: 12),
                                    itemBuilder: (context, index) {
                                      final item = recentVerses[index];
                                      final ts = app
                                          .positionTimestamps[item.scripture.id];
                                      return KeyedSubtree(
                                        key: ValueKey(
                                          'continue_${item.verse.id}',
                                        ),
                                        child: _ContinueReadingCard(
                                          scripture: item.scripture,
                                          verse: item.verse,
                                          lastOpened: ts != null
                                              ? DateTime
                                                    .fromMillisecondsSinceEpoch(
                                                      ts,
                                                    )
                                              : null,
                                          onTap: () =>
                                              app.openPassage(item.verse.id),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 14),
                                _BookmarksAndNotesTile(app: app),
                                const SizedBox(height: 10),
                                _GranthaVaaniLibraryTile(app: app),
                                const SizedBox(height: 24),
                              ],

                              // 3. My Books Section (above Vedanta / Sacred Heritage tabs)
                              const SectionLabel('My Books'),
                              const SizedBox(height: 10),
                              if (myBooks.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: AtmaText(
                                    'Tap the star on any scripture to add it to your favourites.',
                                    key: const ValueKey('my_books_empty_hint'),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AtmaColors.muted(context),
                                    ),
                                  ),
                                )
                              else
                                SizedBox(
                                  height: 196,
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    clipBehavior: Clip.none,
                                    scrollCacheExtent:
                                        const ScrollCacheExtent.pixels(600),
                                    itemCount: myBooks.length,
                                    separatorBuilder: (_, index) =>
                                        const SizedBox(width: 12),
                                    itemBuilder: (context, index) {
                                      final s = myBooks[index];
                                      return KeyedSubtree(
                                        key: ValueKey('my_book_${s.id}'),
                                        child: _ScriptureThumbnailCard(
                                          scripture: s,
                                          width: 132,
                                          aspectRatio: 0.70,
                                          isSaved: true,
                                          onToggleSave: () =>
                                              _toggleFavorite(s.id),
                                          onTap: () => app.go(
                                            Destination.scripture,
                                            id: s.id,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              const SizedBox(height: 10),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  SliverOverlapAbsorber(
                    handle: NestedScrollView.sliverOverlapAbsorberHandleFor(
                      headerContext,
                    ),
                    sliver: SliverPersistentHeader(
                      pinned: true,
                      delegate: _RealmTabsHeaderDelegate(
                        extent: pinnedExtent,
                        isDark: dark,
                        isPinned: innerBoxIsScrolled,
                        activeRealm: _activeRealm,
                        selectedFilter: _selectedFilter,
                        heritageCategoryFilter: _heritageCategoryFilter,
                        heritageFilterCount:
                            app.heritageFilters.activeFilterCount,
                        scriptureCount: allScriptures.length,
                        child: Align(
                          key: const ValueKey('realm_tabs_header'),
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 780),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(height: 6),
                                SizedBox(
                                  height: tabBarHeight,
                                  child: _buildRealmSwitcher(
                                    context,
                                    _ensureTabController(),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  child: SizedBox(
                                    height: chipsHeight,
                                    child:
                                        _activeRealm ==
                                            ScriptureRealm.coreVedanta
                                        ? _buildCategoryChips(context)
                                        : _buildHeritageFilterBar(
                                            context,
                                            allScriptures,
                                          ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ];
              },
              body: TabBarView(
                controller: _ensureTabController(),
                children: [
                  Builder(
                    builder: (tabContext) => ContentList(
                      nestedScrollBody: true,
                      pageStorageKey: const PageStorageKey<String>(
                        'vedanta_realm_list',
                      ),
                      cacheExtent: 900,
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                      children: [
                        // 4. Prasthāna Trayī (Major Category: Exactly 3 Thumbnails)
                        if (_selectedFilter == 'all' ||
                            _selectedFilter == 'prasthana' ||
                            _selectedFilter == 'gita' ||
                            _selectedFilter == 'sutras') ...[
                          _buildSectionHeader(
                            tabContext,
                            title: app.uiLanguage == AppLanguage.english
                                ? 'Prasthāna Trayī'
                                : 'प्रस्थानत्रयी',
                            onAskAcharya: () => _askAcharya(
                              'Explain the harmony and core teachings of Prasthana Trayi (Upanishads, Bhagavad Gita, and Brahma Sutras).',
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildPrasthanaTrayi(
                            tabContext,
                            upanishads: upanishadScriptures,
                            gita: gitaScriptures.firstOrNull,
                            sutras: sutrasScriptures.firstOrNull,
                          ),
                          const SizedBox(height: 26),
                        ],

                        // 5. Prakaraṇa Granthas (Major Category)
                        if (_selectedFilter == 'all' ||
                            _selectedFilter == 'prakarana') ...[
                          _buildSectionHeader(
                            tabContext,
                            title: app.uiLanguage == AppLanguage.english
                                ? 'Prakaraṇa Granthas'
                                : 'प्रकरणग्रन्थाः',
                            onAskAcharya: () => _askAcharya(
                              'Guide me through the foundational Prakarana Granthas like Vivekachudamani, Tattvabodha and Atmabodha.',
                            ),
                          ),
                          const SizedBox(height: 12),
                          ..._buildThumbnailGridRows(
                            tabContext,
                            prakaranaScriptures,
                            keyPrefix: 'prakarana',
                          ),
                          const SizedBox(height: 26),
                        ],

                        // 6. Upanishads (Sacred Revelations, Veda Lineage & Authentic Vedantic Classification)
                        if (_selectedFilter == 'all' ||
                            _selectedFilter == 'upanishads') ...[
                          Container(
                            key: _upanishadsSectionKey,
                            child: _buildSectionHeader(
                              tabContext,
                              title: app.uiLanguage == AppLanguage.english
                                  ? 'Upanishads'
                                  : 'उपनिषदः',
                              onAskAcharya: () => _askAcharya(
                                'Teach me about the Upanishadic inquiry into pure consciousness and the Mahavakyas.',
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          ..._buildThumbnailGridRows(
                            tabContext,
                            upanishadScriptures,
                            showVeda: true,
                            keyPrefix: 'upanishads',
                          ),
                          const SizedBox(height: 24),
                          _buildSectionHeader(
                            tabContext,
                            title: app.uiLanguage == AppLanguage.english
                                ? 'Vedantic Classification'
                                : 'वेदान्त-विषय-वर्गीकरणम्',
                            onAskAcharya: () => _askAcharya(
                              'Explain the traditional classification of the Upanishads according to Advaita Vedanta and the Muktika canon.',
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              _GroupingPill(
                                label: 'By theme',
                                selected: _upanishadGroup == 'theme',
                                onTap: () =>
                                    setState(() => _upanishadGroup = 'theme'),
                              ),
                              const SizedBox(width: 8),
                              _GroupingPill(
                                label: 'By Veda',
                                selected: _upanishadGroup == 'veda',
                                onTap: () =>
                                    setState(() => _upanishadGroup = 'veda'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          if (_upanishadGroup == 'theme')
                            ..._buildUpanishadThemeDrawers(
                              tabContext,
                              upanishadScriptures,
                            )
                          else
                            ..._buildUpanishadVedaDrawers(
                              tabContext,
                              upanishadScriptures,
                            ),
                          const SizedBox(height: 20),
                        ],
                      ],
                    ),
                  ),
                  Builder(
                    builder: (tabContext) => ContentList(
                      nestedScrollBody: true,
                      pageStorageKey: const PageStorageKey<String>(
                        'heritage_realm_list',
                      ),
                      cacheExtent: 900,
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                      children: _buildSacredHeritageBody(
                        tabContext,
                        allScriptures,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildRealmSwitcher(
    BuildContext context,
    TabController tabController,
  ) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: dark ? AtmaColors.surfaceDark : AtmaColors.surfaceLight,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AtmaColors.glassEdge(context)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: TabBar(
            controller: tabController,
            indicator: BoxDecoration(
              gradient: AtmaColors.actionFill(context),
              borderRadius: BorderRadius.circular(14),
            ),
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: Colors.transparent,
            splashBorderRadius: BorderRadius.circular(14),
            labelColor: AtmaColors.onAction,
            unselectedLabelColor: dark ? Colors.white70 : Colors.black87,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
            ),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13.5,
            ),
            tabs: [
              Tab(
                height: 38,
                key: const ValueKey('realm_tab_vedanta'),
                text: context.tr('Vedanta'),
              ),
              Tab(
                height: 38,
                key: const ValueKey('realm_tab_heritage'),
                text: context.tr('Sacred Heritage'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _heritageGroupCode(Scripture s) {
    final raw = s.categoryGroupCode;
    if (raw.isNotEmpty) return raw;
    return s.category.code;
  }

  String _heritageGroupTitle(BuildContext context, String code) {
    final info = app.catalog.categoryInfo(code);
    if (info != null) {
      return info.titleFor(app.uiLanguage);
    }
    for (final cat in ScriptureCategory.values) {
      if (cat.code == code) {
        return app.uiLanguage == AppLanguage.english ? cat.title : cat.sanskrit;
      }
    }
    if (code == 'PURANAS_VRATA' || code == 'PURANA_VRATA') {
      return app.uiLanguage == AppLanguage.english
          ? 'Puranas & Vrata Katha'
          : 'पुराण-व्रत-कथाः';
    }
    return code
        .split('_')
        .where((p) => p.isNotEmpty)
        .map((p) => '${p[0].toUpperCase()}${p.substring(1).toLowerCase()}')
        .join(' ');
  }

  List<({String code, String title, String askLabel})> _heritageGroups(
    BuildContext context,
    List<Scripture> heritageScriptures,
  ) {
    final groups = <({String code, String title, String askLabel})>[];
    final seen = <String>{};

    // 1. Canonical Sacred Heritage categories in traditional order
    for (final cat in ScriptureCategory.values) {
      if (cat.isCoreVedanta) continue;
      if (heritageScriptures.any((s) => _heritageGroupCode(s) == cat.code)) {
        seen.add(cat.code);
        groups.add((
          code: cat.code,
          title: app.uiLanguage == AppLanguage.english
              ? cat.title
              : cat.sanskrit,
          askLabel: cat.title,
        ));
      }
    }

    // 2. Any custom Sacred Heritage categories (e.g. PURANAS_VRATA from Studio)
    final customCodes = <String>[];
    for (final s in heritageScriptures) {
      final code = _heritageGroupCode(s);
      if (seen.add(code)) {
        customCodes.add(code);
      }
    }
    customCodes.sort((a, b) {
      final sa = app.catalog.categoryInfo(a)?.sortOrder ?? 999;
      final sb = app.catalog.categoryInfo(b)?.sortOrder ?? 999;
      return sa != sb ? sa.compareTo(sb) : a.compareTo(b);
    });
    for (final code in customCodes) {
      final title = _heritageGroupTitle(context, code);
      final askLabel = app.catalog.categoryInfo(code)?.titleEnglish ?? title;
      groups.add((code: code, title: title, askLabel: askLabel));
    }
    return groups;
  }

  Widget _buildHeritageFilterBar(
    BuildContext context,
    List<Scripture> allScriptures,
  ) {
    final heritageAll = allScriptures.where((s) => !s.isCoreVedanta).toList();
    final activeGroups = _heritageGroups(context, heritageAll);
    final filters = <(String, String)>[
      ('all', 'All'),
      for (final g in activeGroups) (g.code, g.title),
    ];
    final activeCount = app.heritageFilters.activeFilterCount;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 38,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: filters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final f = filters[index];
                final selected = _heritageCategoryFilter == f.$1;
                return InkWell(
                  key: ValueKey('heritage_cat_${f.$1}'),
                  borderRadius: BorderRadius.circular(20),
                  onTap: () {
                    setState(() => _heritageCategoryFilter = f.$1);
                    if (_scrollController.hasClients) {
                      _scrollController.jumpTo(0);
                    }
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: ShapeDecoration(
                      gradient: selected ? AtmaColors.actionFill(context) : null,
                      color: selected ? null : AtmaColors.glassFill(context),
                      shape: StadiumBorder(
                        side: BorderSide(
                          color: selected
                              ? Colors.transparent
                              : AtmaColors.glassEdge(context),
                        ),
                      ),
                    ),
                    child: AtmaText(
                      f.$2,
                      style: TextStyle(
                        color: selected
                            ? AtmaColors.onAction
                            : (dark ? Colors.white70 : Colors.black87),
                        fontSize: 13,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          key: const ValueKey('heritage_filter_button'),
          borderRadius: BorderRadius.circular(20),
          onTap: () => _showHeritageFilterSheet(context),
          child: Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: ShapeDecoration(
              color: activeCount > 0
                  ? AtmaColors.tint(context)
                  : AtmaColors.glassFill(context),
              shape: StadiumBorder(
                side: BorderSide(
                  color: activeCount > 0
                      ? AtmaColors.accent(context)
                      : AtmaColors.glassEdge(context),
                ),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.tune_rounded,
                  size: 16,
                  color: activeCount > 0
                      ? AtmaColors.accent(context)
                      : AtmaColors.muted(context),
                ),
                const SizedBox(width: 5),
                AtmaText(
                  activeCount > 0 ? 'Filter ($activeCount)' : 'Filter',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: activeCount > 0
                        ? AtmaColors.accent(context)
                        : (dark ? Colors.white70 : Colors.black87),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildSacredHeritageBody(
    BuildContext context,
    List<Scripture> allScriptures,
  ) {
    final heritageAll = allScriptures.where((s) => !s.isCoreVedanta).toList();
    final allGroupCodes = {
      for (final s in heritageAll) _heritageGroupCode(s),
    };
    final effectiveCategoryFilter =
        _heritageCategoryFilter != 'all' &&
            allGroupCodes.contains(_heritageCategoryFilter)
        ? _heritageCategoryFilter
        : 'all';

    final filtered = heritageAll.where((s) {
      if (effectiveCategoryFilter != 'all' &&
          _heritageGroupCode(s) != effectiveCategoryFilter) {
        return false;
      }
      return app.heritageFilters.matchesHeritageScripture(s);
    }).toList();

    if (filtered.isEmpty) {
      final hasAnyHeritage = heritageAll.isNotEmpty;
      return [
        EmptyState(
          icon: Icons.auto_stories_outlined,
          title: hasAnyHeritage
              ? 'No matching texts'
              : 'Sacred Heritage library',
          message: hasAnyHeritage
              ? 'Adjust your authenticity, format, or region filters to see more texts.'
              : 'Vedas, Purāṇas, Itihāsa, Kathās, Stotras, and regional traditions will appear here as they are published.',
          action: hasAnyHeritage && !app.heritageFilters.isDefault
              ? AtmaFilledButton.tonalIcon(
                  onPressed: () {
                    app.updateHeritageFilters(const HeritageFilterPrefs());
                    setState(() => _heritageCategoryFilter = 'all');
                  },
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const AtmaText('Reset filters'),
                )
              : null,
        ),
      ];
    }

    final groups = _heritageGroups(context, filtered);

    return [
      for (final g in groups) ...[
        _buildSectionHeader(
          context,
          title: g.title,
          onAskAcharya: () => _askAcharya(
            'Explain the spiritual significance of ${g.askLabel} and how it relates to Vedanta.',
          ),
        ),
        const SizedBox(height: 12),
        ..._buildThumbnailGridRows(
          context,
          filtered.where((s) => _heritageGroupCode(s) == g.code).toList(),
          keyPrefix: 'heritage_${g.code}',
        ),
        const SizedBox(height: 24),
      ],
    ];
  }

  Future<void> _showHeritageFilterSheet(BuildContext context) {
    return showGlassBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final prefs = app.heritageFilters;
          void update(HeritageFilterPrefs next) {
            app.updateHeritageFilters(next);
            setSheetState(() {});
            if (mounted) setState(() {});
          }

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Customize Sacred Heritage',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextButton(
                        onPressed: () => update(const HeritageFilterPrefs()),
                        child: const AtmaText('Reset'),
                      ),
                    ],
                  ),
                  const SectionLabel('Authenticity & Source Type'),
                  CheckboxListTile(
                    key: const ValueKey('filter_canonical'),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: prefs.showCanonicalShastric,
                    title: const AtmaText('Canonical Scriptures (Śāstric)'),
                    subtitle: const AtmaText(
                      'Vedas, Purāṇas, Itihāsa, Yoga & Āgama',
                    ),
                    onChanged: (v) => update(
                      prefs.copyWith(showCanonicalShastric: v ?? true),
                    ),
                  ),
                  CheckboxListTile(
                    key: const ValueKey('filter_parampara'),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: prefs.showTraditionalParampara,
                    title: const AtmaText('Traditional Vrata & Paramparā'),
                    subtitle: const AtmaText(
                      'Swasthani, Satyanārāyaṇa, Stotras & Pūjā',
                    ),
                    onChanged: (v) => update(
                      prefs.copyWith(showTraditionalParampara: v ?? true),
                    ),
                  ),
                  CheckboxListTile(
                    key: const ValueKey('filter_folk'),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: prefs.showFolkCultural,
                    title: const AtmaText('Folk & Cultural Stories (Lok Kathā)'),
                    subtitle: const AtmaText(
                      'Regional oral legends of Nepal & India',
                    ),
                    onChanged: (v) =>
                        update(prefs.copyWith(showFolkCultural: v ?? true)),
                  ),
                  CheckboxListTile(
                    key: const ValueKey('filter_moral'),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: prefs.showMoralWisdom,
                    title: const AtmaText('Moral & Wisdom Tales'),
                    subtitle: const AtmaText(
                      'Panchatantra, Hitopadeśa & saint stories',
                    ),
                    onChanged: (v) =>
                        update(prefs.copyWith(showMoralWisdom: v ?? true)),
                  ),
                  const SectionLabel('Reading Structure'),
                  CheckboxListTile(
                    key: const ValueKey('filter_shloka_texts'),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: prefs.includeShlokaTexts,
                    title: const AtmaText('Scriptures with Sanskrit Shlokas'),
                    onChanged: (v) =>
                        update(prefs.copyWith(includeShlokaTexts: v ?? true)),
                  ),
                  CheckboxListTile(
                    key: const ValueKey('filter_direct_reading'),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: prefs.includeDirectReading,
                    title: const AtmaText('Direct-Reading Prose & Kathās'),
                    onChanged: (v) =>
                        update(prefs.copyWith(includeDirectReading: v ?? true)),
                  ),
                  CheckboxListTile(
                    key: const ValueKey('filter_ritual_vidhi'),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: prefs.includeRitualVidhi,
                    title: const AtmaText('Ritual & Pūjā Vidhi Guides'),
                    onChanged: (v) =>
                        update(prefs.copyWith(includeRitualVidhi: v ?? true)),
                  ),
                  const SectionLabel('Regional Traditions'),
                  CheckboxListTile(
                    key: const ValueKey('filter_localized'),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: prefs.includeLocalized,
                    title: const AtmaText('Include Localized / Regional Texts'),
                    onChanged: (v) =>
                        update(prefs.copyWith(includeLocalized: v ?? true)),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (code, label) in const [
                        ('ALL', 'All Regions'),
                        ('NEPAL', 'Nepal'),
                        ('INDIA', 'India'),
                        ('HIMALAYAN', 'Himalayan'),
                      ])
                        ChoiceChip(
                          key: ValueKey('region_$code'),
                          label: AtmaText(label),
                          selected: prefs.regionFilter == code,
                          onSelected: (_) =>
                              update(prefs.copyWith(regionFilter: code)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCategoryChips(BuildContext context) {
    const filters = [
      ('all', 'All'),
      ('prasthana', 'Prasthāna Trayī'),
      ('prakarana', 'Prakaraṇa Granthas'),
      ('upanishads', 'Upanishads'),
      ('gita', 'Bhagavad Gītā'),
      ('sutras', 'Brahmasūtra'),
    ];
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: filters.length,
        separatorBuilder: (_, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final f = filters[index];
          final selected = _selectedFilter == f.$1;
          final dark = Theme.of(context).brightness == Brightness.dark;
          return InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              setState(() => _selectedFilter = f.$1);
              if (_scrollController.hasClients) {
                _scrollController.jumpTo(0);
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: ShapeDecoration(
                gradient: selected ? AtmaColors.actionFill(context) : null,
                color: selected ? null : AtmaColors.glassFill(context),
                shape: StadiumBorder(
                  side: BorderSide(
                    color: selected
                        ? Colors.transparent
                        : AtmaColors.glassEdge(context),
                  ),
                ),
                shadows: selected
                    ? [
                        BoxShadow(
                          color: AtmaColors.accent(context)
                              .withValues(alpha: dark ? 0.35 : 0.22),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: AtmaText(
                f.$2,
                style: TextStyle(
                  color: selected
                      ? AtmaColors.onAction
                      : (dark ? Colors.white70 : Colors.black87),
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSearchField(BuildContext context, bool dark) {
    return AtmaGlass(
      radius: 16,
      dense: true,
      shadow: false,
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _searchQuery = v),
        decoration: InputDecoration(
          hintText: context.tr('Search sacred texts'),
          prefixIcon: const Icon(Icons.search_rounded, size: 22),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear_rounded, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(
    BuildContext context, {
    required String title,
    required VoidCallback onAskAcharya,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AtmaText(
                title,
                translate: false,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onAskAcharya,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.auto_awesome_outlined,
                  size: 15,
                  color: AtmaColors.accent(context),
                ),
                const SizedBox(width: 4),
                AtmaText(
                  'Ask these texts',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AtmaColors.secondaryDark
                        : AtmaColors.accent(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildThumbnailGridRows(
    BuildContext context,
    List<Scripture> scriptures, {
    bool showVeda = false,
    required String keyPrefix,
  }) {
    final isSanskrit = context.appLanguage != AppLanguage.english;
    return _lazyGridRows(
      context: context,
      itemCount: scriptures.length,
      keyPrefix: keyPrefix,
      itemBuilder: (context, index, itemWidth) {
        final scripture = scriptures[index];
        return _ScriptureThumbnailCard(
          key: ValueKey('${keyPrefix}_${scripture.id}'),
          scripture: scripture,
          width: itemWidth,
          aspectRatio: 0.70,
          vedaLabel: showVeda ? scripture.vedaName(sanskrit: isSanskrit) : null,
          isSaved: app.isFavoriteScripture(scripture.id),
          onToggleSave: () => _toggleFavorite(scripture.id),
          onTap: () => app.go(Destination.scripture, id: scripture.id),
        );
      },
    );
  }

  Widget _buildPrasthanaTrayi(
    BuildContext context, {
    required List<Scripture> upanishads,
    required Scripture? gita,
    required Scripture? sutras,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isEnglish = context.appLanguage == AppLanguage.english;
        final principalCount = upanishads
            .where((s) => _principalUpanishadIds.contains(s.id))
            .length;
        final upanishadsCard = _ScriptureThumbnailCard(
          customThumbnail: 'assets/covers/category_upanishads.jpg',
          customTitle: isEnglish ? 'Major Upanishads' : 'उपनिषदः',
          customBadge: isEnglish
              ? '$principalCount Principal Upanishads'
              : '$principalCount प्रमुखाः उपनिषदः',
          aspectRatio: 0.70,
          onTap: _scrollToUpanishads,
        );

        final gitaCard = gita != null
            ? _ScriptureThumbnailCard(
                scripture: gita,
                aspectRatio: 0.70,
                isSaved: app.isFavoriteScripture(gita.id),
                onToggleSave: () => _toggleFavorite(gita.id),
                onTap: () => app.go(Destination.scripture, id: gita.id),
              )
            : null;

        final sutrasCard = sutras != null
            ? _ScriptureThumbnailCard(
                scripture: sutras,
                aspectRatio: 0.70,
                customBadge: isEnglish
                    ? '${sutras.totalChapters} ch · ${sutras.totalVerses} s'
                    : '${sutras.totalChapters} ch · ${sutras.totalVerses} s',
                isSaved: app.isFavoriteScripture(sutras.id),
                onToggleSave: () => _toggleFavorite(sutras.id),
                onTap: () => app.go(Destination.scripture, id: sutras.id),
              )
            : null;

        final cards = [upanishadsCard, ?gitaCard, ?sutrasCard];

        if (constraints.maxWidth >= 480) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: cards[i]),
              ],
            ],
          );
        }

        return SizedBox(
          height: 205,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            scrollCacheExtent: const ScrollCacheExtent.pixels(600),
            itemCount: cards.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) =>
                SizedBox(width: 136, child: cards[index]),
          ),
        );
      },
    );
  }

  List<Widget> _buildUpanishadThemeDrawers(
    BuildContext context,
    List<Scripture> allUpanishads,
  ) {
    final themeGroups = [
      (
        id: 'principal',
        title: 'The Principal Upanishads · प्रमुखाः उपनिषदः',
        subtitle: 'The 12 primary revelations commented upon by Adi Shankara expounding Non-Duality',
        ids: _principalUpanishadIds,
      ),
      (
        id: 'self',
        title: 'On the Absolute Self · आत्म-विचारः',
        subtitle: 'Pure Consciousness, Witness Sākṣī, 3 States (Avasthā-Traya) & 5 Sheaths Viveka',
        ids: {'mandukya', 'aitareya', 'kaivalya', 'isha', 'katha'},
      ),
      (
        id: 'renunciation',
        title: 'On Renunciation & Freedom · संन्यासः तथा जीवन्मुक्तिः',
        subtitle: 'Vairāgya, monastic spirit, and transcendence of worldly sorrow as Jīvanmukta',
        ids: {'isha', 'kaivalya', 'katha', 'brihadaranyaka', 'mundaka'},
      ),
      (
        id: 'yoga',
        title: 'On Meditation & Prāṇava · ध्यानम् तथा ॐकारः',
        subtitle: 'The sacred syllable OM (Prāṇava), steadying the intellect, and Dhyāna absorption',
        ids: {'shvetashvatara', 'mandukya', 'prashna', 'mundaka', 'katha'},
      ),
      (
        id: 'upasana',
        title: 'On Divine Upāsanā · उपासना-काण्डम्',
        subtitle: 'Saguna Brahman contemplation, cosmic harmony, and purifying the mind (Citta-Śuddhi)',
        ids: {
          'chandogya',
          'kena',
          'shvetashvatara',
          'brihadaranyaka',
          'taittiriya',
        },
      ),
    ];

    return [
      for (final group in themeGroups) ...[
        _ExpandableDrawerCard(
          title: group.title,
          subtitle: group.subtitle,
          isExpanded: _expandedDrawers.contains(group.id),
          onToggle: () {
            setState(() {
              if (_expandedDrawers.contains(group.id)) {
                _expandedDrawers.remove(group.id);
              } else {
                _expandedDrawers.add(group.id);
              }
            });
          },
          onAskAcharya: () => _askAcharya(
            'Guide me on Upanishadic teachings regarding ${group.title}.',
          ),
          child: Column(
            children: _buildThumbnailGridRows(
              context,
              allUpanishads.where((s) => group.ids.contains(s.id)).toList(),
              showVeda: true,
              keyPrefix: 'theme_${group.id}',
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
    ];
  }

  List<Widget> _buildUpanishadVedaDrawers(
    BuildContext context,
    List<Scripture> allUpanishads,
  ) {
    final vedaGroups = [
      (
        id: 'rig_veda',
        title: 'Rig Veda · ऋग्वेद',
        subtitle: 'Aitareya Upanishad · Mahāvākya: Prajñānaṁ Brahma',
        filter: (Scripture s) =>
            s.origin.toLowerCase().contains('rig') ||
            s.origin.toLowerCase().contains('ṛg'),
      ),
      (
        id: 'shukla_yajur',
        title: 'Shukla Yajurveda · शुक्ल यजुर्वेद',
        subtitle: 'Brihadaranyaka & Isha · Mahāvākya: Ahaṁ Brahmāsmi',
        filter: (Scripture s) =>
            s.origin.toLowerCase().contains('shukla') ||
            s.origin.toLowerCase().contains('śukla'),
      ),
      (
        id: 'krishna_yajur',
        title: 'Krishna Yajurveda · कृष्ण यजुर्वेद',
        subtitle: 'Katha, Taittiriya, Shvetashvatara & Kaivalya',
        filter: (Scripture s) =>
            s.origin.toLowerCase().contains('krishna') ||
            s.origin.toLowerCase().contains('kṛṣṇa'),
      ),
      (
        id: 'sama_veda',
        title: 'Sama Veda · सामवेद',
        subtitle: 'Chandogya & Kena · Mahāvākya: Tat Tvam Asi',
        filter: (Scripture s) =>
            s.origin.toLowerCase().contains('sama') ||
            s.origin.toLowerCase().contains('sāma'),
      ),
      (
        id: 'atharva_veda',
        title: 'Atharva Veda · अथर्ववेद',
        subtitle: 'Mandukya, Mundaka & Prashna · Mahāvākya: Ayam Ātmā Brahma',
        filter: (Scripture s) => s.origin.toLowerCase().contains('atharva'),
      ),
    ];

    return [
      for (final group in vedaGroups) ...[
        _ExpandableDrawerCard(
          title: group.title,
          subtitle: group.subtitle,
          isExpanded: _expandedDrawers.contains(group.id),
          onToggle: () {
            setState(() {
              if (_expandedDrawers.contains(group.id)) {
                _expandedDrawers.remove(group.id);
              } else {
                _expandedDrawers.add(group.id);
              }
            });
          },
          onAskAcharya: () => _askAcharya(
            'Explain the Vedic origin and teachings of ${group.title}.',
          ),
          child: Column(
            children: _buildThumbnailGridRows(
              context,
              allUpanishads.where(group.filter).toList(),
              showVeda: true,
              keyPrefix: 'veda_${group.id}',
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
    ];
  }
}

/// Rich thumbnail card without boxes or unnecessary borders.
/// Entire card is the cover thumbnail artwork with dark gradient overlay at bottom.
class _ScriptureThumbnailCard extends StatelessWidget {
  const _ScriptureThumbnailCard({
    super.key,
    this.scripture,
    required this.onTap,
    this.width,
    this.aspectRatio = 0.70,
    this.isSaved = false,
    this.onToggleSave,
    this.customThumbnail,
    this.customTitle,
    this.customBadge,
    this.vedaLabel,
  });

  final Scripture? scripture;
  final VoidCallback onTap;
  final double? width;
  final double aspectRatio;
  final bool isSaved;
  final VoidCallback? onToggleSave;
  final String? customThumbnail;
  final String? customTitle;
  final String? customBadge;
  final String? vedaLabel;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: CloudAssetManager.instance.assetRevision,
      builder: (context, rev, _) => _buildWithRevision(context, rev),
    );
  }

  Widget _buildWithRevision(BuildContext context, int rev) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final thumb = customThumbnail ?? scripture?.effectiveThumbnail ?? '';
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final targetW = width ?? 140.0;
    final targetH = targetW / aspectRatio;
    final cWidth = (targetW * dpr).round();
    final cHeight = (targetH * dpr).round();

    final resolvedThumb = BookCoverRegistry.resolveCoverPath(thumb);
    final cached = CloudAssetManager.instance.getCachedFile(thumb);
    Widget imageWidget;
    if (cached != null && cached.existsSync()) {
      imageWidget = Image.file(
        cached,
        key: ValueKey('card-file:${cached.path}#$rev'),
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        cacheWidth: cWidth,
        cacheHeight: cHeight,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) => _fallbackCover(context),
      );
    } else if (thumb.startsWith('http://') || thumb.startsWith('https://')) {
      CloudAssetManager.instance.cacheAssetInBackground(thumb);
      imageWidget = Image.network(
        thumb,
        key: ValueKey('card-net:$thumb#$rev'),
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        cacheWidth: cWidth,
        cacheHeight: cHeight,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) => _fallbackCover(context),
      );
    } else if (BookCoverRegistry.isAssetAvailable(resolvedThumb)) {
      final diskFile = io.File(resolvedThumb);
      if (diskFile.existsSync()) {
        imageWidget = Image.file(
          diskFile,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          cacheWidth: cWidth,
          cacheHeight: cHeight,
          gaplessPlayback: true,
          errorBuilder: (context, error, stackTrace) => _fallbackCover(context),
        );
      } else {
        CloudAssetManager.instance.cacheAssetInBackground(thumb);
        final cloudUrl = CloudAssetManager.instance.getCloudUrl(thumb);
        imageWidget = Image.network(
          cloudUrl,
          key: ValueKey('card-cloud:$cloudUrl#$rev'),
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          cacheWidth: cWidth,
          cacheHeight: cHeight,
          gaplessPlayback: true,
          errorBuilder: (context, error, stackTrace) => _fallbackCover(context),
        );
      }
    } else {
      CloudAssetManager.instance.cacheAssetInBackground(thumb);
      final cloudUrl = CloudAssetManager.instance.getCloudUrl(thumb);
      imageWidget = Image.network(
        cloudUrl,
        key: ValueKey('card-cloud:$cloudUrl#$rev'),
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        cacheWidth: cWidth,
        cacheHeight: cHeight,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) => _fallbackCover(context),
      );
    }

    final card = Container(
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1E140F) : const Color(0xFFF3ECE4),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.45 : 0.22),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 1. Cover artwork filling card
            imageWidget,

            // 2. Dark vignette overlay at bottom for readability
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: 96,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.45),
                      Colors.black.withValues(alpha: 0.90),
                    ],
                    stops: const [0.0, 0.4, 1.0],
                  ),
                ),
              ),
            ),

            // 3. Star badge at top right
            Positioned(
              top: 6,
              right: 6,
              child: onToggleSave != null
                  ? Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: ValueKey('fav_star_${scripture?.id ?? 'custom'}'),
                        borderRadius: BorderRadius.circular(20),
                        onTap: onToggleSave,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black.withValues(alpha: 0.32),
                          ),
                          child: Semantics(
                            button: true,
                            label: isSaved
                                ? 'Remove from favourites'
                                : 'Add to favourites',
                            child: Icon(
                              isSaved
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              size: 20,
                              color: isSaved ? AtmaColors.gold : Colors.white,
                              shadows: const [
                                Shadow(color: Colors.black87, blurRadius: 4),
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                  : (isSaved
                        ? Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.black.withValues(alpha: 0.32),
                            ),
                            child: const Icon(
                              Icons.star_rounded,
                              size: 18,
                              color: AtmaColors.gold,
                            ),
                          )
                        : const SizedBox.shrink()),
            ),

            // 4. Overlaid Title & Count at bottom
            Positioned(
              left: 12,
              right: 12,
              bottom: 10,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (vedaLabel != null && vedaLabel!.isNotEmpty) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: AtmaColors.primaryCta,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25),
                          width: 0.5,
                        ),
                      ),
                      child: Text(
                        vedaLabel!,
                        style: const TextStyle(
                          color: AtmaColors.onAction,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ],
                  AtmaText(
                    customTitle ??
                        (scripture?.localizedTitle(context.appLanguage) ?? ''),
                    translate: false,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      height: 1.22,
                      shadows: [
                        Shadow(
                          color: Colors.black,
                          offset: Offset(0, 1),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),
                  if (customBadge != null) ...[
                    const SizedBox(height: 3),
                    AtmaText(
                      customBadge!,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ] else if (scripture != null &&
                      scripture!.totalVerses > 0) ...[
                    const SizedBox(height: 3),
                    AtmaText(
                      scripture!.category == ScriptureCategory.sutras
                          ? '${scripture!.totalChapters} ch · ${scripture!.totalVerses} s'
                          : '${scripture!.totalChapters} ch · ${scripture!.totalVerses} v',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ] else if (scripture != null &&
                      (scripture!.isDirectReading ||
                          scripture!.isRitualVidhi)) ...[
                    const SizedBox(height: 3),
                    AtmaText(
                      scripture!.hasChapters && scripture!.totalChapters > 1
                          ? '${scripture!.totalChapters} ch · ${scripture!.isRitualVidhi ? 'Vidhi' : 'Kathā'}'
                          : scripture!.authenticityTier.label,
                      translate: false,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // 5. Subtle edge lighting
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: dark ? 0.12 : 0.20),
                      width: 1.0,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: width != null
          ? SizedBox(width: width, height: width! / aspectRatio, child: card)
          : AspectRatio(aspectRatio: aspectRatio, child: card),
    );
  }

  Widget _fallbackCover(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF8C2C16), Color(0xFF54180A), Color(0xFF220803)],
        ),
      ),
      child: Center(
        child: Text(
          scripture?.symbol ?? 'ॐ',
          style: TextStyle(
            fontSize: 32,
            color: AtmaColors.gold.withValues(alpha: 0.8),
          ),
        ),
      ),
    );
  }
}

String _formatLibraryTimeAgo(BuildContext context, DateTime dt) {
  final diff = DateTime.now().difference(dt);
  if (diff.inSeconds < 60) return context.tr('Just now');
  if (diff.inMinutes < 60) return context.tr('${diff.inMinutes} minutes ago');
  if (diff.inHours < 24) return context.tr('${diff.inHours} hours ago');
  return '${dt.month}/${dt.day}/${dt.year}';
}

/// Artwork preserves its source proportions, including during image decoding.
class _ScriptureArtwork extends StatelessWidget {
  const _ScriptureArtwork({
    super.key,
    required this.scripture,
    required this.width,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
  });

  final Scripture scripture;
  final double width;
  final BoxFit fit;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: CloudAssetManager.instance.assetRevision,
      builder: (context, rev, _) => _buildArtwork(context, rev),
    );
  }

  Widget _buildArtwork(BuildContext context, int rev) {
    final cacheWidth = (width * MediaQuery.devicePixelRatioOf(context)).round();
    final thumbnail = scripture.effectiveThumbnail;

    Widget placeholder() => ColoredBox(
      color: AtmaColors.tint(context),
      child: Center(
        child: Icon(
          Icons.menu_book_outlined,
          size: 40,
          color: AtmaColors.accent(context),
        ),
      ),
    );

    Widget asset(String path, {bool categoryFallback = true}) {
      final resolved = BookCoverRegistry.resolveCoverPath(path);
      if (!BookCoverRegistry.isAssetAvailable(resolved)) {
        if (categoryFallback &&
            BookCoverRegistry.isAssetAvailable(
              BookCoverRegistry.resolveCoverPath(
                scripture.category.coverAssetPath,
              ),
            )) {
          return asset(
            BookCoverRegistry.resolveCoverPath(
              scripture.category.coverAssetPath,
            ),
            categoryFallback: false,
          );
        }
        return placeholder();
      }
      final diskFile = io.File(resolved);
      if (diskFile.existsSync()) {
        return Image.file(
          diskFile,
          fit: fit,
          alignment: alignment,
          cacheWidth: cacheWidth,
          gaplessPlayback: true,
          excludeFromSemantics: true,
          errorBuilder: (context, error, stackTrace) => categoryFallback
              ? asset(
                  scripture.category.coverAssetPath,
                  categoryFallback: false,
                )
              : placeholder(),
        );
      }
      final cached = CloudAssetManager.instance.getCachedFile(path);
      if (cached != null && cached.existsSync()) {
        return Image.file(
          cached,
          fit: fit,
          alignment: alignment,
          cacheWidth: cacheWidth,
          gaplessPlayback: true,
          excludeFromSemantics: true,
          errorBuilder: (context, error, stackTrace) => categoryFallback
              ? asset(
                  scripture.category.coverAssetPath,
                  categoryFallback: false,
                )
              : placeholder(),
        );
      }
      CloudAssetManager.instance.cacheAssetInBackground(path);
      final cloudUrl = CloudAssetManager.instance.getCloudUrl(path);
      return Image.network(
        cloudUrl,
        key: ValueKey('art-cloud:$cloudUrl#$rev'),
        fit: fit,
        alignment: alignment,
        cacheWidth: cacheWidth,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        errorBuilder: (context, error, stackTrace) => categoryFallback
            ? asset(scripture.category.coverAssetPath, categoryFallback: false)
            : placeholder(),
      );
    }

    Widget bundledCover() => asset(
      scripture.hasCoverAsset
          ? scripture.coverAssetPath
          : scripture.category.coverAssetPath,
    );

    final cachedThumb = CloudAssetManager.instance.getCachedFile(thumbnail);
    if (cachedThumb != null && cachedThumb.existsSync()) {
      return Image.file(
        cachedThumb,
        key: ValueKey('art-file:${cachedThumb.path}#$rev'),
        fit: fit,
        alignment: alignment,
        cacheWidth: cacheWidth,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        errorBuilder: (context, error, stackTrace) => bundledCover(),
      );
    }

    if (thumbnail.startsWith('https://') || thumbnail.startsWith('http://')) {
      CloudAssetManager.instance.cacheAssetInBackground(thumbnail);
      return Image.network(
        thumbnail,
        key: ValueKey('art-net:$thumbnail#$rev'),
        fit: fit,
        alignment: alignment,
        cacheWidth: cacheWidth,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        errorBuilder: (context, error, stackTrace) => bundledCover(),
      );
    }
    if (thumbnail.startsWith('assets/covers/')) return asset(thumbnail);
    return bundledCover();
  }
}

/// A complete portrait cover beside the saved reading position.
class _ContinueReadingCard extends StatelessWidget {
  const _ContinueReadingCard({
    required this.scripture,
    required this.verse,
    this.lastOpened,
    required this.onTap,
  });

  final Scripture scripture;
  final Passage verse;
  final DateTime? lastOpened;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.sizeOf(context).width - 48).clamp(260.0, 340.0);
    return SizedBox(
      width: width,
      child: Panel(
        padding: const EdgeInsets.all(10),
        onTap: onTap,
        child: Row(
          children: [
            SizedBox(
              width: 108,
              height: 144,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: _ScriptureArtwork(
                  key: ValueKey('continue_cover_${verse.id}'),
                  scripture: scripture,
                  width: 108,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AtmaText(
                    scripture.titleFor(context.appLanguage),
                    translate: false,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  AtmaText(
                    '${context.tr('Chapter')} ${context.localizeNumbers(verse.chapter)} · ${context.tr('Verse')} ${context.localizeNumbers(verse.number)}',
                    translate: false,
                    style: TextStyle(
                      color: AtmaColors.muted(context),
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        Icons.history_rounded,
                        size: 13,
                        color: AtmaColors.muted(context),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: AtmaText(
                          lastOpened != null
                              ? _formatLibraryTimeAgo(context, lastOpened!)
                              : context.tr('Just now'),
                          translate: false,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AtmaColors.muted(context),
                            fontSize: 11,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 17,
                        color: AtmaColors.accent(context),
                      ),
                    ],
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

/// Bookmarks and Notes pill tile
class _BookmarksAndNotesTile extends StatelessWidget {
  const _BookmarksAndNotesTile({required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final savedCount = app.savedIds.length;
    return AtmaGlass(
      radius: 16,
      dense: true,
      shadow: false,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            if (app.isGuest) {
              showFeatureUnavailableSheet(
                context: context,
                app: app,
                feature: RestrictedFeature.saved,
              );
              return;
            }
            app.go(Destination.saved);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AtmaColors.accent(context)
                        .withValues(alpha: dark ? 0.25 : 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.bookmark_rounded,
                    color: AtmaColors.accent(context),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AtmaText(
                        'Bookmarks & Notes',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      AtmaText(
                        '$savedCount ${savedCount == 1 ? 'verse' : 'verses'} saved',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AtmaColors.muted(context),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: AtmaColors.muted(context),
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Grantha Vaani continuous chant listening pill tile on Scriptures tab
class _GranthaVaaniLibraryTile extends StatelessWidget {
  const _GranthaVaaniLibraryTile({required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scriptureTitle = app.currentScripture.titleFor(context.appLanguage);
    return AtmaGlass(
      radius: 16,
      dense: true,
      shadow: false,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const ValueKey('library_grantha_vaani_tile'),
          borderRadius: BorderRadius.circular(16),
          onTap: () => app.openGranthaVaani(
            scriptureId: app.currentScripture.id,
            verseId: app.current.id,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AtmaColors.accent(context)
                        .withValues(alpha: dark ? 0.25 : 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.headphones_rounded,
                    color: AtmaColors.accent(context),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AtmaText(
                        'Listen to Grantha Vaani',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      AtmaText(
                        '$scriptureTitle · ${app.current.location}',
                        translate: false,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AtmaColors.muted(context),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: AtmaColors.muted(context),
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pill toggle button for [By theme] and [By Veda]
class _GroupingPill extends StatelessWidget {
  const _GroupingPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? (dark ? const Color(0xFF4A2518) : const Color(0xFFF0DFD3))
              : AtmaColors.glassFill(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? AtmaColors.accent(context)
                : AtmaColors.glassEdge(context),
            width: 1.0,
          ),
        ),
        child: AtmaText(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? (dark ? AtmaColors.secondaryDark : AtmaColors.accent(context))
                : AtmaColors.muted(context),
          ),
        ),
      ),
    );
  }
}

/// Expandable Drawer Card matching the screenshot's list style
class _ExpandableDrawerCard extends StatelessWidget {
  const _ExpandableDrawerCard({
    required this.title,
    required this.subtitle,
    required this.isExpanded,
    required this.onToggle,
    required this.onAskAcharya,
    required this.child,
  });

  final String title;
  final String subtitle;
  final bool isExpanded;
  final VoidCallback onToggle;
  final VoidCallback onAskAcharya;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AtmaGlass(
      radius: 16,
      dense: true,
      shadow: false,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 14, 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AtmaText(
                            title,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          AtmaText(
                            subtitle,
                            style: TextStyle(
                              fontSize: 12,
                              color: AtmaColors.muted(context),
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      isExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: AtmaColors.muted(context),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: onAskAcharya,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_awesome_outlined,
                        size: 14,
                        color: AtmaColors.accent(context),
                      ),
                      const SizedBox(width: 4),
                      AtmaText(
                        'Ask these texts',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: dark
                              ? AtmaColors.secondaryDark
                              : AtmaColors.accent(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (isExpanded)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                child: child,
              ),
          ],
        ),
      ),
    );
  }
}

class _RealmTabsHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _RealmTabsHeaderDelegate({
    required this.extent,
    required this.isDark,
    required this.isPinned,
    required this.activeRealm,
    required this.selectedFilter,
    required this.heritageCategoryFilter,
    required this.heritageFilterCount,
    required this.scriptureCount,
    required this.child,
  });

  final double extent;
  final bool isDark;
  final bool isPinned;
  final ScriptureRealm activeRealm;
  final String selectedFilter;
  final String heritageCategoryFilter;
  final int heritageFilterCount;
  final int scriptureCount;
  final Widget child;

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final bgColor = isDark ? AtmaColors.canvasDark : AtmaColors.canvasLight;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(
          bottom: BorderSide(color: AtmaColors.glassEdge(context)),
        ),
      ),
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _RealmTabsHeaderDelegate oldDelegate) =>
      oldDelegate.extent != extent ||
      oldDelegate.isDark != isDark ||
      oldDelegate.isPinned != isPinned ||
      oldDelegate.activeRealm != activeRealm ||
      oldDelegate.selectedFilter != selectedFilter ||
      oldDelegate.heritageCategoryFilter != heritageCategoryFilter ||
      oldDelegate.heritageFilterCount != heritageFilterCount ||
      oldDelegate.scriptureCount != scriptureCount ||
      oldDelegate.child != child;
}

/// Circular Profile Access button for the PageHeader top-right
class _TopProfileAvatar extends StatelessWidget {
  const _TopProfileAvatar({required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app.auth,
      builder: (context, _) {
        final user = app.auth.currentUser;
        return Padding(
          padding: const EdgeInsets.only(right: 6, left: 4),
          child: Semantics(
            button: true,
            label: context.tr('Profile & Settings'),
            child: InkWell(
              onTap: () => app.go(Destination.profile),
              borderRadius: BorderRadius.circular(22),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AtmaColors.headingContrast(context)
                        .withValues(alpha: 0.65),
                    width: 1.6,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AtmaColors.accent(context).withValues(alpha: 0.18),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: SeekerAvatar(
                    avatarUrl: user?.avatarUrl,
                    displayName: user?.displayName ?? 'S',
                    size: 36,
                    fallbackToEmblem: false,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key, required this.app, this.category});
  final AppController app;
  final ScriptureCategory? category;
  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  bool canon = false;
  bool gridView = true;
  String veda = 'All Vedas', query = '';
  @override
  Widget build(BuildContext context) {
    final app = widget.app, category = widget.category;
    final scriptures = app.catalog.scriptures
        .where(
          (s) =>
              (category == null || s.category == category) &&
              '${s.title} ${s.sanskrit}'.toLowerCase().contains(
                query.toLowerCase(),
              ),
        )
        .toList();
    final canonItems = app.catalog.canon
        .where(
          (i) =>
              (veda == 'All Vedas' || i['veda'] == veda) &&
              '${i['nameEnglish']} ${i['nameSanskrit']}'.toLowerCase().contains(
                query.toLowerCase(),
              ),
        )
        .toList();
    return Scaffold(
      appBar: PageHeader(
        title: app.uiLanguage == AppLanguage.english
            ? category?.title ?? 'Vedānta Scriptures'
            : category?.sanskrit ?? 'वेदान्त साहित्यम्',
        onBack: app.back,
      ),
      body: ContentList(
        children: [
          Panel(
            tinted: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AtmaText(
                  'शास्त्र-स्वरूपम् · The stream',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 9),
                AtmaText(
                  category?.description ?? 'The Prasthāna Trayī and foundational Vedanta treatises, collected for reading and inquiry.',
                  style: const TextStyle(height: 1.6),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            onChanged: (v) => setState(() => query = v),
            decoration: InputDecoration(
              hintText: context.tr('Find a scripture'),
              prefixIcon: const Icon(Icons.search_rounded),
            ),
          ),
          if (category == ScriptureCategory.upanishads) ...[
            const SizedBox(height: 16),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: AtmaText('Available texts')),
                ButtonSegment(value: true, label: AtmaText('108 Upanishads')),
              ],
              selected: {canon},
              onSelectionChanged: (v) => setState(() => canon = v.first),
              showSelectedIcon: false,
            ),
          ],
          if (canon && category == ScriptureCategory.upanishads) ...[
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: veda,
              isExpanded: true,
              decoration: InputDecoration(labelText: context.tr('Veda')),
              items:
                  [
                        'All Vedas',
                        ...app.catalog.canon
                            .map((i) => i['veda'] as String)
                            .toSet(),
                      ]
                      .map(
                        (v) => DropdownMenuItem(value: v, child: AtmaText(v)),
                      )
                      .toList(),
              onChanged: (v) => setState(() => veda = v!),
            ),
            const SectionLabel('मुक्तिका-क्रमः · The canonical 108'),
            for (final item in canonItems) ...[
              Panel(
                padding: EdgeInsets.zero,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  leading: AtmaText(
                    '${item['number']}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  title: AtmaText(
                    app.uiLanguage == AppLanguage.english
                        ? item['nameEnglish'] as String
                        : item['nameSanskrit'] as String,
                    translate: false,
                  ),
                  subtitle: AtmaText(
                    app.uiLanguage == AppLanguage.english
                        ? '${item['veda']}\n${item['briefTheme'] ?? ''}'
                        : '${item['nameEnglish']} · ${item['veda']}\n${item['briefTheme'] ?? ''}',
                    style: const TextStyle(height: 1.5),
                  ),
                  trailing: Tag(
                    item['availableScriptureId'] != null ? 'Read' : 'Canon',
                  ),
                  onTap: () {
                    final id = item['availableScriptureId'] as String?;
                    if (id != null && app.catalog.versesFor(id).isNotEmpty) {
                      app.go(Destination.scripture, id: id);
                    } else {
                      showGlassBottomSheet<void>(
                        context: context,
                        builder: (_) => SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(22, 0, 22, 30),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AtmaText(
                                  item['nameEnglish'] as String,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                const SizedBox(height: 10),
                                AtmaText(item['briefTheme'] as String? ?? ''),
                                const SizedBox(height: 12),
                                const AtmaText(
                                  'This text is listed in the canon; its full reading content is not included in this collection.',
                                  style: TextStyle(fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }
                  },
                ),
              ),
              const SizedBox(height: 10),
            ],
          ] else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SectionLabel('${scriptures.length} available scriptures'),
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(
                      value: true,
                      icon: const Icon(Icons.grid_view_rounded, size: 16),
                      tooltip: context.tr('Bookshelf grid'),
                    ),
                    ButtonSegment(
                      value: false,
                      icon: const Icon(Icons.view_list_rounded, size: 16),
                      tooltip: context.tr('List view'),
                    ),
                  ],
                  selected: {gridView},
                  onSelectionChanged: (v) => setState(() => gridView = v.first),
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (gridView)
              ..._lazyGridRows(
                context: context,
                itemCount: scriptures.length,
                keyPrefix: 'category_${category?.code ?? 'all'}',
                wideBreakpoint: 540,
                itemBuilder: (context, index, itemWidth) {
                  final scripture = scriptures[index];
                  return Panel(
                    padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
                    child: BookCard(
                      heroTag: 'book_cover_${scripture.id}',
                      coverAssetPath: scripture.coverAssetPath,
                      title: app.uiLanguage == AppLanguage.english
                          ? scripture.title
                          : scripture.sanskrit,
                      subtitle: app.uiLanguage == AppLanguage.english
                          ? scripture.sanskrit
                          : scripture.title,
                      badge: context.tr(
                        scripture.totalVerses > 0
                            ? (scripture.category == ScriptureCategory.sutras
                                  ? '${scripture.totalChapters} ch · ${scripture.totalVerses} s'
                                  : '${scripture.totalChapters} ch · ${scripture.totalVerses} v')
                            : (app.catalog.versesFor(scripture.id).isNotEmpty
                                  ? '${app.catalog.chaptersFor(scripture.id).length} ch · ${app.catalog.versesFor(scripture.id).length} v'
                                  : 'Scripture'),
                      ),
                      fallbackSymbol: scripture.symbol,
                      width: itemWidth - 16,
                      onTap: () =>
                          app.go(Destination.scripture, id: scripture.id),
                    ),
                  );
                },
              )
            else ...[
              for (final s in scriptures) ...[
                ScriptureTile(
                  scripture: s,
                  catalog: app.catalog,
                  onTap: () => app.go(Destination.scripture, id: s.id),
                ),
                const SizedBox(height: 12),
              ],
            ],
            if (scriptures.isEmpty)
              const EmptyState(
                icon: Icons.search_off_rounded,
                title: 'No scriptures found',
                message: 'Try another title.',
              ),
          ],
        ],
      ),
    );
  }
}

class ScriptureDescriptionScreen extends StatefulWidget {
  const ScriptureDescriptionScreen({
    super.key,
    required this.app,
    required this.scripture,
  });
  final AppController app;
  final Scripture scripture;

  @override
  State<ScriptureDescriptionScreen> createState() =>
      _ScriptureDescriptionScreenState();
}

class _ScriptureDescriptionScreenState
    extends State<ScriptureDescriptionScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _pastArtwork = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateStatusBar);
    if (widget.app.catalog.versesFor(widget.scripture.id).isEmpty &&
        widget.app.catalog.readingBlocksFor(widget.scripture.id).isEmpty &&
        widget.app.catalog.vidhiStepsFor(widget.scripture.id).isEmpty) {
      widget.app.ensureScriptureLoaded(widget.scripture.id).then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  void _updateStatusBar() {
    final artworkHeight = (MediaQuery.sizeOf(context).width * .95).clamp(
      300.0,
      440.0,
    );
    final pastArtwork = _scrollController.offset > artworkHeight - 48;
    if (pastArtwork != _pastArtwork) {
      setState(() => _pastArtwork = pastArtwork);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final scripture = widget.scripture;
    final chapters = app.catalog.chaptersFor(scripture.id);
    final lang = app.uiLanguage;
    final displaySummary = scripture.summaryFor(lang);
    final displayAuthor = scripture.authorFor(lang);
    final displayTheme = scripture.themeFor(lang);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final canvas = dark ? AtmaColors.canvasDark : AtmaColors.canvasLight;
    final hasPosition = app.positions.containsKey(scripture.id);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value:
          (dark || !_pastArtwork
                  ? SystemUiOverlayStyle.light
                  : SystemUiOverlayStyle.dark)
              .copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: canvas,
                systemNavigationBarIconBrightness: dark
                    ? Brightness.light
                    : Brightness.dark,
              ),
      child: Scaffold(
        backgroundColor: canvas,
        body: Stack(
          children: [
            CustomScrollView(
              key: ValueKey('scripture_overview_${scripture.id}'),
              controller: _scrollController,
              slivers: [
                SliverToBoxAdapter(
                  child: _ScriptureOverviewHero(
                    scripture: scripture,
                    chapterCount: scripture.totalChapters > 0
                        ? scripture.totalChapters
                        : chapters.length,
                    verseCount: scripture.totalVerses > 0
                        ? scripture.totalVerses
                        : app.catalog.versesFor(scripture.id).length,
                    canvas: canvas,
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    4,
                    20,
                    24 + MediaQuery.paddingOf(context).bottom,
                  ),
                  sliver: SliverList.list(
                    children: [
                      _ScriptureFavoriteButton(
                        key: const ValueKey('scripture_overview_favorite'),
                        scripture: scripture,
                        app: app,
                      ),
                      const SizedBox(height: 12),
                      AtmaFilledButton.icon(
                        key: const ValueKey('scripture_read_action'),
                        onPressed: () => app.openScripture(scripture.id),
                        icon: const Icon(Icons.arrow_forward_rounded),
                        iconAlignment: IconAlignment.end,
                        label: AtmaText(
                          hasPosition ? 'Continue Reading' : 'Start Reading',
                        ),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(54),
                        ),
                      ),
                      if (!scripture.isDirectReading &&
                          !scripture.isRitualVidhi) ...[
                        const SizedBox(height: 12),
                        AtmaFilledButton.tonalIcon(
                          key: const ValueKey('scripture_grantha_vaani_action'),
                          onPressed: () =>
                              app.openGranthaVaani(scriptureId: scripture.id),
                          icon: const Icon(Icons.headphones_rounded),
                          label: const AtmaText('Start Listening'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(54),
                          ),
                        ),
                      ],
                      if (!scripture.isCoreVedanta) ...[
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            Tag(scripture.authenticityTier.label),
                            Tag(scripture.contentEngine.label),
                            if (scripture.isLocalized &&
                                scripture.regionOrigin != 'UNIVERSAL')
                              Tag(scripture.regionOrigin),
                            Tag(
                              scripture.availableLanguages
                                  .map((c) => c.toUpperCase())
                                  .join(' · '),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 24),
                      if (displaySummary.isNotEmpty || displayAuthor.isNotEmpty)
                        Panel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AtmaText(
                                'Overview',
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              if (displaySummary.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                AtmaText(
                                  displaySummary,
                                  translate: !scripture.hasTranslatedField(
                                    lang,
                                    'summary',
                                  ),
                                  style: Theme.of(context).textTheme.bodyLarge,
                                ),
                              ],
                              if (displayAuthor.isNotEmpty) ...[
                                const SizedBox(height: 16),
                                AtmaText(
                                  displayAuthor,
                                  translate: !scripture.hasTranslatedField(
                                    lang,
                                    'authorOrRishi',
                                  ),
                                  style: TextStyle(
                                    color: AtmaColors.muted(context),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      if (displayTheme.isNotEmpty) ...[
                        const SectionLabel(
                          'Central Theme',
                          tone: AtmaTone.wisdom,
                        ),
                        AtmaText(
                          displayTheme,
                          translate: !scripture.hasTranslatedField(
                            lang,
                            'centralTheme',
                          ),
                          style: const TextStyle(fontSize: 16, height: 1.65),
                        ),
                      ],
                      SectionLabel(
                        scripture.isCoreVedanta
                            ? 'Vedanta Stream / Canon'
                            : 'Tradition & Stream',
                      ),
                      AtmaText(
                        scripture.category.stream,
                        style: TextStyle(color: AtmaColors.accent(context)),
                      ),
                      if (chapters.isNotEmpty &&
                          (scripture.hasChapters || chapters.length > 1)) ...[
                        const SectionLabel('Chapter Outline'),
                        for (final c in chapters) ...[
                          ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 8,
                            ),
                            leading: AtmaText(
                              '${c.number}',
                              style: TextStyle(
                                color: AtmaColors.accent(context),
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            title: AtmaText(
                              c.titleFor(app.uiLanguage),
                              translate: false,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Builder(
                              builder: (context) {
                                final chSummary = c.summaryFor(app.uiLanguage);
                                final countLabel =
                                    scripture.isDirectReading ||
                                            scripture.isRitualVidhi
                                        ? '${context.localizeNumbers(c.unitCount)} ${context.tr(scripture.isRitualVidhi ? 'steps' : 'sections')}'
                                        : '${context.localizeNumbers(c.verses.length)} ${context.tr(c.verses.length == 1 ? 'verse' : 'verses')}';
                                return Text.rich(
                                  TextSpan(
                                    children: [
                                      TextSpan(text: countLabel),
                                      if (chSummary.isNotEmpty)
                                        TextSpan(
                                          text:
                                              ' · ${c.hasLocalizedSummary(app.uiLanguage) ? chSummary : context.tr(chSummary)}',
                                        ),
                                    ],
                                  ),
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                );
                              },
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (!scripture.isDirectReading &&
                                    !scripture.isRitualVidhi &&
                                    c.verses.isNotEmpty)
                                  IconButton(
                                    tooltip: context.tr(
                                      'Listen to Grantha Vaani',
                                    ),
                                    onPressed: () => app.openGranthaVaani(
                                      scriptureId: scripture.id,
                                      verseId: c.verses.first.id,
                                    ),
                                    icon: Icon(
                                      Icons.headphones_rounded,
                                      size: 20,
                                      color: AtmaColors.accent(context),
                                    ),
                                  ),
                                const Icon(Icons.chevron_right_rounded),
                              ],
                            ),
                            onTap: scripture.isDirectReading ||
                                    scripture.isRitualVidhi
                                ? () => app.openDirectScripture(
                                    scripture.id,
                                    chapterNumber: c.number,
                                  )
                                : (c.verses.isEmpty
                                      ? null
                                      : () => app.openPassage(c.verses.first.id)),
                          ),
                          const Divider(height: 1),
                        ],
                      ],
                    ],
                  ),
                ),
              ],
            ),
            Positioned(
              top: 0,
              left: 16,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: AtmaFilledIconButton(
                    key: const ValueKey('scripture_overview_back'),
                    onPressed: app.back,
                    tooltip: context.tr('Back'),
                    icon: const Icon(Icons.arrow_back_rounded),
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

class _ScriptureFavoriteButton extends StatelessWidget {
  const _ScriptureFavoriteButton({
    super.key,
    required this.scripture,
    required this.app,
  });

  final Scripture scripture;
  final AppController app;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final isFavorite = app.isFavoriteScripture(scripture.id);
        final dark = Theme.of(context).brightness == Brightness.dark;
        final gold = AtmaColors.gold;

        final backgroundColor = isFavorite
            ? (dark ? const Color(0xFF261D12) : const Color(0xFFFFF9ED))
            : (dark
                  ? Colors.white.withValues(alpha: 0.04)
                  : Colors.black.withValues(alpha: 0.035));

        final borderColor = isFavorite
            ? (dark
                  ? gold.withValues(alpha: 0.45)
                  : gold.withValues(alpha: 0.40))
            : (dark
                  ? Colors.white.withValues(alpha: 0.10)
                  : Colors.black.withValues(alpha: 0.08));

        final textColor = isFavorite
            ? (dark ? const Color(0xFFFDE68A) : const Color(0xFFB45309))
            : (dark
                  ? Colors.white.withValues(alpha: 0.85)
                  : Colors.black.withValues(alpha: 0.75));

        final iconColor = isFavorite ? gold : AtmaColors.muted(context);

        return AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          height: 46,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: 1.0),
            boxShadow: isFavorite
                ? [
                    BoxShadow(
                      color: gold.withValues(alpha: dark ? 0.16 : 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                HapticFeedback.lightImpact();
                final wasFavorite = app.isFavoriteScripture(scripture.id);
                app.toggleFavoriteScripture(scripture.id);
                showMessage(
                  context,
                  wasFavorite
                      ? context.tr('Removed from your favourites')
                      : context.tr('Added to your favourites'),
                  translate: false,
                  duration: const Duration(milliseconds: 1600),
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      transitionBuilder: (child, anim) => ScaleTransition(
                        scale: anim,
                        child: FadeTransition(opacity: anim, child: child),
                      ),
                      child: Icon(
                        isFavorite
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        key: ValueKey('fav_icon_$isFavorite'),
                        size: 20,
                        color: iconColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: AtmaText(
                        isFavorite
                            ? context.tr('In Favourites')
                            : context.tr('Add to Favourites'),
                        key: ValueKey('fav_text_$isFavorite'),
                        translate: false,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: isFavorite
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: textColor,
                          letterSpacing: 0.1,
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
    );
  }
}

class _ScriptureOverviewHero extends StatelessWidget {
  const _ScriptureOverviewHero({
    required this.scripture,
    required this.chapterCount,
    required this.verseCount,
    required this.canvas,
  });

  final Scripture scripture;
  final int chapterCount, verseCount;
  final Color canvas;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final artworkHeight = (constraints.maxWidth * .95).clamp(300.0, 440.0);
      return Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: artworkHeight,
            child: ExcludeSemantics(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _ScriptureArtwork(
                    key: const ValueKey('scripture_hero_artwork'),
                    scripture: scripture,
                    width: constraints.maxWidth,
                    fit: BoxFit.cover,
                    alignment: Alignment.bottomCenter,
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: .18),
                          canvas.withValues(alpha: .02),
                          canvas.withValues(alpha: .45),
                          canvas,
                          canvas,
                        ],
                        stops: const [0, .35, .65, .90, 1],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: artworkHeight - 28),
                AtmaText(
                  scripture.localizedTitle(context.appLanguage),
                  translate: false,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w800, height: 1.2),
                ),
                if (scripture.originFor(context.appLanguage).isNotEmpty) ...[
                  const SizedBox(height: 10),
                  AtmaText(
                    scripture.originFor(context.appLanguage),
                    translate: !scripture.hasTranslatedField(
                      context.appLanguage,
                      'vedaOrigin',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      color: AtmaColors.muted(context),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Wrap(
                  key: const ValueKey('scripture_overview_counts'),
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 6,
                  children: [
                    if (scripture.hasChapters || chapterCount > 1) ...[
                      AtmaText(
                        '${context.localizeNumbers(chapterCount)} ${context.tr(chapterCount == 1 ? 'chapter' : 'chapters')}',
                        translate: false,
                        style: TextStyle(
                          color: AtmaColors.accent(context),
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      AtmaText(
                        '·',
                        translate: false,
                        style: TextStyle(color: AtmaColors.muted(context)),
                      ),
                    ],
                    if (scripture.isDirectReading || scripture.isRitualVidhi)
                      AtmaText(
                        scripture.contentEngine.label,
                        translate: false,
                        style: TextStyle(
                          color: AtmaColors.accent(context),
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    else
                      AtmaText(
                        '${context.localizeNumbers(verseCount)} ${context.tr(verseCount == 1 ? 'verse' : 'verses')}',
                        translate: false,
                        style: TextStyle(
                          color: AtmaColors.accent(context),
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 22),
              ],
            ),
          ),
        ],
      );
    },
  );
}
