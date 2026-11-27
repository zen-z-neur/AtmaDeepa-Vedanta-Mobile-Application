import 'dart:math' as math;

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
    with TickerProviderStateMixin {
  late final AnimationController _orbitController;
  late final AnimationController _snapController;

  double _wheelAngle = math.pi / 2;
  double _snapStartAngle = math.pi / 2;
  double _snapTargetAngle = math.pi / 2;

  int? _selectedIndex = 0;
  late final TabController _guidanceTabController;
  final Set<String> _completedSteps = <String>{};

  bool get _isTestEnv =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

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

    final count = kInnerStates.length;
    final step = (2 * math.pi) / count;
    _wheelAngle = (math.pi / 2 - initIdx * step) % (2 * math.pi);
    _snapStartAngle = _wheelAngle;
    _snapTargetAngle = _wheelAngle;

    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 48),
    )..addListener(_onOrbitTick);

    _snapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    )..addListener(_onSnapTick);

    _guidanceTabController = TabController(length: 2, vsync: this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!_isTestEnv && !MediaQuery.disableAnimationsOf(context)) {
        _orbitController.repeat();
      }
    });
  }

  void _onOrbitTick() {
    if (_snapController.isAnimating || !mounted) return;
    setState(() {
      _wheelAngle = (_wheelAngle + 0.0022) % (2 * math.pi);
    });
  }

  void _onSnapTick() {
    if (!mounted) return;
    final t = Curves.easeOutCubic.transform(_snapController.value);
    setState(() {
      _wheelAngle = _snapStartAngle + (_snapTargetAngle - _snapStartAngle) * t;
    });
  }

  @override
  void dispose() {
    _orbitController.dispose();
    _snapController.dispose();
    _guidanceTabController.dispose();
    super.dispose();
  }

  void _selectStateIndex(int index) {
    final count = kInnerStates.length;
    final step = (2 * math.pi) / count;
    final desiredMod = (math.pi / 2 - index * step) % (2 * math.pi);
    final currentMod = _wheelAngle % (2 * math.pi);

    double delta = desiredMod - currentMod;
    if (delta > math.pi) delta -= 2 * math.pi;
    if (delta < -math.pi) delta += 2 * math.pi;

    setState(() {
      _selectedIndex = index;
      _snapStartAngle = _wheelAngle;
      _snapTargetAngle = _wheelAngle + delta;
    });

    if (_isTestEnv || MediaQuery.disableAnimationsOf(context)) {
      setState(() {
        _wheelAngle = _snapTargetAngle;
      });
    } else {
      _snapController.forward(from: 0).then((_) {
        if (mounted &&
            !_isTestEnv &&
            !MediaQuery.disableAnimationsOf(context)) {
          _orbitController.repeat();
        }
      });
    }
  }

  int _frontMostIndex() {
    final count = kInnerStates.length;
    final step = (2 * math.pi) / count;
    int bestIdx = 0;
    double bestSin = -2.0;
    for (int i = 0; i < count; i++) {
      final theta = _wheelAngle + i * step;
      final s = math.sin(theta);
      if (s > bestSin) {
        bestSin = s;
        bestIdx = i;
      }
    }
    return bestIdx;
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
        final focusedIndex = _selectedIndex ?? _frontMostIndex();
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
                  // 1. Top Dynamic Rotating Wheel (Concentric layout, always orbiting)
                  _buildRotatingWheel(
                    context: context,
                    focusedIndex: focusedIndex,
                    focusedState: focusedState,
                    gender: gender,
                    lang: lang,
                    isDark: isDark,
                    accent: accent,
                  ),

                  const SizedBox(height: 18),

                  // 2. Sanctuary Guidance Container
                  Container(
                    key: ValueKey('sanctuary_card_${focusedState.id}_$gender'),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1E1814)
                          : const Color(0xFFFFFBF5),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: accent.withValues(alpha: isDark ? 0.35 : 0.22),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: isDark ? 0.16 : 0.08),
                          blurRadius: 28,
                          offset: const Offset(0, 10),
                        ),
                      ],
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
                                          ? const Color(0xFF1E1814)
                                          : const Color(0xFFFFFBF5),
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
                                      color:
                                          (isDark ? Colors.white : Colors.black)
                                              .withValues(
                                                alpha: isDark ? 0.05 : 0.035,
                                              ),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: accent.withValues(
                                          alpha: isDark ? 0.35 : 0.22,
                                        ),
                                        width: 1.0,
                                      ),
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

  /// Builds the dynamic rotating Bhava-Chakra wheel concentric to the rings.
  Widget _buildRotatingWheel({
    required BuildContext context,
    required int focusedIndex,
    required InnerStateItem focusedState,
    required String gender,
    required AppLanguage lang,
    required bool isDark,
    required Color accent,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final wheelSize = maxW.clamp(300.0, 360.0);
        final center = Offset(wheelSize / 2, wheelSize / 2);
        final orbitRadius = wheelSize * 0.355;
        final innerRadius = wheelSize * 0.19;
        final hubRadius = wheelSize * 0.17;
        final count = kInnerStates.length;
        final stepAngle = (2 * math.pi) / count;
        final focusedAngle = _wheelAngle + focusedIndex * stepAngle;

        return Center(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: (_) => _snapController.stop(),
            onPanUpdate: (details) {
              final dx = details.localPosition.dx - center.dx;
              final dy = details.localPosition.dy - center.dy;
              final dist = math.sqrt(dx * dx + dy * dy);
              if (dist < 24) return;
              final deltaAngle =
                  (details.delta.dx * (-dy) + details.delta.dy * dx) /
                  (dist * dist * 1.15);
              setState(() {
                _wheelAngle = (_wheelAngle + deltaAngle) % (2 * math.pi);
                _selectedIndex = _frontMostIndex();
              });
            },
            onPanEnd: (_) {
              if (!_isTestEnv && !MediaQuery.disableAnimationsOf(context)) {
                _orbitController.repeat();
              }
            },
            child: SizedBox(
              width: wheelSize,
              height: wheelSize,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  // Ambient radial glow behind wheel
                  Container(
                    width: wheelSize * 0.88,
                    height: wheelSize * 0.88,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          accent.withValues(alpha: isDark ? 0.18 : 0.13),
                          AtmaColors.gold.withValues(
                            alpha: isDark ? 0.06 : 0.05,
                          ),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.58, 1.0],
                      ),
                    ),
                  ),

                  // Sacred Mandala & Concentric Orbital Rings Painter
                  CustomPaint(
                    size: Size(wheelSize, wheelSize),
                    painter: BhavaChakraPainter(
                      wheelAngle: _wheelAngle,
                      nodeCount: count,
                      accentColor: accent,
                      isDark: isDark,
                      orbitRadius: orbitRadius,
                      innerRadius: innerRadius,
                      focusedAngle: focusedAngle,
                    ),
                  ),

                  // Center Focal Hub
                  Container(
                    width: hubRadius * 2,
                    height: hubRadius * 2,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: isDark ? 0.38 : 0.25),
                          blurRadius: 24,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipOval(
                          child: CloudAssetManager.instance.buildImage(
                            assetPath: focusedState.assetForGender(gender),
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              color: accent.withValues(alpha: 0.2),
                              child: Icon(
                                focusedState.icon,
                                color: accent,
                                size: 36,
                              ),
                            ),
                          ),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.15),
                                Colors.black.withValues(alpha: 0.72),
                              ],
                              stops: const [0.0, 0.52, 1.0],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 8,
                          right: 8,
                          bottom: 12,
                          child: Text(
                            focusedState.titleFor(lang),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFFFE5A3),
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Orbiting 9 Nodes — Concentric to orbital ring
                  for (int i = 0; i < count; i++)
                    _buildOrbitingNode(
                      context: context,
                      index: i,
                      state: kInnerStates[i],
                      center: center,
                      orbitRadius: orbitRadius,
                      stepAngle: stepAngle,
                      isFocused: i == focusedIndex,
                      gender: gender,
                      lang: lang,
                      isDark: isDark,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildOrbitingNode({
    required BuildContext context,
    required int index,
    required InnerStateItem state,
    required Offset center,
    required double orbitRadius,
    required double stepAngle,
    required bool isFocused,
    required String gender,
    required AppLanguage lang,
    required bool isDark,
  }) {
    final theta = _wheelAngle + index * stepAngle;
    final x = center.dx + orbitRadius * math.cos(theta);
    final y = center.dy + orbitRadius * math.sin(theta);
    final depthFactor = (math.sin(theta) + 1.0) / 2.0;
    final nodeSize = 46.0 + depthFactor * 16.0;
    final accent = state.accentFor(isDark);
    const boxWidth = 96.0;

    return Positioned(
      left: x - boxWidth / 2,
      top: y - nodeSize / 2,
      width: boxWidth,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _selectStateIndex(index),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: isFocused ? 1.15 : 1.0,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutBack,
              child: Container(
                width: nodeSize,
                height: nodeSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isFocused
                        ? accent
                        : accent.withValues(alpha: 0.35 + depthFactor * 0.40),
                    width: isFocused ? 2.8 : 1.6,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isFocused
                          ? accent.withValues(alpha: 0.50)
                          : Colors.black.withValues(
                              alpha: isDark ? 0.35 : 0.12,
                            ),
                      blurRadius: isFocused ? 14 : 6,
                      spreadRadius: isFocused ? 2 : 0,
                    ),
                  ],
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ClipOval(
                      child: CloudAssetManager.instance.buildImage(
                        assetPath: state.assetForGender(gender),
                        fit: BoxFit.cover,
                        width: nodeSize,
                        height: nodeSize,
                      ),
                    ),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        padding: const EdgeInsets.all(3.5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: accent,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.3),
                              blurRadius: 3,
                            ),
                          ],
                        ),
                        child: Icon(
                          state.icon,
                          size: (10 + depthFactor * 3.5).clamp(10.0, 13.5),
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 3),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1D1714).withValues(alpha: 0.90)
                    : Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isFocused
                      ? accent
                      : AtmaColors.muted(context).withValues(alpha: 0.2),
                  width: isFocused ? 1.2 : 0.6,
                ),
              ),
              child: Text(
                state.titleFor(lang),
                maxLines: 1,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isFocused ? FontWeight.w700 : FontWeight.w600,
                  color: isFocused
                      ? accent
                      : (isDark
                            ? Colors.white.withValues(alpha: 0.88)
                            : Colors.black.withValues(alpha: 0.88)),
                ),
              ),
            ),
          ],
        ),
      ),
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
                  style: TextStyle(
                    fontFamily: widget.app.sanskritFont,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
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
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: widget.app.sanskritFont,
                  fontSize: 16,
                  height: 1.70,
                  fontWeight: FontWeight.w600,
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
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: isDone
                              ? accent
                              : (isDark ? Colors.white10 : Colors.black12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isDone ? Icons.check_rounded : step.icon,
                          size: 17,
                          color: isDone ? Colors.white : accent,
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
