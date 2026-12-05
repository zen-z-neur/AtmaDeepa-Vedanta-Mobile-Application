import 'package:flutter/material.dart';

import '../app_localizations.dart';
import 'dipa_widgets.dart';

/// A quiet progress mark for page-level asynchronous work.
///
/// Keep compact progress affordances inside buttons and controls. This larger
/// treatment is reserved for content that must finish loading before a page can
/// be used.
class AtmaLoadingIndicator extends StatelessWidget {
  const AtmaLoadingIndicator({
    super.key,
    this.size = 52,
    this.strokeWidth = 2.2,
  });

  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = switch (context.appLanguage) {
      AppLanguage.hindi => 'लोड हो रहा है',
      AppLanguage.nepali => 'लोड हुँदैछ',
      AppLanguage.english => 'Loading',
    };

    return Semantics(
      label: label,
      liveRegion: true,
      child: SizedBox.square(
        key: const ValueKey('atma-loading-indicator'),
        dimension: size,
        child: RepaintBoundary(
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: CircularProgressIndicator(
                  strokeWidth: strokeWidth,
                  strokeCap: StrokeCap.round,
                  color: scheme.primary,
                  backgroundColor: scheme.primary.withValues(alpha: .10),
                ),
              ),
              DipaIcon(
                key: const ValueKey('atma-loading-diya'),
                size: size * .56,
                glow: size >= 28,
                adaptiveToTheme: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AtmaShimmerInherited extends InheritedWidget {
  const _AtmaShimmerInherited({
    required this.animation,
    required super.child,
  });

  final Animation<double> animation;

  @override
  bool updateShouldNotify(covariant _AtmaShimmerInherited oldWidget) =>
      oldWidget.animation != animation;
}

/// Shares a single lightweight shimmer [AnimationController] across all
/// descendant [AtmaSkeletonBlock] widgets so complex skeleton layouts animate
/// smoothly at minimal CPU/GPU cost.
class AtmaShimmerScope extends StatefulWidget {
  const AtmaShimmerScope({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 1200),
    this.enabled = true,
  });

  final Widget child;
  final Duration duration;
  final bool enabled;

  static Animation<double>? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_AtmaShimmerInherited>()?.animation;

  @override
  State<AtmaShimmerScope> createState() => _AtmaShimmerScopeState();
}

class _AtmaShimmerScopeState extends State<AtmaShimmerScope>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimationState();
  }

  @override
  void didUpdateWidget(covariant AtmaShimmerScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }
    _syncAnimationState();
  }

  void _syncAnimationState() {
    final shouldAnimate =
        widget.enabled &&
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context);
    if (shouldAnimate) {
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
    } else if (_controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: _AtmaShimmerInherited(
        animation: _controller,
        child: widget.child,
      ),
    );
  }
}

/// Shimmering placeholder block that preserves the shape of unloaded content
/// inside its container while data or media is still loading.
class AtmaSkeletonBlock extends StatelessWidget {
  const AtmaSkeletonBlock({
    super.key,
    this.width,
    this.height = 12,
    this.radius = 6,
    this.shape = BoxShape.rectangle,
    this.margin,
    this.shimmer,
  });

  final double? width;
  final double height;
  final double radius;
  final BoxShape shape;
  final EdgeInsetsGeometry? margin;
  final Animation<double>? shimmer;

  @override
  Widget build(BuildContext context) {
    final external = shimmer ?? AtmaShimmerScope.maybeOf(context);
    if (external != null) {
      return _AtmaShimmerBlockVisual(
        width: width,
        height: height,
        radius: radius,
        shape: shape,
        margin: margin,
        animation: external,
      );
    }
    return _AtmaStandaloneShimmerBlock(
      width: width,
      height: height,
      radius: radius,
      shape: shape,
      margin: margin,
    );
  }
}

class _AtmaStandaloneShimmerBlock extends StatefulWidget {
  const _AtmaStandaloneShimmerBlock({
    this.width,
    required this.height,
    required this.radius,
    required this.shape,
    this.margin,
  });

  final double? width;
  final double height;
  final double radius;
  final BoxShape shape;
  final EdgeInsetsGeometry? margin;

  @override
  State<_AtmaStandaloneShimmerBlock> createState() =>
      _AtmaStandaloneShimmerBlockState();
}

class _AtmaStandaloneShimmerBlockState
    extends State<_AtmaStandaloneShimmerBlock>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shouldAnimate =
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context);
    if (shouldAnimate) {
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
    } else if (_controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: _AtmaShimmerBlockVisual(
        width: widget.width,
        height: widget.height,
        radius: widget.radius,
        shape: widget.shape,
        margin: widget.margin,
        animation: _controller,
      ),
    );
  }
}

class _AtmaShimmerBlockVisual extends StatelessWidget {
  const _AtmaShimmerBlockVisual({
    this.width,
    required this.height,
    required this.radius,
    required this.shape,
    this.margin,
    required this.animation,
  });

  final double? width;
  final double height;
  final double radius;
  final BoxShape shape;
  final EdgeInsetsGeometry? margin;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = dark ? const Color(0xFF33251E) : const Color(0xFFEBE1D8);
    final highlightColor = dark
        ? const Color(0xFF4B372D)
        : const Color(0xFFF8F3EE);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    if (disableAnimations) {
      return Container(
        width: width,
        height: height,
        margin: margin,
        decoration: BoxDecoration(
          color: baseColor,
          shape: shape,
          borderRadius:
              shape == BoxShape.circle ? null : BorderRadius.circular(radius),
        ),
      );
    }

    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final slide = (animation.value * 2.4) - 0.7;
        return Container(
          width: width,
          height: height,
          margin: margin,
          decoration: BoxDecoration(
            shape: shape,
            borderRadius:
                shape == BoxShape.circle ? null : BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment(slide - 0.65, -0.25),
              end: Alignment(slide + 0.65, 0.25),
              colors: [baseColor, highlightColor, baseColor],
              stops: const [0.1, 0.5, 0.9],
            ),
          ),
        );
      },
    );
  }
}

class AtmaChapterSkeleton extends StatelessWidget {
  const AtmaChapterSkeleton({super.key});

  @override
  Widget build(BuildContext context) => AtmaShimmerScope(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: AtmaSkeletonBlock(width: 190, height: 22)),
          const SizedBox(height: 12),
          const Center(child: AtmaSkeletonBlock(width: 132, height: 12)),
          const SizedBox(height: 26),
          for (var paragraph = 0; paragraph < 4; paragraph++) ...[
            AtmaSkeletonBlock(height: paragraph == 0 ? 16 : 13),
            const SizedBox(height: 9),
            const AtmaSkeletonBlock(width: double.infinity, height: 13),
            const SizedBox(height: 9),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: paragraph.isEven ? .78 : .62,
              child: const AtmaSkeletonBlock(height: 13),
            ),
            const SizedBox(height: 22),
          ],
        ],
      ),
    ),
  );
}

/// Kept for callers that need an explicitly blocking full-page operation.
/// Ordinary navigation uses inline page skeletons instead of this overlay.
class AtmaPageLoadingOverlay extends StatelessWidget {
  const AtmaPageLoadingOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;
    return ColoredBox(
      key: const ValueKey('atma-page-loading-overlay'),
      color: surface,
      child: const SafeArea(child: Center(child: AtmaLoadingIndicator())),
    );
  }
}
