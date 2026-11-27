import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_localizations.dart';
import '../app_theme.dart';

/// Unified sacred lamp-lit palette for the entire Sādhana Sanctuary.
///
/// Identical across both Light and Dark app appearances so entering Sādhana
/// always feels like stepping into a serene, lamp-lit contemplation hall.
abstract final class SadhanaPalette {
  static const canvasDeep = Color(0xFF0B0705);
  static const canvasMid = Color(0xFF150D09);
  static const canvasWarm = Color(0xFF21130D);
  static const surface = Color(0xFF1C110C);
  static const sheetSurface = Color(0xFF19100B);
  static const cardTint = Color(0xFF261710);
  static const ink = Color(0xFFFAF2E6);
  static const muted = Color(0xFFBCAEA0);
  static const subtle = Color(0xFF8B7B6E);
  static const gold = Color(0xFFE5C38B);
  static const goldSoft = Color(0xFFD4AD73);
  static const amber = Color(0xFFE9783D);
  static const sage = Color(0xFFC2CFB5);
  static const hairline = Color(0xFF432E23);

  static ThemeData themeFor(AppLanguage language) {
    final base = atmaTheme(Brightness.dark, language);
    return base.copyWith(
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: sheetSurface,
      dividerColor: hairline,
      popupMenuTheme: base.popupMenuTheme.copyWith(
        color: sheetSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: hairline),
        ),
      ),
    );
  }
}

/// Wraps Sādhana surfaces in the unified sacred nocturnal theme regardless of
/// whether the outer app is in Light or Dark mode.
class SadhanaSanctuaryScope extends StatelessWidget {
  const SadhanaSanctuaryScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = SadhanaPalette.themeFor(context.appLanguage);
    return Theme(
      data: theme,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
          systemNavigationBarColor: SadhanaPalette.canvasDeep,
          systemNavigationBarIconBrightness: Brightness.light,
        ),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: SadhanaPalette.ink),
          child: child,
        ),
      ),
    );
  }
}

/// A serene raster sacred lotus emblem with a subtle, theme-sensitive aura.
class SadhanaLotusEmblem extends StatelessWidget {
  const SadhanaLotusEmblem({
    super.key,
    this.size = 44,
    this.showAura = true,
    this.opacity = 1.0,
  });

  final double size;
  final bool showAura;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = theme.colorScheme.primary;

    Widget lotus = Image.asset(
      'assets/illustrations/sacred_lotus.png',
      width: size,
      height: size,
      cacheWidth: 384,
      fit: BoxFit.contain,
    );

    if (showAura) {
      lotus = Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size * 1.45,
            height: size * 1.45,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: isDark
                    ? [
                        SadhanaPalette.gold.withValues(alpha: 0.24),
                        SadhanaPalette.amber.withValues(alpha: 0.08),
                        Colors.transparent,
                      ]
                    : [
                        accent.withValues(alpha: 0.22),
                        const Color(0xFFFFD59E).withValues(alpha: 0.12),
                        Colors.transparent,
                      ],
                stops: const [0.0, 0.56, 1.0],
              ),
            ),
          ),
          lotus,
        ],
      );
    }

    if (opacity < 1.0) {
      lotus = Opacity(opacity: opacity, child: lotus);
    }

    return ExcludeSemantics(
      child: SizedBox.square(dimension: size, child: Center(child: lotus)),
    );
  }
}

/// Raster meditating silhouette surrounded by a theme-sensitive Divine Aura
/// Light, rendered strictly from the bundled raster PNG illustration.
class SadhanaMeditatingSilhouette extends StatelessWidget {
  const SadhanaMeditatingSilhouette({
    super.key,
    this.size = 132,
    this.showAura = true,
    this.opacity = 1.0,
  });

  final double size;
  final bool showAura;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = theme.colorScheme.primary;

    final figureSize = size * 0.84;
    final image = Image.asset(
      'assets/illustrations/meditating_silhouette.png',
      width: figureSize,
      height: figureSize,
      cacheWidth: 512,
      fit: BoxFit.contain,
      color: isDark ? null : const Color(0xFF4A2512).withValues(alpha: 0.16),
      colorBlendMode: isDark ? null : BlendMode.srcATop,
    );

