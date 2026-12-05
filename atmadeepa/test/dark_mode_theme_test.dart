import 'dart:io';

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/startup_screens.dart';
import 'package:atmadeepa/ui_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

String assetNameOf(ImageProvider provider) {
  final resolved = provider is ResizeImage ? provider.imageProvider : provider;
  return (resolved as AssetImage).assetName;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Dark Mode Assets & Configuration', () {
    test('Dark logo assets exist on disk with valid file sizes', () {
      final roundDark = File('assets/branding/logo_round_dark.png');
      final squareDark = File('assets/branding/logo_square_dark.png');
      final nightPadded = File(
        'android/app/src/main/res/drawable-night-nodpi/launch_logo_padded.png',
      );
      final nightLogo = File(
        'android/app/src/main/res/drawable-night/launch_logo.png',
      );
      final nightBrandMark = File(
        'android/app/src/main/res/drawable-night/launch_brand_mark.png',
      );

      expect(roundDark.existsSync(), isTrue);
      expect(squareDark.existsSync(), isTrue);
      expect(nightPadded.existsSync(), isTrue);
      expect(nightLogo.existsSync(), isTrue);
      expect(nightBrandMark.existsSync(), isTrue);

      expect(roundDark.lengthSync(), greaterThan(10000));
      expect(squareDark.lengthSync(), greaterThan(10000));
      expect(nightPadded.lengthSync(), greaterThan(10000));
      expect(nightBrandMark.lengthSync(), greaterThan(10000));
    });

    test('Native Android launch resources follow light and dark modes', () {
      final lightColors = File('android/app/src/main/res/values/colors.xml')
          .readAsStringSync();
      expect(lightColors, contains('#F4F5F7'));
      expect(lightColors, contains('launch_background_light'));
      expect(lightColors, contains('launch_background_dark'));

      final nightColors = File(
        'android/app/src/main/res/values-night/colors.xml',
      ).readAsStringSync();
      expect(nightColors, contains('#121315'));

      final nightStyles = File(
        'android/app/src/main/res/values-night/styles.xml',
      ).readAsStringSync();
      expect(
        nightStyles,
        contains('parent="@android:style/Theme.Black.NoTitleBar"'),
      );

      final nightV31Styles = File(
        'android/app/src/main/res/values-night-v31/styles.xml',
      ).readAsStringSync();
      expect(
        nightV31Styles,
        contains('parent="@android:style/Theme.Black.NoTitleBar"'),
      );
      expect(nightV31Styles, contains('@mipmap/launch_splash_icon'));

      expect(
        File('android/app/src/main/res/drawable/launch_brand_mark.png')
            .readAsBytesSync(),
        orderedEquals(File('assets/branding/logo_round.png').readAsBytesSync()),
      );
      expect(
        File('android/app/src/main/res/drawable-night/launch_brand_mark.png')
            .readAsBytesSync(),
        orderedEquals(
          File('assets/branding/logo_round_dark.png').readAsBytesSync(),
        ),
      );

      final activity = File(
        'android/app/src/main/kotlin/com/atmadeep/atmadeep/MainActivity.kt',
      ).readAsStringSync();
      expect(activity, contains('setApplicationNightMode'));
      expect(activity, contains('LaunchThemeLight'));
      expect(activity, contains('LaunchThemeDark'));
    });

    test('Native iOS launch resources follow light and dark appearances', () {
      final launchImages = File(
        'ios/Runner/Assets.xcassets/LaunchImage.imageset/Contents.json',
      ).readAsStringSync();
      expect(launchImages, contains('"filename" : "LaunchLogo.png"'));
      expect(launchImages, contains('"filename" : "LaunchLogoDark.png"'));

      final launchColors = File(
        'ios/Runner/Assets.xcassets/LaunchCanvas.colorset/Contents.json',
      ).readAsStringSync();
      expect(launchColors, contains('"red": "0.9568627451"'));
      expect(launchColors, contains('"red": "0.0705882353"'));
    });

    test('AppController defaults to the light appearance', () async {
      final catalog = await LocalCatalog.load();
      final controller = AppController(catalog);
      expect(controller.themeMode, ThemeMode.light);
    });
  });

  group('BrandLogo Dynamic Theming', () {
    testWidgets('BrandLogo uses light logo in light brightness', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: const Scaffold(
            body: AtmaLocaleScope(
              language: AppLanguage.english,
              child: BrandLogo(),
            ),
          ),
        ),
      );

      final image = tester.widget<Image>(find.byType(Image));
      expect(assetNameOf(image.image), 'assets/branding/logo_round_opt.png');
    });

    testWidgets('BrandLogo uses dark logo in dark brightness', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: const Scaffold(
            body: AtmaLocaleScope(
              language: AppLanguage.english,
              child: BrandLogo(),
            ),
          ),
        ),
      );

      final image = tester.widget<Image>(find.byType(Image));
      expect(
        assetNameOf(image.image),
        'assets/branding/logo_round_dark_opt.png',
      );
    });
  });

  group('SplashScreen Dynamic Logo Theming', () {
    testWidgets('SplashScreen displays dark logo in dark mode', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(theme: ThemeData.dark(), home: const SplashScreen()),
      );

      final image = tester.widget<Image>(
        find.byKey(const ValueKey('splash-shared-artwork')),
      );
      expect(
        assetNameOf(image.image),
        'assets/branding/logo_round_dark_opt.png',
      );
    });

    testWidgets('SplashScreen displays light logo in light mode', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(theme: ThemeData.light(), home: const SplashScreen()),
      );

      final image = tester.widget<Image>(
        find.byKey(const ValueKey('splash-shared-artwork')),
      );
      expect(assetNameOf(image.image), 'assets/branding/logo_round_opt.png');
    });
  });
}
