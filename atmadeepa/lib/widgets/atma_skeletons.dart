import 'package:flutter/material.dart';

import 'atma_loading_indicator.dart';

/// Multi-line shimmering skeleton matching paragraph / meaning / commentary blocks.
class AtmaTextSkeleton extends StatelessWidget {
  const AtmaTextSkeleton({
    super.key,
    this.lines = 3,
    this.lineHeight = 13,
    this.gap = 9,
    this.lastLineFraction = 0.68,
    this.centered = false,
  });

  final int lines;
  final double lineHeight;
  final double gap;
  final double lastLineFraction;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final safeLines = lines < 1 ? 1 : lines;
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          centered ? CrossAxisAlignment.center : CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < safeLines; i++) ...[
          if (i < safeLines - 1)
            FractionallySizedBox(
              alignment: centered ? Alignment.center : Alignment.centerLeft,
              widthFactor: i.isEven ? 1.0 : 0.9,
              child: AtmaSkeletonBlock(height: lineHeight),
            )
          else
            FractionallySizedBox(
              alignment: centered ? Alignment.center : Alignment.centerLeft,
              widthFactor: lastLineFraction,
              child: AtmaSkeletonBlock(height: lineHeight),
            ),
          if (i < safeLines - 1) SizedBox(height: gap),
        ],
      ],
    );

    if (AtmaShimmerScope.maybeOf(context) != null) {
      return column;
    }
    return AtmaShimmerScope(child: column);
  }
}

/// Content-shaped shimmering skeleton matching [ReaderScreen]'s shloka study canvas.
class AtmaVerseSkeleton extends StatelessWidget {
  const AtmaVerseSkeleton({super.key, this.padding = const EdgeInsets.all(20)});

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return AtmaShimmerScope(
      child: Padding(
        padding: padding,
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: AtmaSkeletonBlock(width: 112, height: 24, radius: 12),
            ),
            SizedBox(height: 18),
            AtmaTextSkeleton(
              lines: 3,
              lineHeight: 18,
              gap: 11,
              lastLineFraction: 0.74,
              centered: true,
            ),
            SizedBox(height: 16),
            AtmaTextSkeleton(
              lines: 2,
              lineHeight: 12,
              gap: 8,
              lastLineFraction: 0.62,
              centered: true,
            ),
            SizedBox(height: 28),
            AtmaSkeletonBlock(width: 96, height: 14, radius: 7),
            SizedBox(height: 12),
            AtmaTextSkeleton(
              lines: 4,
              lineHeight: 13,
              gap: 9,
              lastLineFraction: 0.58,
            ),
            SizedBox(height: 26),
            AtmaSkeletonBlock(width: 128, height: 14, radius: 7),
            SizedBox(height: 12),
            AtmaTextSkeleton(
              lines: 4,
              lineHeight: 13,
              gap: 9,
              lastLineFraction: 0.72,
            ),
          ],
        ),
      ),
    );
  }
}

/// Content-shaped shimmering skeleton list for scripture indexes, search
/// results, and rooms.
class AtmaListSkeleton extends StatelessWidget {
  const AtmaListSkeleton({
    super.key,
    this.itemCount = 5,
    this.hasLeadingThumbnail = false,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 24),
  });

  final int itemCount;
  final bool hasLeadingThumbnail;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return AtmaShimmerScope(
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < itemCount; i++) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hasLeadingThumbnail) ...[
                    const AtmaSkeletonBlock(width: 48, height: 64, radius: 10),
                    const SizedBox(width: 14),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: i.isEven ? 0.55 : 0.44,
                          child: const AtmaSkeletonBlock(height: 15, radius: 7),
                        ),
                        const SizedBox(height: 9),
                        const AtmaTextSkeleton(
                          lines: 2,
                          lineHeight: 12,
                          gap: 7,
                          lastLineFraction: 0.76,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (i < itemCount - 1) const SizedBox(height: 20),
            ],
          ],
        ),
      ),
    );
  }
}

/// Content-shaped shimmering skeleton matching Sangha feed discussion & reflection cards.
class AtmaFeedCardSkeleton extends StatelessWidget {
  const AtmaFeedCardSkeleton({
    super.key,
    this.itemCount = 3,
    this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 24),
  });

  final int itemCount;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return AtmaShimmerScope(
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < itemCount; i++) ...[
              const Row(
                children: [
                  AtmaSkeletonBlock(
                    width: 36,
                    height: 36,
                    shape: BoxShape.circle,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AtmaSkeletonBlock(width: 120, height: 13, radius: 6),
                        SizedBox(height: 6),
                        AtmaSkeletonBlock(width: 72, height: 10, radius: 5),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              AtmaTextSkeleton(
                lines: i.isEven ? 3 : 2,
                lineHeight: 13,
                gap: 8,
                lastLineFraction: 0.66,
              ),
              const SizedBox(height: 12),
              const Row(
                children: [
                  AtmaSkeletonBlock(width: 64, height: 24, radius: 12),
                  SizedBox(width: 10),
                  AtmaSkeletonBlock(width: 64, height: 24, radius: 12),
                ],
              ),
              if (i < itemCount - 1) const SizedBox(height: 26),
            ],
          ],
        ),
      ),
    );
  }
}

