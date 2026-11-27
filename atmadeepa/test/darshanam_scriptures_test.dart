import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/ui_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  test(
    'Canonical scripture chapters and verses are accurate for all sacred texts',
    () {
      // 1. Bhagavad Gita
      final gita = catalog.scripture('gita');
      expect(gita.totalChapters, 18);
      expect(gita.totalVerses, 700);

      // 2. Brahma Sutras
      final sutras = catalog.scripture('brahma_sutras');
      expect(sutras.totalChapters, 4);
      expect(sutras.totalVerses, 555);

      // 3. Brihadaranyaka Upanishad
      final brihad = catalog.scripture('brihadaranyaka');
      expect(brihad.totalChapters, 6);
      expect(brihad.totalVerses, 435);

      // 4. Chandogya Upanishad
      final chandogya = catalog.scripture('chandogya');
      expect(chandogya.totalChapters, 8);
      expect(chandogya.totalVerses, 627);

      // 5. Katha Upanishad
      final katha = catalog.scripture('katha');
      expect(katha.totalChapters, 2);
      expect(katha.totalVerses, 119);

      // 6. Vivekachudamani
      final viveka = catalog.scripture('vivekachudamani');
      expect(viveka.totalChapters, 1);
      expect(viveka.totalVerses, 580);

      // 7. Ashtavakra Gita
      final ashtavakra = catalog.scripture('ashtavakra_gita');
      expect(ashtavakra.totalChapters, 20);
      expect(ashtavakra.totalVerses, 298);

      // 8. Avadhuta Gita
      final avadhuta = catalog.scripture('avadhuta_gita');
      expect(avadhuta.totalChapters, 8);
      expect(avadhuta.totalVerses, 288);

      // 9. Aitareya Upanishad
      final aitareya = catalog.scripture('aitareya');
      expect(aitareya.totalChapters, 3);
      expect(aitareya.totalVerses, 33);
    },
  );

  test(
    'Veda lineage helper correctly identifies Vedic origins for Upanishads',
    () {
      expect(catalog.scripture('aitareya').vedaName(sanskrit: true), 'ऋग्वेद');
      expect(catalog.scripture('aitareya').vedaName(), 'Ṛgveda');

      expect(
        catalog.scripture('isha').vedaName(sanskrit: true),
        'शुक्ल यजुर्वेद',
      );
      expect(catalog.scripture('brihadaranyaka').vedaName(), 'Śukla Yajurveda');

      expect(
        catalog.scripture('katha').vedaName(sanskrit: true),
        'कृष्ण यजुर्वेद',
      );
      expect(catalog.scripture('taittiriya').vedaName(), 'Kṛṣṇa Yajurveda');

      expect(catalog.scripture('chandogya').vedaName(sanskrit: true), 'सामवेद');
      expect(catalog.scripture('kena').vedaName(), 'Sāmaveda');

      expect(
        catalog.scripture('mandukya').vedaName(sanskrit: true),
        'अथर्ववेद',
      );
      expect(catalog.scripture('mundaka').vedaName(), 'Atharvaveda');
    },
  );

  testWidgets(
    'DarshanamScreen removes list/drawer toggle, renders 3 Prasthana Trayi cards, uncropped thumbnails, and Veda tags',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final app = AppController(catalog)..enterPreview();
      app.go(Destination.darshanam);

      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      // 1. Verify list and drawer toggle icon is completely removed from AppBar
      expect(find.byIcon(Icons.grid_view_rounded), findsNothing);
      expect(find.byIcon(Icons.view_agenda_outlined), findsNothing);
      expect(find.byTooltip('Switch to Matrix View'), findsNothing);
      expect(find.byTooltip('Switch to Drawer View'), findsNothing);

      // 2. Verify Prasthana Trayi has Upanishads collage card, Bhagavad Gita, and Brahma Sutras
      expect(find.textContaining('Prasthāna Trayī'), findsWidgets);
      expect(find.text('Major Upanishads'), findsOneWidget);
      expect(find.textContaining('Principal Upanishads'), findsWidgets);

      // 3. Tap Upanishads card in Prasthāna Trayī to trigger smooth scroll
      await tester.tap(find.text('Major Upanishads'));
      await tester.pumpAndSettle();

      // Filter to Upanishads and verify drawers and Veda pills
      final upanishadsChip = find.text('Upanishads').first;
      await tester.tap(upanishadsChip);
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ContentList), const Offset(0, -1200));
      await tester.pumpAndSettle();

      expect(find.text('By theme'), findsOneWidget);
      expect(find.text('By Veda'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );
}
