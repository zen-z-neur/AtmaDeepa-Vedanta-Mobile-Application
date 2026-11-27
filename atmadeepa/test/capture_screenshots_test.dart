import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();

    try {
      final mulishBytes = await File('assets/fonts/Mulish-Variable.ttf')
          .readAsBytes();
      final mulishLoader = FontLoader('Mulish');
      mulishLoader.addFont(Future.value(ByteData.view(mulishBytes.buffer)));
      await mulishLoader.load();

      final gsBytes = await File('assets/fonts/GoogleSans-Variable.ttf')
          .readAsBytes();
      final gsLoader = FontLoader('GoogleSans');
      gsLoader.addFont(Future.value(ByteData.view(gsBytes.buffer)));
      await gsLoader.load();
    } catch (_) {}
  });

  testWidgets('Capture Home Card Centered', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;

    final app = AppController(catalog);
    app.enterPreview();
    app.go(Destination.home);

    final repaintKey = GlobalKey();

    await tester.pumpWidget(
      RepaintBoundary(
        key: repaintKey,
        child: AtmadipaApp(controller: app, autoAdvanceSplash: false),
      ),
    );
    await tester.pumpAndSettle();

    // Scroll until VEDANTIC CONCEPTS & ANALOGIES section title is visible
    final sectionTitle = find.text('VEDANTIC CONCEPTS & ANALOGIES');
    await tester.scrollUntilVisible(
      sectionTitle,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    await tester.runAsync(() async {
      final boundary =
          repaintKey.currentContext!.findRenderObject()
              as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final pngBytes = byteData!.buffer.asUint8List();
      File('../capture_home_card_centered.png').writeAsBytesSync(pngBytes);
    });

    app.dispose();
  });
}