/// Content-shaped shimmering skeleton matching the daily reflection quiz card layout.
class AtmaQuizSkeleton extends StatelessWidget {
  const AtmaQuizSkeleton({super.key, this.padding = const EdgeInsets.all(20)});

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return AtmaShimmerScope(
      child: Padding(
        padding: padding,
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AtmaSkeletonBlock(height: 10, radius: 5),
            SizedBox(height: 24),
            AtmaSkeletonBlock(width: 96, height: 13, radius: 6),
            SizedBox(height: 14),
            AtmaTextSkeleton(
              lines: 3,
              lineHeight: 17,
              gap: 10,
              lastLineFraction: 0.72,
            ),
            SizedBox(height: 28),
            AtmaSkeletonBlock(height: 54, radius: 14),
            SizedBox(height: 12),
            AtmaSkeletonBlock(height: 54, radius: 14),
            SizedBox(height: 12),
            AtmaSkeletonBlock(height: 54, radius: 14),
            SizedBox(height: 12),
            AtmaSkeletonBlock(height: 54, radius: 14),
          ],
        ),
      ),
    );
  }
}

/// Shimmering skeleton for book cover / artwork containers while remote covers load.
class AtmaBookCoverSkeleton extends StatelessWidget {
  const AtmaBookCoverSkeleton({
    super.key,
    this.width,
    this.height,
    this.radius = 12,
  });

  final double? width;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final block = AtmaSkeletonBlock(
      width: width,
      height: height ?? 120,
      radius: radius,
    );
    if (AtmaShimmerScope.maybeOf(context) != null) return block;
    return AtmaShimmerScope(child: block);
  }
}

/// Circular shimmering placeholder for profile / Sangha avatars while loading.
class AtmaAvatarSkeleton extends StatelessWidget {
  const AtmaAvatarSkeleton({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final block = AtmaSkeletonBlock(
      width: size,
      height: size,
      shape: BoxShape.circle,
    );
    if (AtmaShimmerScope.maybeOf(context) != null) return block;
    return AtmaShimmerScope(child: block);
  }
}

/// Shimmering skeleton matching chapter outline rows & TOC drawer entries.
class AtmaChapterOutlineSkeleton extends StatelessWidget {
  const AtmaChapterOutlineSkeleton({
    super.key,
    this.itemCount = 6,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  });

  final int itemCount;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return AtmaShimmerScope(
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < itemCount; i++) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    const AtmaSkeletonBlock(
                      width: 34,
                      height: 34,
                      shape: BoxShape.circle,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: i.isEven ? 0.68 : 0.54,
                            child: const AtmaSkeletonBlock(height: 14, radius: 6),
                          ),
                          const SizedBox(height: 7),
                          FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: 0.42,
                            child: const AtmaSkeletonBlock(height: 11, radius: 5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (i < itemCount - 1) const Divider(height: 1),
            ],
          ],
        ),
      ),
    );
  }
}

/// Shimmering skeleton matching Sanskrit word-by-word chips in [ReaderScreen].
class AtmaWordChipsSkeleton extends StatelessWidget {
  const AtmaWordChipsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return AtmaShimmerScope(
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: const [
          AtmaSkeletonBlock(width: 110, height: 42, radius: 12),
          AtmaSkeletonBlock(width: 136, height: 42, radius: 12),
          AtmaSkeletonBlock(width: 94, height: 42, radius: 12),
          AtmaSkeletonBlock(width: 124, height: 42, radius: 12),
          AtmaSkeletonBlock(width: 102, height: 42, radius: 12),
        ],
      ),
    );
  }
}

/// Shimmering skeleton matching calendar occasion cards during cloud sync.
class AtmaCalendarSkeleton extends StatelessWidget {
  const AtmaCalendarSkeleton({super.key, this.itemCount = 3});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return AtmaShimmerScope(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < itemCount; i++) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xFF1F1612)
                    : const Color(0xFFF6EFE8),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  AtmaSkeletonBlock(width: 42, height: 42, radius: 12),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AtmaSkeletonBlock(width: 148, height: 14, radius: 6),
                        SizedBox(height: 7),
                        AtmaSkeletonBlock(width: 96, height: 11, radius: 5),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (i < itemCount - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

/// Static warm surface placeholder used under faded image decode transitions
/// so local or pre-decoded images never mount an infinite shimmer ticker.
class AtmaImageSurfacePlaceholder extends StatelessWidget {
  const AtmaImageSurfacePlaceholder({
    super.key,
    this.width,
    this.height,
    this.radius = 0,
    this.shape = BoxShape.rectangle,
    this.color,
  });

  final double? width;
  final double? height;
  final double radius;
  final BoxShape shape;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fill =
        color ??
        (dark ? const Color(0xFF281C16) : const Color(0xFFEDE2D6));
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: fill,
        shape: shape,
        borderRadius: shape == BoxShape.rectangle && radius > 0
            ? BorderRadius.circular(radius)
            : null,
      ),
    );
  }
}

