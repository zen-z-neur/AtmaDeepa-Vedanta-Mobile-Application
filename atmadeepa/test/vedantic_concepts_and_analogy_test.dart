import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/services/vedantic_concepts_data.dart';

import 'helpers/backend_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  group('Vedantic Concepts & Analogy Data Layer', () {
    test('catalog contains authentic set of 10 standard classical Vedantic concepts', () {
      expect(VedanticConceptsData.all.length, 10);
      for (final concept in VedanticConceptsData.all) {
        expect(concept.id, isNotEmpty);
        expect(concept.standardTitle, isNotEmpty);
        expect(concept.sanskritTitle, isNotEmpty);
        expect(concept.englishMeaning, isNotEmpty);
        expect(concept.principle, isNotEmpty);
        expect(concept.metaphor, isNotEmpty);
        expect(concept.selfVerification, isNotEmpty);
        expect(concept.confusions, isNotEmpty);
      }
    });

    test(
      'featuredFive returns 5 distinct concepts for home page sliding carousel',
      () {
        final featured = VedanticConceptsData.featuredFive;
        expect(featured.length, 5);
        final ids = featured.map((c) => c.id).toSet();
        expect(ids.length, 5);
      },
    );

    test('findById resolves standard ids and classical aliases properly', () {
      expect(
        VedanticConceptsData.findById('drik_drishya')?.standardTitle,
        'Dṛg-Dṛśya Viveka',
      );
      expect(VedanticConceptsData.findById('brahman'), isNotNull);
      expect(VedanticConceptsData.findById('atman'), isNotNull);
      expect(VedanticConceptsData.findById('maya'), isNotNull);
      expect(VedanticConceptsData.findById('moksha'), isNotNull);
    });
  });

  group('Vedantic Concepts Screen UI & Navigation', () {
    testWidgets(
      'Dedicated page renders gallery, categories, and standard concept cards',
      (tester) async {
        final app = AppController(catalog, auth: signedInTestAuth());
        app.enterPreview();
        app.go(Destination.concepts);

        await tester.pumpWidget(
          AtmadipaApp(controller: app, autoAdvanceSplash: false),
        );
        await tester.pumpAndSettle();

        // Check Header
        expect(find.text('Vedānta Concepts & Nyāyas'), findsWidgets);

        // Check category chips
        expect(find.text('All Concepts'), findsOneWidget);

        // Check at least one classical concept card title
        expect(find.text('Dṛg-Dṛśya Viveka'), findsOneWidget);

        app.dispose();
      },
    );

    testWidgets(
      'Detail view renders classical principle, metaphor, self-verification & Acharya AI',
      (tester) async {
        final app = AppController(catalog, auth: signedInTestAuth());
        app.enterPreview();
        app.go(Destination.concept, id: 'drik_drishya');

        await tester.pumpWidget(
          AtmadipaApp(controller: app, autoAdvanceSplash: false),
        );
        await tester.pumpAndSettle();

        // Check concept details
        expect(find.text('Dṛg-Dṛśya Viveka'), findsWidgets);
        expect(find.text('The Principle (तत्त्व-सिद्धान्त)'), findsOneWidget);
        expect(
          find.text('Classical Metaphor (दृष्टान्त न्याय)'),
          findsOneWidget,
        );
        expect(
          find.text('Test on Yourself (स्वानुभव परीक्षा)'),
          findsOneWidget,
        );

        // Check Acharya AI Dissection section
        expect(find.text('Dissect with Acharya AI'), findsOneWidget);

        app.dispose();
      },
    );

    testWidgets(
      'Home page displays concepts carousel with Explore button navigating to dedicated page',
      (tester) async {
        final app = AppController(catalog, auth: signedInTestAuth());
        app.enterPreview();
        app.go(Destination.home);

        await tester.pumpWidget(
          AtmadipaApp(controller: app, autoAdvanceSplash: false),
        );
        await tester.pumpAndSettle();

        // Find the concise Explore button by scrolling down.
        final exploreButton = find.text('Explore');
        await tester.scrollUntilVisible(
          exploreButton,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        expect(exploreButton, findsOneWidget);

        // Tap Explore button
        await tester.tap(exploreButton);
        await tester.pumpAndSettle();

        // Should now be on ConceptsScreen
        expect(find.text('Vedānta Concepts & Nyāyas'), findsWidgets);

        app.dispose();
      },
    );
  });
}
