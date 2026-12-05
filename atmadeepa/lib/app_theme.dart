import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_localizations.dart';

/// Shared scroll motion for the application.
///
/// Anchors pages at the top and bottom with [ClampingScrollPhysics] while
/// using a subtle [StretchingOverscrollIndicator] for an elegant, standard
/// Android feel.
abstract final class AtmaScrollPhysics {
  static const elastic = ClampingScrollPhysics();
}

class AtmaScrollBehavior extends MaterialScrollBehavior {
  const AtmaScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      AtmaScrollPhysics.elastic;

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => StretchingOverscrollIndicator(
    axisDirection: details.direction,
    child: child,
  );
}

/// Shared design tokens for spacing, radii, icon sizes, and button dimensions.
abstract final class AtmaTokens {
  static const double radiusSm = 10.0;
  static const double radiusMd = 12.0;
  static const double radiusLg = 16.0;
  static const double radiusSheet = 20.0;

  static const double pageHorizontal = 16.0;
  static const double cardPadding = 16.0;
  static const double sectionGap = 24.0;
  static const double cardGap = 12.0;

  static const double iconSm = 18.0;
  static const double iconMd = 20.0;
  static const double iconLg = 22.0;
  static const double buttonHeight = 46.0;
}

/// Stable section accents shared by scripture, vocabulary and inquiry pages.
/// Restrained gold touch-up for scripture, single primary accent for study,
/// and muted sage for contemplation.
enum AtmaTone {
  scripture(AtmaColors.goldLight, AtmaColors.goldDark),
  meaning(AtmaColors.primaryLight, AtmaColors.primaryDark),
  study(AtmaColors.primaryLight, AtmaColors.primaryDark),
  wisdom(AtmaColors.primaryLight, AtmaColors.primaryDark),
  contemplation(AtmaColors.tertiaryLight, AtmaColors.tertiaryDark);

  const AtmaTone(this.light, this.dark);
  final Color light, dark;

  Color accent(BuildContext context) {
    if (this == meaning || this == study || this == wisdom) {
      return AtmaColors.accent(context);
    }
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  /// Flat surface tint: canonical scripture receives a subtle accent tint;
  /// other layers share the clean primary card surface.
  Color surface(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (this == AtmaTone.scripture) {
      return dark ? AtmaColors.accentTintDark : AtmaColors.accentTintLight;
    }
    return dark ? AtmaColors.surfaceDark : AtmaColors.surfaceLight;
  }

  /// Crisp hairline border contour.
  Color border(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (this == AtmaTone.scripture) {
      return AtmaColors.accent(context).withValues(alpha: dark ? .35 : .28);
    }
    return dark ? AtmaColors.outlineDark : AtmaColors.outlineLight;
  }

  /// Tactile mass for tone badges and pills.
  Color badgeMass(BuildContext context) {
    if (this == AtmaTone.contemplation) {
      return AtmaColors.touchUpTint(context);
    }
    return Theme.of(context).brightness == Brightness.dark
        ? AtmaColors.accentTintDark
        : AtmaColors.accentTintLight;
  }

  /// Border for tone badges.
  Color badgeBorder(BuildContext context) =>
      accent(context).withValues(alpha: .28);
}

abstract final class AtmaColors {
  // Primary Saffron accent (mockup Saffron + Teal Touch, WCAG AA >= 4.5)
  static const _primaryDark = Color(0xFFFF7A2F);
  static const _primaryCtaLight = Color(0xFFC84603);
  static const _primaryCtaStart = Color(0xFFDC5710);
  static const _primaryCtaDark = _primaryCtaLight;
  static const _primaryLight = Color(0xFFB53E00);

  /// Single unified warm Saffron button gradient: slightly lighter to main color.
  static const actionColors = {
    Brightness.dark: [_primaryCtaStart, _primaryCtaDark],
    Brightness.light: [_primaryCtaStart, _primaryCtaLight],
  };