    Widget content = Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        if (showAura) ...[
          Container(
            width: size * 1.32,
            height: size * 1.32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: isDark
                    ? [
                        const Color(0xFFFFE5AE).withValues(alpha: 0.22),
                        SadhanaPalette.amber.withValues(alpha: 0.10),
                        accent.withValues(alpha: 0.03),
                        Colors.transparent,
                      ]
                    : [
                        const Color(0xFFFFE9C8).withValues(alpha: 0.44),
                        accent.withValues(alpha: 0.16),
                        const Color(0xFFFFCC80).withValues(alpha: 0.08),
                        Colors.transparent,
                      ],
                stops: const [0.0, 0.42, 0.74, 1.0],
              ),
            ),
          ),
          Container(
            width: size * 0.74,
            height: size * 0.74,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: isDark
                    ? [
                        const Color(0xFFFFF5DB).withValues(alpha: 0.18),
                        SadhanaPalette.gold.withValues(alpha: 0.08),
                        Colors.transparent,
                      ]
                    : [
                        const Color(0xFFFFF7EA).withValues(alpha: 0.52),
                        const Color(0xFFFFC98B).withValues(alpha: 0.18),
                        Colors.transparent,
                      ],
                stops: const [0.0, 0.55, 1.0],
              ),
            ),
          ),
        ],
        image,
      ],
    );

    if (opacity < 1.0) {
      content = Opacity(opacity: opacity, child: content);
    }

    return ExcludeSemantics(
      child: SizedBox.square(dimension: size, child: Center(child: content)),
    );
  }
}

/// Self-drawing editorial golden rule with tapered edges and optional bindu.
class SadhanaAnimatedRule extends StatelessWidget {
  const SadhanaAnimatedRule({
    super.key,
    this.width = 72,
    this.color = SadhanaPalette.gold,
    this.duration = const Duration(milliseconds: 780),
    this.showBindu = true,
  });

  final double width;
  final Color color;
  final Duration duration;
  final bool showBindu;

  @override
  Widget build(BuildContext context) {
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    Widget rule(double t) => SizedBox(
      width: width,
      height: showBindu ? 8 : 2,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: width * t.clamp(0.0, 1.0),
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  color.withValues(alpha: 0.0),
                  color.withValues(alpha: 0.72 * t),
                  color.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
          if (showBindu && t > 0.15)
            Container(
              width: 4.0 * ((t - 0.15) / 0.85).clamp(0.0, 1.0),
              height: 4.0 * ((t - 0.15) / 0.85).clamp(0.0, 1.0),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.9 * t),
              ),
            ),
        ],
      ),
    );
    if (disableMotion) return rule(1.0);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: duration,
      curve: Curves.easeOutExpo,
      builder: (context, t, _) => rule(t),
    );
  }
}

/// Sacred lamp-lit sanctuary backdrop with subtle horizon warmth, Himalayan
/// dusk contours, and faint geometric mandala arcs.
class SadhanaAtmosphere extends StatelessWidget {
  const SadhanaAtmosphere({
    super.key,
    required this.child,
    this.intensity = 1.0,
  });

  final Widget child;
  final double intensity;

  @override
  Widget build(BuildContext context) {
    return SadhanaSanctuaryScope(
      child: ColoredBox(
        color: SadhanaPalette.canvasDeep,
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(painter: _SanctuaryLandscape(intensity)),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

class _SanctuaryLandscape extends CustomPainter {
  const _SanctuaryLandscape(this.intensity);
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            SadhanaPalette.canvasDeep,
            SadhanaPalette.canvasMid,
            SadhanaPalette.canvasWarm,
          ],
          stops: [0.0, 0.56, 1.0],
        ).createShader(bounds),
    );

    // Upper subtle Ātma-Dīpa crown aura
    final crown = Offset(size.width * .5, size.height * .18);
    canvas.drawRect(
      bounds,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                SadhanaPalette.gold.withValues(alpha: .085 * intensity),
                SadhanaPalette.amber.withValues(alpha: .035 * intensity),
                Colors.transparent,
              ],
              stops: const [0.0, 0.45, 1.0],
            ).createShader(
              Rect.fromCircle(center: crown, radius: size.width * .85),
            ),
    );

    // Warm sacred horizon glow
    final horizon = Offset(size.width * .5, size.height * .76);
    canvas.drawRect(
      bounds,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                SadhanaPalette.amber.withValues(alpha: .11 * intensity),
                SadhanaPalette.gold.withValues(alpha: .04 * intensity),
                Colors.transparent,
              ],
              stops: const [0.0, 0.52, 1.0],
            ).createShader(
              Rect.fromCircle(center: horizon, radius: size.width * .95),
            ),
    );
  }

  @override
  bool shouldRepaint(_SanctuaryLandscape oldDelegate) =>
      intensity != oldDelegate.intensity;
}

