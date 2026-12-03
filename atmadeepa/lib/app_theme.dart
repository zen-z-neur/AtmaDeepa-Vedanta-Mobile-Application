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

/// Stable section accents shared by scripture, vocabulary and inquiry pages.
/// Gold scripture, orange study accents and sage reflection.
enum AtmaTone {
  scripture(Color(0xFF876338), Color(0xFFE4C391)),
  meaning(AtmaColors.primaryLight, AtmaColors.primaryDark),
  study(AtmaColors.primaryLight, AtmaColors.primaryDark),
  wisdom(AtmaColors.primaryLight, AtmaColors.primaryDark),
  contemplation(Color(0xFF556346), Color(0xFFC0CCB3));

  const AtmaTone(this.light, this.dark);
  final Color light, dark;

  Color accent(BuildContext context) {
    if (this == meaning || this == study || this == wisdom) {
      return AtmaColors.accent(context);
    }
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  /// Base tint for the shared glass material, with scripture slightly distinct.
  Color surface(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (this == AtmaTone.scripture) {
      return dark ? AtmaColors.accentTintDark : AtmaColors.accentTintLight;
    }
    return dark ? AtmaColors.surfaceDark : AtmaColors.surfaceLight;
  }

  /// A stronger accent contour distinguishes canonical scripture.
  Color border(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (this == AtmaTone.scripture) {
      return AtmaColors.primaryCta.withValues(alpha: dark ? .50 : .40);
    }
    return dark ? AtmaColors.outlineDark : AtmaColors.outlineLight;
  }

  /// Tactile mass for tone badges and pills using the spec's Accent Tint.
  Color badgeMass(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? AtmaColors.accentTintDark
      : AtmaColors.accentTintLight;

  /// Border for tone badges.
  Color badgeBorder(BuildContext context) =>
      accent(context).withValues(alpha: .36);
}

abstract final class AtmaColors {
  // The original Home button palette is the source for every action accent.
  static const _homeOrangeDark = Color(0xFFE9783D);
  static const _homeOrangeDeepDark = Color(0xFFB94728);
  static const _homeOrangeLight = Color(0xFFE86A35);
  static const _homeOrangeDeepLight = Color(0xFFC84926);

  /// One palette, preserving the original Home buttons in each appearance.
  static const actionColors = {
    Brightness.dark: [_homeOrangeDark, _homeOrangeDeepDark],
    Brightness.light: [_homeOrangeLight, _homeOrangeDeepLight],
  };

  /// One gradient direction used by buttons, chips and floating actions.
  static const actionGradientPattern = (
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const primaryCta = _homeOrangeDeepLight;
  static const onAction = Colors.white;
  static const primaryDark = _homeOrangeDark;
  static const primaryLight = _homeOrangeLight;
  static const papaya = _homeOrangeDark;
  static const ember = _homeOrangeDeepDark;

  /// Secondary controls share the same orange accent family.
  static const secondaryDark = primaryDark;
  static const secondaryLight = primaryLight;

  /// Tertiary sage, distinct from destructive actions.
  static const tertiaryDark = Color(0xFFC0CCB3);
  static const tertiaryLight = Color(0xFF556346);

  /// Accent tint for chips and scripture.
  static const accentTintDark = Color(0xFF3A241C);
  static const accentTintLight = Color(0xFFF9EAE1);

  /// Background canvas.
  static const canvasDark = Color(0xFF100B09);
  static const canvasLight = Color(0xFFFBF5EF);

  /// Base surface tint.
  static const surfaceDark = Color(0xFF211713);
  static const surfaceLight = Color(0xFFFFFCF9);

  /// Elevated pop-out tint.
  static const elevatedDark = Color(0xFF30211A);
  static const elevatedLight = Color(0xFFFFFFFF);

  /// Contour colors.
  static const outlineDark = Color(0xFF64483A);
  static const outlineLight = Color(0xFFD9C6B8);

  /// Active orange contour.
  static const outlineActive = primaryCta;

  /// Text Primary (High): pure white in Dark, pure black in Light
  static const textPrimaryDark = Color(0xFFFFFFFF);
  static const textPrimaryLight = Color(0xFF000000);

  /// Secondary reading text.
  static const textSecondaryDark = Color(0xFFCCCCCC);
  static const textSecondaryLight = Color(0xFF383838);

  /// Disabled / hint text.
  static const textDisabledDark = Color(0xFFA0A0A0);
  static const textDisabledLight = Color(0xFF757575);

  /// Error Text: #E06C5E (Dark) / #A62417 (Light)
  static const errorTextDark = Color(0xFFE06C5E);
  static const errorTextLight = Color(0xFFA62417);

  /// Error Container: #2D1412 (Dark) / #FADAD6 (Light)
  static const errorContainerDark = Color(0xFF2D1412);
  static const errorContainerLight = Color(0xFFFADAD6);

  // --- Classical Aliases for Existing Call Sites ---
  static const turmeric = primaryCta;
  static const gold = Color(0xFFD9B780);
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

  /// Refined warm accent tint mass
  static Color tint(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? accentTintDark
      : accentTintLight;

  /// Distinct tactile mass for badges, monograms, chips and halos
  static Color badgeMass(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? accentTintDark.withValues(alpha: 0.78)
      : accentTintLight.withValues(alpha: 0.88);

  /// Distinct structural mass for navigation bars, headers and toolbars
  static Color headerMass(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? elevatedDark.withValues(alpha: 0.90)
      : surfaceLight.withValues(alpha: 0.90);

  static Color glassFill(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? surfaceDark.withValues(alpha: 0.76)
      : surfaceLight.withValues(alpha: 0.84);

  static Color glassEdge(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? const Color(0x18FFFFFF)
      : const Color(0x12000000);

  /// Distinct warm accent mass for user message containers
  static Color userBubbleMass(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? accentTintDark
      : accentTintLight;

  /// Distinct calm card mass for Acharya message containers
  static Color acharyaBubbleMass(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? surfaceDark
      : surfaceLight;

  /// Theme-aware orange for text, icons, focus and selected-state contours.
  static Color accentFor(Brightness brightness) =>
      brightness == Brightness.dark ? primaryDark : _homeOrangeDeepLight;

  static Color accent(BuildContext context) =>
      accentFor(Theme.of(context).brightness);

  static Color headingContrast(BuildContext context) => accent(context);

  /// Sacred golden halo glow
  static Color goldGlow(BuildContext context) => Color.alphaBlend(
    primaryCta.withValues(
      alpha: Theme.of(context).brightness == Brightness.dark ? .20 : .12,
    ),
    Theme.of(context).colorScheme.surface,
  );

  static Color goldTint(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? accentTintDark
      : accentTintLight;

  /// The original Home gradient, shared by every primary action.
  static List<Color> actionGradient(BuildContext context) =>
      actionColors[Theme.of(context).brightness]!;

  /// Active hover gradient for primary action buttons:
  /// subtly lifts in luminosity and warmth when hovered.
  static List<Color> actionGradientHover(BuildContext context) =>
      actionGradient(context)
          .map((color) => Color.lerp(color, Colors.white, .06)!)
          .toList(growable: false);

  static LinearGradient actionFill(
    BuildContext context, {
    bool hovered = false,
  }) => LinearGradient(
    begin: actionGradientPattern.begin,
    end: actionGradientPattern.end,
    colors: hovered ? actionGradientHover(context) : actionGradient(context),
  );

  /// Subtle low-range tonal gradient for secondary/tonal actions.
  static List<Color> tonalGradient(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;
    return actionGradient(context)
        .map((color) => Color.alphaBlend(color.withValues(alpha: .12), surface))
        .toList(growable: false);
  }

  /// Active hover gradient for tonal buttons.
  static List<Color> tonalGradientHover(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;
    return actionGradient(context)
        .map((color) => Color.alphaBlend(color.withValues(alpha: .18), surface))
        .toList(growable: false);
  }

  /// Subtle ambient background gradient:
  /// Subtle orange radiance fading into the dark canvas or pale ivory.
  static Gradient backgroundGradient(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark
        ? const RadialGradient(
            center: Alignment(0.0, -0.25),
            radius: 1.25,
            colors: [Color(0xFF2E1911), Color(0xFF1B0E0A), canvasDark],
            stops: [0.0, 0.45, 1.0],
          )
        : const RadialGradient(
            center: Alignment(0.0, -0.3),
            radius: 1.35,
            colors: [Color(0xFFFFFCF7), canvasLight, Color(0xFFF3E6DB)],
            stops: [0.0, 0.5, 1.0],
          );
  }
}

abstract final class AtmaType {
  static const uiFamily = 'Mulish';
  static const devanagariFamily = 'GoogleSans';
  static const scriptureFamily = 'NotoSerifDevanagari';
  static const fallbacks = <String>[
    'GoogleSans',
    'NotoSansDevanagari',
    'NotoSans',
    'NotoSerifDevanagari',
  ];

  static final _devanagari = RegExp(
    r'[\u0900-\u097F\u1CD0-\u1CFF\uA8E0-\uA8FF]',
  );

  /// Match the actual content script, independently of the interface locale.
  /// Preserve explicit Sanskrit font choices in the Reader.
  static TextStyle forText(String text, TextStyle? style) {
    final hasDevanagari = _devanagari.hasMatch(text);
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

  static TextStyle scripture({
    String? fontName,
    double? size,
    FontWeight weight = FontWeight.w500,
    Color? color,
    double height = 1.34,
  }) {
    final name = fontName ?? 'Noto Serif Devanagari';
    final localFamily = switch (name) {
      'Noto Serif Devanagari' => scriptureFamily,
      'Noto Sans Devanagari' => 'NotoSansDevanagari',
      'Martel' => 'Martel',
      'Rozha One' => 'RozhaOne',
      _ => null,
    };

    if (localFamily != null) {
      return TextStyle(
        locale: const Locale('sa'),
        fontFamily: localFamily,
        fontFamilyFallback: fallbacks,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      );
    }

    try {
      return GoogleFonts.getFont(
        name,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        locale: const Locale('sa'),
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
  // English UI uses Mulish; Hindi and Nepali UI uses bundled Google Sans.
  final uiFamily = isDevanagariUi
      ? AtmaType.devanagariFamily
      : AtmaType.uiFamily;
  final fallbacks = isDevanagariUi
      ? <String>[AtmaType.uiFamily, 'NotoSans', ...AtmaType.fallbacks]
      : AtmaType.fallbacks;
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: uiFamily,
    fontFamilyFallback: fallbacks,
  );
  final scheme = ColorScheme(
    brightness: brightness,
    primary: AtmaColors.accentFor(brightness),
    onPrimary: dark ? const Color(0xFF0D0907) : Colors.white,
    primaryContainer: dark
        ? AtmaColors.accentTintDark
        : AtmaColors.accentTintLight,
    onPrimaryContainer: AtmaColors.accentFor(brightness),
    secondary: AtmaColors.accentFor(brightness),
    onSecondary: dark ? const Color(0xFF0D0907) : Colors.white,
    secondaryContainer: dark
        ? const Color(0xFF3B291E)
        : const Color(0xFFF4E5D7),
    onSecondaryContainer: AtmaColors.accentFor(brightness),
    tertiary: dark ? AtmaColors.tertiaryDark : AtmaColors.tertiaryLight,
    onTertiary: dark ? const Color(0xFF0D0907) : Colors.white,
    tertiaryContainer: dark ? const Color(0xFF2D3023) : const Color(0xFFE8EBDD),
    onTertiaryContainer: dark
        ? AtmaColors.tertiaryDark
        : AtmaColors.tertiaryLight,
    error: dark ? AtmaColors.errorTextDark : AtmaColors.errorTextLight,
    onError: dark ? const Color(0xFF2D1412) : Colors.white,
    errorContainer: dark
        ? AtmaColors.errorContainerDark
        : AtmaColors.errorContainerLight,
    onErrorContainer: dark
        ? AtmaColors.errorTextDark
        : AtmaColors.errorTextLight,
    surface: dark ? AtmaColors.surfaceDark : AtmaColors.surfaceLight,
    onSurface: dark ? AtmaColors.textPrimaryDark : AtmaColors.textPrimaryLight,
    onSurfaceVariant: dark
        ? AtmaColors.textSecondaryDark
        : AtmaColors.textSecondaryLight,
    outline: dark ? AtmaColors.textDisabledDark : AtmaColors.textDisabledLight,
    outlineVariant: dark ? AtmaColors.outlineDark : AtmaColors.outlineLight,
    shadow: Colors.black,
    scrim: Colors.black,
    inverseSurface: dark ? AtmaColors.textPrimaryDark : const Color(0xFF241A17),
    onInverseSurface: dark ? const Color(0xFF0D0907) : AtmaColors.surfaceLight,
    inversePrimary: dark ? AtmaColors.primaryLight : AtmaColors.primaryDark,
    surfaceTint: AtmaColors.primaryCta,
    surfaceContainerLowest: dark
        ? AtmaColors.canvasDark
        : AtmaColors.elevatedLight,
    surfaceContainerLow: dark
        ? const Color(0xFF1B110E)
        : const Color(0xFFFFF9F4),
    surfaceContainer: dark ? AtmaColors.surfaceDark : AtmaColors.surfaceLight,
    surfaceContainerHigh: dark
        ? const Color(0xFF2B1D17)
        : const Color(0xFFF9EEE5),
    surfaceContainerHighest: dark
        ? AtmaColors.elevatedDark
        : const Color(0xFFF3E4D8),
  );

  final type = base.textTheme
      .copyWith(
        displaySmall: TextStyle(
          fontSize: isDevanagariUi ? 35 : 34,
          fontWeight: FontWeight.w700,
          color: dark ? Colors.white : Colors.black,
          height: isDevanagariUi ? 1.28 : 1.18,
          letterSpacing: isDevanagariUi ? 0 : -.7,
        ),
        headlineMedium: TextStyle(
          fontSize: isDevanagariUi ? 29 : 28,
          fontWeight: FontWeight.w700,
          color: dark ? Colors.white : Colors.black,
          height: isDevanagariUi ? 1.30 : 1.22,
          letterSpacing: isDevanagariUi ? 0 : -.45,
        ),
        headlineSmall: TextStyle(
          fontSize: isDevanagariUi ? 24 : 23,
          fontWeight: FontWeight.w700,
          color: dark ? Colors.white : Colors.black,
          height: isDevanagariUi ? 1.36 : 1.3,
          letterSpacing: isDevanagariUi ? 0 : -.2,
        ),
        titleLarge: TextStyle(
          fontSize: isDevanagariUi ? 21 : 20,
          fontWeight: FontWeight.w700,
          color: dark ? Colors.white : Colors.black,
          height: isDevanagariUi ? 1.4 : 1.35,
          letterSpacing: isDevanagariUi ? 0 : null,
        ),
        titleMedium: TextStyle(
          fontSize: isDevanagariUi ? 17 : 16,
          fontWeight: FontWeight.w700,
          color: dark ? Colors.white : Colors.black,
          height: isDevanagariUi ? 1.42 : 1.4,
          letterSpacing: isDevanagariUi ? 0 : null,
        ),
        titleSmall: TextStyle(
          fontSize: isDevanagariUi ? 15 : 14,
          fontWeight: FontWeight.w700,
          color: dark ? Colors.white : Colors.black,
          height: isDevanagariUi ? 1.4 : 1.35,
          letterSpacing: isDevanagariUi ? 0 : null,
        ),
        bodyLarge: TextStyle(
          fontSize: isDevanagariUi ? 17 : 16,
          height: isDevanagariUi ? 1.55 : 1.5,
        ),
        bodyMedium: TextStyle(
          fontSize: isDevanagariUi ? 15 : 14,
          height: isDevanagariUi ? 1.5 : 1.45,
        ),
        bodySmall: TextStyle(
          fontSize: isDevanagariUi ? 13.5 : 12,
          height: isDevanagariUi ? 1.45 : 1.4,
        ),
        labelLarge: TextStyle(
          fontSize: isDevanagariUi ? 15 : 14,
          fontWeight: FontWeight.w600,
          letterSpacing: isDevanagariUi ? 0.2 : .1,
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
    borderRadius: BorderRadius.circular(12),
  );
  final rounded16 = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
  );

  return base.copyWith(
    colorScheme: scheme,
    canvasColor: (dark ? AtmaColors.elevatedDark : AtmaColors.elevatedLight)
        .withValues(alpha: 0.90),
    scaffoldBackgroundColor: Colors.transparent,
    textTheme: type,
    visualDensity: VisualDensity.standard,
    splashFactory: InkSparkle.splashFactory,
    splashColor: scheme.primary.withValues(alpha: .16),
    highlightColor: scheme.primary.withValues(alpha: .09),
    hoverColor: scheme.primary.withValues(alpha: .07),
    focusColor: scheme.primary.withValues(alpha: .12),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      systemOverlayStyle: dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      titleTextStyle: type.titleMedium?.copyWith(
        fontSize: isDevanagariUi ? 19 : 18,
      ),
    ),
    cardTheme: CardThemeData(
      color: dark
          ? AtmaColors.surfaceDark.withValues(alpha: 0.76)
          : AtmaColors.surfaceLight.withValues(alpha: 0.86),
      margin: EdgeInsets.zero,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 24),
    iconTheme: IconThemeData(color: scheme.onSurfaceVariant, size: 22),
    listTileTheme: ListTileThemeData(
      iconColor: scheme.onSurfaceVariant,
      minTileHeight: 56,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      shape: rounded12,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0x4D100B09) : const Color(0xB3FFFFFF),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      labelStyle: TextStyle(color: scheme.onSurfaceVariant),
      hintStyle: TextStyle(color: scheme.outline),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.error, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AtmaColors.primaryCta,
        foregroundColor: AtmaColors.onAction,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        elevation: 0,
        shape: const StadiumBorder(),
        textStyle: type.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.primary,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outlineVariant),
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
        minimumSize: const Size(48, 48),
        shape: rounded12,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      elevation: 2,
      highlightElevation: 3,
      backgroundColor: AtmaColors.primaryCta,
      foregroundColor: AtmaColors.onAction,
      shape: rounded16,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor:
          (dark ? AtmaColors.elevatedDark : AtmaColors.surfaceLight).withValues(
            alpha: 0.90,
          ),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      indicatorShape: const StadiumBorder(),
      height: 70,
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
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurfaceVariant,
        ),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: dark
          ? AtmaColors.elevatedDark.withValues(alpha: 0.72)
          : AtmaColors.accentTintLight.withValues(alpha: 0.78),
      selectedColor: scheme.primary.withValues(alpha: dark ? 0.24 : 0.16),
      secondarySelectedColor: scheme.secondary.withValues(alpha: 0.20),
      disabledColor: scheme.surfaceContainerHighest,
      checkmarkColor: scheme.primary,
      labelStyle: type.labelMedium?.copyWith(
        color: scheme.onSurface,
        fontWeight: FontWeight.w600,
      ),
      secondaryLabelStyle: type.labelMedium?.copyWith(
        color: scheme.primary,
        fontWeight: FontWeight.w700,
      ),
      side: BorderSide.none,
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark
          ? AtmaColors.elevatedDark
          : AtmaColors.elevatedLight,
      contentTextStyle: type.bodyMedium?.copyWith(color: scheme.onSurface),
      shape: rounded12,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        visualDensity: VisualDensity.compact,
        shape: WidgetStatePropertyAll(rounded12),
        side: WidgetStatePropertyAll(BorderSide(color: scheme.outlineVariant)),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return scheme.primary;
          }
          return dark
              ? AtmaColors.surfaceDark.withValues(alpha: 0.76)
              : AtmaColors.surfaceLight.withValues(alpha: 0.84);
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
      backgroundColor: dark ? AtmaColors.surfaceDark : AtmaColors.surfaceLight,
      elevation: 16,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(28)),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: (dark ? AtmaColors.elevatedDark : AtmaColors.surfaceLight)
          .withValues(alpha: 0.90),
      surfaceTintColor: Colors.transparent,
      elevation: 10,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(
          (dark ? AtmaColors.elevatedDark : AtmaColors.surfaceLight).withValues(
            alpha: 0.90,
          ),
        ),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(10),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: scheme.outlineVariant),
          ),
        ),
      ),
    ),
  );
});
