import 'package:atmadeepa/content_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('stale live/cached records cannot override canonical counts', () {
    final gita = Scripture({
      'id': 'gita',
      'titleEnglish': 'Bhagavad Gita',
      'category': 'gita',
      'totalVerses': 700,
      // totalChapters missing, as in the stale Firestore document.
    });
    expect(gita.totalChapters, 18);
    expect(gita.totalVerses, 700);

    final sutras = Scripture({
      'id': 'brahma_sutras',
      'totalChapters': 16,
      'totalVerses': 545,
    });
    expect(sutras.totalChapters, 4);
    expect(sutras.totalVerses, 555);

    final katha = Scripture({
      'id': 'katha',
      'totalChapters': 6,
      'totalVerses': 119,
    });
    expect(katha.totalChapters, 2);
  });

  test('unknown (admin-added) scriptures keep their own counts', () {
    final s = Scripture({
      'id': 'new_text',
      'totalChapters': 5,
      'totalVerses': 50,
    });
    expect(s.totalChapters, 5);
    expect(s.totalVerses, 50);
  });

  test(
    'bundled catalog reports canonical counts for every known text',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final catalog = await LocalCatalog.load();
      for (final s in catalog.scriptures) {
        final c = Scripture.canonicalCounts[s.id];
        if (c == null) continue;
        expect(s.totalChapters, c.chapters, reason: s.id);
        expect(s.totalVerses, c.verses, reason: s.id);
      }
    },
  );
}
