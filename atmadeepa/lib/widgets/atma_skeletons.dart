import 'package:flutter/material.dart';

import 'atma_loading_indicator.dart';

/// Multi-line static skeleton matching paragraph / meaning / commentary blocks.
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
    return Column(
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
  }
}

/// Content-shaped skeleton matching [ReaderScreen]'s shloka study canvas.
class AtmaVerseSkeleton extends StatelessWidget {
  const AtmaVerseSkeleton({super.key, this.padding = const EdgeInsets.all(20)});

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: const [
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
    );
  }
}

/// Content-shaped skeleton list for scripture indexes, search results, and rooms.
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
    return Padding(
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
    );
  }
}

/// Content-shaped skeleton matching Sangha feed discussion & reflection cards.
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
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < itemCount; i++) ...[
            Row(
              children: const [
                AtmaSkeletonBlock(width: 36, height: 36, radius: 18),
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
    );
  }
}

/// Content-shaped skeleton matching the daily reflection quiz card layout.
class AtmaQuizSkeleton extends StatelessWidget {
  const AtmaQuizSkeleton({super.key, this.padding = const EdgeInsets.all(20)});

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: const [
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
    );
  }
}