  /// Retained for compatibility; flat fills use the same solid color at both stops.
  static const actionGradientPattern = (
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const primaryCta = _primaryCtaLight;
  static const onAction = Colors.white;
  static const primaryDark = _primaryDark;
  static const primaryLight = _primaryLight;
  static const papaya = _primaryDark;
  static const ember = _primaryCtaDark;

  /// Secondary controls share the same primary accent family.
  static const secondaryDark = primaryDark;
  static const secondaryLight = primaryLight;

  /// Subtle Teal touch-up accent (~15% of accent usage).
  static const tealLight = Color(0xFF0F766E);
  static const tealTintLight = Color(0xFFE6F5F3);
  static const tealTintTextLight = Color(0xFF0C5E58);
  static const tealDark = Color(0xFF2DD4BF);
  static const tealTintDark = Color(0xFF172726);
  static const tealTintTextDark = Color(0xFF5EEAD4);

  /// Refined gold accent (canonical Dipa / Gold membership).
  static const goldLight = Color(0xFF8F6820);
  static const goldDark = Color(0xFFD6B26E);
  static const gold = goldDark;

  /// Semantic teal/success accent.
  static const tertiaryDark = tealDark;
  static const tertiaryLight = tealLight;

  /// Accent tint for canonical scripture & subtle active selections.
  static const accentTintDark = Color(0xFF241C18);
  static const accentTintLight = Color(0xFFFFF2EA);

  /// Subtle neutral container fill for chips, inputs, and secondary surfaces.
  static const surfaceSubtleDark = Color(0xFF232428);
  static const surfaceSubtleLight = Color(0xFFECEEF2);

  /// Flat background canvas tokens: Crisp White light / Matte Charcoal dark.
  static const canvasDarkEdge = Color(0xFF0E0F11);
  static const canvasDarkCenter = Color(0xFF16171A);
  static const canvasDark = Color(0xFF121315);
  static const canvasLight = Color(0xFFF4F5F7);

  /// Flat card & panel surface.
  static const surfaceDark = Color(0xFF1B1C1F);
  static const surfaceLight = Color(0xFFFFFFFF);

  /// Elevated sheets, dialogs, and popups.
  static const elevatedDark = Color(0xFF232428);
  static const elevatedLight = Color(0xFFFFFFFF);

  /// Bottom navigation bar surfaces.
  static const navDark = Color(0xFF131416);
  static const navLight = Color(0xFFFFFFFF);

  /// Divider colors for internal list separators only.
  static const outlineDark = Color(0xFF28292C);
  static const outlineLight = Color(0xFFE2E5EB);

  /// Active primary contour.
  static const outlineActive = primaryCta;

  /// Text Primary (High contrast).
  static const textPrimaryDark = Color(0xFFF3F4F6);
  static const textPrimaryLight = Color(0xFF111317);

  /// Secondary reading text.
  static const textSecondaryDark = Color(0xFF9CA3AF);
  static const textSecondaryLight = Color(0xFF4B5563);

  /// Disabled / hint text.
  static const textDisabledDark = Color(0xFF7C8594);
  static const textDisabledLight = Color(0xFF6B7280);

  /// Semantic error colors.
  static const errorTextDark = Color(0xFFEB6B6B);
  static const errorTextLight = Color(0xFFC93B3B);
  static const errorContainerDark = Color(0xFF2B1618);
  static const errorContainerLight = Color(0xFFFDECEC);

  // --- Classical Aliases for Existing Call Sites ---
  static const turmeric = primaryCta;
  static const saffron = secondaryDark;
  static const vermilion = primaryCta;
  static const ivory = canvasLight;
  static const parchment = surfaceLight;
  static const ink = textPrimaryLight;
  static const night = canvasDark;

  // --- Dynamic Helpers Grounded in Active Context ---
  static Color line(BuildContext context) =>
      Theme.of(context).colorScheme.outlineVariant;
  static Color muted(BuildContext context) =>
      Theme.of(context).colorScheme.onSurfaceVariant;

  /// Subtle neutral surface mass for secondary elements.
  static Color subtleSurface(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? surfaceSubtleDark
      : surfaceSubtleLight;

  /// Refined accent tint mass.
  static Color tint(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? accentTintDark
      : accentTintLight;

  /// Tactile mass for badges, monograms, and chips.
  static Color badgeMass(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? surfaceSubtleDark
      : surfaceSubtleLight;

  /// Structural surface for navigation bars, headers and toolbars.
  static Color headerMass(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? surfaceDark
      : surfaceLight;

  static Color glassFill(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? surfaceDark
      : surfaceLight;

  static Color glassEdge(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? outlineDark
      : outlineLight;

  /// Distinct warm accent mass for user message containers.
  static Color userBubbleMass(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? accentTintDark
      : accentTintLight;

  /// Distinct calm card mass for Acharya message containers.
  static Color acharyaBubbleMass(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? surfaceDark
      : surfaceLight;

  /// Theme-aware primary color for text, icons, focus and selected-state contours.
  static Color accentFor(Brightness brightness) =>
      brightness == Brightness.dark ? primaryDark : primaryLight;

  static Color accent(BuildContext context) =>
      accentFor(Theme.of(context).brightness);

  static Color headingContrast(BuildContext context) => accent(context);

  /// Teal touch-up accent (~15% of accent usage) adapted to brightness.
  static Color touchUp(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? tealDark : tealLight;

  static Color touchUpTint(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? tealTintDark
      : tealTintLight;

  static Color touchUpTintText(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? tealTintTextDark
      : tealTintTextLight;

  /// Subtle accent surface (no glow).
  static Color goldGlow(BuildContext context) => Color.alphaBlend(
    primaryCta.withValues(
      alpha: Theme.of(context).brightness == Brightness.dark ? .12 : .06,
    ),
    Theme.of(context).colorScheme.surface,
  );

  static Color goldTint(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? accentTintDark
      : accentTintLight;

  /// Flat action fill colors (retained signature for callers/tests).
  static List<Color> actionGradient(BuildContext context) =>
      actionColors[Theme.of(context).brightness]!;

  /// Subtle flat hover color lift for primary action buttons.
  static List<Color> actionGradientHover(BuildContext context) =>
      actionGradient(context)
          .map((color) => Color.lerp(color, Colors.white, .08)!)
          .toList(growable: false);

  static LinearGradient actionFill(
    BuildContext context, {
    bool hovered = false,
  }) => LinearGradient(
    begin: actionGradientPattern.begin,
    end: actionGradientPattern.end,
    colors: hovered ? actionGradientHover(context) : actionGradient(context),
  );

  /// Flat tonal background fill.
  static List<Color> tonalGradient(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;
    final blended = Color.alphaBlend(
      accent(context).withValues(alpha: .08),
      surface,
    );
    return [blended, blended];
  }

  /// Active hover fill for tonal buttons.
  static List<Color> tonalGradientHover(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;
    final blended = Color.alphaBlend(
      accent(context).withValues(alpha: .12),
      surface,
    );
    return [blended, blended];
  }

  /// Background canvas gradient: flat light canvas, subtle charcoal center glow in dark.
  static Gradient backgroundGradient(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (!dark) {
      return const LinearGradient(colors: [canvasLight, canvasLight]);
    }
    return const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      stops: [0.0, 0.5, 1.0],
      colors: [canvasDarkEdge, canvasDarkCenter, canvasDarkEdge],
    );
  }
}

abstract final class AtmaType {
  static const uiFamily = 'Inter';
  static const devanagariFamily = 'GoogleSans';
  static const scriptureFamily = 'NotoSerifDevanagari';
  static const fallbacks = <String>[
    'GoogleSans',
    'NotoSansDevanagari',
    'NotoSans',
    'NotoSerifDevanagari',
  ];

  static bool _containsDevanagari(String text) {
    for (var i = 0; i < text.length; i++) {
      final c = text.codeUnitAt(i);
      if ((c >= 0x0900 && c <= 0x097F) ||
          (c >= 0x1CD0 && c <= 0x1CFF) ||
          (c >= 0xA8E0 && c <= 0xA8FF)) {
        return true;
      }
    }
    return false;
  }

  /// Match the actual content script, independently of the interface locale.
  /// Preserve explicit Sanskrit font choices in the Reader.
  static TextStyle forText(String text, TextStyle? style) {
    final hasDevanagari = _containsDevanagari(text);
    final family = style?.fontFamily;
    final explicitScripture =
        hasDevanagari &&
        family != null &&
        family != uiFamily &&
        family != devanagariFamily &&
        family != 'NotoSans';

    final effectiveFamily = explicitScripture
        ? family
        : hasDevanagari
        ? devanagariFamily
        : uiFamily;

    if (!hasDevanagari || explicitScripture) {
      if (style != null &&
          style.fontFamily == effectiveFamily &&
          identical(style.fontFamilyFallback, fallbacks)) {
        return style;
      }
      return (style ?? const TextStyle()).copyWith(
        fontFamily: effectiveFamily,
        fontFamilyFallback: fallbacks,
      );
    }

    final currentSize = style?.fontSize;
    final adjustedSize = currentSize != null
        ? (currentSize < 16 ? currentSize + 1.0 : currentSize + 0.5)
        : null;

    final currentHeight = style?.height;
    final adjustedHeight = currentHeight != null && currentHeight < 1.35
        ? 1.42
        : currentHeight;

    final currentSpacing = style?.letterSpacing;
    final adjustedSpacing = currentSpacing != null && currentSpacing < 0
        ? 0.0
        : currentSpacing;

    return (style ?? const TextStyle()).copyWith(
      fontFamily: effectiveFamily,
      fontFamilyFallback: fallbacks,
      fontSize: adjustedSize,
      height: adjustedHeight,
      letterSpacing: adjustedSpacing,
    );
  }

  /// Notifies listeners when asynchronously fetched Google Fonts finish loading.
  static final pendingFontVersion = ValueNotifier<int>(0);
  static bool _awaitingPendingFonts = false;
  static final Set<String> _failedRemoteFonts = <String>{};
  static final Set<String> _loadedRemoteFonts = <String>{};

  /// Clears remembered failed remote fonts so opening the font picker retries online fetches.
  static void clearFailedFontCache() => _failedRemoteFonts.clear();

  static void _trackPendingFont(String fontName) {
    if (_loadedRemoteFonts.contains(fontName) || _awaitingPendingFonts) return;
    _awaitingPendingFonts = true;
    var loadedCleanly = false;
    GoogleFonts.pendingFonts()
        .then<void>(
          (_) {
            loadedCleanly = true;
            _loadedRemoteFonts.add(fontName);
            _failedRemoteFonts.remove(fontName);
          },
          onError: (_) {
            _failedRemoteFonts.add(fontName);
          },
        )
        .whenComplete(() {
          _awaitingPendingFonts = false;
          if (loadedCleanly) {
            pendingFontVersion.value++;
          }
        });
  }

  static TextStyle scripture({
    String? fontName,
    double? size,
    FontWeight weight = FontWeight.w500,
    Color? color,
    double height = 1.34,
  }) {
    final name = (fontName == null || fontName.trim().isEmpty)
        ? 'Noto Serif Devanagari'
        : fontName.trim();
    final localFamily = switch (name) {
      'Noto Serif Devanagari' || 'NotoSerifDevanagari' => scriptureFamily,
      'Noto Sans Devanagari' || 'NotoSansDevanagari' => 'NotoSansDevanagari',
      _ => null,
    };

    if (localFamily != null) {
      return TextStyle(
        locale: const Locale('sa'),
        fontFamily: localFamily,
        fontFamilyFallback: <String>[localFamily, scriptureFamily, ...fallbacks],
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      );
    }

    if (_failedRemoteFonts.contains(name)) {
      return TextStyle(
        locale: const Locale('sa'),
        fontFamily: scriptureFamily,
        fontFamilyFallback: fallbacks,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      );
    }

    try {
      final styled = GoogleFonts.getFont(
        name,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        locale: const Locale('sa'),
      );
      _trackPendingFont(name);
      final resolvedFamily = styled.fontFamily;
      return styled.copyWith(
        fontFamilyFallback: <String>[
          if (resolvedFamily != null && resolvedFamily.isNotEmpty)
            resolvedFamily,
          name,
          scriptureFamily,
          ...fallbacks,
        ],
      );
    } catch (_) {
      return TextStyle(
        locale: const Locale('sa'),
        fontFamily: scriptureFamily,
        fontFamilyFallback: fallbacks,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      );
    }
  }
}

final Map<(Brightness, AppLanguage), ThemeData> _atmaThemeCache = {};

ThemeData atmaTheme(
  Brightness brightness, [
  AppLanguage language = AppLanguage.english,
]) => _atmaThemeCache.putIfAbsent((brightness, language), () {
  final dark = brightness == Brightness.dark;
  final isDevanagariUi =
      language == AppLanguage.hindi || language == AppLanguage.nepali;
  // English UI uses Inter; Hindi and Nepali UI uses bundled Google Sans.
  final uiFamily = isDevanagariUi
      ? AtmaType.devanagariFamily
      : AtmaType.uiFamily;
  final fallbacks = isDevanagariUi
      ? <String>[AtmaType.uiFamily, ...AtmaType.fallbacks]
      : AtmaType.fallbacks;
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: uiFamily,
    fontFamilyFallback: fallbacks,
  );
  final canvasBg = dark ? AtmaColors.canvasDark : AtmaColors.canvasLight;
  final surfaceBg = dark ? AtmaColors.surfaceDark : AtmaColors.surfaceLight;
  final elevatedBg = dark ? AtmaColors.elevatedDark : AtmaColors.elevatedLight;
  final subtleBg = dark
      ? AtmaColors.surfaceSubtleDark
      : AtmaColors.surfaceSubtleLight;
  final primaryButtonBg = dark
      ? AtmaColors.ember
      : AtmaColors.primaryCta;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: AtmaColors.accentFor(brightness),
    onPrimary: dark ? AtmaColors.canvasDark : Colors.white,
    primaryContainer: dark
        ? AtmaColors.accentTintDark
        : AtmaColors.accentTintLight,
    onPrimaryContainer: AtmaColors.accentFor(brightness),
    secondary: AtmaColors.accentFor(brightness),
    onSecondary: dark ? AtmaColors.canvasDark : Colors.white,
    secondaryContainer: subtleBg,
    onSecondaryContainer: AtmaColors.accentFor(brightness),
    tertiary: dark ? AtmaColors.tertiaryDark : AtmaColors.tertiaryLight,
    onTertiary: dark ? AtmaColors.canvasDark : Colors.white,
    tertiaryContainer: dark ? AtmaColors.tealTintDark : AtmaColors.tealTintLight,
    onTertiaryContainer: dark
        ? AtmaColors.tealTintTextDark
        : AtmaColors.tealTintTextLight,
    error: dark ? AtmaColors.errorTextDark : AtmaColors.errorTextLight,
    onError: dark ? AtmaColors.canvasDark : Colors.white,
    errorContainer: dark
        ? AtmaColors.errorContainerDark
        : AtmaColors.errorContainerLight,
    onErrorContainer: dark
        ? AtmaColors.errorTextDark
        : AtmaColors.errorTextLight,
    surface: surfaceBg,
    onSurface: dark ? AtmaColors.textPrimaryDark : AtmaColors.textPrimaryLight,
    onSurfaceVariant: dark
        ? AtmaColors.textSecondaryDark
        : AtmaColors.textSecondaryLight,
    outline: dark ? AtmaColors.textDisabledDark : AtmaColors.textDisabledLight,
    outlineVariant: dark ? AtmaColors.outlineDark : AtmaColors.outlineLight,
    shadow: Colors.black,
    scrim: Colors.black,
    inverseSurface: dark ? AtmaColors.textPrimaryDark : AtmaColors.canvasDark,
    onInverseSurface: dark ? AtmaColors.canvasDark : AtmaColors.surfaceLight,
    inversePrimary: dark ? AtmaColors.primaryLight : AtmaColors.primaryDark,
    surfaceTint: Colors.transparent,
    surfaceContainerLowest: canvasBg,
    surfaceContainerLow: dark
        ? const Color(0xFF161719)
        : const Color(0xFFF0F2F5),
    surfaceContainer: surfaceBg,
    surfaceContainerHigh: subtleBg,
    surfaceContainerHighest: dark
        ? const Color(0xFF28292C)
        : const Color(0xFFE2E5EB),
  );

  final type = base.textTheme
      .copyWith(
        displaySmall: TextStyle(
          fontSize: isDevanagariUi ? 29 : 28,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
          height: isDevanagariUi ? 1.30 : 1.20,
          letterSpacing: isDevanagariUi ? 0 : -.5,
        ),
        headlineMedium: TextStyle(
          fontSize: isDevanagariUi ? 25 : 24,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
          height: isDevanagariUi ? 1.32 : 1.24,
          letterSpacing: isDevanagariUi ? 0 : -.35,
        ),
        headlineSmall: TextStyle(
          fontSize: isDevanagariUi ? 21 : 20,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
          height: isDevanagariUi ? 1.36 : 1.28,
          letterSpacing: isDevanagariUi ? 0 : -.2,
        ),
        titleLarge: TextStyle(
          fontSize: isDevanagariUi ? 19 : 18,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
          height: isDevanagariUi ? 1.4 : 1.32,
          letterSpacing: isDevanagariUi ? 0 : null,
        ),
        titleMedium: TextStyle(
          fontSize: isDevanagariUi ? 17 : 16,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
          height: isDevanagariUi ? 1.42 : 1.36,
          letterSpacing: isDevanagariUi ? 0 : null,
        ),
        titleSmall: TextStyle(
          fontSize: isDevanagariUi ? 15 : 14,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
          height: isDevanagariUi ? 1.4 : 1.35,
          letterSpacing: isDevanagariUi ? 0 : null,
        ),
        bodyLarge: TextStyle(
          fontSize: isDevanagariUi ? 16 : 15,
          fontWeight: FontWeight.w400,
          height: isDevanagariUi ? 1.55 : 1.5,
        ),
        bodyMedium: TextStyle(
          fontSize: isDevanagariUi ? 15 : 14,
          fontWeight: FontWeight.w400,
          height: isDevanagariUi ? 1.5 : 1.45,
        ),
        bodySmall: TextStyle(
          fontSize: isDevanagariUi ? 13.5 : 12,
          fontWeight: FontWeight.w400,
          height: isDevanagariUi ? 1.45 : 1.4,
        ),
        labelLarge: TextStyle(
          fontSize: isDevanagariUi ? 15 : 14,
          fontWeight: FontWeight.w600,
          letterSpacing: isDevanagariUi ? 0.1 : 0.0,
        ),
        labelMedium: TextStyle(
          fontSize: isDevanagariUi ? 13 : 12,
          fontWeight: FontWeight.w600,
          letterSpacing: isDevanagariUi ? 0 : null,
        ),
        labelSmall: TextStyle(
          fontSize: isDevanagariUi ? 12 : 11,
          fontWeight: isDevanagariUi ? FontWeight.w600 : FontWeight.w500,
          letterSpacing: isDevanagariUi ? 0 : null,
        ),
      )
      .apply(
        bodyColor: scheme.onSurface,
        displayColor: scheme.onSurface,
        fontFamily: uiFamily,
        fontFamilyFallback: fallbacks,
      );

  final rounded12 = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AtmaTokens.radiusMd),
  );
  final rounded16 = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AtmaTokens.radiusLg),
  );

  return base.copyWith(
    colorScheme: scheme,
    canvasColor: elevatedBg,
    scaffoldBackgroundColor: dark ? Colors.transparent : canvasBg,
    textTheme: type,
    visualDensity: VisualDensity.standard,
    splashFactory: InkSparkle.splashFactory,
    splashColor: scheme.primary.withValues(alpha: .10),
    highlightColor: scheme.primary.withValues(alpha: .06),
    hoverColor: scheme.primary.withValues(alpha: .05),
    focusColor: scheme.primary.withValues(alpha: .10),
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? AtmaColors.canvasDarkEdge : canvasBg,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      toolbarHeight: 56,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      systemOverlayStyle: dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      titleTextStyle: type.titleMedium?.copyWith(
        fontSize: isDevanagariUi ? 18 : 17,
        fontWeight: FontWeight.w600,
      ),
    ),
    cardTheme: CardThemeData(
      color: surfaceBg,
      margin: EdgeInsets.zero,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AtmaTokens.radiusLg),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      thickness: 1,
      space: 24,
    ),
    iconTheme: IconThemeData(color: scheme.onSurfaceVariant, size: AtmaTokens.iconMd),
    listTileTheme: ListTileThemeData(
      iconColor: scheme.onSurfaceVariant,
      minTileHeight: 54,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      shape: rounded12,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: subtleBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      labelStyle: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13.5),
      hintStyle: TextStyle(color: scheme.outline, fontSize: 13.5),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AtmaTokens.radiusMd),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AtmaTokens.radiusMd),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AtmaTokens.radiusMd),
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AtmaTokens.radiusMd),
        borderSide: BorderSide(color: scheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AtmaTokens.radiusMd),
        borderSide: BorderSide(color: scheme.error, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: primaryButtonBg,
        foregroundColor: AtmaColors.onAction,
        minimumSize: const Size(48, AtmaTokens.buttonHeight),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        elevation: 0,
        shape: rounded12,
        textStyle: type.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.primary,
        backgroundColor: subtleBg,
        minimumSize: const Size(48, AtmaTokens.buttonHeight),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: rounded12,
        side: BorderSide.none,
        textStyle: type.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: scheme.primary,
        minimumSize: const Size(48, 44),
        shape: rounded12,
        textStyle: type.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: scheme.onSurfaceVariant,
        minimumSize: const Size(44, 44),
        shape: rounded12,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      elevation: 1,
      highlightElevation: 2,
      backgroundColor: primaryButtonBg,
      foregroundColor: AtmaColors.onAction,
      shape: rounded16,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AtmaTokens.radiusSheet),
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: elevatedBg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AtmaTokens.radiusLg),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: surfaceBg,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      indicatorShape: rounded12,
      height: 68,
      elevation: 0,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 22,
          color: states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurfaceVariant,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => type.labelSmall?.copyWith(
          fontSize: isDevanagariUi ? 12 : 11,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w600
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurfaceVariant,
        ),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: subtleBg,
      selectedColor: scheme.primary.withValues(alpha: dark ? 0.20 : 0.12),
      secondarySelectedColor: scheme.primary.withValues(alpha: 0.14),
      disabledColor: scheme.surfaceContainerHighest,
      checkmarkColor: scheme.primary,
      labelStyle: type.labelMedium?.copyWith(
        color: scheme.onSurface,
        fontWeight: FontWeight.w500,
      ),
      secondaryLabelStyle: type.labelMedium?.copyWith(
        color: scheme.primary,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide.none,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: elevatedBg,
      contentTextStyle: type.bodyMedium?.copyWith(color: scheme.onSurface),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AtmaTokens.radiusMd),
      ),
      elevation: 0,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        visualDensity: VisualDensity.compact,
        shape: WidgetStatePropertyAll(rounded12),
        side: const WidgetStatePropertyAll(BorderSide.none),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return primaryButtonBg;
          }
          return surfaceBg;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AtmaColors.onAction;
          }
          return scheme.onSurface;
        }),
      ),
    ),
    drawerTheme: DrawerThemeData(
      backgroundColor: surfaceBg,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(
          right: Radius.circular(AtmaTokens.radiusSheet),
        ),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: elevatedBg,
      surfaceTintColor: Colors.transparent,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AtmaTokens.radiusMd),
      ),
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(elevatedBg),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(2),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AtmaTokens.radiusMd),
          ),
        ),
      ),
    ),
  );
});
