import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../content_catalog.dart';
import '../ui_components.dart';
import '../widgets/access_notice.dart';
import '../widgets/inner_state_guidance_section.dart';
import '../services/cloud_asset_manager.dart';

/// Dedicated full-screen sanctuary for exploring the 9 Inner States (Antahkarana),
/// interactive 3-step self-inquiry, grounding classical analogies, and scripture.
///
/// Features the continuously orbiting Bhava-Chakra wheel at the top and the complete
/// interactive guidance sanctuary below.
class InnerStateGuidanceScreen extends StatefulWidget {
  const InnerStateGuidanceScreen({
    super.key,
    required this.app,
    this.initialStateId,
  });

  final AppController app;
  final String? initialStateId;

  @override
  State<InnerStateGuidanceScreen> createState() =>
      _InnerStateGuidanceScreenState();
}

class _InnerStateGuidanceScreenState extends State<InnerStateGuidanceScreen>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  late final TabController _guidanceTabController;
  final Set<String> _completedSteps = <String>{};

  @override
  void initState() {
    super.initState();

    int initIdx = 0;
    if (widget.initialStateId != null) {
      final found = kInnerStates.indexWhere(
        (s) => s.id == widget.initialStateId,
      );
      if (found != -1) initIdx = found;
    }
    _selectedIndex = initIdx;
    _guidanceTabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _guidanceTabController.dispose();
    super.dispose();
  }

  void _seekAcharyaGuidance(InnerStateItem state, [String? initialPrompt]) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
    widget.app.openInnerStateGuidance(
      topicId: state.id,
      topicTitle: state.titleEn,
      initialInquiry: initialPrompt,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.app,
        widget.app.auth,
        widget.app.connectivity,
      ]),
      builder: (context, _) {
        if (widget.app.isLimitedAccessMode) {
          return FeatureUnavailableScaffold(
            app: widget.app,
            feature: RestrictedFeature.innerState,
          );
        }
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        final lang = widget.app.uiLanguage;
        final gender = widget.app.effectiveGender;
        final focusedIndex = _selectedIndex;
        final focusedState = kInnerStates[focusedIndex];
        final accent = focusedState.accentFor(isDark);
        final verse =
            widget.app.catalog.findPassage(focusedState.verseId) ??
            widget.app.current;

        return Scaffold(
          backgroundColor: isDark
              ? const Color(0xFF140F0C)
              : const Color(0xFFFBF7F0),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              tooltip: context.tr('Back'),
              onPressed: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
              },
            ),
            title: Text(
              context.tr('Inner State & Guidance'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
            centerTitle: true,
          ),
          body: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(
              physics: const ClampingScrollPhysics(),
              overscroll: false,
            ),
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 48),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Top Dynamic Rotating Wheel (paint-only Flow + CustomPaint)
                  BhavaChakraWheel(
                    isDark: isDark,
                    lang: lang,
                    gender: gender,
                    initialStateId: widget.initialStateId,
                    onFocusedChanged: (idx) {
                      if (_selectedIndex != idx) {
                        setState(() => _selectedIndex = idx);
                      }
                    },
                  ),

                  const SizedBox(height: 18),

                  // 2. Sanctuary Guidance Container
                  Container(
                    key: ValueKey('sanctuary_card_${focusedState.id}_$gender'),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AtmaColors.surfaceDark
                          : AtmaColors.surfaceLight,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Expressive Vedic Anime Hero Banner (16:9.2)
                        AspectRatio(
                          aspectRatio: 16 / 9.2,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              CloudAssetManager.instance.buildImage(
                                assetPath: focusedState.assetForGender(gender),
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Container(
                                  color: accent.withValues(alpha: 0.18),
                                  child: Center(
                                    child: Icon(
                                      focusedState.icon,
                                      size: 52,
                                      color: accent,
                                    ),
                                  ),
                                ),
                              ),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.black.withValues(alpha: 0.45),
                                      Colors.transparent,
                                      isDark
                                          ? AtmaColors.surfaceDark
                                          : AtmaColors.surfaceLight,
                                    ],
                                    stops: const [0.0, 0.45, 1.0],
                                  ),
                                ),
                              ),
                              // Top-left State Badge (strictly localized)
                              Positioned(
                                top: 14,
                                left: 14,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.58),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        focusedState.icon,
                                        size: 14,
                                        color: const Color(0xFFFFDF94),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        focusedState.titleFor(lang),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFFFFEAB5),
                                          letterSpacing: 0.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Full Heading & Empathy Mirror
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                focusedState.fullTitleFor(lang),
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 18,
                                  height: 1.25,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                focusedState.empathyFor(lang),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontSize: 13.5,
                                  height: 1.45,
                                  color: theme.colorScheme.onSurface.withValues(
                                    alpha: 0.84,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // 2 Mode Tabs (same as other tabs: slidable, swipable, side by side)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _buildSanctuaryTabBar(
                            context: context,
                            accent: accent,
                            isDark: isDark,
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Side-by-side slidable and swipable tab views
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                          child: _ExpandableTabBarView(
                            key: ValueKey('tab_view_${focusedState.id}_$lang'),
                            controller: _guidanceTabController,
                            children: [
                              _buildVedanticMirror(
                                context: context,
                                state: focusedState,
                                verse: verse,
                                lang: lang,
                                isDark: isDark,
                                accent: accent,
                              ),
                              _buildThreeStepPractice(
                                context: context,
                                state: focusedState,
                                lang: lang,
                                isDark: isDark,
                                accent: accent,
                              ),
                            ],
                          ),
                        ),

                        // Starter Inquiries & Acharya Preceptor CTA
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final p in focusedState.starterPromptsFor(
                                lang,
                              )) ...[
                                InkWell(
                                  onTap: () =>
                                      _seekAcharyaGuidance(focusedState, p),
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 11,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AtmaColors.subtleSurface(context),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 2,
                                          ),
                                          child: Icon(
                                            Icons.chat_bubble_outline_rounded,
                                            size: 15,
                                            color: accent,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            p,
                                            softWrap: true,
                                            style: TextStyle(
                                              fontSize: 13,
                                              height: 1.45,
                                              color: theme.colorScheme.onSurface
                                                  .withValues(alpha: 0.90),
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                              const SizedBox(height: 4),
                              FilledButton.icon(
                                onPressed: () =>
                                    _seekAcharyaGuidance(focusedState),
                                icon: const Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  context.tr(
                                    'Seek Inner Guidance from Acharya',
                                  ),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                style: FilledButton.styleFrom(
                                  backgroundColor: accent,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size.fromHeight(48),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                    horizontal: 18,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Sanctuary Mode Selector TabBar (Mirror, 3-Step Guide)
  /// Matches the tabs on other screens (e.g. Sankalpa, Dipa Hub, Acharya)
  Widget _buildSanctuaryTabBar({
    required BuildContext context,
    required Color accent,
    required bool isDark,
  }) {
    final subtitleColor = isDark ? Colors.white60 : Colors.black54;

    return TabBar(
      controller: _guidanceTabController,
      indicatorColor: accent,
      indicatorWeight: 2.6,
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: Colors.transparent,
      labelColor: accent,
      unselectedLabelColor: subtitleColor,
      labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
      unselectedLabelStyle: const TextStyle(
        fontWeight: FontWeight.w500,
        fontSize: 12.5,
      ),
      tabs: [
        Tab(text: context.tr('Vedantic Mirror')),
        Tab(text: context.tr('3-Step Guide')),
      ],
    );
  }

  /// Tab 1: Vedantic Mirror (Classical Analogy, Inner Affirmation & Sacred Shloka)
  Widget _buildVedanticMirror({
    required BuildContext context,
    required InnerStateItem state,
    required Passage verse,
    required AppLanguage lang,
    required bool isDark,
    required Color accent,
  }) {
    final theme = Theme.of(context);
    final scripture = widget.app.catalog.scripture(verse.scriptureId);
    final scriptureTitle = scripture.titleFor(lang);

    return Column(
      key: ValueKey('mirror_${state.id}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Classical Metaphor / Drishtanta Heading (similar to home page)
        SectionLabel(
          context.tr('Classical Analogy'),
          padding: const EdgeInsets.only(top: 8, bottom: 8),
        ),

        // Analogy Content directly without container
        Text(
          state.analogyTitleFor(lang),
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 15,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          state.analogyBodyFor(lang),
          style: theme.textTheme.bodyMedium?.copyWith(
            fontSize: 13.5,
            height: 1.45,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.88),
          ),
        ),

        // Sankalpa / Inner Affirmation Heading (similar to home page)
        SectionLabel(
          context.tr('Inner Affirmation'),
          padding: const EdgeInsets.only(top: 18, bottom: 8),
        ),

        // Shloka & Affirmation in a container WITHOUT borders
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: isDark ? 0.14 : 0.08),
            borderRadius: BorderRadius.circular(16),
            // Zero border
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (lang == AppLanguage.english) ...[
                Text(
                  '"${state.sankalpaMeaningEn}"',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    color: accent,
                    height: 1.45,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ] else ...[
                Text(
                  state.sankalpaSanskrit,
                  locale: const Locale('sa'),
                  style: AtmaType.scripture(
                    fontName: widget.app.sanskritFont,
                    size: 16.5,
                    weight: FontWeight.w700,
                    color: accent,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '"${state.sankalpaMeaningFor(lang)}"',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 14,
                    height: 1.45,
                    fontStyle: FontStyle.italic,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.90),
                  ),
                ),
              ],
            ],
          ),
        ),

        // Sacred Grounding Shloka Heading (moved below Inner Affirmation)
        SectionLabel(
          context.tr('Sacred Shloka'),
          padding: const EdgeInsets.only(top: 18, bottom: 8),
        ),

        // Scripture reference in a container WITHOUT borders
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: AtmaColors.gold.withValues(alpha: isDark ? 0.18 : 0.12),
              borderRadius: BorderRadius.circular(12),
              // Zero border
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.menu_book_rounded, size: 15, color: AtmaColors.gold),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    '$scriptureTitle · ${verse.reference}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? const Color(0xFFFFD580)
                          : const Color(0xFF8B5E00),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Shloka in a container WITHOUT borders
        Container(
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: (isDark ? Colors.white : Colors.black).withValues(
              alpha: isDark ? 0.05 : 0.035,
            ),
            borderRadius: BorderRadius.circular(18),
            // Zero border
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Sanskrit text with sanskrit font
              Text(
                verse.original,
                locale: const Locale('sa'),
                textAlign: TextAlign.center,
                style: AtmaType.scripture(
                  fontName: widget.app.sanskritFont,
                  size: 16,
                  height: 1.70,
                  weight: FontWeight.w600,
                  color: isDark
                      ? const Color(0xFFFFFAED)
                      : const Color(0xFF2C241E),
                ),
              ),
              const SizedBox(height: 14),
              // Translation strictly for active language
              Text(
                verse.meaningFor(lang.code),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 13.5,
                  height: 1.45,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.90),
                ),
              ),
            ],
          ),
        ),

        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: TextButton.icon(
              onPressed: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
                widget.app.openPassage(verse.id);
              },
              icon: const Icon(Icons.arrow_forward_rounded, size: 15),
              label: Text(context.tr('Read in Context')),
              style: TextButton.styleFrom(
                foregroundColor: accent,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Tab 2: 3-Step Interactive Guide
  Widget _buildThreeStepPractice({
    required BuildContext context,
    required InnerStateItem state,
    required AppLanguage lang,
    required bool isDark,
    required Color accent,
  }) {
    final theme = Theme.of(context);
    return Column(
      key: ValueKey('practice_${state.id}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Heading similar to home page
        SectionLabel(
          context.tr('3-Step Guide'),
          padding: const EdgeInsets.only(top: 8, bottom: 8),
        ),

        for (int i = 0; i < state.steps.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          Builder(
            builder: (ctx) {
              final step = state.steps[i];
              final stepKey = '${state.id}_step_$i';
              final isDone = _completedSteps.contains(stepKey);

              return InkWell(
                onTap: () {
                  setState(() {
                    if (isDone) {
                      _completedSteps.remove(stepKey);
                    } else {
                      _completedSteps.add(stepKey);
                    }
                  });
                  final completedPractice = List.generate(
                    state.steps.length,
                    (index) => '${state.id}_step_$index',
                  ).every(_completedSteps.contains);
                  if (completedPractice) {
                    widget.app.dipti.recordInnerGuidancePractice(state.id);
                  }
                },
                borderRadius: BorderRadius.circular(14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isDone
                        ? accent.withValues(alpha: isDark ? 0.16 : 0.09)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    // Zero border
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Icon(
                          isDone ? Icons.check_circle_rounded : step.icon,
                          size: 20,
                          color: isDone ? AtmaColors.touchUp(context) : accent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    step.tagFor(lang),
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: accent,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    step.labelFor(lang),
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              step.bodyFor(lang),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontSize: 12.5,
                                height: 1.42,
                                color: theme.colorScheme.onSurface.withValues(
                                  alpha: 0.84,
                                ),
                              ),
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
        ],
      ],
    );
  }
}

/// Auto-sizing TabBarView that lays out tab children side by side, allowing
/// smooth horizontal swiping while automatically adapting its height to the
/// active tab page's content so that parent vertical scrolling remains seamless.
class _ExpandableTabBarView extends StatefulWidget {
  const _ExpandableTabBarView({
    super.key,
    required this.controller,
    required this.children,
  });

  final TabController controller;
  final List<Widget> children;

  @override
  State<_ExpandableTabBarView> createState() => _ExpandableTabBarViewState();
}

class _ExpandableTabBarViewState extends State<_ExpandableTabBarView> {
  late List<double> _heights;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.controller.index;
    _heights = List<double>.filled(widget.children.length, 0.0);
    widget.controller.addListener(_handleTabChange);
    widget.controller.animation?.addListener(_handleAnimation);
  }

  void _handleTabChange() {
    if (_currentIndex != widget.controller.index) {
      setState(() {
        _currentIndex = widget.controller.index;
      });
    }
  }

  void _handleAnimation() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant _ExpandableTabBarView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleTabChange);
      oldWidget.controller.animation?.removeListener(_handleAnimation);
      widget.controller.addListener(_handleTabChange);
      widget.controller.animation?.addListener(_handleAnimation);
      _currentIndex = widget.controller.index;
    }
    if (oldWidget.children.length != widget.children.length) {
      _heights = List<double>.filled(widget.children.length, 0.0);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleTabChange);
    widget.controller.animation?.removeListener(_handleAnimation);
    super.dispose();
  }

  double get _currentHeight {
    final anim = widget.controller.animation;
    if (anim != null && _heights.length == widget.children.length) {
      final value = anim.value;
      final lower = value.floor().clamp(0, widget.children.length - 1);
      final upper = value.ceil().clamp(0, widget.children.length - 1);
      final t = value - lower;
      final h1 = _heights[lower];
      final h2 = _heights[upper];
      if (h1 > 0 && h2 > 0) {
        return h1 + (h2 - h1) * t;
      }
      if (h1 > 0) return h1;
      if (h2 > 0) return h2;
    }
    final h = _heights[_currentIndex];
    return h > 0 ? h : 380.0;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _currentHeight,
      child: TabBarView(
        controller: widget.controller,
        children: [
          for (int i = 0; i < widget.children.length; i++)
            OverflowBox(
              minHeight: 0,
              maxHeight: double.infinity,
              alignment: Alignment.topCenter,
              child: _MeasureSize(
                onSizeChange: (size) {
                  if (mounted && (_heights[i] - size.height).abs() > 1) {
                    setState(() {
                      _heights[i] = size.height;
                    });
                  }
                },
                child: widget.children[i],
              ),
            ),
        ],
      ),
    );
  }
}

class _MeasureSize extends SingleChildRenderObjectWidget {
  const _MeasureSize({required this.onSizeChange, required super.child});

  final ValueChanged<Size> onSizeChange;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeasureSize(onSizeChange);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderMeasureSize renderObject,
  ) {
    renderObject.onSizeChange = onSizeChange;
  }
}

class _RenderMeasureSize extends RenderProxyBox {
  _RenderMeasureSize(this.onSizeChange);
  ValueChanged<Size> onSizeChange;
  Size? _oldSize;

  @override
  void performLayout() {
    super.performLayout();
    final newSize = child?.size ?? Size.zero;
    if (_oldSize != newSize) {
      _oldSize = newSize;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        onSizeChange(newSize);
      });
    }
  }
}
