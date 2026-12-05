import 'dart:async';
import 'dart:io' as io;
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/material.dart' as material;
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import 'app_controller.dart';
import 'app_localizations.dart';
import 'app_theme.dart';
import 'content_catalog.dart';
import 'services/cloud_asset_manager.dart';
import 'services/sanskrit_speech_service.dart';
import 'widgets/access_notice.dart';
import 'widgets/atma_skeletons.dart';
import 'widgets/atma_toast.dart';

export 'widgets/atma_toast.dart' show AtmaToastInset;
export 'widgets/seeker_avatar.dart';

class GlassOverlayObserver extends NavigatorObserver {
  final active = ValueNotifier<bool>(false);
  final Set<Route<dynamic>> _overlays = {};
  bool _disposed = false;

  bool _blursScene(Route<dynamic> route) =>
      route is ModalBottomSheetRoute<dynamic> || route is DialogRoute<dynamic>;
  void _publish() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!_disposed) active.value = _overlays.isNotEmpty;
  });
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_blursScene(route)) _overlays.add(route);
    _publish();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _overlays.remove(route);
    _publish();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _overlays.remove(route);
    _publish();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _overlays.remove(oldRoute);
    if (newRoute != null && _blursScene(newRoute)) _overlays.add(newRoute);
    _publish();
  }

  void dispose() {
    _disposed = true;
    active.dispose();
  }
}

/// Filters only the scene below large modal surfaces. Compact popup menus and
/// dropdown routes intentionally stay unfiltered; sheets and dialogs blur the
/// underlying page while their foreground controls remain sharp.
class GlassSceneBlur extends StatelessWidget {
  const GlassSceneBlur({
    super.key,
    required this.observer,
    required this.child,
  });
  final GlassOverlayObserver observer;
  final Widget child;
  @override
  Widget build(BuildContext context) => KeyedSubtree(
    key: const ValueKey('background-overlay-blur'),
    child: child,
  );
}

/// Localizes interface copy while leaving scripture/catalog text untouched.
/// Keeping this as a small wrapper also lets the existing screen tree migrate
/// incrementally without coupling content records to the selected UI locale.
class AtmaText extends StatelessWidget {
  const AtmaText(
    this.data, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.softWrap,
    this.overflow,
    this.textScaler,
    this.maxLines,
    this.semanticsLabel,
    this.semanticsIdentifier,
    this.textWidthBasis,
    this.textHeightBehavior,
    this.selectionColor,
    this.translate = true,
    this.uppercase = false,
  });

  final String data;
  final TextStyle? style;
  final StrutStyle? strutStyle;
  final TextAlign? textAlign;
  final TextDirection? textDirection;
  final Locale? locale;
  final bool? softWrap;
  final TextOverflow? overflow;
  final TextScaler? textScaler;
  final int? maxLines;
  final String? semanticsLabel;
  final String? semanticsIdentifier;
  final TextWidthBasis? textWidthBasis;
  final TextHeightBehavior? textHeightBehavior;
  final Color? selectionColor;
  final bool translate;
  final bool uppercase;

  @override
  Widget build(BuildContext context) {
    final translated = context.displayText(data, translate: translate);
    final display = uppercase ? translated.toUpperCase() : translated;
    return Text(
      display,
      style: AtmaType.forText(display, style),
      strutStyle: strutStyle,
      textAlign: textAlign,
      textDirection: textDirection,
      locale: locale,
      softWrap: softWrap,
      overflow: overflow,
      textScaler: textScaler,
      maxLines: maxLines,
      semanticsLabel: semanticsLabel,
      semanticsIdentifier: semanticsIdentifier,
      textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior,
      selectionColor: selectionColor,
    );
  }
}

/// Crisp lunar phase asset icon selected from astronomical Moon-Sun elongation.
class MoonPhaseIcon extends StatelessWidget {
  const MoonPhaseIcon({super.key, required this.elongationDeg, this.size = 15});

  final double elongationDeg;
  final double size;

  static const _assets = <String>[
    'assets/icons/moon/moon_0_new.png',
    'assets/icons/moon/moon_1_waxing_crescent.png',
    'assets/icons/moon/moon_2_first_quarter.png',
    'assets/icons/moon/moon_3_waxing_gibbous.png',
    'assets/icons/moon/moon_4_full.png',
    'assets/icons/moon/moon_5_waning_gibbous.png',
    'assets/icons/moon/moon_6_last_quarter.png',
    'assets/icons/moon/moon_7_waning_crescent.png',
  ];

  static String assetForElongation(double elongationDeg) {
    final deg = ((elongationDeg % 360.0) + 360.0) % 360.0;
    final idx = (((deg + 22.5) % 360.0) ~/ 45.0).clamp(0, 7);
    return _assets[idx];
  }

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return Image.asset(
      assetForElongation(elongationDeg),
      width: size,
      height: size,
      cacheWidth: (size * dpr).round().clamp(16, 128),
      filterQuality: FilterQuality.medium,
      semanticLabel: 'Lunar phase',
    );
  }
}

/// Shared frosted material for cards, navigation and overlays. Dense study
/// content gets a stronger tint; accessibility modes get an opaque surface.
class AtmaGlass extends StatelessWidget {
  const AtmaGlass({
    super.key,
    required this.child,
    this.padding,
    this.radius = 16,
    this.border = false,
    this.shadow = false,
    this.dense = false,
    this.tint,
    this.edgeColor,
    this.fillOpacity,
    this.blurSigma,
    this.blurBackground = false,
    this.includeGradient = false,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final bool border;
  final bool shadow;
  final bool dense;
  final Color? tint;
  final Color? edgeColor;
  final double? fillOpacity;
  final double? blurSigma;
  final bool blurBackground;
  final bool includeGradient;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final solid =
        MediaQuery.highContrastOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final fill =
        tint ?? (dark ? AtmaColors.surfaceDark : AtmaColors.surfaceLight);
    final corners = BorderRadius.circular(radius);
    final alpha = solid ? 1.0 : (fillOpacity ?? 1.0);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: alpha >= 1.0 ? fill : fill.withValues(alpha: alpha),
        borderRadius: corners,
        border: solid
            ? Border.all(color: Theme.of(context).colorScheme.outline)
            : null,
      ),
      child: padding != null ? Padding(padding: padding!, child: child) : child,
    );
  }
}

/// Shared tactile response for navigation, cards and buttons. The highlight
/// follows a finger or pointer so even a drag across a control feels alive.
class AtmaPressable extends StatefulWidget {
  const AtmaPressable({
    super.key,
    required this.child,
    this.enabled = true,
    this.hoverScale = 1.012,
    this.pressedScale = .968,
    this.radius = 24,
  });

  final Widget child;
  final bool enabled;
  final double hoverScale;
  final double pressedScale;
  final double radius;

  @override
  State<AtmaPressable> createState() => _AtmaPressableState();
}

class _AtmaPressableState extends State<AtmaPressable> {
  bool _pressed = false;
  bool _hovered = false;
  Alignment _light = Alignment.center;
  Timer? _touchPressTimer;
  Offset? _touchDownPosition;

  @override
  void dispose() {
    _touchPressTimer?.cancel();
    super.dispose();
  }

