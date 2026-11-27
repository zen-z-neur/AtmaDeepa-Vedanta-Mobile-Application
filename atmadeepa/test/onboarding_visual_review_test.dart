import 'dart:io';
import 'dart:ui' as ui;

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/screens/onboarding_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    if (!const bool.fromEnvironment('CAPTURE_ONBOARDING_REVIEW')) return;
    catalog = await LocalCatalog.load();
    for (final font in {
      'Mulish': 'Mulish-Variable.ttf',
      'GoogleSans': 'GoogleSans-Variable.ttf',
      'NotoSerifDevanagari': 'NotoSerifDevanagari-Variable.ttf',
    }.entries) {
      final bytes = await File('assets/fonts/${font.value}').readAsBytes();
      final loader = FontLoader(font.key)
        ..addFont(Future.value(ByteData.view(bytes.buffer)));
      await loader.load();
    }
    final materialBytes = await File(
      'build/unit_test_assets/fonts/MaterialIcons-Regular.otf',
    ).readAsBytes();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(Future.value(ByteData.view(materialBytes.buffer)))).load();
  });

  testWidgets('capture onboarding visual review screenshots', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final app = AppController(catalog)..finishSplash();
    const captureKey = ValueKey('onboarding-review-canvas');
    await tester.pumpWidget(
      RepaintBoundary(
        key: captureKey,
        child: AtmadipaApp(controller: app),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();

    Future<void> capture(String name) async {
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: name);
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(captureKey),
      );
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        final file = File(
          r'C:\Users\CYBORG\.gemini\antigravity\brain\27d91ee4-b2a5-46ab-b825-5b3db864ddff\scratch\onboarding\'
          '$name.png',
        );
        await file.parent.create(recursive: true);
        await file.writeAsBytes(data!.buffer.asUint8List());
      });
    }

    // Light mode: pages 1..8
    for (var i = 0; i < onboardingPages.length; i++) {
      await capture('light_0${i + 1}_${onboardingPages[i].id}');
      if (i < onboardingPages.length - 1) {
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
      }
    }

    // Dark mode: go back from 8..1, capture 8..1
    app.setTheme(ThemeMode.dark);
    await tester.pumpAndSettle();
    for (var i = onboardingPages.length - 1; i >= 0; i--) {
      await capture('dark_0${i + 1}_${onboardingPages[i].id}');
      if (i > 0) {
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
      }
    }

    // Hindi: page 1 and page 4
    app.setTheme(ThemeMode.light);
    app.setUiLanguage(AppLanguage.hindi);
    await tester.pumpAndSettle();
    await capture('hindi_01_intro');

    final continueHindi = UiCopy.translate('Continue', AppLanguage.hindi);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text(continueHindi));
      await tester.pumpAndSettle();
    }
    await capture('hindi_04_ask');

    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  }, skip: !const bool.fromEnvironment('CAPTURE_ONBOARDING_REVIEW'));
}