/// Simple one-shot fade and upward slide from the bottom into position used
/// when a verse container's content finishes loading.
class AtmaSmoothReveal extends StatefulWidget {
  const AtmaSmoothReveal({
    super.key,
    required this.child,
    this.animate = true,
    this.beginOffset = const Offset(0, 0.06),
    this.duration = const Duration(milliseconds: 220),
  });

  final Widget child;
  final bool animate;
  final Offset beginOffset;
  final Duration duration;

  @override
  State<AtmaSmoothReveal> createState() => _AtmaSmoothRevealState();
}

class _AtmaSmoothRevealState extends State<AtmaSmoothReveal>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  CurvedAnimation? _curve;
  Animation<double>? _opacity;
  Animation<Offset>? _offset;
  bool _settled = false;
  bool _initialized = false;

  void _startRevealAnimation() {
    _settled = false;
    final controller =
        _controller ??= AnimationController(
          vsync: this,
          duration: widget.duration,
        );
    controller.duration = widget.duration;
    _curve?.dispose();
    final curve = _curve = CurvedAnimation(
      parent: controller,
      curve: Curves.easeOutCubic,
    );
    _opacity = curve;
    _offset = Tween<Offset>(
      begin: widget.beginOffset,
      end: Offset.zero,
    ).animate(curve);
    controller.forward(from: 0).whenComplete(() {
      if (mounted) setState(() => _settled = true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final deferDuringFling =
        Scrollable.maybeOf(context) != null &&
        Scrollable.recommendDeferredLoadingForContext(context);
    if (!widget.animate || deferDuringFling) {
      _settled = true;
      return;
    }
    _startRevealAnimation();
  }

  @override
  void didUpdateWidget(covariant AtmaSmoothReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.animate && widget.animate) {
      _startRevealAnimation();
    }
  }

  @override
  void dispose() {
    _curve?.dispose();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_settled ||
        _controller == null ||
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
      return widget.child;
    }
    return FadeTransition(
      opacity: _opacity!,
      child: SlideTransition(position: _offset!, child: widget.child),
    );
  }
}

/// Frame-aware shimmer-to-image fade helper for Flutter `Image.frameBuilder`.
///
/// Returns [child] directly with zero extra widgets or animations when the
/// decoded frame was already in RAM (`wasSynchronouslyLoaded`), shows
/// [placeholder] while bytes are downloading/decoding, and smoothly fades
/// [child] in once decoded before dropping the placeholder stack.
Widget atmaImageFrameTransition({
  required BuildContext context,
  required Widget child,
  required int? frame,
  required bool wasSynchronouslyLoaded,
  required WidgetBuilder placeholder,
  Duration duration = const Duration(milliseconds: 220),
}) {
  if (wasSynchronouslyLoaded) return child;
  return AtmaImageFrameTransition(
    frame: frame,
    wasSynchronouslyLoaded: wasSynchronouslyLoaded,
    placeholder: placeholder,
    duration: duration,
    child: child,
  );
}

/// Stateful transition backing [atmaImageFrameTransition].
class AtmaImageFrameTransition extends StatefulWidget {
  const AtmaImageFrameTransition({
    super.key,
    required this.child,
    required this.frame,
    required this.wasSynchronouslyLoaded,
    required this.placeholder,
    this.duration = const Duration(milliseconds: 220),
  });

  final Widget child;
  final int? frame;
  final bool wasSynchronouslyLoaded;
  final WidgetBuilder placeholder;
  final Duration duration;

  @override
  State<AtmaImageFrameTransition> createState() =>
      _AtmaImageFrameTransitionState();
}

class _AtmaImageFrameTransitionState extends State<AtmaImageFrameTransition> {
  bool _ready = false;
  bool _settled = false;

  @override
  void initState() {
    super.initState();
    if (widget.wasSynchronouslyLoaded) {
      _ready = true;
      _settled = true;
    } else if (widget.frame != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_ready) {
          setState(() => _ready = true);
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant AtmaImageFrameTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.wasSynchronouslyLoaded) {
      _ready = true;
      _settled = true;
      return;
    }
    if (widget.frame != null && !_ready) {
      _ready = true;
    } else if (widget.frame == null && oldWidget.frame != null && !_settled) {
      _ready = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.wasSynchronouslyLoaded || _settled) {
      return widget.child;
    }

    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return widget.frame == null ? widget.placeholder(context) : widget.child;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.placeholder(context),
        AnimatedOpacity(
          opacity: _ready ? 1.0 : 0.0,
          duration: widget.duration,
          curve: Curves.easeOutCubic,
          onEnd: () {
            if (mounted && _ready && !_settled) {
              setState(() => _settled = true);
            }
          },
          child: widget.child,
        ),
      ],
    );
  }
}