  void _track(Offset localPosition) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || box.size.isEmpty) return;
    final x = ((localPosition.dx / box.size.width) * 2 - 1).clamp(-1.0, 1.0);
    final y = ((localPosition.dy / box.size.height) * 2 - 1).clamp(-1.0, 1.0);
    final next = Alignment(x, y);
    if ((next.x - _light.x).abs() < .08 && (next.y - _light.y).abs() < .08) {
      return;
    }
    setState(() => _light = next);
  }

  void _setPressed(bool value) {
    if (!mounted) return;
    if (_pressed != value) setState(() => _pressed = value);
  }

  void _cancelPendingTouchPress() {
    _touchPressTimer?.cancel();
    _touchPressTimer = null;
    _touchDownPosition = null;
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final active = _pressed || _hovered;
    final scale = reduceMotion
        ? 1.0
        : _pressed
        ? widget.pressedScale
        : _hovered
        ? widget.hoverScale
        : 1.0;
    return MouseRegion(
      onEnter: (event) {
        _track(event.localPosition);
        setState(() => _hovered = true);
      },
      onHover: (event) => _track(event.localPosition),
      onExit: (_) => setState(() => _hovered = false),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (event) {
          final inScrollable = Scrollable.maybeOf(context) != null;
          if (event.kind == PointerDeviceKind.mouse || !inScrollable) {
            _track(event.localPosition);
            _setPressed(true);
            return;
          }
          // Defer touch-press visual feedback inside scrollables so starting a
          // scroll gesture never triggers a scale/gradient repaint on frame 1.
          _cancelPendingTouchPress();
          _touchDownPosition = event.position;
          _touchPressTimer = Timer(const Duration(milliseconds: 60), () {
            if (mounted && _touchDownPosition != null) {
              _setPressed(true);
            }
          });
        },
        onPointerMove: (event) {
          final start = _touchDownPosition;
          if (start != null && (event.position - start).distanceSquared > 64) {
            _cancelPendingTouchPress();
            _setPressed(false);
          }
        },
        onPointerUp: (_) {
          _cancelPendingTouchPress();
          _setPressed(false);
        },
        onPointerCancel: (_) {
          _cancelPendingTouchPress();
          _setPressed(false);
        },
        child: RepaintBoundary(
          child: AnimatedScale(
            scale: scale,
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 150),
            curve: Curves.easeOutCubic,
            child: Stack(
              fit: StackFit.passthrough,
              children: [
                widget.child,
                if (active)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(widget.radius),
                        child: AnimatedOpacity(
                          opacity: _pressed ? .16 : .09,
                          duration: reduceMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 140),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                center: _light,
                                radius: .9,
                                colors: const [
                                  Colors.white,
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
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

/// Primary action with a subtle orange gradient, interactive hover change,
/// and tactile motion. Explicit destructive styles remain solid instead of being recolored.
class AtmaFilledButton extends StatefulWidget {
  const AtmaFilledButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.style,
  }) : icon = null,
       label = null,
       tonal = false,
       iconAlignment = IconAlignment.start;

  const AtmaFilledButton.icon({
    super.key,
    required this.onPressed,
    required this.icon,
    required this.label,
    this.style,
    this.iconAlignment = IconAlignment.start,
  }) : child = null,
       tonal = false;

  const AtmaFilledButton.tonalIcon({
    super.key,
    required this.onPressed,
    required this.icon,
    required this.label,
    this.style,
    this.iconAlignment = IconAlignment.start,
  }) : child = null,
       tonal = true;

  const AtmaFilledButton.tonal({
    super.key,
    required this.onPressed,
    required this.child,
    this.style,
  }) : icon = null,
       label = null,
       tonal = true,
       iconAlignment = IconAlignment.start;

  final VoidCallback? onPressed;
  final Widget? child;
  final Widget? icon;
  final Widget? label;
  final ButtonStyle? style;
  final bool tonal;
  final IconAlignment iconAlignment;

  @override
  State<AtmaFilledButton> createState() => _AtmaFilledButtonState();
}

class _AtmaFilledButtonState extends State<AtmaFilledButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final disabled = widget.onPressed == null;
    final explicit = widget.style?.backgroundColor?.resolve(
      const <WidgetState>{},
    );
    final themedPrimary =
        explicit == scheme.primary ||
        explicit == scheme.primaryContainer ||
        explicit == AtmaColors.primaryCta;
    final List<Color> colors;
    if (disabled) {
      colors = [
        scheme.onSurface.withValues(alpha: .10),
        scheme.onSurface.withValues(alpha: .10),
      ];
    } else if (explicit != null && !themedPrimary) {
      colors = [explicit, explicit];
    } else if (widget.tonal) {
      colors = _isHovered
          ? AtmaColors.tonalGradientHover(context)
          : AtmaColors.tonalGradient(context);
    } else {
      colors = _isHovered
          ? AtmaColors.actionGradientHover(context)
          : AtmaColors.actionGradient(context);
    }
    final transparentStyle = (widget.style ?? const ButtonStyle()).copyWith(
      backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      foregroundColor: disabled
          ? WidgetStatePropertyAll(scheme.onSurface.withValues(alpha: .38))
          : !widget.tonal && (explicit == null || themedPrimary)
          ? const WidgetStatePropertyAll(AtmaColors.onAction)
          : widget.style?.foregroundColor ??
                WidgetStatePropertyAll(
                  widget.tonal ? scheme.primary : Colors.white,
                ),
    );
    final button = widget.child != null
        ? FilledButton(
            onPressed: widget.onPressed,
            style: transparentStyle,
            child: widget.child!,
          )
        : widget.tonal
        ? FilledButton.tonal(
            onPressed: widget.onPressed,
            style: transparentStyle,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.iconAlignment == IconAlignment.start) ...[
                  widget.icon!,
                  const SizedBox(width: 8),
                ],
                Flexible(child: widget.label!),
                if (widget.iconAlignment == IconAlignment.end) ...[
                  const SizedBox(width: 8),
                  widget.icon!,
                ],
              ],
            ),
          )
        : FilledButton(
            onPressed: widget.onPressed,
            style: transparentStyle,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.iconAlignment == IconAlignment.start) ...[
                  widget.icon!,
                  const SizedBox(width: 8),
                ],
                Flexible(child: widget.label!),
                if (widget.iconAlignment == IconAlignment.end) ...[
                  const SizedBox(width: 8),
                  widget.icon!,
                ],
              ],
            ),
          );
    final shape =
        widget.style?.shape?.resolve({}) ??
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AtmaTokens.radiusMd),
        );
    return MouseRegion(
      onEnter: disabled ? null : (_) => setState(() => _isHovered = true),
      onExit: disabled ? null : (_) => setState(() => _isHovered = false),
      child: AtmaPressable(
        enabled: !disabled,
        radius: AtmaTokens.radiusMd,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          decoration: ShapeDecoration(
            gradient: LinearGradient(
              begin: AtmaColors.actionGradientPattern.begin,
              end: AtmaColors.actionGradientPattern.end,
              colors: colors,
            ),
            shape: shape,
          ),
          child: button,
        ),
      ),
    );
  }
}

/// Signature circular action icon button with subtle gradient and hover glow.
class AtmaFilledIconButton extends StatefulWidget {
  const AtmaFilledIconButton({
    super.key,
    required this.onPressed,
    required this.icon,
    this.tooltip,
    this.size = 46,
  });

  final VoidCallback? onPressed;
  final Widget icon;
  final String? tooltip;
  final double size;

  @override
  State<AtmaFilledIconButton> createState() => _AtmaFilledIconButtonState();
}

class _AtmaFilledIconButtonState extends State<AtmaFilledIconButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final disabled = widget.onPressed == null;
    final colors = disabled
        ? [
            scheme.onSurface.withValues(alpha: .10),
            scheme.onSurface.withValues(alpha: .10),
          ]
        : _isHovered
        ? AtmaColors.actionGradientHover(context)
        : AtmaColors.actionGradient(context);

    final button = IconButton(
      tooltip: widget.tooltip,
      onPressed: widget.onPressed,
      icon: widget.icon,
      color: disabled
          ? scheme.onSurface.withValues(alpha: .38)
          : AtmaColors.onAction,
      style: IconButton.styleFrom(
        backgroundColor: Colors.transparent,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        minimumSize: Size(widget.size, widget.size),
        padding: EdgeInsets.zero,
      ),
    );

    return MouseRegion(
      onEnter: disabled ? null : (_) => setState(() => _isHovered = true),
      onExit: disabled ? null : (_) => setState(() => _isHovered = false),
      child: AtmaPressable(
        enabled: !disabled,
        radius: widget.size / 2,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          width: widget.size,
          height: widget.size,
          decoration: ShapeDecoration(
            gradient: LinearGradient(
              begin: AtmaColors.actionGradientPattern.begin,
              end: AtmaColors.actionGradientPattern.end,
              colors: colors,
            ),
            shape: const CircleBorder(),
          ),
          child: Center(child: button),
        ),
      ),
    );
  }
}

/// Floating primary actions use the same Home palette and gradient as buttons.
class AtmaFloatingActionButton extends StatelessWidget {
  const AtmaFloatingActionButton.extended({
    super.key,
    required this.onPressed,
    required this.icon,
    required this.label,
  });

  final VoidCallback? onPressed;
  final Widget icon, label;

  @override
  Widget build(BuildContext context) {
    final shape =
        Theme.of(context).floatingActionButtonTheme.shape ??
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AtmaTokens.radiusLg),
        );
    return DecoratedBox(
      decoration: ShapeDecoration(
        gradient: AtmaColors.actionFill(context),
        shape: shape,
      ),
      child: FloatingActionButton.extended(
        onPressed: onPressed,
        icon: icon,
        label: label,
        shape: shape,
        backgroundColor: Colors.transparent,
        foregroundColor: AtmaColors.onAction,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
      ),
    );
  }
}

/// Every card uses the same flat material with a crisp hairline contour.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.color,
    this.shape,
    this.margin = EdgeInsets.zero,
    this.clipBehavior = Clip.antiAlias,
    this.elevation = 0,
    this.shadowColor,
    this.dense = false,
  });
  final Widget child;
  final Color? color, shadowColor;
  final ShapeBorder? shape;
  final EdgeInsetsGeometry margin;
  final Clip clipBehavior;
  final double elevation;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final rounded = shape is RoundedRectangleBorder
        ? shape as RoundedRectangleBorder
        : null;
    final corners = rounded?.borderRadius.resolve(Directionality.of(context));
    final radius = corners?.topLeft.x ?? AtmaTokens.radiusLg;
    final resolvedCorners = corners ?? BorderRadius.circular(radius);
    final content = clipBehavior == Clip.none
        ? child
        : Material(
            type: MaterialType.transparency,
            borderRadius: resolvedCorners,
            clipBehavior: clipBehavior,
            child: child,
          );
    final glass = AtmaGlass(
      radius: radius,
      dense: dense,
      tint: color,
      shadow: false,
      border: false,
      child: content,
    );
    return margin == EdgeInsets.zero
        ? glass
        : Padding(padding: margin, child: glass);
  }
}

/// A full page owns its backdrop while it enters and leaves the Navigator.
/// Transparent Scaffolds must not expose the previous page or the platform
/// transition's canvas/scrim in place of the app background.
class AtmaPageRoute<T> extends MaterialPageRoute<T> {
  AtmaPageRoute({required super.builder, super.settings})
    : super(allowSnapshotting: false);

  @override
  Duration get transitionDuration => const Duration(milliseconds: 200);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 180);

  @override
  Widget buildContent(BuildContext context) =>
      AtmaBackdrop(child: super.buildContent(context));

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return FadeTransition(
      opacity: animation.drive(CurveTween(curve: Curves.easeOutCubic)),
      child: child,
    );
  }
}

/// Flat uniform canvas behind every route.
class AtmaBackdrop extends StatelessWidget {
  const AtmaBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: AtmaColors.backgroundGradient(context),
      ),
      child: child,
    );
  }
}

class AtmaTwinkleField extends StatelessWidget {
  const AtmaTwinkleField({
    super.key,
    required this.animation,
    required this.reduceMotion,
  });

  final Animation<double> animation;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    builder: (context, _) => CustomPaint(
      painter: _AtmaTwinklePainter(
        phase: reduceMotion ? .28 : animation.value,
        dark: Theme.of(context).brightness == Brightness.dark,
      ),
      size: Size.infinite,
    ),
  );
}

class _AtmaTwinklePainter extends CustomPainter {
  const _AtmaTwinklePainter({required this.phase, required this.dark});
  final double phase;
  final bool dark;

