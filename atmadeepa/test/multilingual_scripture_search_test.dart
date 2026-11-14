import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  test('normalization handles IAST, punctuation and Devanagari numerals', () {
    expect(normalizeSearch('Bhagavad Gītā २.४७'), 'bhagavad gita 2 47');
    expect(normalizeSearch('Dṛg-Dṛśya-Vivekaḥ'), 'drg drsya vivekah');
  });

  test('all scriptures can be found by English and Devanagari titles', () {
    for (final scripture in catalog.scriptures) {
      expect(
        scripture.matchesSearch(scripture.titleEnglish),
        isTrue,
        reason: 'English title failed for ${scripture.id}',
      );
      expect(
        scripture.matchesSearch(scripture.sanskrit),
        isTrue,
        reason: 'Devanagari title failed for ${scripture.id}',
      );
    }

    expect(catalog.scripture('mandukya').matchesSearch('Mandukya'), isTrue);
    expect(catalog.scripture('mandukya').matchesSearch('मांडूक्य'), isTrue);
    expect(catalog.scripture('gita').matchesSearch('Bhagavad Geeta'), isTrue);
    expect(catalog.scripture('gita').matchesSearch('भगवत गीता'), isTrue);
  });

  test('passage search covers scripture, chapter, verse and all languages', () {
    final mandukya = catalog.scripture('mandukya');
    final first = catalog.findPassage('mandukya_1')!;

    expect(first.matchesSearch('Mandukya 1.1', scripture: mandukya), isTrue);
    expect(
      first.matchesSearch('अध्याय १ श्लोक १', scripture: mandukya),
      isTrue,
    );
    expect(first.matchesSearch('अविनाशी अक्षर', scripture: mandukya), isTrue);
    expect(
      first.matchesSearch('three divisions of time', scripture: mandukya),
      isTrue,
    );

    final gita = catalog.findPassage('gita_2_47')!;
    expect(
      gita.matchesSearch(
        'Bhagavad Gita chapter 2 verse 47',
        scripture: catalog.scripture('gita'),
      ),
      isTrue,
    );
    expect(
      gita.matchesSearch(
        'गीता अध्याय २ श्लोक ४७',
        scripture: catalog.scripture('gita'),
      ),
      isTrue,
    );
  });

  testWidgets('scripture library finds Latin and Hindi/Nepali title variants', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final app = AppController(catalog)
      ..enterPreview()
      ..go(Destination.darshanam);
    addTearDown(app.dispose);
    await tester.pumpWidget(AtmadipaApp(controller: app));
    await tester.pumpAndSettle();

    final search = find.byType(TextField).first;
    await tester.enterText(search, 'Mandukya');
    await tester.pumpAndSettle();
    expect(find.text('Māṇḍūkya Upaniṣad'), findsWidgets);

    await tester.enterText(search, 'मांडूक्य');
    await tester.pumpAndSettle();
    expect(find.text('Māṇḍūkya Upaniṣad'), findsWidgets);
  });

  testWidgets('global search finds English, Hindi and Nepali passage text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final app = AppController(catalog)
      ..enterPreview()
      ..go(Destination.search);
    addTearDown(app.dispose);
    await tester.pumpWidget(AtmadipaApp(controller: app));
    await tester.pumpAndSettle();

    final search = find.byType(TextField).first;
    for (final query in [
      'Mandukya 1.1',
      'सम्पूर्ण जगत्',
      'सम्झना वर्तमानको बोध',
    ]) {
      await tester.enterText(search, query);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Results ·'),
        findsOneWidget,
        reason: 'No global results for "$query"',
      );
      expect(find.text('No Verses Found'), findsNothing);
    }
  });
}
