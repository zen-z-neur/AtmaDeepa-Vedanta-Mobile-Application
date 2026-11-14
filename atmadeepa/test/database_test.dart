import 'package:flutter_test/flutter_test.dart';

import 'dart:convert';

import 'package:drift/native.dart';
import 'package:atmadeepa/database/database.dart';
import 'package:atmadeepa/database/database_seeder.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() {
    // Open in-memory database instance for testing
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('Database schema initializes and allows seeding', () async {
    final seeder = DatabaseSeeder(db);
    final didSeed = await seeder.ensureSeeded();
    expect(didSeed, isTrue);

    // Re-running seeder should detect existing content and not duplicate
    final reSeed = await seeder.ensureSeeded();
    expect(reSeed, isFalse);

    // Verify scriptures count
    final scriptures = await db.getAllScriptures();
    expect(scriptures, isNotEmpty);
    expect(scriptures.any((s) => s.id == 'gita'), isTrue);
    expect(scriptures.any((s) => s.id == 'isha'), isTrue);

    // Verify verses for Gita
    final verses = await db.getVersesForScripture('gita');
    expect(verses, isNotEmpty);

    // Verify search functionality
    final searchHits = await db.searchVerses('आत्मा');
    expect(searchHits, isNotEmpty);

    // Verify dictionary
    final dict = await db.getAllDictionaryEntries();
    expect(dict, isNotEmpty);
    final concepts = await db.getAllConcepts();
    expect(
      concepts.every(
        (entry) => entry.title.isNotEmpty && entry.definition.isNotEmpty,
      ),
      isTrue,
    );
    final faqs = await db.getAllFaqs();
    expect(
      faqs.every(
        (entry) => entry.question.isNotEmpty && entry.answer.isNotEmpty,
      ),
      isTrue,
    );
    expect(
      (jsonDecode(faqs.first.translationsJson) as Map)['ne']['answer'],
      isNotEmpty,
    );

    // Verify user bookmarking flow
    expect(await db.isVerseBookmarked('gita_1_1'), isFalse);
    await db.toggleBookmark(
      'gita_1_1',
      note: 'Essential verse on equanimity',
      tags: ['inquiry', 'quote "a"'],
    );
    expect(await db.isVerseBookmarked('gita_1_1'), isTrue);

    final bookmarks = await db.getAllBookmarks();
    expect(bookmarks.length, 1);
    expect(bookmarks.first.verseId, 'gita_1_1');
    expect(bookmarks.first.note, 'Essential verse on equanimity');
    expect(jsonDecode(bookmarks.first.tagsJson), ['inquiry', 'quote "a"']);

    // Toggle off
    await db.toggleBookmark('gita_1_1');
    expect(await db.isVerseBookmarked('gita_1_1'), isFalse);

    // Verify reading position tracking
    await db.saveReadingPosition(
      scriptureId: 'gita',
      verseId: 'gita_2_47',
      chapterNumber: 2,
    );
    final pos = await db.getReadingPosition('gita');
    expect(pos, isNotNull);
    expect(pos!.verseId, 'gita_2_47');
    expect(pos.chapterNumber, 2);

    // Verify user reflections (notes on verse)
    expect(await db.getReflectionForVerse('gita_2_47'), isNull);
    await db.saveReflection(
      verseId: 'gita_2_47',
      noteText: 'Karmanye vadhyakaraste: act without attachment to fruits.',
    );
    final reflection = await db.getReflectionForVerse('gita_2_47');
    expect(reflection, isNotNull);
    expect(
      reflection!.noteText,
      'Karmanye vadhyakaraste: act without attachment to fruits.',
    );

    // Update reflection
    await db.saveReflection(
      verseId: 'gita_2_47',
      noteText: 'Updated reflection: Nishkama Karma principle.',
    );
    final updatedReflection = await db.getReflectionForVerse('gita_2_47');
    expect(
      updatedReflection!.noteText,
      'Updated reflection: Nishkama Karma principle.',
    );

    // List all reflections
    final allReflections = await db.getAllReflections();
    expect(allReflections.length, 1);

    // Delete reflection
    await db.deleteReflectionForVerse('gita_2_47');
    expect(await db.getReflectionForVerse('gita_2_47'), isNull);
    expect(await db.getAllReflections(), isEmpty);
  });
}
