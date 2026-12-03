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

/// Quiet, static placeholders that preserve the shape of scripture content
/// while an offline or remote catalog is being prepared.
class AtmaSkeletonBlock extends StatelessWidget {
  const AtmaSkeletonBlock({
    super.key,
    this.width,
    this.height = 12,
    this.radius = 6,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF382A23) : const Color(0xFFEDE3DB),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class AtmaChapterSkeleton extends StatelessWidget {
  const AtmaChapterSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Padding(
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