  static const _points = <(double, double, double, double)>[
    (.08, .15, .8, .02),
    (.21, .32, 1.1, .34),
    (.36, .10, .7, .62),
    (.52, .27, 1.0, .84),
    (.69, .13, .75, .19),
    (.88, .36, 1.2, .51),
    (.13, .55, .7, .78),
    (.31, .72, 1.0, .12),
    (.48, .49, .65, .43),
    (.64, .68, .9, .71),
    (.82, .57, .7, .91),
    (.93, .79, 1.05, .27),
    (.18, .90, .8, .57),
    (.56, .91, .7, .06),
    (.76, .88, 1.0, .39),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final base = dark ? AtmaColors.papaya : AtmaColors.primaryCta;
    for (final star in _points) {
      final pulse = (math.sin((phase + star.$4) * math.pi * 2) + 1) / 2;
      final alpha = (dark ? .08 : .045) + pulse * (dark ? .12 : .055);
      final center = Offset(star.$1 * size.width, star.$2 * size.height);
      final radius = star.$3 * (.65 + pulse * .45);
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = base.withValues(alpha: alpha),
      );
      if (star.$3 >= 1 && pulse > .62) {
        final ray = radius * 2.5;
        final paint = Paint()
          ..color = base.withValues(alpha: alpha * .55)
          ..strokeWidth = .7;
        canvas.drawLine(
          center - Offset(ray, 0),
          center + Offset(ray, 0),
          paint,
        );
        canvas.drawLine(
          center - Offset(0, ray),
          center + Offset(0, ray),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_AtmaTwinklePainter oldDelegate) =>
      phase != oldDelegate.phase || dark != oldDelegate.dark;
}

/// Floating glass navigation with a circular center cradle for the raised
/// Acharya action. The page continues beneath this surface.
class AtmaNavigationDock extends StatelessWidget {
  const AtmaNavigationDock({
    super.key,
    required this.app,
    required this.destination,
    this.scrolling = false,
    this.sanghaUnreadCount = 0,
  });
  final AppController app;
  final Destination destination;
  final bool scrolling;
  final int sanghaUnreadCount;

  static final Map<Object, double> _heightCache = <Object, double>{};

  @override
  Widget build(BuildContext context) {
    final selected = switch (destination) {
      Destination.darshanam => 1,
      Destination.dictionary => 3,
      Destination.sangha => 4,
      _ => 0,
    };
    final textScaler = MediaQuery.textScalerOf(context);
    final large = textScaler.scale(11) > 16;
    final minimumHeight = large
        ? math.max(80.0, textScaler.scale(10) * 3.2 + 40)
        : 56.0;
    const topInset = 29.0;
    final entries = <(IconData, IconData, String, VoidCallback)>[
      (
        Icons.home_outlined,
        Icons.home_rounded,
        context.tr('Home\nदर्शनम्'),
        app.home,
      ),
      (
        Icons.auto_stories_outlined,
        Icons.auto_stories_rounded,
        context.tr('Scriptures\nग्रन्था:'),
        () => app.go(Destination.darshanam),
      ),
      (
        Icons.auto_awesome_outlined,
        Icons.auto_awesome_rounded,
        context.tr('AI Acharya\nआचार्यः'),
        () {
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
      ),
      (
        Icons.translate_outlined,
        Icons.translate_rounded,
        context.tr('Vocabulary\nशब्दावली'),
        () => app.go(Destination.dictionary),
      ),
      (
        Icons.groups_outlined,
        Icons.groups_rounded,
        'Sangha',
        () => app.go(Destination.sangha),
      ),
    ];
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final textDirection = Directionality.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final baseBodyStyle = Theme.of(context).textTheme.bodyMedium;
    return LayoutBuilder(
      builder: (context, constraints) {
        final dockWidth = math.min(constraints.maxWidth, 620.0);
        final cacheKey = (
          dockWidth,
          textScaler,
          locale,
          textDirection,
          app.uiLanguage,
          large,
          selected,
        );
        var height = _heightCache[cacheKey];
        if (height == null) {
          final labelWidth = math.max(1.0, (dockWidth - 12) / entries.length);
          var measuredHeight = minimumHeight;
          for (var index = 0; index < entries.length; index++) {
            final label = context.displayText(
              entries[index].$3.split('\n').first,
              translate: true,
            );
            final painter = TextPainter(
              text: TextSpan(
                text: label,
                style: baseBodyStyle?.merge(
                  AtmaType.forText(
                    label,
                    _dockLabelStyle(
                      context,
                      large: large,
                      selected: index != 2 && selected == index,
                    ),
                  ),
                ),
              ),
              textDirection: textDirection,
              textScaler: textScaler,
              locale: locale,
              maxLines: large ? 2 : 1,
              ellipsis: '…',
            )..layout(maxWidth: labelWidth);
            final reservedHeight = index == 2
                ? (large ? 36.0 : 38.0) + (large ? 0.0 : 1.0)
                : (large ? 23.0 : 22.0) + 3.0;
            measuredHeight = math.max(
              measuredHeight,
              (reservedHeight + painter.height).ceilToDouble(),
            );
            painter.dispose();
          }
          if (_heightCache.length >= 24) {
            _heightCache.clear();
          }
          _heightCache[cacheKey] = measuredHeight;
          height = measuredHeight;
        }
        return RepaintBoundary(
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: SizedBox(
                height: height + topInset + bottomInset,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      top: topInset,
                      child: ClipPath(
                        key: const ValueKey('navigation-dock-center-cradle'),
                        clipper: const _NavigationDockClipper(),
                        clipBehavior: Clip.antiAlias,
                        child: AtmaGlass(
                          key: const ValueKey('tonal-navigation-dock'),
                          radius: 0,
                          border: false,
                          tint: dark ? AtmaColors.navDark : AtmaColors.navLight,
                          fillOpacity: 1.0,
                          blurBackground: false,
                          shadow: false,
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(6, topInset, 6, bottomInset),
                      child: Row(
                        children: [
                          for (var index = 0; index < entries.length; index++)
                            Expanded(
                              child: IgnorePointer(
                                // The label remains a hit target below the raised
                                // medallion, including at accessibility text sizes.
                                ignoring: false,
                                child: _DockDestination(
                                  key: ValueKey('dock-destination-$index'),
                                  label: entries[index].$3,
                                  icon: entries[index].$1,
                                  selectedIcon: entries[index].$2,
                                  selected: index != 2 && selected == index,
                                  centerAction: index == 2,
                                  large: large,
                                  notificationCount: index == 4
                                      ? sanghaUnreadCount
                                      : 0,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    entries[index].$4();
                                  },
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Positioned.fill(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: SizedBox(
                          width: 58,
                          height: 58,
                          child: _AcharyaMedallionButton(onTap: entries[2].$4),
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

TextStyle _dockLabelStyle(
  BuildContext context, {
  required bool large,
  required bool selected,
}) {
  final primary = AtmaColors.accent(context);
  final muted = AtmaColors.muted(context);
  return TextStyle(
    fontSize: large ? 10 : 10.5,
    height: 1.05,
    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
    color: selected ? primary : muted,
  );
}

/// Matches a bottom-app-bar cradle: gently eased shoulders flow tangentially
/// into the circular opening instead of meeting it at sharp intersection
/// points. The host keeps broad top corners and continues through the device's
/// bottom safe area.
class _NavigationDockClipper extends CustomClipper<Path> {
  const _NavigationDockClipper();

  static const double _topCornerRadius = 32;
  static const double _cradleRadius = 34;
  static const double _cradleCenterY = 0;

  static final Map<Size, Path> _pathCache = <Size, Path>{};

  static Path pathFor(Size size) {
    final cached = _pathCache[size];
    if (cached != null) return cached;
    final host = Offset.zero & size;
    final roundedHost = Path()
      ..addRRect(
        RRect.fromRectAndCorners(
          host,
          topLeft: const Radius.circular(_topCornerRadius),
          topRight: const Radius.circular(_topCornerRadius),
        ),
      );
    final guest = Rect.fromCircle(
      center: Offset(size.width / 2, _cradleCenterY),
      radius: _cradleRadius,
    );
    final smoothlyNotchedHost = const CircularNotchedRectangle().getOuterPath(
      host,
      guest,
    );
    final path = Path.combine(
      PathOperation.intersect,
      roundedHost,
      smoothlyNotchedHost,
    );
    if (_pathCache.length >= 8) {
      _pathCache.clear();
    }
    _pathCache[size] = path;
    return path;
  }

  @override
  Path getClip(Size size) => pathFor(size);

  @override
  bool shouldReclip(_NavigationDockClipper oldClipper) => false;
}

class _DockDestination extends StatelessWidget {
  const _DockDestination({
    super.key,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.selected,
    required this.centerAction,
    required this.large,
    this.notificationCount = 0,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;
  final bool centerAction;
  final bool large;
  final int notificationCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final selectedColor = AtmaColors.accent(context);
    final unselectedColor = AtmaColors.muted(context);
    final displayLabel = label.split('\n').first;
    return Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: notificationCount > 0
          ? '${label.replaceAll('\n', ', ')}, $notificationCount unread notifications'
          : label.replaceAll('\n', ', '),
      child: AtmaPressable(
        radius: 100,
        pressedScale: centerAction ? 1.075 : .93,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: centerAction
                ? null
                : ValueKey('dock-hit-${label.split('\n').first}'),
            onTap: onTap,
            customBorder: const StadiumBorder(),
            overlayColor: centerAction
                ? const WidgetStatePropertyAll(Colors.transparent)
                : WidgetStatePropertyAll(
                    selectedColor.withValues(alpha: dark ? .12 : .08),
                  ),
            splashColor: centerAction ? Colors.transparent : null,
            highlightColor: centerAction ? Colors.transparent : null,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (centerAction)
                  SizedBox(
                    height: large ? 36 : 38,
                    child: const SizedBox.shrink(),
                  )
                else
                  AnimatedScale(
                    scale: selected ? 1.06 : 1,
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 190),
                    curve: Curves.easeOutBack,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        AnimatedSwitcher(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 180),
                          child: Icon(
                            selected ? selectedIcon : icon,
                            key: ValueKey(selected),
                            size: large ? 23 : 22,
                            color: selected ? selectedColor : unselectedColor,
                          ),
                        ),
                        if (notificationCount > 0)
                          Positioned(
                            key: const ValueKey('sangha-unread-badge'),
                            top: -7,
                            right: -12,
                            child: _DockNotificationBadge(
                              count: notificationCount,
                            ),
                          ),
                      ],
                    ),
                  ),
                SizedBox(height: centerAction ? (large ? 0 : 1) : 3),
                AtmaText(
                  displayLabel,
                  textAlign: TextAlign.center,
                  maxLines: large ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: _dockLabelStyle(
                    context,
                    large: large,
                    selected: selected,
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

class _DockNotificationBadge extends StatelessWidget {
  const _DockNotificationBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final label = count > 99 ? '99+' : '$count';
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        key: const ValueKey('sangha-unread-count'),
        constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
        padding: EdgeInsets.symmetric(horizontal: label.length > 1 ? 4 : 0),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: scheme.error,
          shape: label.length == 1 ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: label.length == 1 ? null : BorderRadius.circular(9),
          border: Border.all(color: scheme.surface, width: 1.5),
        ),
        child: Text(
          label,
          maxLines: 1,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            color: scheme.onError,
            fontSize: 10,
            height: 1,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _AcharyaMedallion extends StatelessWidget {
  const _AcharyaMedallion();
  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      key: const ValueKey('acharya-medallion'),
      duration: const Duration(milliseconds: 200),
      width: 58,
      height: 58,
      padding: const EdgeInsets.all(6),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AtmaColors.elevatedDark,
      ),
      child: Image.asset(
        'assets/branding/logo_mark_transparent.webp',
        key: const ValueKey('acharya-transparent-logo'),
        fit: BoxFit.contain,
        cacheWidth: (58 * MediaQuery.devicePixelRatioOf(context)).round(),
        semanticLabel: context.tr('AI Acharya'),
      ),
    );
  }
}

class _AcharyaMedallionButton extends StatelessWidget {
  const _AcharyaMedallionButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AtmaPressable(
    radius: 100,
    pressedScale: 1.075,
    child: ClipOval(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const ValueKey('dock-hit-AI Acharya'),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          customBorder: const CircleBorder(),
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          child: const _AcharyaMedallion(),
        ),
      ),
    ),
  );
}

Future<T?> showGlassBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  BoxConstraints? constraints,
  Color? backgroundColor,
  ShapeBorder? shape,
}) => material.showModalBottomSheet<T>(
  context: context,
  isScrollControlled: isScrollControlled,
  constraints: constraints,
  backgroundColor: Colors.transparent,
  showDragHandle: false,
  barrierColor: Colors.black.withValues(alpha: .48),
  builder: (sheet) => AtmaGlass(
    key: const ValueKey('opaque-bottom-sheet-surface'),
    radius: AtmaTokens.radiusSheet,
    dense: true,
    includeGradient: false,
    tint: (backgroundColor != null && backgroundColor != Colors.transparent)
        ? backgroundColor
        : (Theme.of(sheet).brightness == Brightness.dark
              ? AtmaColors.elevatedDark
              : AtmaColors.elevatedLight),
    fillOpacity: 1.0,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 10),
          child: Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: Theme.of(sheet).colorScheme.onSurfaceVariant
                  .withValues(alpha: .55),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        Flexible(
          fit: FlexFit.loose,
          child: Material(
            type: MaterialType.transparency,
            child: builder(sheet),
          ),
        ),
      ],
    ),
  ),
);

Future<T?> showGlassDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) => material.showDialog<T>(
  context: context,
  barrierColor: Colors.black.withValues(alpha: .48),
  barrierDismissible: barrierDismissible,
  builder: builder,
);

class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 40});
  final double size;
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.tr('ĀtmaDīpa logo'),
      image: true,
      child: SizedBox(
        width: size,
        height: size,
        child: ClipOval(child: BrandLogoArtwork(size: size)),
      ),
    );
  }
}

class BrandLogoArtwork extends StatelessWidget {
  const BrandLogoArtwork({
    super.key,
    this.size,
    this.fit = BoxFit.contain,
    this.semanticLabel,
    this.imageKey,
  });

  final double? size;
  final BoxFit fit;
  final String? semanticLabel;
  final Key? imageKey;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final targetPixels = size == null
        ? null
        : (size! * MediaQuery.devicePixelRatioOf(context)).round();
    return Image.asset(
      isDark
          ? 'assets/branding/logo_round_dark_opt.png'
          : 'assets/branding/logo_round_opt.png',
      key: imageKey,
      width: size,
      height: size,
      cacheWidth: targetPixels,
      cacheHeight: targetPixels,
      fit: fit,
      semanticLabel: semanticLabel,
    );
  }
}

class PageHeader extends StatelessWidget implements PreferredSizeWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.onBack,
    this.actions = const [],
    this.logo = true,
  });
  final String title;
  final VoidCallback? onBack;
  final List<Widget> actions;
  final bool logo;
  @override
  Size get preferredSize => const Size.fromHeight(56);
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AppBar(
      backgroundColor: dark
          ? AtmaColors.canvasDarkEdge
          : AtmaColors.canvasLight,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 56,
      automaticallyImplyLeading: false,
      leading: onBack == null
          ? null
          : IconButton(
              tooltip: context.tr('Back'),
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back_rounded),
            ),
      titleSpacing: onBack == null ? 16 : 0,
      title: Row(
        children: [
          if (logo) ...[const BrandLogo(size: 30), const SizedBox(width: 10)],
          Expanded(
            child: AtmaText(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontSize: 17,
                height: 1.25,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      actions: actions,
    );
  }
}

class ContentList extends StatefulWidget {
  const ContentList({
    super.key,
    required List<Widget> this.children,
    this.controller,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 32),
    this.cacheExtent = 1000.0,
    this.physics,
    this.pageStorageKey,
    this.reverse = false,
    this.nestedScrollBody = false,
  }) : itemBuilder = null,
       itemCount = null,
       addAutomaticKeepAlives = true;

  /// Lazy-building variant backed by [SliverList.builder] / [ListView.builder]
  /// so long scrollable screens avoid instantiating offscreen rows upfront.
  const ContentList.builder({
    super.key,
    required NullableIndexedWidgetBuilder this.itemBuilder,
    required int this.itemCount,
    this.controller,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 32),
    this.cacheExtent = 1000.0,
    this.physics,
    this.pageStorageKey,
    this.reverse = false,
    this.nestedScrollBody = false,
    this.addAutomaticKeepAlives = false,
  }) : children = null;