/// Web-inspired minimal staggered reveal for typography and interactive elements.
/// Uses pure GPU-friendly opacity and fractional translation; settles cleanly.
class SadhanaStagger extends StatelessWidget {
  const SadhanaStagger({
    super.key,
    required this.index,
    required this.child,
    this.offsetY = 14.0,
    this.duration = const Duration(milliseconds: 560),
  });

  final int index;
  final Widget child;
  final double offsetY;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final totalMs = duration.inMilliseconds + (index * 75);
    final startFraction = ((index * 75) / totalMs).clamp(0.0, 0.65);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: totalMs),
      curve: Interval(startFraction, 1.0, curve: Curves.easeOutQuart),
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, offsetY * (1 - t)),
          child: child,
        ),
      ),
    );
  }
}

/// Dynamic in-page sacred geometry that morphs smoothly across the 4 Vicāra
/// inquiry stages:
/// - Stage 0 (Outer / Dṛśya): Wide perceptual horizon ring + cardinal ticks
/// - Stage 1 (Prāṇa / Body): Converging dual harmonic breath rings
/// - Stage 2 (Manas / Mind): Dissolving thought-ripples around stillness
/// - Stage 3 (Sākṣī / Bindu): Pure unshaken golden Witness point
class SadhanaInquiryGeometry extends StatefulWidget {
  const SadhanaInquiryGeometry({
    super.key,
    required this.stage,
    required this.totalStages,
    this.size = 136,
  });

  final int stage;
  final int totalStages;
  final double size;

  @override
  State<SadhanaInquiryGeometry> createState() => _SadhanaInquiryGeometryState();
}

