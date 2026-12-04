import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:atmadeepa/screens/startup_screens.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/ui_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  AssetImage logoAsset(Image image) {
    final provider = image.image;
    return (provider is ResizeImage ? provider.imageProvider : provider)
        as AssetImage;
  }

  test('Android padding preserves every original logo pixel', () async {
    final originalCodec = await ui.instantiateImageCodec(
      File('assets/branding/logo_round.png').readAsBytesSync(),
    );
    final paddedCodec = await ui.instantiateImageCodec(
      File('android/app/src/main/res/drawable-nodpi/launch_logo_padded.png')
          .readAsBytesSync(),
    );
    final original = (await originalCodec.getNextFrame()).image;
    final padded = (await paddedCodec.getNextFrame()).image;
    expect(padded.width, 512);
    expect(padded.height, 512);
    final originalPixels = (await original.toByteData())!.buffer.asUint8List();
    final paddedPixels = (await padded.toByteData())!.buffer.asUint8List();
    final offset = (padded.width - original.width) ~/ 2;
    for (var row = 0; row < original.height; row++) {
      final start = ((row + offset) * padded.width + offset) * 4;
      expect(
        paddedPixels.sublist(start, start + original.width * 4),
        orderedEquals(
          originalPixels.sublist(
            row * original.width * 4,
            (row + 1) * original.width * 4,
          ),
        ),
        reason: 'Original logo row $row must remain unchanged',
      );
    }
    for (final mode in ['values-v31', 'values-night-v31']) {
      expect(
        File('android/app/src/main/res/$mode/styles.xml').readAsStringSync(),
        contains('@mipmap/launch_splash_icon'),
      );
    }
    original.dispose();
    padded.dispose();
    originalCodec.dispose();
    paddedCodec.dispose();
  });
  test('Android 12 adaptive splash constrains artwork to 160dp', () {
    final adaptiveIcon = File(
      'android/app/src/main/res/mipmap-anydpi-v26/launch_splash_icon.xml',
    ).readAsStringSync();
    expect(adaptiveIcon, contains('<adaptive-icon'));
    expect(
      adaptiveIcon,
      contains(
        '<background android:drawable="@drawable/launch_splash_background"',
      ),
    );
    expect(
      adaptiveIcon,
      contains('<foreground android:drawable="@android:color/transparent"'),
    );
    final background = File(
      'android/app/src/main/res/drawable/launch_splash_background.xml',
    ).readAsStringSync();
    expect(
      background,
      contains('<solid android:color="@color/launch_background_color"'),
    );
    expect(
      background,
      contains('<item android:width="90dp" android:height="90dp"'),
    );
    expect(90 / 108 * 192, closeTo(160, .01));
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
  });
  test('native splash uses the unmodified original Aum-and-diya asset', () {
    final shared = File('assets/branding/logo_round.png').readAsBytesSync();
    expect(
      File('android/app/src/main/res/drawable/launch_logo.png')
          .readAsBytesSync(),
      orderedEquals(shared),
    );
  });
  for (final language in AppLanguage.values) {
    testWidgets('original brand logo is used in ${language.name}', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AtmaLocaleScope(language: language, child: const BrandLogo()),
        ),
      );
      final image = tester.widget<Image>(find.byType(Image));
      expect(logoAsset(image).assetName, 'assets/branding/logo_round_opt.png');
      await tester.runAsync(() async {
        await precacheImage(
          image.image,
          tester.element(find.byType(BrandLogo)),
        );
      });
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  for (final scenario in [
    (const Size(390, 844), 1.0),
    (const Size(360, 640), 1.0),
    (const Size(390, 844), 2.0),
  ]) {
    testWidgets('splash starts centered and only moves up: $scenario', (
      tester,
    ) async {
      final size = scenario.$1;
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              padding: const EdgeInsets.only(top: 24, bottom: 32),
              textScaler: TextScaler.linear(scenario.$2),
            ),
            child: const SplashScreen(),
          ),
        ),
      );
      await tester.runAsync(() async {
        final context = tester.element(find.byType(SplashScreen));
        await precacheImage(
          const AssetImage('assets/branding/splash_background.jpg'),
          context,
        );
        await precacheImage(
          const AssetImage('assets/branding/logo_round_opt.png'),
          context,
        );
      });
      final logo = find.byKey(const ValueKey('splash-logo'));
      final initialCenter = tester.getCenter(logo);
      expect(initialCenter.dx, closeTo(size.width / 2, .01));
      expect(initialCenter.dy, closeTo(size.height / 2, .01));
      expect(
        logoAsset(
          tester.widget<Image>(
            find.byKey(const ValueKey('splash-shared-artwork')),
          ),
        ).assetName,
        'assets/branding/logo_round_opt.png',
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('splash-shared-artwork'))),
        const Size(160, 160),
      );
      expect(
        tester.getCenter(find.byKey(const ValueKey('splash-shared-artwork'))),
        initialCenter,
      );
      final auraFinder = find.byKey(const ValueKey('splash-lamp-aura'));
      expect(auraFinder, findsOneWidget);
      expect(tester.getCenter(auraFinder), initialCenter);
      await tester.pump(SplashScreen.revealDuration * .18);
      expect(tester.getCenter(logo), initialCenter);
      var previousY = initialCenter.dy;
      for (var frame = 0; frame < 30; frame++) {
        await tester.pump(const Duration(milliseconds: 50));
        final center = tester.getCenter(logo);
        expect(center.dx, closeTo(size.width / 2, .01));
        expect(center.dy, lessThanOrEqualTo(previousY + .01));
        previousY = center.dy;
      }
      expect(previousY, lessThan(initialCenter.dy - 20));
      expect(find.byKey(const ValueKey('splash-wordmark')), findsOneWidget);
      expect(find.text('असतो मा सद्गमय'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('settings gate holds centered logo, then moves aura with it', (
    tester,
  ) async {
    const size = Size(390, 844);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final settings = Completer<void>();
    var completed = false;
    var soundCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: SplashScreen(
          settingsReady: settings.future,
          enableSound: false,
          onWordmarkSound: () => soundCount++,
          onRevealComplete: () => completed = true,
        ),
      ),
    );
    final logo = find.byKey(const ValueKey('splash-logo'));
    final aura = find.byKey(const ValueKey('splash-lamp-aura'));
    final initialCenter = tester.getCenter(logo);
    expect(tester.getCenter(aura), initialCenter);

    await tester.pump(const Duration(milliseconds: 700));
    expect(tester.getCenter(logo), initialCenter);
    expect(tester.getCenter(aura), initialCenter);
    await tester.pump(const Duration(seconds: 2));
    expect(tester.getCenter(logo), initialCenter);
    expect(tester.getCenter(aura), initialCenter);
    expect(completed, isFalse);
    expect(soundCount, 0);

    settings.complete();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));
    expect(tester.getCenter(logo).dy, lessThan(initialCenter.dy));
    expect(tester.getCenter(aura), tester.getCenter(logo));
    expect(soundCount, 1);
    await tester.pump(const Duration(seconds: 2));
    expect(completed, isTrue);
    expect(soundCount, 1);
    expect(tester.getCenter(aura), tester.getCenter(logo));
  });

  testWidgets('splash twinkle sound is skipped when animations are disabled', (
    tester,
  ) async {
    var soundCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: SplashScreen(
            enableSound: false,
            onWordmarkSound: () => soundCount++,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(soundCount, 0);
  });

  test('Cinzel bold font and splash twinkle audio are bundled in APK assets', () {
    expect(
      File('assets/fonts/Cinzel-Variable.ttf').lengthSync(),
      greaterThan(100000),
    );
    expect(File('assets/fonts/OFL-Cinzel.txt').existsSync(), isTrue);
    expect(
      File('assets/audio/splash_twinkle.mp3').lengthSync(),
      greaterThan(10000),
    );
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('family: Cinzel'));
    expect(pubspec, contains('assets/audio/splash_twinkle.mp3'));
  });
}
