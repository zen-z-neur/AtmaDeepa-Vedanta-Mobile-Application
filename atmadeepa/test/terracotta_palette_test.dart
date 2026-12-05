import 'dart:math' as math;

import 'package:atmadeepa/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double contrast(Color a, Color b) {
  final first = a.computeLuminance();
  final second = b.computeLuminance();
  return (math.max(first, second) + .05) / (math.min(first, second) + .05);
}

void main() {
  test(
    'both themes use clean neutral white and blackish-grey surfaces',
    () {
      for (final color in [
        AtmaColors.canvasDark,
        AtmaColors.surfaceDark,
        AtmaColors.elevatedDark,
        AtmaColors.canvasLight,
        AtmaColors.surfaceLight,
      ]) {
        expect((color.r - color.b).abs(), lessThan(0.06));
        expect((color.r - color.g).abs(), lessThan(0.05));
      }
      expect(AtmaColors.canvasDark.computeLuminance(), lessThan(.015));
      expect(AtmaColors.canvasLight.computeLuminance(), greaterThan(.9));
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets(
      '$brightness Home palette is shared and accent text remains readable',
      (tester) async {
        late BuildContext context;
        final theme = atmaTheme(brightness);
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Builder(
              builder: (value) {
                context = value;
                return const SizedBox();
              },
            ),
          ),
        );
        final accent = AtmaColors.accent(context);
        expect(accent, AtmaColors.accentFor(brightness));
        expect(AtmaColors.headingContrast(context), theme.colorScheme.primary);
        for (final background in [
          theme.colorScheme.surface,
          theme.colorScheme.surfaceContainerHighest,
          AtmaColors.tint(context),
          ...AtmaColors.tonalGradient(context),
          ...AtmaColors.tonalGradientHover(context),
        ]) {
          expect(contrast(accent, background), greaterThanOrEqualTo(4.5));
        }
        for (final fill in [
          ...AtmaColors.actionGradient(context),
          ...AtmaColors.actionGradientHover(context),
        ]) {
          expect(HSVColor.fromColor(fill).saturation, greaterThan(.5));
        }
        final gradient = AtmaColors.actionFill(context);
        expect(gradient.colors, AtmaColors.actionColors[brightness]);
        expect(gradient.begin, AtmaColors.actionGradientPattern.begin);
        expect(gradient.end, AtmaColors.actionGradientPattern.end);
        for (final tone in [
          AtmaTone.meaning,
          AtmaTone.study,
          AtmaTone.wisdom,
        ]) {
          expect(tone.accent(context), accent);
        }
      },
    );

    test(
      '$brightness text and actions retain contrast on glass backing tints',
      () {
        final scheme = atmaTheme(brightness).colorScheme;
        expect(
          contrast(scheme.primary, scheme.onPrimary),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrast(scheme.onSurface, scheme.surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrast(scheme.onSurfaceVariant, scheme.surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrast(scheme.primary, scheme.surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrast(scheme.onSecondaryContainer, scheme.secondaryContainer),
          greaterThanOrEqualTo(4.5),
        );
        final elevated = brightness == Brightness.dark
            ? AtmaColors.elevatedDark
            : AtmaColors.elevatedLight;
        expect(
          contrast(scheme.onSurfaceVariant, elevated),
          greaterThanOrEqualTo(4.5),
        );
      },
    );
  }
}
