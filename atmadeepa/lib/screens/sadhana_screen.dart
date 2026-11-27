import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/dipti_credit_service.dart';
import '../services/sadhana_journey.dart';
import '../services/sadhana_practices_data.dart';
import '../ui_components.dart';
import '../widgets/access_notice.dart';
import '../widgets/dipa_widgets.dart';
import '../widgets/sadhana_atmosphere.dart';
import '../widgets/sadhana_path_picker.dart';
import 'sadhana_experiences_screen.dart';

export 'sadhana_experiences_screen.dart' show SadhanaAllExperiencesScreen;

String _sadhanaCopy(
  BuildContext context, {
  required String english,
  required String hindi,
  required String nepali,
}) => switch (context.appLanguage) {
  AppLanguage.english => english,
  AppLanguage.hindi => hindi,
  AppLanguage.nepali => nepali,
};

String _minutesLabel(BuildContext context, int minutes) {
  final n = context.localizeNumbers(minutes);
  return switch (context.appLanguage) {
    AppLanguage.english => '$n min',
    AppLanguage.hindi => '$n मि.',
    AppLanguage.nepali => '$n मि.',
  };
}

/// Dedicated Daily Sādhana & Vedānta Contemplation Sanctuary.
///
/// Unified lamp-lit sacred sanctuary across both Light and Dark appearances:
/// 1. **Sanctuary Explorer** (`initialPracticeId == null`): Serene editorial
///    directory with Today's practice spotlight, inner-state path chooser,
///    and clean scriptural headings.
/// 2. **Practice Overview** (`initialPracticeId != null`): Concise essence,
///    canonical Śruti/Smṛti anchor, progressive flow preview, and a prominent
///    **Start Guided Sadhana** entrance into the full-screen sanctuary.
class SadhanaScreen extends StatelessWidget {
  const SadhanaScreen({super.key, required this.app, this.initialPracticeId});

  final AppController app;
  final String? initialPracticeId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([app, app.auth, app.connectivity]),
      builder: (context, _) {
        if (app.isLimitedAccessMode) {
          return SadhanaAtmosphere(
            child: FeatureUnavailableScaffold(
              app: app,
              feature: RestrictedFeature.sadhana,
              onBack: app.back,
            ),
          );
        }
        final practice = initialPracticeId != null
            ? (SadhanaPracticesData.findById(initialPracticeId) ??
                  SadhanaPracticesData.dailyPracticeFor())
            : null;

        if (practice == null) {
          return SadhanaAtmosphere(child: _SadhanaExplorerView(app: app));
        }
        return SadhanaAtmosphere(
          child: _SadhanaIntroView(
            key: ValueKey('sadhana-intro-${practice.id}'),
            app: app,
            practice: practice,
          ),
        );
      },
    );
  }
}

// =============================================================================
// 1. SANCTUARY EXPLORER (Minimal Editorial Directory)
// =============================================================================

class _SadhanaExplorerView extends StatefulWidget {
  const _SadhanaExplorerView({required this.app});

  final AppController app;

  @override
  State<_SadhanaExplorerView> createState() => _SadhanaExplorerViewState();
}

class _SadhanaExplorerViewState extends State<_SadhanaExplorerView> {
  final _scroll = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  String _query = '';
  bool _searchVisible = false;
  SadhanaCategory? _selectedCategory;
  SadhanaTimeFilter _timeFilter = SadhanaTimeFilter.any;
  bool _restored = false;
  static const _filterStorageKey = ValueKey('sadhana-library-filters');

