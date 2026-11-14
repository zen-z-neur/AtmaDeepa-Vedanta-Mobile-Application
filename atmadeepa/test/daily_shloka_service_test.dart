import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/services/daily_shloka_service.dart';
import 'package:atmadeepa/database/database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('DailyShlokaService Tests', () {
    test('Pool contains exactly 365 unique verse IDs', () {
      expect(DailyShlokaService.pool.length, equals(365));
      final uniqueSet = DailyShlokaService.pool.toSet();
      expect(uniqueSet.length, equals(365));
    });

    test('getVerseIdForDate returns distinct verses across calendar dates', () {
      final dateJan1 = DateTime(2026, 1, 1);
      final dateJan2 = DateTime(2026, 1, 2);
      final id1 = DailyShlokaService.getVerseIdForDate(dateJan1);
      final id2 = DailyShlokaService.getVerseIdForDate(dateJan2);

      expect(id1, isNotEmpty);
      expect(id2, isNotEmpty);
      expect(id1, isNot(equals(id2)));
    });

    test('getRandomVerseId returns a valid ID from the pool and respects exclusion', () {
      const currentId = 'gita_2_47';
      for (var i = 0; i < 20; i++) {
        final randomId = DailyShlokaService.getRandomVerseId(
          excludeId: currentId,
        );
        expect(DailyShlokaService.pool.contains(randomId), isTrue);
        expect(randomId, isNot(equals(currentId)));
      }
    });

    test(
      'All 365 verse IDs map to valid bundled passages in ContentCatalog',
      () async {
        final catalog = await LocalCatalog.load();
        for (final id in DailyShlokaService.pool) {
          final passage = catalog.findPassage(id);
          expect(
            passage,
            isNotNull,
            reason: 'Verse ID "$id" must exist in catalog',
          );
        }
      },
    );

    test(
      'getTodaysPassage and getRandomPassage return valid passages',
      () async {
        final catalog = await LocalCatalog.load();
        final todayPassage = DailyShlokaService.getTodaysPassage(catalog);
        expect(todayPassage, isNotNull);
        expect(todayPassage.original, isNotEmpty);

        final randomPassage = DailyShlokaService.getRandomPassage(
          catalog,
          excludeId: todayPassage.id,
        );
        expect(randomPassage, isNotNull);
        expect(randomPassage.original, isNotEmpty);
        expect(randomPassage.id, isNot(equals(todayPassage.id)));
      },
    );

    test(
      'Database fetching by unique verse key returns corresponding Verse',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(() => db.close());

        // Insert dummy scripture and verse matching a pool key
        const testId = 'gita_2_47';
        await db
            .into(db.scriptures)
            .insert(
              ScripturesCompanion.insert(
                id: 'gita',
                titleSanskrit: 'भगवद्गीता',
                titleEnglish: 'Bhagavad Gita',
                category: 'BHAGAVAD_GITA',
              ),
            );
        await db
            .into(db.verses)
            .insert(
              VersesCompanion.insert(
                id: testId,
                scriptureId: 'gita',
                verseNumber: 47,
                chapterNumber: const Value(2),
                sanskritVerse: 'कर्मण्येवाधिकारस्ते मा फलेषु कदाचन',
              ),
            );

        final fetched = await DailyShlokaService.fetchFromDatabase(db, testId);
        expect(fetched, isNotNull);
        expect(fetched!.id, equals(testId));
        expect(fetched.sanskritVerse, contains('कर्मण्येवाधिकारस्ते'));
      },
    );
  });
}
