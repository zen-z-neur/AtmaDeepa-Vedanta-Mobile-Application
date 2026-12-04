import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/splash_sound.dart';
import '../ui_components.dart';

/// Editorial warm ink colors calibrated for the warm parchment / obsidian
/// startup surfaces (avoids harsh pure #000000 / #FFFFFF contrast).
Color _warmInk(bool isDark) =>
    isDark ? const Color(0xFFF4EDE6) : const Color(0xFF1C1613);

Color _warmMuted(bool isDark) =>
    isDark ? const Color(0xFFA89C93) : const Color(0xFF6B5E56);

const _luxuryEaseOut = Cubic(0.16, 1.0, 0.3, 1.0);

class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.app,
    this.revealAnimation,
    this.settingsReady,
    this.onRevealComplete,
    this.enableSound = true,
    this.onWordmarkSound,
  });

  final AppController? app;

  /// Optional external timeline for deterministic visual testing.
  final Animation<double>? revealAnimation;
  final Future<void>? settingsReady;
  final VoidCallback? onRevealComplete;

  /// Plays the bundled twinkle audio as the ĀtmaDīpa wordmark animates.
  final bool enableSound;

  /// Optional callback invoked when the wordmark animation sound triggers.
  final VoidCallback? onWordmarkSound;

  static const revealDuration = Duration(milliseconds: 2500);
  static const displayDuration = Duration(milliseconds: 3000);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance;
  final SplashSoundPlayer _splashSound = SplashSoundPlayer();
  bool _retrying = false;
  bool _soundTriggered = false;
  bool _hapticTriggered = false;

  Animation<double> get _timeline => widget.revealAnimation ?? _entrance;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: SplashScreen.revealDuration,
    );
    _entrance.addListener(_onTimelineTick);
    _entrance.addStatusListener((status) {
      if (status == AnimationStatus.completed && _entrance.value >= 1) {
        widget.onRevealComplete?.call();
      }
    });
    if (widget.enableSound && widget.revealAnimation == null) {
      unawaited(_splashSound.preload());
    }
    if (widget.revealAnimation != null) {
      widget.revealAnimation!.addListener(_onTimelineTick);
    } else if (widget.settingsReady == null) {
      _entrance.forward();
    } else {
      _revealAfterSettings();
    }
  }

  void _onTimelineTick() {
    if (!mounted) return;
    if (MediaQuery.disableAnimationsOf(context)) return;
    final v = _timeline.value;
    if (!_soundTriggered && v >= 0.42) {
      _soundTriggered = true;
      widget.onWordmarkSound?.call();
      if (widget.enableSound) {
        unawaited(_splashSound.playOnce());
      }
    }
    if (!_hapticTriggered && v >= 0.82) {
      _hapticTriggered = true;
      HapticFeedback.selectionClick();
    }
  }

  Future<void> _revealAfterSettings() async {
    // Hold the mark at the exact physical center while preferences load so the
    // Android 12 native launch handoff stays seamless.
    await _entrance.animateTo(
      .18,
      duration: SplashScreen.revealDuration * .18,
      curve: Curves.easeOutCubic,
    );
    await widget.settingsReady;
    if (mounted && !MediaQuery.disableAnimationsOf(context)) {
      _entrance.forward();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _splashSound.disposeNow();
      if (widget.revealAnimation == null) {
        _entrance.stop();
        _entrance.value = 1;
      }
    }
  }

  @override
  void dispose() {
    _entrance.removeListener(_onTimelineTick);
    widget.revealAnimation?.removeListener(_onTimelineTick);
    _splashSound.fadeOutAndDispose();
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasBg = isDark ? AtmaColors.canvasDark : AtmaColors.canvasLight;
    final primaryInk = _warmInk(isDark);
    final mutedInk = _warmMuted(isDark);
    final accent = AtmaColors.accent(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: canvasBg,
            systemNavigationBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
          ),
      child: Scaffold(
        backgroundColor: canvasBg,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 700;
            // Shared visible artwork size. Android's native splash uses the
            // same 160dp mark inside its required transparent icon canvas.
            const logoSize = 160.0;

            return Stack(
              fit: StackFit.expand,
              children: [
                // Main centered mark + sculpted Cinzel English wordmark
                AnimatedBuilder(
                  animation: _timeline,
                  builder: (context, _) {
                    final progress = reduceMotion ? 1.0 : _timeline.value;
                    final logoMove = const Interval(
                      .18,
                      .50,
                      curve: Curves.easeInOutCubic,
                    ).transform(progress);
                    final auraGrowth = const Interval(
                      .02,
                      .26,
                      curve: Curves.easeOutCubic,
                    ).transform(progress);
                    final rippleProgress = const Interval(
                      .12,
                      .56,
                      curve: _luxuryEaseOut,
                    ).transform(progress);
                    final logoBreathWave = reduceMotion
                        ? 0.0
                        : math.sin(
                            const Interval(
                                  .18,
                                  .54,
                                  curve: Curves.easeInOutSine,
                                ).transform(progress) *
                                math.pi,
                          );
                    final logoScale = 1.0 + (0.04 * logoBreathWave);
                    // Text appears and animates AFTER the logo glides upward.
                    final wordmarkProgress = const Interval(
                      .42,
                      .84,
                      curve: Curves.linear,
                    ).transform(progress);
                    final sheenProgress = const Interval(
                      .64,
                      .96,
                      curve: Curves.easeInOutSine,
                    ).transform(progress);
                    final threadProgress = const Interval(
                      .60,
                      .92,
                      curve: _luxuryEaseOut,
                    ).transform(progress);
                    final mantraProgress = const Interval(
                      .74,
                      .98,
                      curve: Curves.easeOutCubic,
                    ).transform(progress);

                    final mottoText = Text(
                      'असतो मा सद्गमय',
                      key: const ValueKey('splash-sanskrit-motto'),
                      textAlign: TextAlign.center,
                      style: AtmaType.scripture(
                        size: compact ? 13.5 : 14.5,
                        height: 1.5,
                        color: mutedInk.withValues(alpha: 0.78),
                        weight: FontWeight.w500,
                      ),
                    );

                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        CustomMultiChildLayout(
                          delegate: _SplashLayout(
                            movement: logoMove,
                            safePadding: MediaQuery.paddingOf(context),
                            gap: compact ? 22 : 28,
                          ),
                          children: [
                            LayoutId(
                              id: _SplashPart.aura,
                              child: _SubtleLampAura(
                                growth: auraGrowth,
                                ripple: rippleProgress,
                                isDark: isDark,
                                accentColor: accent,
                              ),
                            ),
                            LayoutId(
                              id: _SplashPart.logo,
                              child: RepaintBoundary(
                                child: Transform.scale(
                                  scale: logoScale,
                                  child: SizedBox.square(
                                    key: const ValueKey('splash-logo'),
                                    dimension: logoSize,
                                    child: ClipOval(
                                      clipBehavior: Clip.antiAlias,
                                      child: BrandLogoArtwork(
                                        imageKey: const ValueKey(
                                          'splash-shared-artwork',
                                        ),
                                        size: logoSize,
                                        semanticLabel: context.tr(
                                          'ĀtmaDīpa Aum and diya logo',
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            LayoutId(
                              id: _SplashPart.wordmark,
                              child: RepaintBoundary(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _AtmaDipaWordmarkReveal(
                                      progress: wordmarkProgress,
                                      sheenProgress: sheenProgress,
                                      reduceMotion: reduceMotion,
                                      compact: compact,
                                      isDark: isDark,
                                      inkColor: primaryInk,
                                      accentColor: accent,
                                    ),
                                    const SizedBox(height: 12),
                                    _SacredLightThread(
                                      progress: threadProgress,
                                      accentColor: accent,
                                      isDark: isDark,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        // Quiet Sanskrit invocation resting at the bottom edge
                        if (widget.app?.firstLaunchOfflineBlocked != true)
                          Positioned(
                            left: 24,
                            right: 24,
                            bottom:
                                MediaQuery.paddingOf(context).bottom +
                                (compact ? 22 : 34),
                            child: IgnorePointer(
                              child: Opacity(
                                opacity: mantraProgress,
                                child: Transform.translate(
                                  offset: Offset(
                                    0,
                                    reduceMotion
                                        ? 0
                                        : 10 * (1 - mantraProgress),
                                  ),
                                  child: mottoText,
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),

                // First-launch offline gate (clean hairline card)
                if (widget.app?.firstLaunchOfflineBlocked == true)
                  Positioned(
                    left: 24,
                    right: 24,
                    bottom: 24,
                    child: SafeArea(
                      top: false,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AtmaColors.surfaceDark
                                  : AtmaColors.surfaceLight,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: AtmaColors.line(context),
                                width: 1,
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.wifi_off_rounded,
                                  color: accent,
                                  size: 24,
                                ),
                                const SizedBox(height: 10),
                                AtmaText(
                                  switch (context.appLanguage) {
                                    AppLanguage.english =>
                                      'Internet Required for First Setup',
                                    AppLanguage.hindi =>
                                      'प्रथम सेटअप के लिए इंटरनेट आवश्यक है',
                                    AppLanguage.nepali =>
                                      'पहिलो सेटअपका लागि इन्टरनेट आवश्यक छ',
                                  },
                                  translate: false,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: primaryInk,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                AtmaText(
                                  switch (context.appLanguage) {
                                    AppLanguage.english => 'Please connect to the internet to complete your first-time setup. After initial setup, scripture reading and guest mode work offline.',
                                    AppLanguage.hindi => 'प्रथम सेटअप पूरा करने के लिए इंटरनेट से जुड़ें। इसके बाद शास्त्र पठन और अतिथि मोड ऑफ़लाइन भी काम करेंगे।',
                                    AppLanguage.nepali => 'पहिलो सेटअप पूरा गर्न इन्टरनेटमा जोडिनुहोस्। त्यसपछि शास्त्र पठन र अतिथि मोड अफलाइनमा पनि चल्नेछन्।',
                                  },
                                  translate: false,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.5,
                                    color: mutedInk,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                SizedBox(
                                  width: double.infinity,
                                  height: 48,
                                  child: AtmaFilledButton.icon(
                                    onPressed: _retrying
                                        ? null
                                        : () async {
                                            setState(() => _retrying = true);
                                            await widget.app!
                                                .retryFirstLaunchConnection();
                                            if (mounted) {
                                              setState(() => _retrying = false);
                                            }
                                          },
                                    icon: _retrying
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.refresh_rounded,
                                            size: 18,
                                          ),
                                    label: AtmaText(switch (context
                                        .appLanguage) {
                                      AppLanguage.english => 'Retry Connection',
                                      AppLanguage.hindi => 'पुनः प्रयास करें',
                                      AppLanguage.nepali =>
                                        'पुनः प्रयास गर्नुहोस्',
                                    }, translate: false),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Sculpted, bold Cinzel serif wordmark reveal for ĀtmaDīpa (English-only).
///
/// Orchestrates four synchronized, restrained motions matching a sacred lamp:
/// 1. Center-outward sacred symmetry stagger (unfolding from the middle out).
/// 2. Soft focus-to-clarity blur dissolve (`ImageFilter.blur`: 6.5 → 0),
///    paired with a masked baseline rise and gentle micro-scale settle.
/// 3. Smooth monumental tracking contraction (`7.4 → 2.4`).
/// 4. A single diagonal warm gold light sweep gliding across the bold strokes.
class _AtmaDipaWordmarkReveal extends StatelessWidget {
  const _AtmaDipaWordmarkReveal({
    required this.progress,
    required this.sheenProgress,
    required this.reduceMotion,
    required this.compact,
    required this.isDark,
    required this.inkColor,
    required this.accentColor,
  });

  final double progress;
  final double sheenProgress;
  final bool reduceMotion;
  final bool compact;
  final bool isDark;
  final Color inkColor;
  final Color accentColor;

  static const _glyphs = <String>['Ā', 't', 'm', 'a', 'D', 'ī', 'p', 'a'];

  @override
  Widget build(BuildContext context) {
    final fontSize = compact ? 27.0 : 33.0;
    final baseStyle = TextStyle(
      fontFamily: 'Cinzel',
      fontFamilyFallback: const ['Martel', 'Mulish', 'NotoSans'],
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      fontVariations: const [FontVariation('wght', 700)],
      height: 1.25,
      color: inkColor,
    );

    if (reduceMotion) {
      return Semantics(
        label: 'ĀtmaDīpa',
        child: Text(
          'ĀtmaDīpa',
          key: const ValueKey('splash-wordmark'),
          textAlign: TextAlign.center,
          style: baseStyle.copyWith(letterSpacing: 2.4),
        ),
      );
    }

    final easedOverall = _luxuryEaseOut.transform(progress.clamp(0.0, 1.0));
    // Monumental tracking breathes inward from 9.0 → 2.4 as glyphs crystallize.
    final spacing = 9.0 - (6.6 * easedOverall);
    final luminousGold = isDark
        ? const Color(0xFFF6CB8B)
        : Color.lerp(accentColor, const Color(0xFFD9863B), 0.45)!;

    return Semantics(
      label: 'ĀtmaDīpa',
      excludeSemantics: true,
      child: KeyedSubtree(
        key: const ValueKey('splash-wordmark'),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < _glyphs.length; i++)
                _SculptedGlyph(
                  glyph: _glyphs[i],
                  style: _glyphStyleForLightWave(
                    baseStyle: baseStyle,
                    inkColor: inkColor,
                    luminousGold: luminousGold,
                    index: i,
                    total: _glyphs.length,
                    sheenProgress: sheenProgress,
                    isDark: isDark,
                  ),
                  progress: _centerOutwardProgress(progress, i, _glyphs.length),
                  rightGap: i < _glyphs.length - 1 ? spacing : 0,
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Traveling warm-gold light wave across each carved Cinzel glyph.
  /// Avoids nested `ShaderMask` + `ImageFiltered` layers (which can drop glyphs
  /// on some Android Impeller GPUs) while giving a richer flame-lit sheen.
  static TextStyle _glyphStyleForLightWave({
    required TextStyle baseStyle,
    required Color inkColor,
    required Color luminousGold,
    required int index,
    required int total,
    required double sheenProgress,
    required bool isDark,
  }) {
    if (sheenProgress <= 0 || sheenProgress >= 1) {
      return baseStyle;
    }
    final glyphPos = total <= 1 ? 0.5 : index / (total - 1);
    final waveCenter = -0.25 + (sheenProgress * 1.50);
    final dist = (glyphPos - waveCenter).abs();
    final intensity = (1.0 - (dist / 0.28)).clamp(0.0, 1.0);
    final smoothWave = Curves.easeInOutSine.transform(intensity);
    if (smoothWave <= 0.01) {
      return baseStyle;
    }
    final tintedColor = Color.lerp(
      inkColor,
      luminousGold,
      smoothWave * (isDark ? 0.85 : 0.72),
    )!;
    return baseStyle.copyWith(
      color: tintedColor,
      shadows: [
        Shadow(
          color: luminousGold.withValues(
            alpha: smoothWave * (isDark ? 0.36 : 0.22),
          ),
          blurRadius: 10 * smoothWave,
        ),
      ],
    );
  }

  /// Center-outward sacred symmetry stagger: the inner pair (`a`, `D`)
  /// emerges first, followed symmetrically outward to the outer edges.
  static double _centerOutwardProgress(double t, int index, int total) {
    final center = (total - 1) / 2.0;
    final distance = (index - center).abs() / center; // 0.14 .. 1.0
    final start = distance * 0.34;
    const span = 0.66;
    final normalized = ((t - start) / span).clamp(0.0, 1.0);
    return _luxuryEaseOut.transform(normalized);
  }
}

class _SculptedGlyph extends StatelessWidget {
  const _SculptedGlyph({
    required this.glyph,
    required this.style,
    required this.progress,
    required this.rightGap,
  });

  final String glyph;
  final TextStyle style;
  final double progress;
  final double rightGap;

  @override
  Widget build(BuildContext context) {
    final p = progress.clamp(0.0, 1.0);
    final opacity = Curves.easeOut.transform(p);
    final scale = 0.88 + (0.12 * p);

    return Padding(
      padding: EdgeInsets.only(right: rightGap),
      child: ClipRect(
        child: Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: Offset(0, 26 * (1 - p)),
            child: Transform.scale(
              scale: scale,
              alignment: Alignment.bottomCenter,
              child: Text(glyph, style: style),
            ),
          ),
        ),
      ),
    );
  }
}

/// Center-blooming ultra-fine 1px horizon line beneath the wordmark.
class _SacredLightThread extends StatelessWidget {
  const _SacredLightThread({
    required this.progress,
    required this.accentColor,
    required this.isDark,
  });

  final double progress;
  final Color accentColor;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final p = progress.clamp(0.0, 1.0);
    final threadColor = isDark
        ? Color.lerp(accentColor, const Color(0xFFF3C88B), 0.45)!
        : accentColor;

    return Opacity(
      opacity: p * (isDark ? 0.65 : 0.55),
      child: Transform.scale(
        scaleX: p,
        alignment: Alignment.center,
        child: Container(
          width: 72,
          height: 1,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.transparent, threadColor, Colors.transparent],
            ),
          ),
        ),
      ),
    );
  }
}

enum _SplashPart { aura, logo, wordmark }

class _SplashLayout extends MultiChildLayoutDelegate {
  _SplashLayout({
    required this.movement,
    required this.safePadding,
    required this.gap,
  });

  final double movement;
  final EdgeInsets safePadding;
  final double gap;

  @override
  void performLayout(Size size) {
    final aura = layoutChild(
      _SplashPart.aura,
      BoxConstraints.loose(const Size(300, 300)),
    );
    final mark = layoutChild(_SplashPart.logo, BoxConstraints.loose(size));
    final wordmark = layoutChild(
      _SplashPart.wordmark,
      BoxConstraints(
        maxWidth: math.min(420, math.max(0, size.width - 48)),
        maxHeight: 120,
      ),
    );

    // Measure the final optical composition, while always pinning frame 0 at
    // the exact physical screen center so Android's native splash hands off
    // with zero spatial jump. Use an upper-third optical anchor (~115dp lift)
    // so the upward glide is unmistakable before ĀtmaDīpa animates in.
    final compositionHeight = mark.height + gap + wordmark.height;
    final startTop = (size.height - mark.height) / 2;
    final safeTop = safePadding.top + 28;
    final liftedTop = math.max(
      safeTop,
      math.min((size.height - compositionHeight) / 2 - 76, startTop - 104),
    );
    final targetTop = math.min(startTop, liftedTop);
    final logoTop = startTop + (targetTop - startTop) * movement;
    final logoCenter = Offset(size.width / 2, logoTop + mark.height / 2);

    positionChild(
      _SplashPart.aura,
      logoCenter - Offset(aura.width / 2, aura.height / 2),
    );
    positionChild(
      _SplashPart.logo,
      Offset((size.width - mark.width) / 2, logoTop),
    );
    positionChild(
      _SplashPart.wordmark,
      Offset((size.width - wordmark.width) / 2, targetTop + mark.height + gap),
    );
  }

  @override
  bool shouldRelayout(_SplashLayout oldDelegate) =>
      movement != oldDelegate.movement ||
      safePadding != oldDelegate.safePadding ||
      gap != oldDelegate.gap;
}

/// Restrained radial warmth + a single expanding golden hairline ripple when
/// the lamp awakens.
class _SubtleLampAura extends StatelessWidget {
  const _SubtleLampAura({
    required this.growth,
    required this.ripple,
    required this.isDark,
    required this.accentColor,
  });

  final double growth;
  final double ripple;
  final bool isDark;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final ringOpacity = ripple <= 0 || ripple >= 1
        ? 0.0
        : (1.0 - ripple) * (isDark ? 0.36 : 0.28);
    final ringDiameter = 160.0 + (56.0 * ripple);
    final ringColor = isDark
        ? Color.lerp(accentColor, const Color(0xFFF6CB8B), 0.45)!
        : accentColor;

    return SizedBox.square(
      key: const ValueKey('splash-lamp-aura'),
      dimension: 280,
      child: Stack(
        alignment: Alignment.center,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                radius: 0.5,
                colors: [
                  const Color(0xFFE88D5A)
                      .withValues(alpha: growth * (isDark ? 0.12 : 0.14)),
                  Colors.transparent,
                ],
                stops: const [0.0, 1.0],
              ),
            ),
            child: const SizedBox.expand(),
          ),
          if (ringOpacity > 0.005)
            Container(
              width: ringDiameter,
              height: ringDiameter,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: ringColor.withValues(alpha: ringOpacity),
                  width: 1.1,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class LanguageSelectionScreen extends StatefulWidget {
  const LanguageSelectionScreen({super.key, required this.app});
  final AppController app;

  @override
  State<LanguageSelectionScreen> createState() =>
      _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState extends State<LanguageSelectionScreen> {
  late AppLanguage _selected = widget.app.uiLanguage;

  static const _options = [
    (
      AppLanguage.english,
      'English',
      'Original Sanskrit & commentary in clear English.',
    ),
    (
      AppLanguage.hindi,
      'हिन्दी',
      'मूल संस्कृत श्लोक, पदच्छेद एवं सरल हिन्दी व्याख्या।',
    ),
    (
      AppLanguage.nepali,
      'नेपाली',
      'मूल संस्कृत श्लोक, पदच्छेद तथा सरल नेपाली भावार्थ।',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasBg = isDark ? AtmaColors.canvasDark : AtmaColors.canvasLight;
    final primaryInk = _warmInk(isDark);
    final mutedInk = _warmMuted(isDark);
    final accent = AtmaColors.accent(context);

    return AtmaLocaleScope(
      language: _selected,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: canvasBg,
              systemNavigationBarIconBrightness: isDark
                  ? Brightness.light
                  : Brightness.dark,
            ),
        child: Scaffold(
          backgroundColor: canvasBg,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxHeight < 680;
                return Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: compact ? 20 : 32,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: math.max(
                              0,
                              constraints.maxHeight - (compact ? 116 : 148),
                            ),
                          ),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 440),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  // Quiet top emblem
                                  Image.asset(
                                    'assets/branding/logo_mark_transparent.webp',
                                    width: compact ? 36 : 42,
                                    height: compact ? 36 : 42,
                                    fit: BoxFit.contain,
                                  ),
                                  SizedBox(height: compact ? 20 : 28),

                                  // Screen Title
                                  Text(
                                    context.tr('Choose Language'),
                                    style: AtmaType.forText(
                                      context.tr('Choose Language'),
                                      TextStyle(
                                        fontSize: compact ? 24 : 28,
                                        height: 1.2,
                                        letterSpacing: -0.4,
                                        color: primaryInk,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),

                                  // Concise subtitle
                                  Text(
                                    context.tr(
                                      'Select your preferred language for study and reflection. You can change this anytime in Settings.',
                                    ),
                                    style: TextStyle(
                                      fontSize: compact ? 13 : 14,
                                      height: 1.55,
                                      color: mutedInk,
                                    ),
                                  ),
                                  SizedBox(height: compact ? 20 : 28),

                                  // Clean hairline language rows
                                  for (var i = 0; i < _options.length; i++) ...[
                                    _buildLanguageRow(
                                      language: _options[i].$1,
                                      nativeTitle: _options[i].$2,
                                      description: _options[i].$3,
                                      isSelected: _selected == _options[i].$1,
                                      isDark: isDark,
                                      compact: compact,
                                      primaryInk: primaryInk,
                                      mutedInk: mutedInk,
                                      accentColor: accent,
                                    ),
                                    if (i < _options.length - 1)
                                      SizedBox(height: compact ? 8 : 10),
                                  ],

                                  SizedBox(height: compact ? 20 : 28),

                                  // Minimal appearance label + segmented pill
                                  Text(
                                    context.tr('Color Theme'),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.4,
                                      color: mutedInk,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  _buildThemeSegmentedControl(
                                    context: context,
                                    isDark: isDark,
                                    compact: compact,
                                    accentColor: accent,
                                    primaryInk: primaryInk,
                                    mutedInk: mutedInk,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Thumb-zone primary action
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        28,
                        8,
                        28,
                        compact ? 16 : 24,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: AtmaFilledButton.icon(
                            onPressed: () {
                              widget.app.completeLanguageSelection(_selected);
                            },
                            iconAlignment: IconAlignment.end,
                            icon: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                            ),
                            label: Text(
                              context.tr('Continue'),
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLanguageRow({
    required AppLanguage language,
    required String nativeTitle,
    required String description,
    required bool isSelected,
    required bool isDark,
    required bool compact,
    required Color primaryInk,
    required Color mutedInk,
    required Color accentColor,
  }) {
    final borderColor = isSelected
        ? accentColor.withValues(alpha: 0.65)
        : (isDark
              ? AtmaColors.outlineDark.withValues(alpha: 0.45)
              : AtmaColors.outlineLight.withValues(alpha: 0.85));
    final rowBg = isSelected
        ? (isDark
              ? accentColor.withValues(alpha: 0.10)
              : accentColor.withValues(alpha: 0.06))
        : (isDark
              ? AtmaColors.surfaceDark.withValues(alpha: 0.65)
              : AtmaColors.surfaceLight);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          setState(() => _selected = language);
          HapticFeedback.selectionClick();
        },
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.symmetric(
            horizontal: 16,
            vertical: compact ? 11 : 14,
          ),
          decoration: BoxDecoration(
            color: rowBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: borderColor,
              width: isSelected ? 1.3 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text(
                          nativeTitle,
                          style: TextStyle(
                            fontFamily: language == AppLanguage.english
                                ? AtmaType.uiFamily
                                : AtmaType.devanagariFamily,
                            fontSize: language == AppLanguage.english ? 16 : 17,
                            fontWeight: FontWeight.w600,
                            color: primaryInk,
                          ),
                        ),
                        if (language != AppLanguage.english) ...[
                          const SizedBox(width: 8),
                          Text(
                            '${language.name[0].toUpperCase()}${language.name.substring(1)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: mutedInk,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      description,
                      style: TextStyle(
                        fontFamily: language == AppLanguage.english
                            ? AtmaType.uiFamily
                            : AtmaType.devanagariFamily,
                        fontSize: language == AppLanguage.english ? 12.5 : 13,
                        height: 1.45,
                        color: mutedInk,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? accentColor : Colors.transparent,
                  border: Border.all(
                    color: isSelected
                        ? accentColor
                        : mutedInk.withValues(alpha: 0.4),
                    width: 1.5,
                  ),
                ),
                child: isSelected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 13,
                        color: Colors.white,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThemeSegmentedControl({
    required BuildContext context,
    required bool isDark,
    required bool compact,
    required Color accentColor,
    required Color primaryInk,
    required Color mutedInk,
  }) {
    final trackBg = isDark
        ? AtmaColors.surfaceDark.withValues(alpha: 0.75)
        : AtmaColors.accentTintLight.withValues(alpha: 0.55);
    final trackBorder = isDark
        ? AtmaColors.outlineDark.withValues(alpha: 0.45)
        : AtmaColors.outlineLight.withValues(alpha: 0.75);

    const items = [
      (ThemeMode.light, 'Light', Icons.light_mode_outlined),
      (ThemeMode.dark, 'Dark', Icons.dark_mode_outlined),
      (ThemeMode.system, 'System', Icons.brightness_auto_outlined),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: trackBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: trackBorder, width: 1),
      ),
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: _buildSegmentButton(
                label: context.tr(item.$2),
                icon: item.$3,
                isSelected: widget.app.themeMode == item.$1,
                isDark: isDark,
                compact: compact,
                accentColor: accentColor,
                primaryInk: primaryInk,
                mutedInk: mutedInk,
                onTap: () {
                  widget.app.setTheme(item.$1);
                  setState(() {});
                  HapticFeedback.selectionClick();
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSegmentButton({
    required String label,
    required IconData icon,
    required bool isSelected,
    required bool isDark,
    required bool compact,
    required Color accentColor,
    required Color primaryInk,
    required Color mutedInk,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: '$label theme',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(9),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            constraints: BoxConstraints(minHeight: compact ? 36 : 40),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            decoration: BoxDecoration(
              color: isSelected
                  ? (isDark ? AtmaColors.elevatedDark : Colors.white)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
              border: isSelected
                  ? Border.all(
                      color: isDark
                          ? AtmaColors.outlineDark.withValues(alpha: 0.6)
                          : AtmaColors.outlineLight.withValues(alpha: 0.7),
                      width: 0.8,
                    )
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 15,
                  color: isSelected ? accentColor : mutedInk,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: compact ? 12 : 12.5,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: isSelected ? primaryInk : mutedInk,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Minimal fallback welcome surface (retained for direct stage preview in
/// developer settings; normal first-launch flow transitions directly from
/// Onboarding into Auth / Ready).
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasBg = isDark ? AtmaColors.canvasDark : AtmaColors.canvasLight;
    final primaryInk = _warmInk(isDark);
    final mutedInk = _warmMuted(isDark);
    final accent = AtmaColors.accent(context);

    return Scaffold(
      backgroundColor: canvasBg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 28),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(0, constraints.maxHeight - 56),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const BrandLogo(size: 72),
                      const SizedBox(height: 24),
                      AtmaText(
                        'ĀtmaDīpa',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: context.appLanguage == AppLanguage.english
                              ? 'Cinzel'
                              : null,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          letterSpacing:
                              context.appLanguage == AppLanguage.english
                              ? 1.4
                              : 0.2,
                          color: primaryInk,
                        ),
                      ),
                      const SizedBox(height: 6),
                      AtmaText(
                        'Light Yourself',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 1.0,
                          color: mutedInk,
                        ),
                      ),
                      const SizedBox(height: 28),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 22,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AtmaColors.surfaceDark.withValues(alpha: 0.7)
                              : AtmaColors.surfaceLight,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AtmaColors.line(context),
                            width: 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            AtmaText(
                              'ॐ पूर्णमदः पूर्णमिदं पूर्णात्पूर्णमुदच्यते ।\nपूर्णस्य पूर्णमादाय पूर्णमेवावशिष्यते ॥',
                              textAlign: TextAlign.center,
                              translate: false,
                              style: AtmaType.scripture(
                                size: 17,
                                height: 1.85,
                                color: accent,
                              ),
                            ),
                            const SizedBox(height: 12),
                            AtmaText(
                              'That is whole; this is whole. From the whole, the whole proceeds. Taking the whole from the whole, the whole alone remains.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.6,
                                color: mutedInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: AtmaFilledButton.icon(
                          onPressed: () => app.completeWelcome(null),
                          iconAlignment: IconAlignment.end,
                          icon: const Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                          ),
                          label: const AtmaText('Start Journey'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
