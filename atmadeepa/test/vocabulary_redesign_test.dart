import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/study_screens.dart';

void main() {
  late LocalCatalog catalog;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    catalog = await LocalCatalog.load();
  });

  AppController createController({ThemeMode theme = ThemeMode.light}) {
    final app = AppController(
      catalog,
      preferences: {
        'languageSelected': true,
        'onboarding': true,
        'welcome': true,
        'authSkipped': true,
        'theme': theme.name,
      },
    );
    app.enterPreview();
    return app;
  }

  group(
    'Redesigned Vocabulary Section (DictionaryScreen & WordDetailScreen)',
    () {
      testWidgets(
        'DictionaryScreen renders Spotlight Term, contrasting category chips, sort toggle, and meaning previews',
        (tester) async {
          final app = createController();
          await tester.pumpWidget(
            MaterialApp(
              theme: atmaTheme(Brightness.light),
              home: DictionaryScreen(app: app),
            ),
          );
          await tester.pumpAndSettle();

          // Spotlight hero card is visible when search is empty
          expect(find.text('Word of Contemplation'), findsOneWidget);

          // Category chips are rendered
          expect(find.text('All Words'), findsOneWidget);
          expect(find.text('Tattva'), findsWidgets);
          expect(find.text('Pramana'), findsWidgets);

          // Sort toggle works
          expect(find.text('Canonical Order'), findsOneWidget);
          await tester.tap(find.text('Canonical Order'));
          await tester.pumpAndSettle();
          expect(find.text('A–Z Sorted'), findsOneWidget);

          // Filtering by category updates list
          await tester.tap(find.text('Pramana').first);
          await tester.pumpAndSettle();
          expect(find.textContaining('words'), findsOneWidget);
        },
      );

      testWidgets(
        'WordDetailScreen renders contrasting hero, pronunciation, Acharya inquiry, and color-coded sections',
        (tester) async {
          final app = createController(theme: ThemeMode.dark);
          final firstWord = catalog.dictionary.first;
          final wordId = firstWord['id'] as String;
          final sanskrit = firstWord['sanskritWord'] as String;
          final translit = firstWord['transliteration'] as String;

          await tester.pumpWidget(
            MaterialApp(
              theme: atmaTheme(Brightness.dark),
              home: WordDetailScreen(app: app, wordId: wordId),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text(sanskrit), findsWidgets);
          expect(find.text(translit), findsWidgets);
          expect(find.text('Pronunciation'), findsOneWidget);
          expect(find.text('Inquire with Acharya'), findsOneWidget);

          // Scroll down to verify color-coded sections and related vocabulary
          expect(find.text('Literal Meaning'), findsOneWidget);
          expect(find.text('Vedantic Purport'), findsOneWidget);
          await tester.scrollUntilVisible(
            find.text('RELATED VOCABULARY'),
            300,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(find.text('RELATED VOCABULARY'), findsOneWidget);
        },
      );
    },
  );
}