  final bool reverse;
  final bool nestedScrollBody;
  final List<Widget>? children;
  final NullableIndexedWidgetBuilder? itemBuilder;
  final int? itemCount;
  final bool addAutomaticKeepAlives;
  final ScrollController? controller;
  final EdgeInsets padding;
  final double? cacheExtent;
  final ScrollPhysics? physics;
  final PageStorageKey<String>? pageStorageKey;

  @override
  State<ContentList> createState() => _ContentListState();
}

class _ContentListState extends State<ContentList> {
  ScrollController? _internalController;
  ScrollController get _effectiveController =>
      widget.controller ?? (_internalController ??= ScrollController());

  @override
  void dispose() {
    _internalController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final builder = widget.itemBuilder;
    if (widget.nestedScrollBody) {
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: CustomScrollView(
            key: widget.pageStorageKey,
            reverse: widget.reverse,
            physics: widget.physics ?? AtmaScrollPhysics.elastic,
            scrollCacheExtent: widget.cacheExtent != null
                ? ScrollCacheExtent.pixels(widget.cacheExtent!)
                : const ScrollCacheExtent.pixels(450),
            slivers: [
              SliverOverlapInjector(
                handle: NestedScrollView.sliverOverlapAbsorberHandleFor(
                  context,
                ),
              ),
              SliverPadding(
                padding: widget.padding,
                sliver: builder != null
                    ? SliverList.builder(
                        itemCount: widget.itemCount,
                        itemBuilder: builder,
                        addAutomaticKeepAlives: widget.addAutomaticKeepAlives,
                        addRepaintBoundaries: true,
                      )
                    : SliverList(
                        delegate: SliverChildListDelegate(
                          widget.reverse
                              ? widget.children!.reversed.toList()
                              : widget.children!,
                        ),
                      ),
              ),
            ],
          ),
        ),
      );
    }
    if (builder != null) {
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: ListView.builder(
            key: widget.pageStorageKey,
            reverse: widget.reverse,
            controller: _effectiveController,
            physics: widget.physics ?? AtmaScrollPhysics.elastic,
            padding: widget.padding,
            scrollCacheExtent: widget.cacheExtent != null
                ? ScrollCacheExtent.pixels(widget.cacheExtent!)
                : const ScrollCacheExtent.pixels(450),
            itemCount: widget.itemCount,
            itemBuilder: builder,
            addAutomaticKeepAlives: widget.addAutomaticKeepAlives,
            addRepaintBoundaries: true,
          ),
        ),
      );
    }
    final items = widget.children!;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780),
        child: ListView(
          key: widget.pageStorageKey,
          reverse: widget.reverse,
          controller: _effectiveController,
          physics: widget.physics ?? AtmaScrollPhysics.elastic,
          padding: widget.padding,
          scrollCacheExtent: widget.cacheExtent != null
              ? ScrollCacheExtent.pixels(widget.cacheExtent!)
              : const ScrollCacheExtent.pixels(1000),
          children: widget.reverse ? items.reversed.toList() : items,
        ),
      ),
    );
  }
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.onTap,
    this.tinted = false,
    this.tone,
    this.divine = false,
  });
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final bool tinted;
  final AtmaTone? tone;
  final bool divine;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final card = GlassCard(
      dense: tone != null,
      elevation: 0,
      color:
          tone?.surface(context) ??
          (tinted
              ? (dark ? AtmaColors.accentTintDark : AtmaColors.accentTintLight)
              : null),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AtmaTokens.radiusLg),
      ),
      clipBehavior: onTap == null ? Clip.none : Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(
              onTap: onTap,
              child: Padding(padding: padding, child: child),
            ),
    );
    if (onTap == null) return card;
    return AtmaPressable(
      enabled: true,
      radius: AtmaTokens.radiusLg,
      child: card,
    );
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(
    this.title, {
    super.key,
    this.tone,
    this.padding,
    this.trailing,
  });
  final String title;
  final AtmaTone? tone;
  final EdgeInsetsGeometry? padding;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final labelContent = AtmaText(
      title,
      uppercase: true,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        letterSpacing: 0.8,
        fontWeight: FontWeight.w700,
        fontSize: 15,
        color: AtmaColors.muted(context),
      ),
    );

    return Padding(
      padding: padding ?? const EdgeInsets.only(top: 22, bottom: 10),
      child: trailing == null
          ? labelContent
          : Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Flexible(child: labelContent),
                trailing!,
              ],
            ),
    );
  }
}

