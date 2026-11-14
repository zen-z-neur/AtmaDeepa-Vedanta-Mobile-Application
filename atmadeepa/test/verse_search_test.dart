import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/screens/study_screens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  testWidgets(
    'verse search requires scripture filter and enforces natural numbers',
    (tester) async {
      final app = AppController(catalog)
        ..enterPreview()
        ..go(Destination.search);

      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      // Verify SearchScreen is open
      expect(find.byType(SearchScreen), findsOneWidget);

      // Switch to Verse # segment
      await tester.tap(find.text('Verse #'));
      await tester.pumpAndSettle();

      // Verify guidance message when no scripture filter is selected
      expect(
        find.text(
          'Select a scripture filter above first to search by verse number.',
        ),
        findsOneWidget,
      );

      // Verify placeholder does NOT show 2.47 or 1.1.1
      expect(find.textContaining('2.47'), findsNothing);
      expect(find.textContaining('1.1.1'), findsNothing);
      expect(
        find.text('Select a scripture filter above first'),
        findsOneWidget,
      );

      // Verify verse chips do NOT show 2.47 or 1.1.1
      expect(find.text('2.47'), findsNothing);
      expect(find.text('1.1.1'), findsNothing);

      // Select Scripture: Isha Upanishad (first item in list)
      final dropdowns = find.byType(DropdownButtonFormField<String>);
      await tester.tap(dropdowns.first);
      await tester.pumpAndSettle();

      final ishaItem = find.text('Īśāvāsya Upaniṣad').last;
      await tester.tap(ishaItem);
      await tester.pumpAndSettle();

      // Now scripture filter is active, guidance container should be gone
      expect(
        find.text(
          'Select a scripture filter above first to search by verse number.',
        ),
        findsNothing,
      );

      // Placeholder now prompts for natural number
      expect(find.text('Enter verse number (e.g. 1)'), findsOneWidget);

      // Enter verse number 2 (natural number)
      final textField = find.byType(TextField);
      await tester.enterText(textField, '2');
      await tester.pumpAndSettle();

      // Tap search button
      final searchBtn = find.byType(FilledButton);
      await tester.ensureVisible(searchBtn);
      await tester.tap(searchBtn);
      await tester.pumpAndSettle();

      // Verify exactly Isha verse 2 is found
      expect(find.textContaining('Results · 1 verses'), findsOneWidget);
      expect(find.textContaining('1.2'), findsWidgets);

      // Hindi/Nepali Devanagari numerals resolve to the same verse.
      await tester.enterText(textField, '२');
      await tester.tap(searchBtn);
      await tester.pumpAndSettle();
      expect(find.textContaining('Results · 1 verses'), findsOneWidget);
      expect(find.textContaining('1.2'), findsWidgets);
    },
  );
}
