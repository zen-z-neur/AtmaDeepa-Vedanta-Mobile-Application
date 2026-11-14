import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/sangha_refinement_journey.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('CAPTURE_SANGHA_REFINEMENT')) {
    test('export refined Sangha screens with real fonts', () {}, skip: true);
    return;
  }
  setUpAll(() async {
    for (final font in {
      'Mulish': 'Mulish-Variable.ttf',
      'GoogleSans': 'GoogleSans-Variable.ttf',
      'NotoSerifDevanagari': 'NotoSerifDevanagari-Variable.ttf',
    }.entries) {
      final bytes = await File('assets/fonts/${font.value}').readAsBytes();
      await (FontLoader(
        font.key,
      )..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
    }
    final icons = await File(
      'build/unit_test_assets/fonts/MaterialIcons-Regular.otf',
    ).readAsBytes();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(Future.value(ByteData.view(icons.buffer)))).load();
  });
  registerSanghaRefinementJourney(
    prepare: (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.15;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    },
    capture: (name, tester) async {
      await tester.pumpAndSettle();
      final canvas = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('sangha-refinement-canvas')),
      );
      await tester.runAsync(() async {
        final image = await canvas.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        final file = File(
          'artifacts/ui_review/${name.replaceFirst('sangha_refined_', 'sangha_refined_render_')}.png',
        );
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes!.buffer.asUint8List());
      });
    },
  );
}
