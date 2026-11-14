import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/screens/startup_screens.dart';
import 'package:atmadeepa/ui_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('research typography, tonal tools and continuous brand reveal', (
    tester,
  ) async {
    Future<void> capture(String name) async {
      // Allow MaterialApp's theme interpolation and image decoding to finish
      // before the Android surface snapshot, including the first dark frame.
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: name);
      await binding.takeScreenshot('research_$name');
    }

    final timeline = AnimationController(vsync: tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: atmaTheme(Brightness.light),
        home: SplashScreen(revealAnimation: timeline),
      ),
    );
    await tester.runAsync(
      () => precacheImage(
        const AssetImage('assets/branding/logo_round.png'),
        tester.element(find.byType(SplashScreen)),
      ),
    );
    await binding.convertFlutterSurfaceToImage();
    await tester.pump();
    final logo = find.byKey(const ValueKey('splash-logo'));
    final initialCenter = tester.getCenter(logo);
    await binding.takeScreenshot('research_splash_center');
    for (final frame in [('glide', .5), ('reveal', 1.0)]) {
      timeline.value = frame.$2;
      await tester.pump();
      expect(tester.getCenter(logo).dy, lessThan(initialCenter.dy));
      await binding.takeScreenshot('research_splash_${frame.$1}');
    }
    await tester.pumpWidget(const SizedBox.shrink());
    timeline.dispose();

    final app = AppController(await LocalCatalog.load())
      ..themeMode = ThemeMode.light;
    await tester.pumpWidget(
      AtmadipaApp(controller: app, autoAdvanceSplash: false),
    );
    app.finishSplash();
    await capture('language');
    app.completeLanguageSelection(AppLanguage.english);
    await capture('onboarding');
    app.completeOnboarding();
    await capture('welcome');
    app.enterPreview();
    await capture('home_light');

    // Interact through the dock and confirm one reader navigator remains.
    await tester.tap(find.byKey(const ValueKey('dock-destination-1')));
    await tester.pumpAndSettle();
    expect(app.route.destination, Destination.reader);
    app.openPassage('gita_2_47');
    await capture('reader_light');
    expect(find.byKey(const ValueKey('verse_navigation')), findsOneWidget);
    final original = tester.widget<SelectableText>(
      find.byKey(const ValueKey('canonical_sanskrit_verse')),
    );
    expect(original.data, contains('कर्मण्येवाधिकारस्ते'));

    app.go(Destination.dictionary);
    await capture('vocabulary');
    app.go(Destination.acharya);
    await capture('acharya');
    app.openSettings();
    await capture('settings');

    for (final language in [AppLanguage.hindi, AppLanguage.nepali]) {
      app.setUiLanguage(language);
      app.home();
      await capture('home_${language.code}');
      app.openPassage('gita_2_47');
      await capture('reader_${language.code}');
    }
    app.setUiLanguage(AppLanguage.english);
    app.setTheme(ThemeMode.dark);
    app.home();
    await capture('home_dark');
    app.openPassage('gita_2_47');
    await capture('reader_dark');
    await tester.tap(find.byTooltip('Enter full screen'));
    await capture('reader_fullscreen_dark');
    expect(find.byType(AtmaNavigationDock), findsNothing);

    // Validate the opaque fallback on the same device with increased contrast.
    await tester.pumpWidget(
      MaterialApp(
        theme: atmaTheme(Brightness.light),
        home: MediaQuery(
          data: MediaQueryData.fromView(tester.view).copyWith(
            highContrast: true,
            disableAnimations: true,
            textScaler: TextScaler.linear(2),
          ),
          child: Scaffold(
            body: SafeArea(
              child: ListView(
                children: const [
                  AtmaGlass(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: AtmaText('Continue reading'),
                    ),
                  ),
                  Panel(
                    child: AtmaText(
                      'आत्मदीप · अध्ययन और मनन',
                      translate: false,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await capture('accessible_tools');
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });
}
