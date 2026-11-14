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

/// A centered, interaction-blocking page overlay without expensive live blur.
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
