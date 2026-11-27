import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/database/database.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/widgets/verse_note_section.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalCatalog catalog;
  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  group('My Note - AppController & Database Tests', () {
    test('AppController handles note save, update, and delete', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final app = AppController(catalog, database: db);

      const verseId = 'gita_2_47';

      // Initially no note
      expect(app.getVerseNote(verseId), isEmpty);
      expect(app.hasVerseNote(verseId), isFalse);

      // Save a note
      await app.saveVerseNote(verseId, 'Action without desire for the fruit.');
      expect(app.getVerseNote(verseId), 'Action without desire for the fruit.');
      expect(app.hasVerseNote(verseId), isTrue);

      // Check database persistence
      final reflection = await db.getReflectionForVerse(verseId);
      expect(reflection, isNotNull);
      expect(reflection!.noteText, 'Action without desire for the fruit.');

      // Update the note
      await app.saveVerseNote(
        verseId,
        'Nishkama Karma - Yoga of Selfless Action',
      );
      expect(
        app.getVerseNote(verseId),
        'Nishkama Karma - Yoga of Selfless Action',
      );
      final updated = await db.getReflectionForVerse(verseId);
      expect(updated!.noteText, 'Nishkama Karma - Yoga of Selfless Action');

      // Delete the note
      await app.deleteVerseNote(verseId);
      expect(app.getVerseNote(verseId), isEmpty);
      expect(app.hasVerseNote(verseId), isFalse);
      expect(await db.getReflectionForVerse(verseId), isNull);
    });

    test('Saving empty or whitespace note deletes it cleanly', () async {
      final app = AppController(catalog);
      const verseId = 'isha_1';

      await app.saveVerseNote(verseId, 'Isha vasyam idam sarvam');
      expect(app.hasVerseNote(verseId), isTrue);

      // Save empty string
      await app.saveVerseNote(verseId, '   ');
      expect(app.hasVerseNote(verseId), isFalse);
      expect(app.getVerseNote(verseId), isEmpty);
    });

    test('Private account switching partitions user notes cleanly', () async {
      final app = AppController(catalog);
      const verseId = 'gita_2_47';

      // Guest note
      await app.saveVerseNote(verseId, 'Guest contemplation');
      expect(app.getVerseNote(verseId), 'Guest contemplation');

      // Switch to seeker account 1
      app.switchPrivateOwnerForTesting('seeker_1');
      expect(app.getVerseNote(verseId), isEmpty);
      await app.saveVerseNote(verseId, 'Seeker 1 realization');
      expect(app.getVerseNote(verseId), 'Seeker 1 realization');

      // Switch back to guest
      app.switchPrivateOwnerForTesting('guest');
      expect(app.getVerseNote(verseId), 'Guest contemplation');

      // Switch back to seeker 1
      app.switchPrivateOwnerForTesting('seeker_1');
      expect(app.getVerseNote(verseId), 'Seeker 1 realization');
    });
  });

  group('My Note - UI Widget Tests', () {
    testWidgets(
      'VerseNoteSection renders initial prompt and allows adding a note',
      (tester) async {
        final app = AppController(catalog);
        final verse = catalog.passages.first;

        await tester.pumpWidget(
          MaterialApp(
            theme: atmaTheme(Brightness.dark),
            home: Scaffold(
              body: SingleChildScrollView(
                child: VerseNoteSection(app: app, verse: verse),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Verify Header
        expect(find.text('My Notes'), findsOneWidget);
        expect(find.text('Add Note'), findsOneWidget);

        // Tap Add Note to enter edit mode
        await tester.tap(find.text('Add Note'));
        await tester.pumpAndSettle();

        // TextField is now visible
        expect(find.byType(TextField), findsOneWidget);
        expect(find.text('Save Note'), findsOneWidget);
        expect(find.text('Cancel'), findsOneWidget);

        // Enter note text
        await tester.enterText(
          find.byType(TextField),
          'My first Vedantic realization.',
        );
        await tester.pump();

        // Tap Save Note
        await tester.tap(find.text('Save Note'));
        await tester.pumpAndSettle();

        // Note is saved
        expect(app.hasVerseNote(verse.id), isTrue);
        expect(app.getVerseNote(verse.id), 'My first Vedantic realization.');

        // UI returns to display mode showing the note and 'Saved' tag
        expect(find.text('My first Vedantic realization.'), findsOneWidget);
        expect(find.text('Saved'), findsOneWidget);
        expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
        expect(find.byIcon(Icons.delete_outline_rounded), findsOneWidget);
      },
    );

    testWidgets(
      'VerseNoteSection allows editing and deleting an existing note',
      (tester) async {
        final app = AppController(catalog);
        final verse = catalog.passages.first;
        await app.saveVerseNote(verse.id, 'Original insight');

        await tester.pumpWidget(
          MaterialApp(
            theme: atmaTheme(Brightness.dark),
            home: Scaffold(
              body: SingleChildScrollView(
                child: VerseNoteSection(app: app, verse: verse),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Original insight'), findsOneWidget);

        // Tap Edit
        await tester.tap(find.byIcon(Icons.edit_outlined));
        await tester.pumpAndSettle();

        expect(find.byType(TextField), findsOneWidget);

        // Update text
        await tester.enterText(
          find.byType(TextField),
          'Refined deeper insight',
        );
        await tester.pump();
        await tester.tap(find.text('Save Note'));
        await tester.pumpAndSettle();

        expect(app.getVerseNote(verse.id), 'Refined deeper insight');
        expect(find.text('Refined deeper insight'), findsOneWidget);

        // Tap Delete
        await tester.tap(find.byIcon(Icons.delete_outline_rounded));
        await tester.pumpAndSettle();

        // Confirmation dialog appears
        expect(find.text('Delete Note'), findsOneWidget);
        await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
        await tester.pumpAndSettle();

        // Note is deleted
        expect(app.hasVerseNote(verse.id), isFalse);
        expect(find.text('Add Note'), findsOneWidget);
      },
    );

    testWidgets('ReaderScreen contains VerseNoteSection at bottom', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final app = AppController(catalog)
        ..enterPreview()
        ..openPassage('gita_2_47');

      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      // Scroll down the reader ContentList ListView to reach the bottom
      await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
      await tester.pumpAndSettle();

      final noteCard = find.byKey(const ValueKey('verse_note_card_gita_2_47'));
      expect(noteCard, findsOneWidget);
    });
  });
}
