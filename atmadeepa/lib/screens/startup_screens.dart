import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../ui_components.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.revealAnimation,
    this.settingsReady,
    this.onRevealComplete,
  });

  // An external timeline permits deterministic visual review of the handoff.
  // Normal launches always use the internal continuous animation.
  final Animation<double>? revealAnimation;
  final Future<void>? settingsReady;
  final VoidCallback? onRevealComplete;

  static const revealDuration = Duration(milliseconds: 2400);
  static const displayDuration = Duration(milliseconds: 3000);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entrance;
  late final AnimationController _ambient;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: SplashScreen.revealDuration,
    );
    _entrance.addStatusListener((status) {
      if (status == AnimationStatus.completed && _entrance.value >= 1) {
        widget.onRevealComplete?.call();
      }
    });
    if (widget.revealAnimation == null) {
      if (widget.settingsReady == null) {
        _entrance.forward();
      } else {
        _revealAfterSettings();
      }
    }
    _ambient = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6200),
    );
  }

  Future<void> _revealAfterSettings() async {
    // Keep the mark centered while its light grows and settings are fetched.
    await _entrance.animateTo(
      .22,
      duration: SplashScreen.revealDuration * .22,
      curve: Curves.easeInOutCubic,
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
      _ambient.stop();
      if (widget.revealAnimation == null) {
        _entrance.stop();
        _entrance.value = 1;
      }
    } else if (!_ambient.isAnimating) {
      _ambient.repeat();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    _ambient.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasBg = isDark ? AtmaColors.canvasDark : AtmaColors.canvasLight;
    final primaryInk = isDark
        ? AtmaColors.textPrimaryDark
        : AtmaColors.textPrimaryLight;
    final secondaryText = isDark
        ? AtmaColors.textSecondaryDark
        : AtmaColors.textSecondaryLight;
    final turmericCta = AtmaColors.accent(context);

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
            final compact = constraints.maxHeight < 720;
            // Shared visible artwork size. Android's native splash uses the
            // same 160dp mark inside its required transparent icon canvas.
            const logoSize = 160.0;
            final reduceMotion = MediaQuery.disableAnimationsOf(context);
            return Stack(
              fit: StackFit.expand,
              children: [
                AnimatedBuilder(
                  animation: widget.revealAnimation ?? _entrance,
                  builder: (context, child) => Opacity(
                    // The handoff frame has the same plain canvas as Android.
                    opacity: reduceMotion
                        ? 1
                        : const Interval(
                            0,
                            .30,
                            curve: Curves.easeInOutCubic,
                          ).transform(
                            (widget.revealAnimation ?? _entrance).value,
                          ),
                    child: child,
                  ),
                  child: RepaintBoundary(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: AtmaColors.backgroundGradient(context),
                          ),
                        ),
                        AtmaTwinkleField(
                          animation: _ambient,
                          reduceMotion: reduceMotion,
                        ),
                      ],
                    ),
                  ),
                ),
                AnimatedBuilder(
                  animation: widget.revealAnimation ?? _entrance,
                  builder: (context, child) {
                    final progress = reduceMotion
                        ? 1.0
                        : (widget.revealAnimation ?? _entrance).value;
                    final logoMove = const Interval(
                      .25,
                      .70,
                      curve: Curves.easeInOutCubic,
                    ).transform(progress);
                    return CustomMultiChildLayout(
                      delegate: _SplashLayout(
                        movement: logoMove,
                        safePadding: MediaQuery.paddingOf(context),
                        gap: compact ? 21 : 28,
                      ),
                      children: [
                        LayoutId(
                          id: _SplashPart.glow,
                          child: _MovingSplashGlow(
                            animation: _ambient,
                            reduceMotion: reduceMotion,
                            growth: const Interval(
                              0,
                              .22,
                              curve: Curves.easeInOutCubic,
                            ).transform(progress),
                          ),
                        ),
                        LayoutId(
                          id: _SplashPart.logo,
                          child: RepaintBoundary(
                            child: SizedBox.square(
                              key: const ValueKey('splash-logo'),
                              dimension: logoSize + 58,
                              child: _LuminousAtmaDipaMark(
                                ambientAnimation: _ambient,
                                logoSize: logoSize,
                                reduceMotion: reduceMotion,
                                glow: const Interval(
                                  0,
                                  .22,
                                  curve: Curves.easeInOutCubic,
                                ).transform(progress),
                              ),
                            ),
                          ),
                        ),
                        LayoutId(
                          id: _SplashPart.copy,
                          child: RepaintBoundary(
                            child: SingleChildScrollView(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _SplashReveal(
                                    progress: progress,
                                    begin: .56,
                                    end: .70,
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        context.appLanguage ==
                                                AppLanguage.english
                                            ? 'ĀtmaDīpa — Vedānta Darśana'
                                            : 'आत्मदीप - वेदान्त दर्शन',
                                        maxLines: 1,
                                        textAlign: TextAlign.center,
                                        style: AtmaType.forText(
                                          context.appLanguage ==
                                                  AppLanguage.english
                                              ? 'ĀtmaDīpa'
                                              : 'आत्मदीप',
                                          TextStyle(
                                            fontSize: compact ? 24 : 28,
                                            height: 1.4,
                                            color: primaryInk,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  _SplashReveal(
                                    progress: progress,
                                    begin: .62,
                                    end: .76,
                                    child: Text(
                                      switch (context.appLanguage) {
                                        AppLanguage.english =>
                                          'ĀtmaDīpa • The Light of the Self',
                                        AppLanguage.hindi =>
                                          'आत्मदीप • आत्मा का प्रकाश',
                                        AppLanguage.nepali =>
                                          'आत्मदीप • आत्माको प्रकाश',
                                      },
                                      textAlign: TextAlign.center,
                                      style: AtmaType.forText(
                                        context.appLanguage ==
                                                AppLanguage.english
                                            ? 'A'
                                            : 'आ',
                                        TextStyle(
                                          fontSize: compact ? 14 : 16,
                                          height: 1.4,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing:
                                              context.appLanguage ==
                                                  AppLanguage.english
                                              ? .8
                                              : 0,
                                          color: turmericCta,
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: compact ? 22 : 30),
                                  _SplashReveal(
                                    progress: progress,
                                    begin: .68,
                                    end: .80,
                                    rise: 8,
                                    child: Container(
                                      width: 46,
                                      height: 1,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            Colors.transparent,
                                            turmericCta,
                                            Colors.transparent,
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: compact ? 20 : 25),
                                  _SplashReveal(
                                    progress: progress,
                                    begin: .74,
                                    end: .88,
                                    child: Text(
                                      'ॐ असतो मा सद्गमय ।\nतमसो मा ज्योतिर्गमय ।\nमृत्योर्माऽमृतं गमय ॥',
                                      textAlign: TextAlign.center,
                                      style: AtmaType.scripture(
                                        size: compact ? 16 : 18,
                                        height: 1.72,
                                        color: primaryInk,
                                      ).copyWith(fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  _SplashReveal(
                                    progress: progress,
                                    begin: .80,
                                    end: .94,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                      ),
                                      child: Text(
                                        switch (context.appLanguage) {
                                          AppLanguage.hindi => 'असत्य से मुझे सत्य की ओर ले चलो,\nअन्धकार से मुझे प्रकाश की ओर ले चलो,\nमृत्यु से मुझे अमरता की ओर ले चलो।',
                                          AppLanguage.nepali => 'असत्यबाट मलाई सत्यतर्फ लैजानुहोस्,\nअन्धकारबाट मलाई प्रकाशतर्फ लैजानुहोस्,\nमृत्युबाट मलाई अमरतातर्फ लैजानुहोस्।',
                                          AppLanguage.english => 'Lead me from the unreal to the Real,\nfrom darkness to Light, from mortality to Immortality.',
                                        },
                                        textAlign: TextAlign.center,
                                        style: AtmaType.forText(
                                          context.appLanguage ==
                                                  AppLanguage.english
                                              ? 'A'
                                              : 'आ',
                                          TextStyle(
                                            fontSize: compact
                                                ? (context.appLanguage ==
                                                          AppLanguage.english
                                                      ? 12
                                                      : 13.5)
                                                : (context.appLanguage ==
                                                          AppLanguage.english
                                                      ? 13.5
                                                      : 15),
                                            height: 1.6,
                                            color: secondaryText.withValues(
                                              alpha: .85,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 17),
                                  _SplashReveal(
                                    progress: progress,
                                    begin: .94,
                                    end: 1,
                                    rise: 6,
                                    child: _AsyncPreparationIndicator(
                                      reduceMotion: reduceMotion,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AsyncPreparationIndicator extends StatelessWidget {
  const _AsyncPreparationIndicator({required this.reduceMotion});
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = switch (context.appLanguage) {
      AppLanguage.hindi => 'आपकी वेदान्त पुस्तकालय तैयार हो रही है',
      AppLanguage.nepali => 'तपाईंको वेदान्त पुस्तकालय तयार हुँदैछ',
      AppLanguage.english => 'Preparing your Vedanta library',
    };
    return Semantics(
      label: label,
      liveRegion: true,
      child: Wrap(
        key: const ValueKey('splash-loading-doughnut'),
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 11,
        runSpacing: 6,
        children: [
          SizedBox.square(
            dimension: 24,
            child: CircularProgressIndicator(
              value: reduceMotion ? .72 : null,
              strokeWidth: 2.4,
              strokeCap: StrokeCap.round,
              color: AtmaColors.papaya,
              backgroundColor: scheme.primary.withValues(alpha: .14),
            ),
          ),
          Text(
            label,
            style: AtmaType.forText(
              label,
              TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: .15,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _SplashPart { glow, logo, copy }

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
    final wash = layoutChild(
      _SplashPart.glow,
      BoxConstraints.loose(
        Size(math.max(size.width, 560), math.max(size.height, 560)),
      ),
    );
    final mark = layoutChild(_SplashPart.logo, BoxConstraints.loose(size));
    final safeHeight = size.height - safePadding.vertical - 36;
    final copy = layoutChild(
      _SplashPart.copy,
      BoxConstraints(
        maxWidth: math.min(560, math.max(0, size.width - 48)),
        maxHeight: math.max(0, safeHeight - mark.height - gap),
      ),
    );
    // Measure the final composition, but position the first frame independently
    // at the physical screen center. Text wrapping and system insets must never
    // shift the starting logo below the native launch logo.
    final compositionHeight = mark.height + gap + copy.height;
    final finalTop =
        safePadding.top +
        18 +
        math.max(0, (safeHeight - compositionHeight) / 2);
    final startTop = (size.height - mark.height) / 2;
    final targetTop = math.min(startTop, finalTop);
    final logoTop = startTop + (targetTop - startTop) * movement;
    final logoCenter = Offset(size.width / 2, logoTop + mark.height / 2);
    positionChild(
      _SplashPart.glow,
      logoCenter - Offset(wash.width / 2, wash.height / 2),
    );
    positionChild(
      _SplashPart.logo,
      Offset((size.width - mark.width) / 2, logoTop),
    );
    positionChild(
      _SplashPart.copy,
      Offset((size.width - copy.width) / 2, targetTop + mark.height + gap),
    );
  }

  @override
  bool shouldRelayout(_SplashLayout oldDelegate) =>
      movement != oldDelegate.movement ||
      safePadding != oldDelegate.safePadding ||
      gap != oldDelegate.gap;
}

class _SplashReveal extends StatelessWidget {
  const _SplashReveal({
    required this.progress,
    required this.begin,
    required this.end,
    required this.child,
    this.rise = 14,
  });

  final double progress;
  final double begin;
  final double end;
  final double rise;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reveal = Curves.easeOutCubic.transform(
      ((progress - begin) / (end - begin)).clamp(0.0, 1.0),
    );
    return Opacity(
      opacity: reveal,
      child: Transform.translate(
        offset: Offset(0, rise * (1 - reveal)),
        child: child,
      ),
    );
  }
}

class _MovingSplashGlow extends StatelessWidget {
  const _MovingSplashGlow({
    required this.animation,
    required this.reduceMotion,
    required this.growth,
  });

  final Animation<double> animation;
  final bool reduceMotion;
  final double growth;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final phase = reduceMotion ? 0.18 : animation.value;
        final wave = (math.sin(phase * math.pi * 2) + 1) / 2;
        // _SplashLayout positions this wash at the mark's exact center.
        return SizedBox.square(
          key: const ValueKey('splash-moving-wash'),
          dimension: 560,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                radius: .52 + (wave * .025),
                colors: [
                  const Color(0xFFE88D5A).withValues(
                    alpha: growth * ((isDark ? .09 : .13) + wave * .025),
                  ),
                  const Color(0xFFD95D39).withValues(
                    alpha: growth * ((isDark ? .025 : .04) + wave * .012),
                  ),
                  Colors.transparent,
                ],
                stops: const [0, .45, 1],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LuminousAtmaDipaMark extends StatelessWidget {
  const _LuminousAtmaDipaMark({
    required this.ambientAnimation,
    required this.logoSize,
    required this.reduceMotion,
    required this.glow,
  });

  final Animation<double> ambientAnimation;
  final double logoSize;
  final bool reduceMotion;
  final double glow;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ambientAnimation,
      builder: (context, child) {
        final ambientPhase = reduceMotion ? .18 : ambientAnimation.value;
        final pulse = (math.sin(ambientPhase * math.pi * 2) + 1) / 2;
        return SizedBox.square(
          dimension: logoSize + 58,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  key: const ValueKey('splash-concentric-glow'),
                  painter: _ConcentricGlowPainter(growth: glow, breath: pulse),
                ),
              ),
              // Keep the exact BrandLogo artwork for every startup surface.
              // Android uses the same artwork at the same 160dp visible size.
              ClipOval(
                clipBehavior: Clip.antiAlias,
                child: BrandLogoArtwork(
                  imageKey: const ValueKey('splash-shared-artwork'),
                  size: logoSize,
                  semanticLabel: context.tr('ĀtmaDīpa Aum and diya logo'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ConcentricGlowPainter extends CustomPainter {
  const _ConcentricGlowPainter({required this.growth, required this.breath});

  final double growth;
  final double breath;

  @override
  void paint(Canvas canvas, Size size) {
    if (growth == 0) return;
    final center = size.center(Offset.zero);
    final radius = 108 + (growth * 64) + (growth * breath * 4);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..isAntiAlias = true
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFE88D5A).withValues(alpha: growth * .22),
            const Color(0xFFD95D39).withValues(alpha: growth * .14),
            const Color(0xFF873620).withValues(alpha: growth * .04),
            Colors.transparent,
          ],
          stops: const [0, .55, .80, 1],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
    for (var i = 0; i < 3; i++) {
      final wave = Curves.easeOutCubic.transform(
        ((growth - i * .13) / (1 - i * .13)).clamp(0.0, 1.0),
      );
      canvas.drawCircle(
        center,
        100 + wave * (22 + i * 16),
        Paint()
          ..isAntiAlias = true
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0 + (i * 1.2)
          ..color = const Color(0xFFD95D39)
              .withValues(alpha: wave * (.07 - i * .015)),
      );
    }
  }

  @override
  bool shouldRepaint(_ConcentricGlowPainter oldDelegate) =>
      growth != oldDelegate.growth || breath != oldDelegate.breath;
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
      'EN',
      'Original Sanskrit & commentary in clear English.',
    ),
    (
      AppLanguage.hindi,
      'हिन्दी',
      'हि',
      'मूल संस्कृत श्लोक, पदच्छेद एवं सरल हिन्दी व्याख्या।',
    ),
    (
      AppLanguage.nepali,
      'नेपाली',
      'ने',
      'मूल संस्कृत श्लोक, पदच्छेद तथा सरल नेपाली भावार्थ।',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasBg = isDark ? AtmaColors.canvasDark : AtmaColors.canvasLight;
    final primaryInk = isDark
        ? AtmaColors.textPrimaryDark
        : AtmaColors.textPrimaryLight;
    final secondaryText = isDark
        ? AtmaColors.textSecondaryDark
        : AtmaColors.textSecondaryLight;
    final turmericCta = AtmaColors.accent(context);

    return AtmaLocaleScope(
      language: _selected,
      child: Scaffold(
        backgroundColor: canvasBg,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 680;
              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: compact ? 16 : 28,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(
                      0,
                      constraints.maxHeight - (compact ? 32 : 56),
                    ),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Sacred emblem / logo
                          BrandLogo(size: compact ? 48 : 72),
                          SizedBox(height: compact ? 6 : 18),

                          // Sacred Vedic Header
                          Text(
                            '॥ भाषा चयनम् ॥',
                            style:
                                AtmaType.scripture(
                                  size: compact ? 12 : 14.5,
                                  color: turmericCta,
                                  height: 1.4,
                                ).copyWith(
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.2,
                                ),
                          ),
                          SizedBox(height: compact ? 4 : 6),

                          // Screen Title
                          Text(
                            context.tr('Choose Language'),
                            textAlign: TextAlign.center,
                            style: AtmaType.forText(
                              context.tr('Choose Language'),
                              TextStyle(
                                fontSize: compact ? 20 : 26,
                                height: 1.3,
                                color: primaryInk,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          SizedBox(height: compact ? 4 : 8),

                          // Subtitle explanation
                          Text(
                            context.tr(
                              'Select your preferred language for study and reflection. You can change this anytime in Settings.',
                            ),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: compact ? 11.5 : 13.5,
                              height: 1.4,
                              color: secondaryText,
                            ),
                          ),
                          SizedBox(height: compact ? 10 : 24),

                          // 3 Language Cards
                          for (final opt in _options) ...[
                            _buildLanguageCard(
                              language: opt.$1,
                              nativeTitle: opt.$2,
                              shortCode: opt.$3,
                              description: opt.$4,
                              isSelected: _selected == opt.$1,
                              isDark: isDark,
                              compact: compact,
                              primaryInk: primaryInk,
                              secondaryText: secondaryText,
                              accentColor: turmericCta,
                            ),
                            SizedBox(height: compact ? 6 : 12),
                          ],

                          SizedBox(height: compact ? 4 : 10),

                          // Theme Selection Header
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Padding(
                              padding: EdgeInsets.only(
                                left: 4,
                                bottom: compact ? 5 : 8,
                              ),
                              child: Text(
                                context.tr('Color Theme'),
                                style: TextStyle(
                                  fontSize: compact ? 11 : 12.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                  color: secondaryText,
                                ),
                              ),
                            ),
                          ),

                          // Theme Selector (Light, Dark, System)
                          Row(
                            children: [
                              for (final item in const [
                                (
                                  ThemeMode.light,
                                  'Light',
                                  Icons.light_mode_rounded,
                                ),
                                (
                                  ThemeMode.dark,
                                  'Dark',
                                  Icons.dark_mode_rounded,
                                ),
                                (
                                  ThemeMode.system,
                                  'System',
                                  Icons.brightness_auto_rounded,
                                ),
                              ]) ...[
                                Expanded(
                                  child: _buildStartupThemeOption(
                                    label: context.tr(item.$2),
                                    icon: item.$3,
                                    isSelected: widget.app.themeMode == item.$1,
                                    onTap: () {
                                      widget.app.setTheme(item.$1);
                                      setState(() {});
                                      HapticFeedback.selectionClick();
                                    },
                                    isDark: isDark,
                                    compact: compact,
                                    accentColor: turmericCta,
                                    primaryInk: primaryInk,
                                    secondaryText: secondaryText,
                                  ),
                                ),
                                if (item.$1 != ThemeMode.system)
                                  const SizedBox(width: 8),
                              ],
                            ],
                          ),

                          SizedBox(height: compact ? 12 : 22),

                          // Continue Button
                          SizedBox(
                            width: double.infinity,
                            child: AtmaFilledButton.icon(
                              onPressed: () {
                                widget.app.completeLanguageSelection(_selected);
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: Theme.of(context)
                                    .colorScheme
                                    .primary,
                                foregroundColor: Theme.of(context)
                                    .colorScheme
                                    .onPrimary,
                                elevation: 0,
                                shape: const StadiumBorder(),
                              ),
                              iconAlignment: IconAlignment.end,
                              icon: const Icon(
                                Icons.arrow_forward_rounded,
                                size: 20,
                              ),
                              label: Text(
                                context.tr('Continue'),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: compact ? 8 : 14),

                          // Settings note
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.tune_rounded,
                                size: 14,
                                color: secondaryText.withValues(alpha: 0.8),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  context.tr(
                                    'Language & theme can be changed anytime in Settings',
                                  ),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: secondaryText.withValues(
                                      alpha: 0.85,
                                    ),
                                  ),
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
            },
          ),
        ),
      ),
    );
  }

  Widget _buildLanguageCard({
    required AppLanguage language,
    required String nativeTitle,
    required String shortCode,
    required String description,
    required bool isSelected,
    required bool isDark,
    required bool compact,
    required Color primaryInk,
    required Color secondaryText,
    required Color accentColor,
  }) {
    final borderColor = isSelected
        ? accentColor
        : (isDark ? AtmaColors.outlineDark : AtmaColors.outlineLight);
    final cardBg = isSelected
        ? (isDark
              ? accentColor.withValues(alpha: 0.12)
              : const Color(0xFFFBF2EC))
        : (isDark ? AtmaColors.surfaceDark : AtmaColors.surfaceLight);

    return GlassCard(
      color: cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor, width: isSelected ? 2.0 : 1.0),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          setState(() => _selected = language);
          HapticFeedback.selectionClick();
        },
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 16,
            vertical: compact ? 8 : 14,
          ),
          child: Row(
            children: [
              // Short code badge
              Container(
                width: compact ? 36 : 44,
                height: compact ? 36 : 44,
                decoration: BoxDecoration(
                  color: isSelected
                      ? accentColor.withValues(alpha: 0.18)
                      : (isDark
                            ? AtmaColors.elevatedDark.withValues(alpha: 0.75)
                            : AtmaColors.accentTintLight.withValues(
                                alpha: 0.82,
                              )),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  shortCode,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? accentColor : primaryInk,
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // Title and descriptions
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
                            fontSize: language == AppLanguage.english ? 17 : 18,
                            fontWeight: FontWeight.bold,
                            color: primaryInk,
                          ),
                        ),
                        if (language != AppLanguage.english) ...[
                          const SizedBox(width: 8),
                          Text(
                            '(${language.name[0].toUpperCase()}${language.name.substring(1)})',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: secondaryText,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: TextStyle(
                        fontFamily: language == AppLanguage.english
                            ? AtmaType.uiFamily
                            : AtmaType.devanagariFamily,
                        fontSize: language == AppLanguage.english ? 11.5 : 13,
                        height: 1.45,
                        color: isSelected
                            ? primaryInk.withValues(alpha: 0.85)
                            : secondaryText,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),

              // Selection radio/check icon
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? accentColor : Colors.transparent,
                  border: Border.all(
                    color: isSelected
                        ? accentColor
                        : secondaryText.withValues(alpha: 0.4),
                    width: 2,
                  ),
                ),
                child: isSelected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 16,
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

  Widget _buildStartupThemeOption({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
    required bool isDark,
    required bool compact,
    required Color accentColor,
    required Color primaryInk,
    required Color secondaryText,
  }) {
    final borderColor = isSelected
        ? accentColor
        : (isDark ? AtmaColors.outlineDark : AtmaColors.outlineLight);
    final cardBg = isSelected
        ? (isDark
              ? accentColor.withValues(alpha: 0.16)
              : const Color(0xFFFBF2EC))
        : (isDark ? AtmaColors.surfaceDark : AtmaColors.surfaceLight);

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$label theme',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            constraints: BoxConstraints(minHeight: compact ? 36 : 44),
            padding: EdgeInsets.symmetric(
              horizontal: 6,
              vertical: compact ? 6 : 10,
            ),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: borderColor,
                width: isSelected ? 1.8 : 1.0,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: accentColor.withValues(alpha: 0.12),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: compact ? 16 : 18,
                  color: isSelected ? accentColor : secondaryText,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: compact ? 12 : 13,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isSelected ? primaryInk : secondaryText,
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

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.app});
  final AppController app;
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final pages = PageController();
  int selected = 0;
  static const steps = [
    (
      Icons.account_balance_outlined,
      'श्रुति · स्मृति · न्याय',
      'प्रस्थानत्रयी प्रवेशः',
      'The Three Pillars of Vedanta',
      'Explore the Upanishads, the Bhagavad Gita and the Brahma Sutras—the threefold foundation of Vedanta.',
    ),
    (
      Icons.menu_book_outlined,
      'पदच्छेद · अन्वय · सरलार्थ',
      'ग्रन्थ-वाचनम्',
      'Read Like a Sacred Book',
      'Open chapters and verses from the reading drawer. Study the original Sanskrit, transliteration, word meanings and commentary in your preferred layout.',
    ),
    (
      Icons.auto_awesome_outlined,
      'शब्दावली · AI आचार्य',
      'अनुसन्धानम् एवं ज्ञानम्',
      'Research, Vocabulary & Acharya',
      'Find a verse by reference or idea, explore Sanskrit roots, save passages and continue your inquiry with Acharya.',
    ),
  ];
  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 14, 0),
            child: Row(
              children: [
                const BrandLogo(size: 36),
                const SizedBox(width: 10),
                const Expanded(
                  child: AtmaText(
                    'Vedanta · ĀtmaDīpa',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton(
                  onPressed: widget.app.completeOnboarding,
                  child: const AtmaText('Skip'),
                ),
              ],
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: pages,
              itemCount: steps.length,
              onPageChanged: (i) => setState(() => selected = i),
              itemBuilder: (context, i) {
                final step = steps[i];
                return Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 30,
                      vertical: 25,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Column(
                        children: [
                          Container(
                            width: 112,
                            height: 112,
                            decoration: BoxDecoration(
                              color: AtmaColors.badgeMass(context),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(
                                color: Theme.of(context).colorScheme.primary
                                    .withValues(
                                      alpha:
                                          Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? .32
                                          : .22,
                                    ),
                                width: 1.5,
                              ),
                            ),
                            child: Icon(
                              step.$1,
                              size: 48,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 28),
                          AtmaText(
                            '${i + 1} / ${steps.length}',
                            translate: false,
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                  letterSpacing: 1.1,
                                ),
                          ),
                          const SizedBox(height: 16),
                          AtmaText(
                            step.$4,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 18),
                          AtmaText(
                            step.$5,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              height: 1.7,
                              color: AtmaColors.muted(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < 3; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: const EdgeInsets.all(4),
                        width: i == selected ? 24 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: i == selected
                              ? Theme.of(context).colorScheme.primary
                              : AtmaColors.line(context),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: AtmaFilledButton.icon(
                    onPressed: () {
                      if (selected < 2) {
                        pages.nextPage(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOut,
                        );
                      } else {
                        widget.app.completeOnboarding();
                      }
                    },
                    iconAlignment: IconAlignment.end,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: AtmaText(
                      selected < 2 ? 'Continue' : 'Begin your journey',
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
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: math.max(0, constraints.maxHeight - 48),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const BrandLogo(size: 84),
                    const SizedBox(height: 22),
                    AtmaText(
                      'Welcome to Vedanta — ĀtmaDīpa',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 24),
                    Panel(
                      tinted: true,
                      child: Column(
                        children: [
                          AtmaText(
                            'ॐ पूर्णमदः पूर्णमिदं पूर्णात्पूर्णमुदच्यते ।\nपूर्णस्य पूर्णमादाय पूर्णमेवावशिष्यते ॥',
                            textAlign: TextAlign.center,
                            translate: false,
                            style: AtmaType.scripture(
                              size: 18,
                              height: 1.85,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          AtmaText(
                            'That is whole; this is whole. From the whole, the whole proceeds. Taking the whole from the whole, the whole alone remains.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.6,
                              color: AtmaColors.muted(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      child: AtmaFilledButton.icon(
                        onPressed: () => app.completeWelcome(null),
                        iconAlignment: IconAlignment.end,
                        icon: const Icon(Icons.arrow_forward_rounded, size: 20),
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
