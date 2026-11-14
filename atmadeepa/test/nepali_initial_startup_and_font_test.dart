import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/screens/startup_screens.dart';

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
      'Splash and copy reveal immediately in Nepali when initialLanguage is Nepali',
      (tester) async {
        await tester.pumpWidget(
          const AtmadipaApp(
            initialLanguage: AppLanguage.nepali,
            autoAdvanceSplash: false,
          ),
        );

        // Frame 0: Splash screen is active and already localized to Nepali
        expect(find.byType(SplashScreen), findsOneWidget);

        // Advance animation to text reveal phase
        await tester.pump(const Duration(milliseconds: 1800));

        // Verify Nepali text is displayed
        expect(find.text('आत्मदीप - वेदान्त दर्शन'), findsOneWidget);
        expect(find.text('आत्मदीप • आत्माको प्रकाश'), findsOneWidget);
        expect(
          find.textContaining('असत्यबाट मलाई सत्यतर्फ लैजानुहोस्'),
          findsOneWidget,
        );

        // Verify English is NOT displayed
        expect(find.text('ĀtmaDīpa — Vedānta Darśana'), findsNothing);
        expect(find.text('ĀtmaDīpa • The Light of the Self'), findsNothing);
        expect(find.textContaining('Lead me from the unreal'), findsNothing);
      },
    );
  });

  group('Google Sans application fonts and sizing', () {
    test('Google Sans is bundled with its license and Noto fallback', () {
      expect(AtmaType.devanagariFamily, 'GoogleSans');
      expect(
        File('assets/fonts/GoogleSans-Variable.ttf').lengthSync(),
        greaterThan(1000000),
      );
      expect(File('assets/fonts/OFL-GoogleSans.txt').existsSync(), isTrue);
      expect(
        File('pubspec.yaml').readAsStringSync(),
        contains('family: GoogleSans'),
      );
      expect(AtmaType.fallbacks, contains('NotoSansDevanagari'));
    });

    test('AtmaType.forText applies Google Sans and appropriate sizing to Devanagari', () {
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
      'atmaTheme applies Google Sans and scaled textTheme for Nepali UI',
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

    test('atmaTheme applies Google Sans for Hindi UI too', () {
      final theme = atmaTheme(Brightness.dark, AppLanguage.hindi);
      expect(theme.textTheme.bodyMedium?.fontFamily, 'GoogleSans');
    });

    test('canonical Sanskrit retains its separate serif family', () {
      expect(AtmaType.scripture().fontFamily, 'NotoSerifDevanagari');
    });

    test('atmaTheme maintains Mulish for English UI', () {
      final theme = atmaTheme(Brightness.dark, AppLanguage.english);
      expect(theme.textTheme.bodyMedium?.fontFamily, 'Mulish');
      expect(theme.textTheme.bodyMedium?.fontSize, 14);
      expect(theme.textTheme.bodySmall?.fontSize, 12);
    });
  });
}