class _SadhanaInquiryGeometryState extends State<SadhanaInquiryGeometry>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ripple = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _triggerPulse());
  }

  @override
  void didUpdateWidget(SadhanaInquiryGeometry oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stage != widget.stage) {
      _triggerPulse();
    }
  }

  void _triggerPulse() {
    if (!mounted || MediaQuery.disableAnimationsOf(context)) return;
    _ripple.forward(from: 0);
  }

  @override
  void dispose() {
    _ripple.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.totalStages <= 1
        ? 1.0
        : (widget.stage / (widget.totalStages - 1)).clamp(0.0, 1.0);
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    return ExcludeSemantics(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          _triggerPulse();
        },
        behavior: HitTestBehavior.opaque,
        child: RepaintBoundary(
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: target),
            duration: disableMotion
                ? Duration.zero
                : const Duration(milliseconds: 950),
            curve: Curves.easeOutQuart,
            builder: (context, morph, _) => AnimatedBuilder(
              animation: _ripple,
              builder: (context, _) => SizedBox.square(
                dimension: widget.size,
                child: CustomPaint(
                  painter: _InquiryGeometryPainter(
                    morph: morph,
                    pulse: disableMotion
                        ? 1.0
                        : Curves.easeOutCubic.transform(_ripple.value),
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

class _InquiryGeometryPainter extends CustomPainter {
  const _InquiryGeometryPainter({required this.morph, required this.pulse});

  /// 0.0 = outer world, 0.33 = prana/body, 0.66 = mental ripples, 1.0 = pure Sakshi bindu
  final double morph;
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final maxR = size.shortestSide * 0.44;
    const gold = SadhanaPalette.gold;
    const amber = SadhanaPalette.amber;

    // Soft radial aura tightening inward as inquiry deepens
    final auraRadius = maxR * (1.28 - 0.32 * morph);
    canvas.drawCircle(
      center,
      auraRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            gold.withValues(alpha: .16 + .10 * morph),
            amber.withValues(alpha: .06),
            Colors.transparent,
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: auraRadius)),
    );

    // Expanding subtle wave on step transition / tap
    if (pulse > 0 && pulse < 1) {
      final waveR = maxR * (0.28 + 0.85 * pulse);
      canvas.drawCircle(
        center,
        waveR,
        Paint()
          ..color = gold.withValues(alpha: (1 - pulse) * 0.38)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
    }

    // Outer perceptual ring — contracts gently and softens toward Stage 4
    final outerR = maxR * (1.0 - 0.38 * morph);
    canvas.drawCircle(
      center,
      outerR,
      Paint()
        ..color = gold.withValues(alpha: (0.52 - 0.34 * morph).clamp(0.12, 0.6))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // 8 delicate cardinal lotus rays & self-drawing lotus petals on step pulse
    final tickVisibility = (1.0 - morph * 0.85).clamp(0.0, 1.0);
    final petalDraw = pulse.clamp(0.0, 1.0);
    if (tickVisibility > 0.02) {
      final tickPaint = Paint()
        ..color = gold.withValues(alpha: 0.36 * tickVisibility)
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 1.0;
      for (var i = 0; i < 8; i++) {
        final angle = i * math.pi / 4 + morph * (math.pi / 8);
        final inner = outerR - 5 * tickVisibility;
        final outer = outerR + 5 * tickVisibility;
        canvas.drawLine(
          center + Offset(math.cos(angle) * inner, math.sin(angle) * inner),
          center + Offset(math.cos(angle) * outer, math.sin(angle) * outer),
          tickPaint,
        );
      }

      // Delicate self-drawing lotus petals unfolding with stage arrival
      final lotusPath = Path();
      final lotusR = outerR * (0.94 - 0.14 * morph);
      for (var i = 0; i < 8; i++) {
        final baseAngle = i * math.pi / 4 + morph * (math.pi / 8);
        final tip =
            center +
            Offset(math.cos(baseAngle) * lotusR, math.sin(baseAngle) * lotusR);
        final rootA =
            center +
            Offset(
              math.cos(baseAngle - 0.22) * (lotusR * 0.48),
              math.sin(baseAngle - 0.22) * (lotusR * 0.48),
            );
        final rootB =
            center +
            Offset(
              math.cos(baseAngle + 0.22) * (lotusR * 0.48),
              math.sin(baseAngle + 0.22) * (lotusR * 0.48),
            );
        lotusPath
          ..moveTo(rootA.dx, rootA.dy)
          ..quadraticBezierTo(tip.dx, tip.dy, rootB.dx, rootB.dy);
      }
      final lotusPaint = Paint()
        ..color = gold.withValues(alpha: 0.24 * tickVisibility)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 0.85;
      for (final metric in lotusPath.computeMetrics()) {
        canvas.drawPath(
          metric.extractPath(0, metric.length * petalDraw),
          lotusPaint,
        );
      }
    }

    // Dual harmonic inner rings + orbiting Prāṇa node
    final dualSpread = maxR * 0.16 * math.sin(morph * math.pi);
    if (dualSpread > 0.5) {
      final dualPaint = Paint()
        ..color = amber.withValues(alpha: 0.36)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9;
      canvas.drawCircle(
        center + Offset(-dualSpread * 0.45, 0),
        maxR * 0.48,
        dualPaint,
      );
      canvas.drawCircle(
        center + Offset(dualSpread * 0.45, 0),
        maxR * 0.48,
        dualPaint,
      );
    }

    // Inner Witness sanctuary ring
    final innerR = maxR * (0.42 - 0.14 * morph);
    canvas.drawCircle(
      center,
      innerR,
      Paint()
        ..color = gold.withValues(alpha: 0.35 + 0.45 * morph)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.15,
    );

    // Subtle orbiting awareness satellites that settle on arrival
    final orbitAngle =
        -math.pi / 2 + morph * math.pi * 1.5 + pulse * math.pi * 0.35;
    for (var k = 0; k < 2; k++) {
      final a = orbitAngle + k * math.pi;
      final node = center + Offset(math.cos(a) * innerR, math.sin(a) * innerR);
      canvas.drawCircle(
        node,
        1.8,
        Paint()..color = gold.withValues(alpha: 0.65 * (0.4 + 0.6 * morph)),
      );
    }

    // Central Sākṣī Bindu (grows more luminous as attention turns to the Witness)
    final binduR = 3.2 + 3.4 * morph;
    canvas.drawCircle(
      center,
      binduR * 2.6,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFF6E3).withValues(alpha: 0.32 + 0.28 * morph),
            gold.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: binduR * 2.6)),
    );
    canvas.drawCircle(
      center,
      binduR,
      Paint()
        ..color = Color.lerp(
          gold,
          const Color(0xFFFFF8EA),
          0.45 + 0.4 * morph,
        )!,
    );
  }

  @override
  bool shouldRepaint(_InquiryGeometryPainter oldDelegate) =>
      morph != oldDelegate.morph || pulse != oldDelegate.pulse;
}

/// Ceremonial dynamic transition displayed between major sections of Sādhana
/// (Before You Begin → Śravaṇa & Vicāra → Nididhyāsana → Samarpaṇa).
class SadhanaSectionPortal extends StatelessWidget {
  const SadhanaSectionPortal({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.progress,
    this.stageTag,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final double progress;
  final String? stageTag;

  @override
  Widget build(BuildContext context) {
    final p = progress.clamp(0.0, 1.0);
    // Smooth veil scrim gathers early and parts gracefully after the centerpiece peaks.
    final scrimAlpha = p < 0.18
        ? Curves.easeOutCubic.transform((p / 0.18).clamp(0.0, 1.0)) * 0.90
        : p > 0.72
        ? Curves.easeInCubic.transform(((1.0 - p) / 0.28).clamp(0.0, 1.0)) *
              0.90
        : 0.90;
    // Content envelope rises cleanly and dissolves slightly earlier than the scrim.
    final envelope = p < 0.22
        ? Curves.easeOutCubic.transform((p / 0.22).clamp(0.0, 1.0))
        : p > 0.70
        ? Curves.easeInCubic.transform(((1.0 - p) / 0.30).clamp(0.0, 1.0))
        : 1.0;
    final rise =
        (1.0 - Curves.easeOutQuart.transform((p / 0.48).clamp(0.0, 1.0))) * 22;
    final dissolveScale = p > 0.70
        ? 1.0 +
              0.045 *
                  Curves.easeOut.transform(((p - 0.70) / 0.30).clamp(0.0, 1.0))
        : 0.96 +
              0.04 * Curves.easeOutQuart.transform((p / 0.48).clamp(0.0, 1.0));
    final tracking =
        4.6 - 2.0 * Curves.easeOutQuart.transform((p / 0.55).clamp(0.0, 1.0));
    final lineFactor = Curves.easeOutQuart.transform(
      ((p - 0.10) / 0.48).clamp(0.0, 1.0),
    );

    return ColoredBox(
      color: SadhanaPalette.canvasDeep.withValues(
        alpha: scrimAlpha.clamp(0.0, 1.0),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Opacity(
            opacity: envelope.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, rise),
              child: Transform.scale(
                scale: dissolveScale,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox.square(
                      dimension: 148,
                      child: CustomPaint(
                        painter: _SectionPortalPainter(progress: p),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      stageTag != null ? '$stageTag · $eyebrow' : eyebrow,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: SadhanaPalette.gold,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: tracking,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: SadhanaPalette.ink,
                        fontSize: 27,
                        fontWeight: FontWeight.w500,
                        height: 1.28,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      width: 112 * lineFactor,
                      height: 1.1,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            SadhanaPalette.gold.withValues(alpha: 0.0),
                            SadhanaPalette.gold,
                            SadhanaPalette.gold.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 340),
                      child: Text(
                        subtitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: SadhanaPalette.muted,
                          fontSize: 14.5,
                          height: 1.55,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionPortalPainter extends CustomPainter {
  const _SectionPortalPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final maxR = size.shortestSide * 0.46;
    const gold = SadhanaPalette.gold;
    const amber = SadhanaPalette.amber;

    final bloom = Curves.easeOutQuart.transform(progress.clamp(0.0, 1.0));
    canvas.drawCircle(
      center,
      maxR * (0.4 + 0.72 * bloom),
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                gold.withValues(alpha: 0.28 * (1 - 0.35 * progress)),
                amber.withValues(alpha: 0.09),
                Colors.transparent,
              ],
            ).createShader(
              Rect.fromCircle(
                center: center,
                radius: maxR * (0.4 + 0.72 * bloom),
              ),
            ),
    );

    // Expanding threshold ripples
    for (var i = 0; i < 3; i++) {
      final t = ((progress - i * 0.13) / 0.72).clamp(0.0, 1.0);
      if (t <= 0) continue;
      final eased = Curves.easeOutCubic.transform(t);
      canvas.drawCircle(
        center,
        maxR * (0.18 + 0.84 * eased),
        Paint()
          ..color = gold.withValues(alpha: (1 - eased) * 0.56)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2 - i * 0.2,
      );
    }

    // Self-drawing 8-petal lotus mandala via PathMetric
    final petalProgress = Curves.easeInOutCubic.transform(
      ((progress - 0.08) / 0.52).clamp(0.0, 1.0),
    );
    if (petalProgress > 0.01) {
      final lotus = Path();
      final petalOuter = maxR * 0.62;
      final petalInner = maxR * 0.28;
      for (var i = 0; i < 8; i++) {
        final a = i * math.pi / 4 - math.pi / 2 + progress * 0.22;
        final tip =
            center + Offset(math.cos(a) * petalOuter, math.sin(a) * petalOuter);
        final c1 =
            center +
            Offset(
              math.cos(a - 0.32) * petalInner,
              math.sin(a - 0.32) * petalInner,
            );
        final c2 =
            center +
            Offset(
              math.cos(a + 0.32) * petalInner,
              math.sin(a + 0.32) * petalInner,
            );
        lotus
          ..moveTo(center.dx, center.dy)
          ..quadraticBezierTo(c1.dx, c1.dy, tip.dx, tip.dy)
          ..quadraticBezierTo(c2.dx, c2.dy, center.dx, center.dy);
      }
      final lotusPaint = Paint()
        ..color = gold.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 0.9;
      for (final metric in lotus.computeMetrics()) {
        canvas.drawPath(
          metric.extractPath(0, metric.length * petalProgress),
          lotusPaint,
        );
      }
    }

    // Precision inner sacred ring drawing continuously
    final ringSweep =
        math.pi *
        2 *
        Curves.easeOutCubic.transform((progress / 0.45).clamp(0.0, 1.0));
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: maxR * 0.30),
      -math.pi / 2,
      ringSweep,
      false,
      Paint()
        ..color = gold.withValues(alpha: 0.68)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.05,
    );
    canvas.drawCircle(center, 4.5, Paint()..color = const Color(0xFFFFF6E3));
  }

  @override
  bool shouldRepaint(_SectionPortalPainter oldDelegate) =>
      progress != oldDelegate.progress;
}

/// The sacred Hiraṇmaya Ātma-Dīpa sphere for Nididhyāsana stillness.
///
/// Warm golden-saffron-sandalwood-sage mineral radiance with a 24-second
/// organic breath cycle and an optional hairline circular progress halo.
class SadhanaSphere extends StatefulWidget {
  const SadhanaSphere({
    super.key,
    this.size = 220,
    this.active = true,
    this.progress,
    this.bellTrigger = 0,
  });

  final double size;
  final bool active;
  final double? progress;
  final int bellTrigger;

  @override
  State<SadhanaSphere> createState() => _SadhanaSphereState();
}

class _SadhanaSphereState extends State<SadhanaSphere>
    with TickerProviderStateMixin {
  late final _motion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );
  late final _bellWave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotion();
  }

  @override
  void didUpdateWidget(SadhanaSphere oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncMotion();
    if (oldWidget.bellTrigger != widget.bellTrigger &&
        widget.bellTrigger > 0 &&
        !MediaQuery.disableAnimationsOf(context)) {
      _bellWave.forward(from: 0);
    }
  }

  void _syncMotion() {
    if (widget.active &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled) {
      if (!_motion.isAnimating) _motion.repeat();
    } else {
      _motion.stop();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    _bellWave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: SizedBox.square(
        dimension: widget.size,
        child: CustomPaint(
          painter: _HiranmayaOrbPainter(
            motion: _motion,
            bellWave: _bellWave,
            progress: widget.progress,
          ),
        ),
      ),
    ),
  );
}

class _HiranmayaOrbPainter extends CustomPainter {
  _HiranmayaOrbPainter({
    required this.motion,
    required this.bellWave,
    this.progress,
  }) : super(repaint: Listenable.merge([motion, bellWave]));

  final Animation<double> motion;
  final Animation<double> bellWave;
  final double? progress;

  // Warm sacred Vedantic light spectrum: molten gold, saffron-copper,
  // deep lotus rose-amber, serene sage-jade, and champaka ivory-gold.
  static const sacredTones = [
    Color(0xFFE8BE74),
    Color(0xFFE27D3E),
    Color(0xFFC45B4B),
    Color(0xFF6FA89A),
    Color(0xFFD5A85C),
    Color(0xFFE8BE74),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final phase = motion.value * math.pi * 2;
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * (.325 + .013 * math.sin(phase));
    final tone = motion.value * 5;
    final index = tone.floor().clamp(0, 4);
    final color = Color.lerp(
      sacredTones[index],
      sacredTones[index + 1],
      Curves.easeInOut.transform(tone - index),
    )!;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Outer breathing halo
    canvas.drawCircle(
      center,
      radius * 1.54,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: .32),
            SadhanaPalette.amber.withValues(alpha: .09),
            color.withValues(alpha: 0),
          ],
          stops: const [.28, .64, 1],
        ).createShader(Rect.fromCircle(center: center, radius: radius * 1.54)),
    );

    // Temple bell resonance rings expanding outward when sitting starts/completes
    final bellT = bellWave.isAnimating ? bellWave.value : 0.0;
    if (bellT > 0 && bellT < 1) {
      for (var i = 0; i < 2; i++) {
        final local = ((bellT - i * 0.16) / 0.84).clamp(0.0, 1.0);
        if (local <= 0) continue;
        final eased = Curves.easeOutCubic.transform(local);
        canvas.drawCircle(
          center,
          radius * (1.02 + 0.62 * eased),
          Paint()
            ..color = SadhanaPalette.gold.withValues(alpha: (1 - eased) * 0.58)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4 - i * 0.4,
        );
      }
    }

    // Orbital stillness ring + optional circular timer progress arc
    final ringRadius = radius * 1.24;
    canvas.drawCircle(
      center,
      ringRadius,
      Paint()
        ..color = SadhanaPalette.gold.withValues(alpha: .16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85,
    );
    final p = progress;
    if (p != null && p > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: ringRadius),
        -math.pi / 2,
        math.pi * 2 * p.clamp(0.0, 1.0),
        false,
        Paint()
          ..color = SadhanaPalette.gold.withValues(alpha: .88)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 1.6,
      );
    }

    // Core luminous sphere
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(
            -.24 + .20 * math.cos(phase),
            -.38 + .18 * math.sin(phase),
          ),
          radius: 1.22,
          colors: [
            Color.lerp(color, const Color(0xFFFFF8E6), .80)!,
            color,
            Color.lerp(color, const Color(0xFF3A1D12), .58)!,
            const Color(0xFF1B0E09),
          ],
          stops: const [0, .30, .78, 1],
        ).createShader(rect),
    );

    canvas.save();
    canvas.clipPath(Path()..addOval(rect));
    for (var i = 0; i < 3; i++) {
      final angle = phase + i * math.pi * 2 / 3;
      final lightCenter =
          center +
          Offset(
            math.cos(angle) * radius * .64,
            math.sin(angle) * radius * .54,
          );
      final lightTone = (tone + i * 1.7) % 5;
      final lightIndex = lightTone.floor();
      final tint = Color.lerp(
        sacredTones[lightIndex],
        sacredTones[lightIndex + 1],
        Curves.easeInOut.transform(lightTone - lightIndex),
      )!;
      canvas.drawRect(
        rect,
        Paint()
          ..shader =
              RadialGradient(
                colors: [
                  tint.withValues(alpha: .70),
                  tint.withValues(alpha: 0),
                ],
                stops: const [0, 1],
              ).createShader(
                Rect.fromCircle(center: lightCenter, radius: radius * 1.08),
              ),
      );
    }

    // Fine flowing prāṇa strata
    for (var i = 0; i < 6; i++) {
      final y = center.dy - radius + radius * .33 * i;
      final path = Path()..moveTo(center.dx - radius, y);
      path.cubicTo(
        center.dx - radius * .3,
        y + radius * .46 * math.sin(phase + i * .35),
        center.dx + radius * .3,
        y + radius * .42,
        center.dx + radius,
        y - radius * .22,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFFFFF5E0).withValues(alpha: .065)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
    }
    canvas.restore();

    // Rim highlight
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xD9FFF5D9), Color(0x09FFFFFF), Color(0x52E5C38B)],
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    final glint = center + Offset(-radius * .28, -radius * .44);
    canvas.drawCircle(
      glint,
      radius * .48,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFF9EC).withValues(alpha: .40),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: glint, radius: radius * .48)),
    );
  }

  @override
  bool shouldRepaint(_HiranmayaOrbPainter oldDelegate) =>
      progress != oldDelegate.progress || motion != oldDelegate.motion;
}
