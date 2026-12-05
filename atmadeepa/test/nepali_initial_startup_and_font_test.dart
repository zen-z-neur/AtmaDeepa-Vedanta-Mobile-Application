import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/screens/startup_screens.dart';
import 'package:atmadeepa/ui_components.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Initial UI Preferences & Startup Language', () {
    test('loadInitialUiSettings retrieves saved Nepali preference', () async {
      final memory = InMemorySharedPreferencesAsync.empty();
      SharedPreferencesAsyncPlatform.instance = memory;
      final prefs = SharedPreferencesAsync();
      await prefs.setString(
        'atmadipa_ui_preferences_v2',
        jsonEncode({'uiLanguage': 'ne', 'theme': 'dark'}),
      );

      final initial = await loadInitialUiSettings();
      expect(initial.language, AppLanguage.nepali);
      expect(initial.themeMode, ThemeMode.dark);
    });

    testWidgets(
      'Splash keeps minimal English ĀtmaDīpa wordmark and Sanskrit invocation even when initialLanguage is Nepali',
      (tester) async {
        await tester.pumpWidget(
          const AtmadipaApp(
            initialLanguage: AppLanguage.nepali,
            autoAdvanceSplash: false,
          ),
        );

        // Frame 0: Splash screen is active
        expect(find.byType(SplashScreen), findsOneWidget);

        // Advance animation to full reveal phase
        await tester.pump(const Duration(milliseconds: 1700));

        // Verify English-only ĀtmaDīpa wordmark and Sanskrit invocation
        expect(find.byKey(const ValueKey('splash-wordmark')), findsOneWidget);
        expect(find.bySemanticsLabel('ĀtmaDīpa'), findsOneWidget);
        expect(find.text('असतो मा सद्गमय'), findsOneWidget);

        // Verify legacy verbose splash copy is absent
        expect(find.text('आत्मदीप - वेदान्त दर्शन'), findsNothing);
        expect(find.text('ĀtmaDīpa — Vedānta Darśana'), findsNothing);
        expect(find.textContaining('Lead me from the unreal'), findsNothing);
      },
    );
  });

  group('Inter and Google Sans Devanagari UI fonts and sizing', () {
    late LocalCatalog catalog;
    late bool prevFetching;
    setUpAll(() async {
      catalog = await LocalCatalog.load();
      prevFetching = GoogleFonts.config.allowRuntimeFetching;
      GoogleFonts.config.allowRuntimeFetching = false;
    });
    tearDownAll(() {
      GoogleFonts.config.allowRuntimeFetching = prevFetching;
    });

    test('Inter and GoogleSans are bundled with Noto fallbacks', () {
      expect(AtmaType.uiFamily, 'Inter');
      expect(AtmaType.devanagariFamily, 'GoogleSans');
      expect(
        File('assets/fonts/Inter-Variable.ttf').lengthSync(),
        greaterThan(500000),
      );
      expect(
        File('assets/fonts/GoogleSans-Variable.ttf').lengthSync(),
        greaterThan(100000),
      );
      expect(File('assets/fonts/OFL-Inter.txt').existsSync(), isTrue);
      expect(
        File('pubspec.yaml').readAsStringSync(),
        contains('family: Inter'),
      );
      expect(
        File('pubspec.yaml').readAsStringSync(),
        contains('family: GoogleSans'),
      );
      expect(AtmaType.fallbacks, contains('GoogleSans'));
      expect(AtmaType.fallbacks, contains('NotoSansDevanagari'));
    });

    test('AtmaType.forText applies GoogleSans and appropriate sizing to Devanagari', () {
      const nepaliText = 'आत्मदीप';
      const originalStyle = TextStyle(
        fontSize: 14.0,
        height: 1.2,
        letterSpacing: -0.5,
      );

      final styled = AtmaType.forText(nepaliText, originalStyle);
      expect(styled.fontFamily, 'GoogleSans');
      // Sizing is bumped for Devanagari readability
      expect(styled.fontSize, 15.0);
      // Line height is relaxed to avoid clipping matras
      expect(styled.height, greaterThanOrEqualTo(1.35));
      // Negative letter-spacing is neutralized to protect ligatures and shirorekha
      expect(styled.letterSpacing, greaterThanOrEqualTo(0.0));
    });

    test(
      'atmaTheme applies GoogleSans and scaled textTheme for Nepali UI',
      () {
        final theme = atmaTheme(Brightness.dark, AppLanguage.nepali);
        expect(theme.textTheme.bodyMedium?.fontFamily, 'GoogleSans');
        expect(theme.textTheme.bodyMedium?.fontSize, 15);
        expect(theme.textTheme.bodySmall?.fontSize, 13.5);
        expect(theme.textTheme.labelLarge?.fontSize, 15);
        expect(theme.textTheme.labelSmall?.fontSize, 12);
        expect(theme.textTheme.bodyMedium?.height, 1.5);
      },
    );

    test('atmaTheme applies GoogleSans for Hindi UI too', () {
      final theme = atmaTheme(Brightness.dark, AppLanguage.hindi);
      expect(theme.textTheme.bodyMedium?.fontFamily, 'GoogleSans');
    });

    test('canonical Sanskrit retains its separate serif family', () {
      expect(AtmaType.scripture().fontFamily, 'NotoSerifDevanagari');
    });

    test(
      'AtmaType.scripture resolves selectable Sanskrit fonts distinctly from UI font',
      () async {
        final serif = AtmaType.scripture(fontName: 'Noto Serif Devanagari');
        final sans = AtmaType.scripture(fontName: 'Noto Sans Devanagari');
        final martel = AtmaType.scripture(fontName: 'Martel');
        final rozha = AtmaType.scripture(fontName: 'Rozha One');
        final tiro = AtmaType.scripture(fontName: 'Tiro Devanagari Sanskrit');

        expect(serif.fontFamily, 'NotoSerifDevanagari');
        expect(sans.fontFamily, 'NotoSansDevanagari');
        expect(martel.fontFamily, isNot('Martel'));
        expect(martel.fontFamily, isNot('GoogleSans'));
        expect(martel.fontFamilyFallback, contains('NotoSerifDevanagari'));
        expect(rozha.fontFamily, isNot('RozhaOne'));
        expect(rozha.fontFamily, isNot('GoogleSans'));
        expect(tiro.fontFamily, isNot('GoogleSans'));
        expect(tiro.fontFamily, isNot(serif.fontFamily));

        await GoogleFonts.pendingFonts().then<void>((_) {}, onError: (_) {});
      },
    );

    testWidgets(
      'Sanskrit font picker and verse size preview follow app.sanskritFont',
      (tester) async {
        final app = AppController(catalog)..enterPreview();
        addTearDown(app.dispose);

        await tester.pumpWidget(
          AtmaLocaleScope(
            language: AppLanguage.nepali,
            child: MaterialApp(
              theme: atmaTheme(Brightness.light, AppLanguage.nepali),
              home: Scaffold(
                body: Builder(
                  builder: (context) => Column(
                    children: [
                      TextButton(
                        key: const ValueKey('open_font_picker'),
                        onPressed: () => showSanskritFontPicker(context, app),
                        child: const Text('Fonts'),
                      ),
                      TextButton(
                        key: const ValueKey('open_size_picker'),
                        onPressed: () => showSizePicker(context, app),
                        child: const Text('Size'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const ValueKey('open_font_picker')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('sanskrit_font_live_preview')),
          findsOneWidget,
        );
        final initialPreview = tester.widget<Text>(
          find.text('कर्मण्येवाधिकारस्ते मा फलेषु कदाचन'),
        );
        expect(initialPreview.style?.fontFamily, 'NotoSerifDevanagari');

        await tester.dragUntilVisible(
          find.text('Noto Sans Devanagari'),
          find.byType(ListView),
          const Offset(0, -300),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Noto Sans Devanagari').last);
        await tester.pumpAndSettle();

        expect(app.sanskritFont, 'Noto Sans Devanagari');
        final updatedPreview = tester.widget<Text>(
          find.text('कर्मण्येवाधिकारस्ते मा फलेषु कदाचन'),
        );
        expect(updatedPreview.style?.fontFamily, 'NotoSansDevanagari');

        Navigator.of(tester.element(find.byType(ListView))).pop();
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('open_size_picker')));
        await tester.pumpAndSettle();

        final sizePreview = tester.widget<Text>(find.text('अयमात्मा ब्रह्म'));
        expect(sizePreview.style?.fontFamily, 'NotoSansDevanagari');
      },
    );

    test('atmaTheme applies Inter for English UI', () {
      final theme = atmaTheme(Brightness.dark, AppLanguage.english);
      expect(theme.textTheme.bodyMedium?.fontFamily, 'Inter');
      expect(theme.textTheme.bodyMedium?.fontSize, 14);
      expect(theme.textTheme.bodySmall?.fontSize, 12);
    });
  });
}
