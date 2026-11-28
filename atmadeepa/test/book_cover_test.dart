import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/screens/library_screens.dart';
import 'package:atmadeepa/services/cloud_asset_manager.dart';
import 'package:atmadeepa/ui_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ContentCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  test('every scripture and category has a generated book cover in cloud_data', () {
    for (final category in ScriptureCategory.values) {
      expect(category.coverAssetPath, endsWith('.jpg'));
      final file = CloudAssetManager.instance.getCachedFile(
        category.coverAssetPath,
      );
      expect(
        file != null && file.existsSync(),
        isTrue,
        reason: 'Missing cover for ${category.code}',
      );
      expect(
        file!.lengthSync(),
        greaterThan(10000),
        reason: 'Corrupt or empty cover for ${category.code}',
      );
    }

    for (final scripture in catalog.scriptures) {
      expect(scripture.coverAssetPath, endsWith('.jpg'));
      expect(scripture.coverAssetPath, 'assets/covers/${scripture.id}.jpg');
      final file = CloudAssetManager.instance.getCachedFile(
        scripture.coverAssetPath,
      );
      expect(
        file != null && file.existsSync(),
        isTrue,
        reason: 'Missing cover for ${scripture.id}',
      );
      expect(
        file!.lengthSync(),
        greaterThan(10000),
        reason: 'Corrupt or empty cover for ${scripture.id}',
      );
    }
  });

  testWidgets('BookThumbnail renders image and fallback gracefully', (
    tester,
  ) async {
    // 1. Existing cover renders Image.asset
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BookThumbnail(
            assetPath: 'assets/covers/gita.jpg',
            width: 90,
            height: 130,
            fallbackSymbol: 'ॐ',
            fallbackTitle: 'Gita',
          ),
        ),
      ),
    );
    expect(find.byType(BookThumbnail), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);

    // 2. Missing cover renders elegant Vedic placeholder without crashing
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BookThumbnail(
            assetPath: 'assets/covers/missing_test_scripture.jpg',
            width: 90,
            height: 130,
            fallbackSymbol: 'ॐ',
            fallbackTitle: 'Missing Test',
          ),
        ),
      ),
    );
    expect(find.byType(BookThumbnail), findsOneWidget);
    expect(find.text('ॐ'), findsOneWidget);
    expect(find.text('Missing Test'), findsOneWidget);
  });

  testWidgets('BookCard renders thumbnail with name below', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BookCard(
            coverAssetPath: 'assets/covers/gita.jpg',
            title: 'Bhagavad Gītā',
            subtitle: 'श्रीमद्भगवद्गीता',
            badge: '18 ch · 700 v',
            onTap: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('Bhagavad Gītā'), findsOneWidget);
    expect(find.text('श्रीमद्भगवद्गीता'), findsOneWidget);
    expect(find.text('18 ch · 700 v'), findsOneWidget);
    expect(find.byType(BookThumbnail), findsOneWidget);

    await tester.tap(find.byType(BookCard));
    expect(tapped, isTrue);
  });

  testWidgets(
    'DarshanamScreen displays category book thumbnails and scriptures',
    (tester) async {
      final app = AppController(catalog)..enterPreview();
      app.go(Destination.darshanam);

      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      expect(find.byType(DarshanamScreen), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Prasthāna Trayī'),
        200,
        scrollable: find
            .byWidgetPredicate(
              (widget) =>
                  widget is Scrollable &&
                  widget.axisDirection == AxisDirection.down,
            )
            .first,
      );
      expect(find.textContaining('Prasthāna Trayī'), findsWidgets);
      expect(find.textContaining('Prakaraṇa Granthas'), findsWidgets);
      expect(find.text('Upanishads'), findsWidgets);
      await tester.drag(find.byType(NestedScrollView), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(find.text('Bhagavad Gītā'), findsWidgets);

      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  testWidgets(
    'CategoryScreen bookshelf grid renders book covers with names below',
    (tester) async {
      final app = AppController(catalog)..enterPreview();
      app.go(Destination.category, category: ScriptureCategory.upanishads);

      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      expect(find.byType(CategoryScreen), findsOneWidget);
      expect(find.byType(BookCard), findsWidgets);
      expect(find.text('Īśāvāsya Upaniṣad'), findsWidgets);
      expect(find.text('Māṇḍūkya Upaniṣad'), findsWidgets);

      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );
}