class Tag extends StatelessWidget {
  const Tag(this.label, {super.key, this.icon, this.tone});
  final String label;
  final IconData? icon;
  final AtmaTone? tone;
  @override
  Widget build(BuildContext context) {
    final bg = tone?.badgeMass(context) ?? AtmaColors.badgeMass(context);
    final fg = tone == AtmaTone.contemplation
        ? AtmaColors.touchUpTintText(context)
        : (tone?.accent(context) ?? Theme.of(context).colorScheme.primary);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: AtmaText(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Genuine Vedic book thumbnail with realistic 3D spine and shadow.
class BookThumbnail extends StatelessWidget {
  const BookThumbnail({
    super.key,
    required this.assetPath,
    this.width = 80,
    this.height,
    this.fallbackSymbol = 'ॐ',
    this.fallbackTitle = '',
    this.elevation = 6,
    this.showSpine = true,
    this.borderRadius,
  });

  final String assetPath;
  final double width;
  final double? height;
  final String fallbackSymbol;
  final String fallbackTitle;
  final double elevation;
  final bool showSpine;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final computedHeight = height ?? (width * 1.45);
    final radius =
        borderRadius ??
        const BorderRadius.only(
          topLeft: Radius.circular(3),
          bottomLeft: Radius.circular(3),
          topRight: Radius.circular(7),
          bottomRight: Radius.circular(7),
        );

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return RepaintBoundary(
      child: Container(
        width: width,
        height: computedHeight,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E140F) : const Color(0xFFF3ECE4),
          borderRadius: radius,
          boxShadow: elevation > 0
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.6 : 0.28),
                    blurRadius: elevation * 1.6,
                    offset: Offset(elevation * 0.35, elevation * 0.65),
                    spreadRadius: -elevation * 0.15,
                  ),
                  BoxShadow(
                    color: AtmaColors.gold.withValues(
                      alpha: isDark ? 0.18 : 0.1,
                    ),
                    blurRadius: 1,
                    offset: const Offset(0, 0),
                    spreadRadius: 0.5,
                  ),
                ]
              : null,
        ),
        child: RepaintBoundary(
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // 1. Genuine Book Cover Art or Elegant Vedic Placeholder
                if (CloudAssetManager.instance.getCachedFile(assetPath) != null)
                  _buildCoverContent(context, width, computedHeight, 0)
                else
                  ValueListenableBuilder<int>(
                    valueListenable: CloudAssetManager.instance.assetRevision,
                    builder: (context, rev, _) =>
                        _buildCoverContent(context, width, computedHeight, rev),
                  ),

                // 2. Realistic 3D Left Spine Lighting
                if (showSpine)
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: math.max(6.0, width * 0.085),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            Colors.black.withValues(alpha: 0.65),
                            Colors.white.withValues(alpha: 0.22),
                            Colors.white.withValues(alpha: 0.03),
                            Colors.black.withValues(alpha: 0.40),
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.22, 0.45, 0.85, 1.0],
                        ),
                      ),
                    ),
                  ),

                // 3. Subtle Right Edge Page Rim
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  width: 1.5,
                  child: Container(color: Colors.white.withValues(alpha: 0.18)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String get effectiveFallbackTitle {
    if (fallbackTitle.isNotEmpty) return fallbackTitle;
    final file = assetPath.split('/').last.split('.').first;
    if (file.isEmpty || file == 'cover_default') return '';
    return file
        .replaceAll('category_', '')
        .split('_')
        .map(
          (s) => s.isNotEmpty ? '${s[0].toUpperCase()}${s.substring(1)}' : '',
        )
        .join(' ');
  }

  Widget _buildCoverContent(BuildContext context, double w, double h, int rev) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cWidth = (w * dpr).round();
    final cHeight = (h * dpr).round();

    Widget decodeBackdrop(BuildContext ctx) =>
        AtmaImageSurfacePlaceholder(width: w, height: h);

    // 1. Check local device cache filesystem (already existence-verified/memoized)
    final cached = CloudAssetManager.instance.getCachedFile(assetPath);
    if (cached != null) {
      return Image.file(
        cached,
        key: ValueKey('file:${cached.path}#$rev'),
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        cacheWidth: cWidth,
        cacheHeight: cHeight,
        gaplessPlayback: true,
        frameBuilder: (ctx, child, frame, sync) => atmaImageFrameTransition(
          context: ctx,
          child: child,
          frame: frame,
          wasSynchronouslyLoaded: sync,
          placeholder: decodeBackdrop,
        ),
        errorBuilder: (context, error, stackTrace) {
          CloudAssetManager.instance.invalidateCachedFile(assetPath);
          return _buildPlaceholder(context, w, h);
        },
      );
    }

    // 2. Network URL — cache in App Data in the background for future offline opens
    if (assetPath.startsWith('http://') || assetPath.startsWith('https://')) {
      CloudAssetManager.instance.cacheAssetInBackground(assetPath);
      return Image.network(
        assetPath,
        key: ValueKey('net:$assetPath#$rev'),
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        cacheWidth: cWidth,
        cacheHeight: cHeight,
        gaplessPlayback: true,
        loadingBuilder: (context, child, loadingProgress) =>
            loadingProgress == null
            ? child
            : AtmaBookCoverSkeleton(width: w, height: h, radius: 0),
        frameBuilder: (ctx, child, frame, sync) => atmaImageFrameTransition(
          context: ctx,
          child: child,
          frame: frame,
          wasSynchronouslyLoaded: sync,
          placeholder: decodeBackdrop,
        ),
        errorBuilder: (context, error, stackTrace) {
          CloudAssetManager.instance.invalidateCachedFile(assetPath);
          return _buildPlaceholder(context, w, h);
        },
      );
    }

    // 3. Bundled or local workspace asset (debug/tests only; release reads cached cloud files)
    final isDeclaredAvailable = BookCoverRegistry.isAssetAvailable(assetPath);
    if (isDeclaredAvailable &&
        !kIsWeb &&
        (kDebugMode || io.Platform.environment.containsKey('FLUTTER_TEST'))) {
      final resolvedPath = BookCoverRegistry.resolveCoverPath(assetPath);
      if (resolvedPath.isNotEmpty) {
        final diskFile = io.File(resolvedPath);
        if (diskFile.existsSync()) {
          return Image.file(
            diskFile,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            cacheWidth: cWidth,
            cacheHeight: cHeight,
            gaplessPlayback: true,
            frameBuilder: (ctx, child, frame, sync) => atmaImageFrameTransition(
              context: ctx,
              child: child,
              frame: frame,
              wasSynchronouslyLoaded: sync,
              placeholder: decodeBackdrop,
            ),
            errorBuilder: (context, error, stackTrace) =>
                _buildPlaceholder(context, w, h),
          );
        }
      }
    }
    if (!isDeclaredAvailable &&
        !kIsWeb &&
        io.Platform.environment.containsKey('FLUTTER_TEST')) {
      return _buildPlaceholder(context, w, h);
    }

    // 4. Remote cloud asset fallback (cache to App Data in background)
    CloudAssetManager.instance.cacheAssetInBackground(assetPath);
    final cloudUrl = CloudAssetManager.instance.getCloudUrl(assetPath);
    return Image.network(
      cloudUrl,
      key: ValueKey('cloud:$cloudUrl#$rev'),
      fit: BoxFit.cover,
      alignment: Alignment.topCenter,
      cacheWidth: cWidth,
      cacheHeight: cHeight,
      gaplessPlayback: true,
      loadingBuilder: (context, child, loadingProgress) =>
          loadingProgress == null
          ? child
          : AtmaBookCoverSkeleton(width: w, height: h, radius: 0),
      frameBuilder: (ctx, child, frame, sync) => atmaImageFrameTransition(
        context: ctx,
        child: child,
        frame: frame,
        wasSynchronouslyLoaded: sync,
        placeholder: decodeBackdrop,
      ),
      errorBuilder: (context, error, stackTrace) =>
          _buildPlaceholder(context, w, h),
    );
  }

  Widget _buildPlaceholder(BuildContext context, double w, double h) {
    final title = effectiveFallbackTitle;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF8C2C16), // Terracotta
            Color(0xFF54180A), // Deep brick
            Color(0xFF220803), // Night clay
          ],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Center symbol and title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  fallbackSymbol.isNotEmpty ? fallbackSymbol : 'ॐ',
                  style: TextStyle(
                    fontFamily: 'NotoSerifDevanagari',
                    fontSize: (w * 0.32).clamp(10.0, 48.0),
                    color: AtmaColors.gold,
                    fontWeight: FontWeight.bold,
                    shadows: [
                      Shadow(
                        color: Colors.black.withValues(alpha: 0.65),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
                if (title.isNotEmpty && w >= 36) ...[
                  SizedBox(height: (w * 0.04).clamp(2.0, 8.0)),
                  Text(
                    title,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: (w * 0.11).clamp(9.0, 15.0),
                      color: Colors.white.withValues(alpha: 0.95),
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                      shadows: [
                        Shadow(
                          color: Colors.black.withValues(alpha: 0.7),
                          blurRadius: 3,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Book card displaying a 3D book thumbnail with title, subtitle, and badges below it.
class BookCard extends StatelessWidget {
  const BookCard({
    super.key,
    required this.coverAssetPath,
    required this.title,
    this.subtitle,
    this.badge,
    this.fallbackSymbol = 'ॐ',
    required this.onTap,
    this.width = 112,
    this.coverHeight,
    this.heroTag,
  });

  final String coverAssetPath;
  final String title;
  final String? subtitle;
  final String? badge;
  final String fallbackSymbol;
  final VoidCallback onTap;
  final double width;
  final double? coverHeight;
  final String? heroTag;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final thumbnail = BookThumbnail(
      assetPath: coverAssetPath,
      width: width - 6,
      height: coverHeight ?? ((width - 6) * 1.45),
      fallbackSymbol: fallbackSymbol,
      fallbackTitle: title,
      elevation: 7,
    );

    return Semantics(
      button: true,
      label: title,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                thumbnail,
                const SizedBox(height: 10),
                AtmaText(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  translate: false,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    height: 1.25,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  AtmaText(
                    subtitle!,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    translate: false,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AtmaColors.muted(context),
                      fontSize: 11,
                    ),
                  ),
                ],
                if (badge != null && badge!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer.withValues(
                        alpha: 0.5,
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: AtmaText(
                      badge!,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ScriptureTile extends StatelessWidget {
  const ScriptureTile({
    super.key,
    required this.scripture,
    required this.catalog,
    required this.onTap,
  });
  final Scripture scripture;
  final ContentCatalog catalog;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Panel(
    onTap: onTap,
    padding: const EdgeInsets.all(12),
    child: Row(
      children: [
        BookThumbnail(
          assetPath: scripture.coverAssetPath,
          width: 50,
          height: 72,
          elevation: 3.5,
          fallbackSymbol: scripture.symbol,
          fallbackTitle: scripture.latinMonogram,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AtmaText(
                context.appLanguage == AppLanguage.english
                    ? scripture.title
                    : scripture.sanskrit,
                translate: false,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              if (context.appLanguage == AppLanguage.english &&
                  scripture.sanskrit.isNotEmpty) ...[
                const SizedBox(height: 2),
                AtmaText(
                  scripture.sanskrit,
                  translate: false,
                  style: TextStyle(
                    fontSize: 12,
                    color: AtmaColors.muted(context),
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  Tag(
                    '${catalog.mainChapterCountFor(scripture.id)} ch · ${catalog.mainVerseCountFor(scripture.id)} v',
                  ),
                  if (scripture.origin.isNotEmpty) Tag(scripture.origin),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        const Icon(Icons.chevron_right_rounded),
      ],
    ),
  );
}

class PassageTile extends StatelessWidget {
  const PassageTile({
    super.key,
    required this.passage,
    required this.app,
    this.onTap,
    this.showSave = true,
  });
  final Passage passage;
  final AppController app;
  final VoidCallback? onTap;
  final bool showSave;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Panel(
      onTap: onTap ?? () => app.openPassage(passage.id),
      tone: AtmaTone.scripture,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BookThumbnail(
                assetPath: app.catalog
                    .scripture(passage.scriptureId)
                    .coverAssetPath,
                width: 22,
                height: 32,
                elevation: 1.5,
                showSpine: false,
                fallbackSymbol: app.catalog
                    .scripture(passage.scriptureId)
                    .symbol,
                fallbackTitle: app.catalog
                    .scripture(passage.scriptureId)
                    .latinMonogram,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AtmaText(
                  '${app.catalog.scripture(passage.scriptureId).title} · ${passage.location}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
              if (showSave)
                IconButton(
                  tooltip: app.savedIds.contains(passage.id)
                      ? context.tr('Remove bookmark')
                      : context.tr('Save verse'),
                  onPressed: () => app.toggleSaved(passage.id),
                  icon: Icon(
                    app.savedIds.contains(passage.id)
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    size: 21,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 5),
          AtmaText(
            passage.original,
            translate: false,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AtmaType.scripture(size: 17, height: 1.45),
          ),
          const SizedBox(height: 9),
          AtmaText(
            passage.meaningFor(app.readingLanguage.code),
            translate: false,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: AtmaColors.muted(context), height: 1.5),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              AtmaText(
                'Read in context',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 5),
              Icon(
                Icons.arrow_forward_rounded,
                size: 15,
                color: Theme.of(context).colorScheme.primary,
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

void showMessage(
  BuildContext context,
  String message, {
  bool translate = true,
  IconData? icon,
  String? actionLabel,
  VoidCallback? onAction,
  Duration? duration,
}) => AtmaToastController.instance.show(
  context,
  message,
  translate: translate,
  icon: icon,
  actionLabel: actionLabel,
  onAction: onAction,
  duration: duration,
);

void dismissMessage() => AtmaToastController.instance.dismiss();

Future<void> sharePassage(
  BuildContext context,
  Passage verse, {
  bool contemplationOnly = false,
  String readingLanguage = 'en',
}) async {
  final box = context.findRenderObject() as RenderBox?;
  await SharePlus.instance.share(
    ShareParams(
      text: contemplationOnly
          ? '${verse.reference}\n\n${verse.contemplationFor(readingLanguage)}\n\n— ĀtmaDīpa · Light Yourself'
          : '${verse.reference}\n\n${verse.original}\n\n${verse.meaningFor(readingLanguage)}\n\n— ĀtmaDīpa · Light Yourself',
      sharePositionOrigin: box == null
          ? null
          : box.localToGlobal(Offset.zero) & box.size,
    ),
  );
}

Future<void> shareWord(BuildContext context, Json word) async {
  final box = context.findRenderObject() as RenderBox?;
  await SharePlus.instance.share(
    ShareParams(
      text:
          '${word['sanskritWord']} (${word['transliteration']})\n\n'
          '${word['literalMeaning']}\n\n'
          'Vedantic Meaning:\n${word['vedanticMeaning']}\n\n'
          'Root: ${word['rootAndBreakdown']}\n\n'
          '— Vedānta Śabdāvalī · ĀtmaDīpa',
      sharePositionOrigin: box == null
          ? null
          : box.localToGlobal(Offset.zero) & box.size,
    ),
  );
}

Future<void> showSizePicker(BuildContext context, AppController app) =>
    showGlassBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .9,
      ),
      builder: (sheet) => AnimatedBuilder(
        animation: Listenable.merge([app, AtmaType.pendingFontVersion]),
        builder: (context, _) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AtmaText(
                  'Sanskrit shloka size',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 7),
                AtmaText(
                  'Only the original Sanskrit verse changes.',
                  style: TextStyle(color: AtmaColors.muted(context)),
                ),
                const SizedBox(height: 20),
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
                const SizedBox(height: 23),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'अयमात्मा ब्रह्म',
                        locale: const Locale('sa'),
                        textAlign: TextAlign.center,
                        style: AtmaType.scripture(
                          fontName: app.sanskritFont,
                          size: 22 * app.fontScale,
                          height: 1.45,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        app.sanskritFont,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: AtmaColors.muted(context),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 15),
                Center(
                  child: TextButton.icon(
                    onPressed: () {
                      Navigator.pop(sheet);
                      app.openSettings(section: 'font_size');
                    },
                    icon: const Icon(Icons.tune_rounded, size: 16),
                    label: const AtmaText('Manage size in Settings'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

class SanskritFontOption {
  const SanskritFontOption({
    required this.name,
    required this.title,
    required this.sanskritSample,
    required this.aesthetic,
    this.category = 'Classical Serif',
    this.isBundled = false,
  });

  final String name;
  final String title;
  final String sanskritSample;
  final String aesthetic;
  final String category;
  final bool isBundled;
}

const popularSanskritFonts = [
  SanskritFontOption(
    name: 'Noto Serif Devanagari',
    title: 'Noto Serif Devanagari (Default)',
    sanskritSample: 'सत्यमेव जयते नानृतम्',
    aesthetic: 'वैदिक · Ancient Classical Inscription Serif',
    category: 'Classical Serif',
    isBundled: true,
  ),
  SanskritFontOption(
    name: 'Tiro Devanagari Sanskrit',
    title: 'Tiro Devanagari Sanskrit',
    sanskritSample: 'तत्त्वमसि श्वेतकेतो',
    aesthetic: 'स्वर · Vedic Accents & Chanting Ligatures',
    category: 'Classical Serif',
  ),
  SanskritFontOption(
    name: 'Tiro Devanagari Hindi',
    title: 'Tiro Devanagari Hindi',
    sanskritSample: 'असतो मा सद्गमय',
    aesthetic: 'ग्रन्थ · Traditional Literary Book Press',
    category: 'Classical Serif',
  ),
  SanskritFontOption(
    name: 'Tiro Devanagari Marathi',
    title: 'Tiro Devanagari Marathi',
    sanskritSample: 'तमसो मा ज्योतिर्गमय',
    aesthetic: 'भाष्य · Crisp Commentary & Bhashya Serif',
    category: 'Classical Serif',
  ),
  SanskritFontOption(
    name: 'Sahitya',
    title: 'Sahitya',
    sanskritSample: 'मृत्योर्मा अमृतं गमय',
    aesthetic: 'साहित्य · Elegant Poetic Kavya Typeface',
    category: 'Classical Serif',
  ),
  SanskritFontOption(
    name: 'Martel',
    title: 'Martel',
    sanskritSample: 'सर्वं खल्विदं ब्रह्म',
    aesthetic: 'शास्त्रीय · Scholarly Vedanta Publishing',
    category: 'Classical Serif',
  ),
  SanskritFontOption(
    name: 'Rozha One',
    title: 'Rozha One',
    sanskritSample: 'ॐ पूर्णमदः पूर्णमिदम्',
    aesthetic: 'राजसी · Regal Temple Calligraphy',
    category: 'Calligraphic',
  ),
  SanskritFontOption(
    name: 'Yatra One',
    title: 'Yatra One',
    sanskritSample: 'अहं ब्रह्मास्मीति',
    aesthetic: 'प्राचीन · Hand-carved Woodblock Manuscript',
    category: 'Calligraphic',
  ),
  SanskritFontOption(
    name: 'Amita',
    title: 'Amita',
    sanskritSample: 'ईशावास्यमिदं सर्वम्',
    aesthetic: 'सुलेख · Flowing Sacred Manuscript Script',
    category: 'Calligraphic',
  ),
  SanskritFontOption(
    name: 'Gotu',
    title: 'Gotu',
    sanskritSample: 'प्रज्ञानं ब्रह्म',
    aesthetic: 'कमल · Classical Reed-pen Nib',
    category: 'Calligraphic',
  ),
  SanskritFontOption(
    name: 'Eczar',
    title: 'Eczar',
    sanskritSample: 'अयमात्मा ब्रह्म',
    aesthetic: 'पुराण · Monumental Epic Chiselled Serif',
    category: 'Classical Serif',
  ),
  SanskritFontOption(
    name: 'Kurale',
    title: 'Kurale',
    sanskritSample: 'नेति नेति इति श्रुतिः',
    aesthetic: 'काव्य · Graceful Lyric Curl Serif',
    category: 'Calligraphic',
  ),
  SanskritFontOption(
    name: 'Halant',
    title: 'Halant',
    sanskritSample: 'योगः कर्मसु कौशलम्',
    aesthetic: 'उपनिषद् · Warm Humanist Book Serif',
    category: 'Classical Serif',
  ),
  SanskritFontOption(
    name: 'Karma',
    title: 'Karma',
    sanskritSample: 'समत्वं योग उच्यते',
    aesthetic: 'संहिता · Balanced Long-Form Shastra Serif',
    category: 'Classical Serif',
  ),
  SanskritFontOption(
    name: 'Vesper Libre',
    title: 'Vesper Libre',
    sanskritSample: 'ब्रह्म सत्यं जगन्मिथ्या',
    aesthetic: 'ध्यान · Contemplative Old-Style Serif',
    category: 'Classical Serif',
  ),
  SanskritFontOption(
    name: 'Laila',
    title: 'Laila',
    sanskritSample: 'आत्मा वा अरे द्रष्टव्यः',
    aesthetic: 'ललित · Soft Rounded Classical Stroke',
    category: 'Calligraphic',
  ),
  SanskritFontOption(
    name: 'Sura',
    title: 'Sura',
    sanskritSample: 'श्रोतव्यो मन्तव्यो निदिध्यासितव्यः',
    aesthetic: 'सूत्र · Sturdy Sutra & Karika Serif',
    category: 'Classical Serif',
  ),
  SanskritFontOption(
    name: 'Glegoo',
    title: 'Glegoo',
    sanskritSample: 'एकं सद्विप्रा बहुधा वदन्ति',
    aesthetic: 'स्पष्ट · Clean Slab-Inspired Verse Type',
    category: 'Classical Serif',
  ),
  SanskritFontOption(
    name: 'Arya',
    title: 'Arya',
    sanskritSample: 'उत्तिष्ठत जाग्रत प्राप्य वरान्निबोधत',
    aesthetic: 'आर्य · Bold Dual-Stroke Temple Banner',
    category: 'Calligraphic',
  ),
  SanskritFontOption(
    name: 'Kalam',
    title: 'Kalam',
    sanskritSample: 'श्रद्धावान् लभते ज्ञानम्',
    aesthetic: 'लेखनी · Natural Acharyic Pen Script',
    category: 'Calligraphic',
  ),
  SanskritFontOption(
    name: 'Ranga',
    title: 'Ranga',
    sanskritSample: 'शिवोऽहं शिवोऽहम्',
    aesthetic: 'छन्द · Expressive Brush Calligraphic',
    category: 'Calligraphic',
  ),
  SanskritFontOption(
    name: 'Khand',
    title: 'Khand',
    sanskritSample: 'तत्सदिति निर्देशो ब्रह्मणः',
    aesthetic: 'आधुनिक · Compact Geometric Devanagari',
    category: 'Modern Sans',
  ),
  SanskritFontOption(
    name: 'Anek Devanagari',
    title: 'Anek Devanagari',
    sanskritSample: 'न जायते म्रियते वा कदाचित्',
    aesthetic: 'नवीन · Contemporary Variable Sans',
    category: 'Modern Sans',
  ),
  SanskritFontOption(
    name: 'Noto Sans Devanagari',
    title: 'Noto Sans Devanagari',
    sanskritSample: 'शान्तिः शान्तिः शान्तिः',
    aesthetic: 'सरल · Modern High-Clarity Sans',
    category: 'Modern Sans',
    isBundled: true,
  ),
];

Future<void> showSanskritFontPicker(BuildContext context, AppController app) {
  AtmaType.clearFailedFontCache();
  var selectedCategory = 'All';
  return showGlassBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * .88,
    ),
    builder: (sheet) => StatefulBuilder(
      builder: (context, setSheetState) => AnimatedBuilder(
        animation: Listenable.merge([app, AtmaType.pendingFontVersion]),
        builder: (context, _) {
          final dark = Theme.of(context).brightness == Brightness.dark;
          final categories = const [
            'All',
            'Classical Serif',
            'Calligraphic',
            'Modern Sans',
          ];
          final filtered = selectedCategory == 'All'
              ? popularSanskritFonts
              : popularSanskritFonts
                    .where((f) => f.category == selectedCategory)
                    .toList();
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.font_download_rounded,
                            size: 20,
                            color: AtmaColors.accent(context),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: AtmaText(
                              'Sanskrit Verse Font',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        key: const ValueKey('sanskrit_font_live_preview'),
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                        decoration: BoxDecoration(
                          color: dark
                              ? AtmaColors.accentTintDark
                              : AtmaColors.accentTintLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    app.sanskritFont,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: AtmaColors.accent(context),
                                    ),
                                  ),
                                ),
                                AtmaText(
                                  'Preview',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: AtmaColors.muted(context),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'कर्मण्येवाधिकारस्ते मा फलेषु कदाचन',
                              locale: const Locale('sa'),
                              textAlign: TextAlign.center,
                              style: AtmaType.scripture(
                                fontName: app.sanskritFont,
                                size: 19 * app.fontScale,
                                weight: FontWeight.w500,
                                height: 1.42,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final cat in categories) ...[
                              ChoiceChip(
                                label: AtmaText(cat),
                                selected: selectedCategory == cat,
                                visualDensity: VisualDensity.compact,
                                onSelected: (_) =>
                                    setSheetState(() => selectedCategory = cat),
                              ),
                              const SizedBox(width: 6),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final font = filtered[index];
                      final isSelected = app.sanskritFont == font.name;
                      final dark =
                          Theme.of(context).brightness == Brightness.dark;

                      return GlassCard(
                        elevation: 0,
                        color: isSelected
                            ? (dark
                                  ? AtmaColors.accentTintDark
                                  : AtmaColors.accentTintLight)
                            : (dark
                                  ? AtmaColors.surfaceDark
                                  : AtmaColors.surfaceLight),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            app.setSanskritFont(font.name);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        font.title,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w600,
                                          color: isSelected
                                              ? (dark
                                                    ? AtmaColors.secondaryDark
                                                    : AtmaColors.accent(
                                                        context,
                                                      ))
                                              : null,
                                        ),
                                      ),
                                    ),
                                    if (isSelected) ...[
                                      const SizedBox(width: 6),
                                      Icon(
                                        Icons.check_circle_rounded,
                                        size: 20,
                                        color: AtmaColors.accent(context),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AtmaColors.subtleSurface(context),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    font.sanskritSample,
                                    locale: const Locale('sa'),
                                    textAlign: TextAlign.center,
                                    style: AtmaType.scripture(
                                      fontName: font.name,
                                      size: 19,
                                      weight: FontWeight.w500,
                                      height: 1.35,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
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
                const SizedBox(height: 8),
                Center(
                  child: TextButton.icon(
                    onPressed: () {
                      Navigator.pop(sheet);
                      app.openSettings(section: 'sanskrit_font');
                    },
                    icon: const Icon(Icons.tune_rounded, size: 16),
                    label: const AtmaText('Manage fonts in Settings'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}

Future<void> showStudyLanguagePicker(BuildContext context, AppController app) =>
    showGlassBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => AnimatedBuilder(
        animation: Listenable.merge([app, AtmaType.pendingFontVersion]),
        builder: (context, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.translate_rounded,
                      size: 20,
                      color: AtmaColors.accent(context),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AtmaText(
                        'Verse Study Language',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                AtmaText(
                  'Language for verse meaning, commentary, and word breakdown.',
                  style: TextStyle(color: AtmaColors.muted(context)),
                ),
                const SizedBox(height: 18),
                for (final lang in AppLanguage.values) ...[
                  ListTile(
                    tileColor: app.readingLanguage == lang
                        ? AtmaColors.tint(context)
                        : AtmaColors.subtleSurface(context),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    title: AtmaText(
                      lang.labelFor(app.uiLanguage),
                      translate: false,
                    ),
                    subtitle: AtmaText(switch (lang) {
                      AppLanguage.english => 'English meanings & commentary',
                      AppLanguage.hindi => 'हिन्दी अर्थ एवं व्याख्या',
                      AppLanguage.nepali => 'नेपाली अर्थ र व्याख्या',
                    }, translate: false),
                    trailing: Icon(
                      app.readingLanguage == lang
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: app.readingLanguage == lang
                          ? Theme.of(context).colorScheme.primary
                          : null,
                    ),
                    onTap: () {
                      app.setReadingLanguage(lang);
                      Navigator.pop(sheet);
                    },
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 4),
                Center(
                  child: TextButton.icon(
                    onPressed: () {
                      Navigator.pop(sheet);
                      app.openSettings(section: 'study_language');
                    },
                    icon: const Icon(Icons.tune_rounded, size: 16),
                    label: const AtmaText('More language settings in Settings'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

Future<void> showLayerEditor(
  BuildContext context,
  AppController app,
) => showGlassBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => FractionallySizedBox(
    heightFactor: .85,
    child: AnimatedBuilder(
      animation: app,
      builder: (context, _) => SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ReorderableListView.builder(
                buildDefaultDragHandles: false,
                clipBehavior: Clip.none,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                itemCount: app.layerOrder.length,
                onReorderItem: app.reorderLayer,
                proxyDecorator: (child, index, animation) => AnimatedBuilder(
                  animation: animation,
                  child: child,
                  builder: (context, child) {
                    final lift = Curves.easeOutCubic.transform(animation.value);
                    return Transform.scale(
                      scale: 1 + lift * .025,
                      child: Material(
                        color: Colors.transparent,
                        elevation: 12 * lift,
                        shadowColor: Colors.black.withValues(alpha: .35),
                        borderRadius: BorderRadius.circular(20),
                        clipBehavior: Clip.none,
                        child: child,
                      ),
                    );
                  },
                ),
                header: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          Expanded(
                            child: AtmaText(
                              'Customize verse layout',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          TextButton(
                            onPressed: app.resetLayers,
                            child: const AtmaText('Reset'),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
                      child: AtmaText(
                        'Drag sections to reorder. The original verse stays first and always visible.',
                        style: TextStyle(color: AtmaColors.muted(context)),
                      ),
                    ),
                  ],
                ),
                itemBuilder: (context, index) {
                  final layer = app.layerOrder[index];
                  final dark = Theme.of(context).brightness == Brightness.dark;
                  final leftContent = Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                    child: Row(
                      children: [
                        Icon(
                          index == 0
                              ? Icons.lock_outline_rounded
                              : Icons.drag_indicator_rounded,
                          size: index == 0 ? 22 : 28,
                          color: index == 0
                              ? AtmaColors.muted(context)
                              : AtmaColors.accent(context)
                                    .withValues(alpha: 0.78),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AtmaText(
                                layer.title,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              AtmaText(
                                context.appLanguage == AppLanguage.english
                                    ? layer.englishSubtitle
                                    : layer.sanskrit,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AtmaColors.muted(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                  return Padding(
                    key: ValueKey(layer.id),
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      decoration: BoxDecoration(
                        color: dark
                            ? Colors.white.withValues(alpha: 0.06)
                            : Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: dark ? 0.18 : 0.035,
                            ),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: index == 0
                                ? leftContent
                                : ReorderableDragStartListener(
                                    index: index,
                                    child: leftContent,
                                  ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: Switch(
                              value: app.visibleLayers.contains(layer),
                              onChanged: index == 0
                                  ? null
                                  : (_) => app.toggleLayer(layer),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        app.openSettings(section: 'layout');
                      },
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 46),
                        backgroundColor: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHigh,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Icons.tune_rounded, size: 16),
                      label: const AtmaText('Settings'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AtmaFilledButton(
                      onPressed: () => Navigator.pop(context),
                      child: const AtmaText('Done'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    ),
  ),
);

Future<void> showAudioPreview(
  BuildContext context,
  AppController app,
) => showGlassBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  constraints: BoxConstraints(
    maxHeight: MediaQuery.sizeOf(context).height * .9,
  ),
  builder: (_) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AtmaText(
            'Chanting & recitation',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          AtmaText(
            app.current.reference,
            style: TextStyle(color: AtmaColors.muted(context)),
          ),
          const SizedBox(height: 20),
          Panel(
            tinted: true,
            child: Row(
              children: [
                Icon(
                  Icons.graphic_eq_rounded,
                  color: Theme.of(context).colorScheme.primary,
                  size: 32,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AtmaText(
                        app.speechEngine,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      AtmaText(
                        app.isVagdhenuSelected
                            ? '${VagdhenuVoice.byId(app.vagdhenuVoice).label} · ${app.pace}'
                            : app.isAiVoiceSelected
                            ? '${SanskritReciterVoice.byId(app.speechVoice).label} · ${app.pace}'
                            : 'Device Voice · ${app.pace}',
                        translate: false,
                        style: TextStyle(color: AtmaColors.muted(context)),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.play_circle_outline_rounded, size: 35),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const AtmaText(
            'Audio controls preview. Playback will be connected in the next phase.',
            style: TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              app.openSettings(section: 'audio');
            },
            icon: const Icon(Icons.tune_rounded),
            label: const AtmaText('Voice & audio settings'),
          ),
        ],
      ),
    ),
  ),
);

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });
  final IconData icon;
  final String title, message;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 12),
    child: Column(
      children: [
        Icon(icon, size: 36, color: AtmaColors.muted(context)),
        const SizedBox(height: 16),
        AtmaText(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        AtmaText(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: AtmaColors.muted(context), height: 1.55),
        ),
        if (action != null) ...[const SizedBox(height: 20), action!],
      ],
    ),
  );
}

int responsiveColumns(BuildContext context, {int compact = 2}) =>
    MediaQuery.sizeOf(context).width >= 700 ? 3 : compact;
double sheetHeight(BuildContext context) =>
    math.min(MediaQuery.sizeOf(context).height * .8, 700);

Future<void> copyText(BuildContext context, String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) showMessage(context, 'Copied');
}

class CleanCommentaryView extends StatelessWidget {
  const CleanCommentaryView({
    super.key,
    required this.text,
    this.style,
    this.fontSize = 16,
    this.lineHeight = 1.6,
  });

  final String text;
  final TextStyle? style;
  final double fontSize;
  final double lineHeight;

  static final Map<int, List<InlineSpan>> _cachedSpans = {};

  @override
  Widget build(BuildContext context) {
    final baseStyle =
        (style ??
        TextStyle(
          fontSize: fontSize,
          height: lineHeight,
          color: Theme.of(context).colorScheme.onSurface,
        ));

    final cacheKey = Object.hash(
      text,
      fontSize,
      lineHeight,
      baseStyle.color?.toARGB32(),
      baseStyle.fontWeight,
    );
    final cleanSpans = _cachedSpans.putIfAbsent(
      cacheKey,
      () => _buildSpans(text, baseStyle),
    );
    return Text.rich(TextSpan(children: cleanSpans));
  }

  static List<InlineSpan> _buildSpans(String raw, TextStyle baseStyle) {
    if (raw.trim().isEmpty) return const [];
    var cleaned = raw
        .replaceAll(RegExp(r'```(?:markdown|[a-z]*)?\n?'), '')
        .replaceAll(RegExp(r'\r\n|\r'), '\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n');

    final lines = cleaned.split('\n');
    final spans = <InlineSpan>[];

    for (int i = 0; i < lines.length; i++) {
      var line = lines[i];

      if (line.trim().isEmpty) {
        if (i > 0 && i < lines.length - 1) {
          spans.add(const TextSpan(text: '\n\n'));
        }
        continue;
      }

      final headerMatch = RegExp(r'^(#{1,4})\s+(.+)$').firstMatch(line.trim());
      if (headerMatch != null) {
        final title = headerMatch.group(2) ?? '';
        if (spans.isNotEmpty && !spans.last.toPlainText().endsWith('\n\n')) {
          spans.add(const TextSpan(text: '\n\n'));
        }
        spans.add(
          TextSpan(
            text: title,
            style: baseStyle.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: baseStyle.fontSize != null
                  ? baseStyle.fontSize! * 1.08
                  : 17,
              height: 1.4,
            ),
          ),
        );
        spans.add(const TextSpan(text: '\n'));
        continue;
      }

      final listMatch = RegExp(r'^\s*[\*\-\+]\s+(.+)$').firstMatch(line);
      if (listMatch != null) {
        final content = listMatch.group(1) ?? '';
        if (spans.isNotEmpty && !spans.last.toPlainText().endsWith('\n')) {
          spans.add(const TextSpan(text: '\n'));
        }
        spans.add(
          TextSpan(
            text: '• ',
            style: baseStyle.copyWith(
              fontWeight: FontWeight.w700,
              color: baseStyle.color?.withValues(alpha: 0.8),
            ),
          ),
        );
        _parseInlineMarkdown(content, baseStyle, spans);
        spans.add(const TextSpan(text: '\n'));
        continue;
      }

      if (spans.isNotEmpty &&
          !spans.last.toPlainText().endsWith('\n') &&
          !spans.last.toPlainText().endsWith('\n\n')) {
        spans.add(const TextSpan(text: '\n'));
      }
      _parseInlineMarkdown(line, baseStyle, spans);
    }

    return spans;
  }

  static void _parseInlineMarkdown(
    String line,
    TextStyle baseStyle,
    List<InlineSpan> spans,
  ) {
    final inlineRegex = RegExp(r'(\*\*([^*]+)\*\*)|(\*([^*]+)\*)|(`([^`]+)`)');
    int lastIndex = 0;

    for (final match in inlineRegex.allMatches(line)) {
      if (match.start > lastIndex) {
        spans.add(
          TextSpan(
            text: line.substring(lastIndex, match.start),
            style: baseStyle,
          ),
        );
      }

      if (match.group(2) != null) {
        spans.add(
          TextSpan(
            text: match.group(2),
            style: baseStyle.copyWith(fontWeight: FontWeight.w600),
          ),
        );
      } else if (match.group(4) != null) {
        spans.add(
          TextSpan(
            text: match.group(4),
            style: baseStyle.copyWith(fontStyle: FontStyle.italic),
          ),
        );
      } else if (match.group(6) != null) {
        spans.add(TextSpan(text: match.group(6), style: baseStyle));
      }

      lastIndex = match.end;
    }

    if (lastIndex < line.length) {
      spans.add(TextSpan(text: line.substring(lastIndex), style: baseStyle));
    }
  }
}