  AppController get app => widget.app;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_restored) return;
    _restored = true;
    final saved = PageStorage.maybeOf(context)
        ?.readState(context, identifier: _filterStorageKey);
    if (saved is Map<String, Object?>) {
      _query = saved['query'] as String? ?? '';
      _searchVisible = saved['search'] == true;
      _searchController.text = _query;
      _selectedCategory = SadhanaCategory.values
          .where((value) => value.id == saved['category'])
          .firstOrNull;
      _timeFilter =
          SadhanaTimeFilter.values
              .where((value) => value.name == saved['length'])
              .firstOrNull ??
          SadhanaTimeFilter.any;
    }
  }

  void _rememberFilters() {
    PageStorage.maybeOf(context)?.writeState(context, <String, Object?>{
      'query': _query,
      'search': _searchVisible,
      'category': _selectedCategory?.id,
      'length': _timeFilter.name,
    }, identifier: _filterStorageKey);
  }

  void _chooseCategory(SadhanaCategory? category) {
    HapticFeedback.selectionClick();
    setState(() => _selectedCategory = category);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  List<SadhanaPractice> get _filteredPractices => SadhanaPracticesData.all
      .where((p) {
        if (!_timeFilter.includes(p)) return false;
        if (_selectedCategory != null && p.category != _selectedCategory) {
          return false;
        }
        return p.matchesSearch(_query);
      })
      .toList(growable: false);

  void _openPractice(SadhanaPractice practice) {
    HapticFeedback.selectionClick();
    _rememberFilters();
    app.go(Destination.sadhana, id: practice.id);
  }

  void _openRandomPractice([String? excludeId]) {
    final picked = SadhanaPracticesData.randomPractice(excludeId: excludeId);
    _openPractice(picked);
  }

  Future<void> _helpChoose() async {
    final practice = await showSadhanaPathPicker(context);
    if (mounted && practice != null) _openPractice(practice);
  }

  void _toggleSearch() {
    HapticFeedback.selectionClick();
    setState(() {
      _searchVisible = !_searchVisible;
      if (!_searchVisible) {
        _searchController.clear();
        _query = '';
        _searchFocus.unfocus();
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _searchFocus.requestFocus();
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final lang = context.appLanguage;
        final daily = SadhanaJourney.todayPractice(app);
        final familiar = SadhanaJourney.familiarPractice(app);
        final dailyDoneToday = app.isSadhanaDoneToday(daily.id);
        final filtered = _filteredPractices;

        return Scaffold(
          backgroundColor: Colors.transparent,
          appBar: PageHeader(
            title: 'Daily Sadhana',
            logo: false,
            onBack: app.back,
            actions: [
              IconButton(
                key: const ValueKey('sadhana-search-toggle'),
                tooltip: context.tr('Search'),
                icon: Icon(
                  _searchVisible ? Icons.close_rounded : Icons.search_rounded,
                  size: 21,
                  color: _searchVisible
                      ? SadhanaPalette.gold
                      : SadhanaPalette.ink,
                ),
                onPressed: _toggleSearch,
              ),
              IconButton(
                key: const ValueKey('sadhana-explorer-shuffle'),
                tooltip: context.tr('Random practice from pool'),
                icon: const Icon(
                  Icons.shuffle_rounded,
                  size: 20,
                  color: SadhanaPalette.gold,
                ),
                onPressed: () => _openRandomPractice(daily.id),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: ContentList(
            controller: _scroll,
            pageStorageKey: const PageStorageKey('sadhana-library-scroll'),
            padding: const EdgeInsets.fromLTRB(22, 6, 22, 56),
            children: [
              if (!_searchVisible) ...[
                SadhanaStagger(
                  index: 0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const SadhanaLotusEmblem(size: 22, showAura: false),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: AtmaText(
                              'SACRED SANCTUARY',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 2.0,
                                color: SadhanaPalette.gold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const AtmaText(
                        'A little room within.',
                        style: TextStyle(
                          fontSize: 30,
                          height: 1.24,
                          letterSpacing: -0.4,
                          fontWeight: FontWeight.w600,
                          color: SadhanaPalette.ink,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          key: const ValueKey('sadhana-help-choose'),
                          onPressed: _helpChoose,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: SadhanaPalette.gold,
                            side: BorderSide(
                              color: SadhanaPalette.gold.withValues(
                                alpha: 0.34,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            minimumSize: const Size(48, 42),
                          ),
                          icon: const Icon(
                            Icons.compass_calibration_outlined,
                            size: 16,
                            color: SadhanaPalette.gold,
                          ),
                          label: const AtmaText(
                            'Help me choose a practice',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: SadhanaPalette.gold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],
                  ),
                ),
              ],

              _SearchReveal(
                child: _searchVisible
                    ? Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Container(
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: SadhanaPalette.gold,
                                width: 1.1,
                              ),
                            ),
                          ),
                          child: TextField(
                            key: const ValueKey('sadhana-search-input'),
                            controller: _searchController,
                            focusNode: _searchFocus,
                            onChanged: (v) => setState(() => _query = v),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: SadhanaPalette.ink,
                            ),
                            decoration: InputDecoration(
                              filled: false,
                              isDense: true,
                              hintText: context.tr('Search practices…'),
                              hintStyle: TextStyle(
                                fontSize: 14.5,
                                color: SadhanaPalette.muted.withValues(
                                  alpha: 0.65,
                                ),
                              ),
                              suffixIcon: _query.isNotEmpty
                                  ? IconButton(
                                      tooltip: context.tr('Clear search'),
                                      icon: const Icon(
                                        Icons.clear_rounded,
                                        size: 18,
                                        color: SadhanaPalette.muted,
                                      ),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() => _query = '');
                                      },
                                    )
                                  : null,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),

              // Featured Today's Sanctuary Spotlight
              if (_query.isEmpty &&
                  _selectedCategory == null &&
                  _timeFilter == SadhanaTimeFilter.any) ...[
                SadhanaStagger(
                  index: 1,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: const ValueKey('sadhana-today-spotlight'),
                      onTap: () => _openPractice(daily),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF28170F), Color(0xFF190E0A)],
                          ),
                          border: Border.all(
                            color: SadhanaPalette.gold.withValues(alpha: 0.28),
                          ),
                        ),
                        child: Stack(
                          children: [
                            const Positioned(
                              right: 48,
                              bottom: -14,
                              child: IgnorePointer(
                                child: SadhanaLotusEmblem(
                                  size: 74,
                                  showAura: false,
                                  opacity: 0.18,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                18,
                                16,
                                18,
                                16,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            const AtmaText(
                                              'TODAY',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 1.6,
                                                color: SadhanaPalette.gold,
                                              ),
                                            ),
                                            if (dailyDoneToday) ...[
                                              const SizedBox(width: 8),
                                              Container(
                                                width: 5.5,
                                                height: 5.5,
                                                decoration: const BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: SadhanaPalette.sage,
                                                ),
                                              ),
                                              const SizedBox(width: 5),
                                              const AtmaText(
                                                'Done today',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: SadhanaPalette.sage,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 7),
                                        AtmaText(
                                          daily.titleFor(lang),
                                          translate: false,
                                          style: const TextStyle(
                                            fontSize: 19.5,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: -0.25,
                                            height: 1.25,
                                            color: SadhanaPalette.ink,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        AtmaText(
                                          '${daily.sourceRefFor(lang)} · ${_minutesLabel(context, daily.durationMinutes)}',
                                          translate: false,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: SadhanaPalette.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: SadhanaPalette.gold.withValues(
                                        alpha: 0.14,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 18,
                                      color: SadhanaPalette.gold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              if (familiar != null &&
                  familiar.id != daily.id &&
                  _query.isEmpty &&
                  _selectedCategory == null &&
                  _timeFilter == SadhanaTimeFilter.any) ...[
                ListTile(
                  key: const ValueKey('sadhana-familiar-practice'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 2),
                  title: const AtmaText(
                    'A familiar practice',
                    style: TextStyle(
                      color: SadhanaPalette.sage,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: AtmaText(
                      familiar.titleFor(lang),
                      translate: false,
                      style: const TextStyle(
                        fontSize: 15.5,
                        height: 1.4,
                        color: SadhanaPalette.ink,
                      ),
                    ),
                  ),
                  trailing: const Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: SadhanaPalette.muted,
                  ),
                  onTap: () => _openPractice(familiar),
                ),
                const SizedBox(height: 12),
              ],

              // Minimal Underlined Category Tabs
              SingleChildScrollView(
                key: const ValueKey('sadhana-category-list'),
                scrollDirection: Axis.horizontal,
                physics: AtmaScrollPhysics.elastic,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _MinimalCategoryTab(
                      label: context.tr('All'),
                      selected: _selectedCategory == null,
                      onTap: () => _chooseCategory(null),
                    ),
                    const SizedBox(width: 20),
                    for (final cat in SadhanaCategory.values) ...[
                      _MinimalCategoryTab(
                        label: cat.labelFor(lang),
                        selected: _selectedCategory == cat,
                        onTap: () => _chooseCategory(cat),
                      ),
                      const SizedBox(width: 20),
                    ],
                  ],
                ),
              ),
              const Divider(
                height: 1,
                thickness: 0.7,
                color: SadhanaPalette.hairline,
              ),
              const SizedBox(height: 12),

              if (_selectedCategory != null) ...[
                AtmaText(
                  _selectedCategory!.invitation,
                  style: const TextStyle(
                    color: SadhanaPalette.muted,
                    fontSize: 13,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 6),
              ],

              // Count & Length Filter Strip
              Row(
                children: [
                  Expanded(
                    child: AtmaText(
                      _sadhanaCopy(
                        context,
                        english:
                            '${filtered.length} ${filtered.length == 1 ? 'practice' : 'practices'}',
                        hindi:
                            '${context.localizeNumbers(filtered.length)} साधनाएँ',
                        nepali:
                            '${context.localizeNumbers(filtered.length)} साधनाहरू',
                      ),
                      translate: false,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.4,
                        color: SadhanaPalette.subtle,
                      ),
                    ),
                  ),
                  PopupMenuButton<SadhanaTimeFilter>(
                    key: const ValueKey('sadhana-time-filter'),
                    tooltip: context.tr('Choose practice length'),
                    initialValue: _timeFilter,
                    color: SadhanaPalette.sheetSurface,
                    onSelected: (value) {
                      setState(() => _timeFilter = value);
                      if (_scroll.hasClients) _scroll.jumpTo(0);
                    },
                    itemBuilder: (context) => [
                      for (final filter in SadhanaTimeFilter.values)
                        CheckedPopupMenuItem(
                          value: filter,
                          checked: _timeFilter == filter,
                          key: ValueKey('sadhana-time-${filter.name}'),
                          child: AtmaText(
                            filter.label,
                            style: const TextStyle(color: SadhanaPalette.ink),
                          ),
                        ),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 16,
                        horizontal: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AtmaText(
                            _timeFilter.label,
                            style: const TextStyle(
                              color: SadhanaPalette.gold,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.expand_more_rounded,
                            size: 17,
                            color: SadhanaPalette.gold,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),

              AnimatedSwitcher(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 280),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.015),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: filtered.isEmpty
                    ? Padding(
                        key: const ValueKey('sadhana-list-empty'),
                        padding: const EdgeInsets.only(top: 32),
                        child: Column(
                          children: [
                            const EmptyState(
                              icon: Icons.self_improvement_rounded,
                              title: 'No matching practices',
                              message: 'Try another keyword or category.',
                            ),
                            TextButton(
                              key: const ValueKey('sadhana-clear-filters'),
                              onPressed: () => setState(() {
                                _selectedCategory = null;
                                _timeFilter = SadhanaTimeFilter.any;
                                _query = '';
                                _searchController.clear();
                              }),
                              child: const AtmaText(
                                'Show all practices',
                                style: TextStyle(color: SadhanaPalette.gold),
                              ),
                            ),
                          ],
                        ),
                      )
                    : Column(
                        key: ValueKey(
                          'sadhana-list-${_selectedCategory?.id ?? 'all'}-${_timeFilter.name}-${_query.trim()}',
                        ),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < filtered.length; i++) ...[
                            _buildListRow(
                              index: i,
                              practice: filtered[i],
                              lang: lang,
                              showDivider: i < filtered.length - 1,
                            ),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildListRow({
    required int index,
    required SadhanaPractice practice,
    required AppLanguage lang,
    required bool showDivider,
  }) {
    final row = _MinimalSadhanaHeadingRow(
      key: ValueKey('sadhana-tile-${practice.id}'),
      indexLabel: context.localizeNumbers(
        (index + 1).toString().padLeft(2, '0'),
      ),
      title: practice.titleFor(lang),
      meta:
          '${practice.sourceRefFor(lang)} · ${_minutesLabel(context, practice.durationMinutes)}',
      doneToday: app.isSadhanaDoneToday(practice.id),
      showDivider: showDivider,
      onTap: () => _openPractice(practice),
    );
    if (index >= 8) return row;
    return SadhanaStagger(
      key: ValueKey('stagger-${practice.id}'),
      index: index,
      offsetY: 8,
      duration: const Duration(milliseconds: 360),
      child: row,
    );
  }
}

class _MinimalCategoryTab extends StatelessWidget {
  const _MinimalCategoryTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(5),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 8),
                child: AtmaText(
                  label,
                  translate: false,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? SadhanaPalette.ink
                        : SadhanaPalette.muted.withValues(alpha: 0.78),
                  ),
                ),
              ),
              AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                height: 2.0,
                width: selected ? 28 : 0,
                decoration: BoxDecoration(
                  color: SadhanaPalette.gold,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchReveal extends StatelessWidget {
  const _SearchReveal({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery.disableAnimationsOf(context)
      ? child
      : AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: child,
        );
}

class _MinimalSadhanaHeadingRow extends StatelessWidget {
  const _MinimalSadhanaHeadingRow({
    super.key,
    required this.indexLabel,
    required this.title,
    required this.meta,
    required this.doneToday,
    required this.showDivider,
    required this.onTap,
  });

  final String indexLabel;
  final String title;
  final String meta;
  final bool doneToday;
  final bool showDivider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 15),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 30,
                  child: doneToday
                      ? Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            width: 7.5,
                            height: 7.5,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: SadhanaPalette.sage,
                            ),
                          ),
                        )
                      : Text(
                          indexLabel,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            fontFeatures: [FontFeature.tabularFigures()],
                            color: SadhanaPalette.subtle,
                          ),
                        ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AtmaText(
                        title,
                        translate: false,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.1,
                          height: 1.3,
                          color: SadhanaPalette.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      AtmaText(
                        meta,
                        translate: false,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: SadhanaPalette.subtle,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: SadhanaPalette.subtle,
                ),
              ],
            ),
          ),
        ),
        if (showDivider)
          const Divider(
            height: 1,
            thickness: 0.55,
            color: SadhanaPalette.hairline,
          ),
      ],
    );
  }
}

// =============================================================================
// 2. PRACTICE OVERVIEW & SCRIPTURE ROOT + START GUIDED SADHANA
// =============================================================================

class _SadhanaIntroView extends StatefulWidget {
  const _SadhanaIntroView({
    super.key,
    required this.app,
    required this.practice,
  });

  final AppController app;
  final SadhanaPractice practice;

  @override
  State<_SadhanaIntroView> createState() => _SadhanaIntroViewState();
}

class _SadhanaIntroViewState extends State<_SadhanaIntroView> {
  final ScrollController _scrollController = ScrollController();

  AppController get app => widget.app;
  SadhanaPractice get practice => widget.practice;

  @override
  void initState() {
    super.initState();
    app.speechService.addListener(_onSpeechChanged);
  }

  @override
  void didUpdateWidget(covariant _SadhanaIntroView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.practice.id != widget.practice.id &&
        _scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _onSpeechChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    app.speechService.removeListener(_onSpeechChanged);
    _scrollController.dispose();
    super.dispose();
  }

  void _startGuidedSadhana() {
    HapticFeedback.lightImpact();
    app.go(Destination.sadhanaGuided, id: practice.id);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final lang = context.appLanguage;
        final doneToday = app.isSadhanaDoneToday(practice.id);
        final count = app.sadhanaCountFor(practice.id);
        final verse = app.catalog.findPassage(practice.sourceVerseId);
        final isCurrentlyChanting =
            verse != null &&
            app.isChanting &&
            app.activeChantingVerseId == verse.id;

        return Scaffold(
          backgroundColor: Colors.transparent,
          appBar: PageHeader(
            title: 'Daily Practice',
            logo: false,
            onBack: app.back,
            actions: [
              IconButton(
                key: const ValueKey('sadhana-detail-shuffle'),
                tooltip: context.tr('Random Practice'),
                icon: const Icon(
                  Icons.shuffle_rounded,
                  size: 20,
                  color: SadhanaPalette.gold,
                ),
                onPressed: () {
                  final next = SadhanaPracticesData.randomPractice(
                    excludeId: practice.id,
                  );
                  app.go(Destination.sadhana, id: next.id);
                },
              ),
              IconButton(
                key: const ValueKey('sadhana-detail-all'),
                tooltip: context.tr('All Practices'),
                icon: const Icon(
                  Icons.format_list_bulleted_rounded,
                  size: 21,
                  color: SadhanaPalette.ink,
                ),
                onPressed: () => app.go(Destination.sadhana),
              ),
              const SizedBox(width: 4),
            ],
          ),
          bottomNavigationBar: DecoratedBox(
            decoration: const BoxDecoration(
              color: SadhanaPalette.sheetSurface,
              border: Border(
                top: BorderSide(color: SadhanaPalette.hairline, width: 0.7),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (doneToday) ...[
                      const AtmaText(
                        'Practiced today',
                        style: TextStyle(
                          color: SadhanaPalette.sage,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    SizedBox(
                      width: double.infinity,
                      child: AtmaFilledButton(
                        key: const ValueKey('sadhana-start-guided-btn'),
                        onPressed: _startGuidedSadhana,
                        style: FilledButton.styleFrom(
                          shape: const StadiumBorder(),
                          minimumSize: const Size(0, 54),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 16,
                          ),
                        ),
                        child: const AtmaText(
                          'Start Guided Sadhana',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          body: ContentList(
            controller: _scrollController,
            cacheExtent: 300,
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 48),
            children: [
              SadhanaStagger(
                index: 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SadhanaLotusEmblem(
                              size: 18,
                              showAura: false,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: AtmaText(
                                practice.category.labelFor(lang).toUpperCase(),
                                translate: false,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.4,
                                  color: SadhanaPalette.gold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Text(
                          '·',
                          style: TextStyle(color: SadhanaPalette.subtle),
                        ),
                        AtmaText(
                          _minutesLabel(context, practice.durationMinutes),
                          translate: false,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: SadhanaPalette.muted,
                          ),
                        ),
                        if (count > 0) ...[
                          const Text(
                            '·',
                            style: TextStyle(color: SadhanaPalette.subtle),
                          ),
                          AtmaText(
                            switch (lang) {
                              AppLanguage.english =>
                                '${context.localizeNumbers(count)}× practiced',
                              AppLanguage.hindi =>
                                '${context.localizeNumbers(count)} बार पूर्ण',
                              AppLanguage.nepali =>
                                '${context.localizeNumbers(count)} पटक पूरा',
                            },
                            translate: false,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: SadhanaPalette.sage,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    AtmaText(
                      practice.titleFor(lang),
                      translate: false,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.35,
                        height: 1.22,
                        color: SadhanaPalette.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    AtmaText(
                      practice.subtitleFor(lang),
                      translate: false,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: SadhanaPalette.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Compact Canonical Scripture Root
              SadhanaStagger(
                index: 1,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 8, 8, 6),
                  decoration: BoxDecoration(
                    border: Border(
                      left: BorderSide(
                        color: SadhanaPalette.gold.withValues(alpha: 0.72),
                        width: 2.0,
                      ),
                    ),
                  ),
                  child: Stack(
                    children: [
                      const Positioned(
                        right: 6,
                        top: 2,
                        child: IgnorePointer(
                          child: SadhanaLotusEmblem(
                            size: 46,
                            showAura: false,
                            opacity: 0.16,
                          ),
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AtmaText(
                            practice.sourceRefFor(lang).toUpperCase(),
                            translate: false,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                              color: SadhanaPalette.gold,
                            ),
                          ),
                          if (verse != null &&
                              verse.original.trim().isNotEmpty) ...[
                            const SizedBox(height: 10),
                            SelectableText(
                              verse.original.trim(),
                              scrollPhysics:
                                  const NeverScrollableScrollPhysics(),
                              style: AtmaType.scripture(
                                size: 17,
                                weight: FontWeight.w500,
                                height: 1.54,
                                color: SadhanaPalette.ink,
                              ),
                            ),
                          ],
                          if (verse != null) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 2,
                              children: [
                                TextButton.icon(
                                  onPressed: () async {
                                    if (isCurrentlyChanting) {
                                      await app.stopChant();
                                    } else {
                                      if (app.requiresDipaForChant &&
                                          !app.canPlayAiChant) {
                                        showInsufficientDipaDialog(
                                          context: context,
                                          app: app,
                                          action: DiptiAction.shlokaRecitation,
                                          onContinueWithDeviceTts: () async {
                                            final err = await app
                                                .playVerseWithDeviceTts(verse);
                                            if (err != null &&
                                                context.mounted) {
                                              showMessage(
                                                context,
                                                err,
                                                icon: Icons.volume_off_rounded,
                                              );
                                            }
                                          },
                                        );
                                        return;
                                      }
                                      final err = await app.playVerseChant(
                                        verse,
                                      );
                                      if (err != null && context.mounted) {
                                        showMessage(
                                          context,
                                          err,
                                          icon: Icons.volume_off_rounded,
                                        );
                                      }
                                    }
                                  },
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 6,
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  icon: Icon(
                                    isCurrentlyChanting
                                        ? Icons.stop_circle_rounded
                                        : Icons.volume_up_rounded,
                                    size: 16,
                                    color: isCurrentlyChanting
                                        ? Theme.of(context).colorScheme.error
                                        : SadhanaPalette.gold,
                                  ),
                                  label: AtmaText(
                                    isCurrentlyChanting ? 'Stop' : 'Listen',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: SadhanaPalette.gold,
                                    ),
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: () => app.openPassage(verse.id),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 6,
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  icon: const Icon(
                                    Icons.menu_book_outlined,
                                    size: 15,
                                    color: SadhanaPalette.gold,
                                  ),
                                  label: const AtmaText(
                                    'Open in Reader',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: SadhanaPalette.gold,
                                    ),
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: () => app.go(
                                    Destination.acharya,
                                    id: verse.id,
                                  ),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 6,
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  icon: const Icon(
                                    Icons.auto_awesome_outlined,
                                    size: 15,
                                    color: SadhanaPalette.gold,
                                  ),
                                  label: const AtmaText(
                                    'Ask Acharya',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: SadhanaPalette.gold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),
              const SadhanaStagger(
                index: 2,
                child: Center(
                  child: SadhanaMeditatingSilhouette(size: 136),
                ),
              ),
              const SizedBox(height: 12),
              const Divider(
                height: 1,
                thickness: 0.6,
                color: SadhanaPalette.hairline,
              ),

              // Community Experiences Section
              SadhanaExperiencesPreviewSection(
                key: ValueKey('sadhana-experiences-${practice.id}'),
                app: app,
                practice: practice,
              ),
            ],
          ),
        );
      },
    );
  }
}
