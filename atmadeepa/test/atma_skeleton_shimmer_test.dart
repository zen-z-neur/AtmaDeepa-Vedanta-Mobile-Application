import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/widgets/atma_loading_indicator.dart';
import 'package:atmadeepa/widgets/atma_skeletons.dart';
import 'package:atmadeepa/widgets/quick_read_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async => catalog = await LocalCatalog.load());

  testWidgets('AtmaSkeletonBlock animates shimmer gradient and respects disableAnimations', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AtmaShimmerScope(
            child: Column(
              children: [
                AtmaSkeletonBlock(width: 120, height: 14),
                AtmaAvatarSkeleton(size: 32),
              ],
            ),
          ),
        ),
      ),
    );

    final containers = tester.widgetList<Container>(find.byType(Container));
    final hasGradient = containers.any((c) {
      final dec = c.decoration;
      return dec is BoxDecoration && dec.gradient is LinearGradient;
    });
    expect(hasGradient, isTrue);

    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          home: Scaffold(
            body: AtmaShimmerScope(
              child: Column(
                children: [
                  AtmaSkeletonBlock(width: 120, height: 14),
                  AtmaAvatarSkeleton(size: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final staticContainers = tester.widgetList<Container>(
      find.byType(Container),
    );
    final anyGradient = staticContainers.any((c) {
      final dec = c.decoration;
      return dec is BoxDecoration && dec.gradient != null;
    });
    expect(anyGradient, isFalse);
  });

  testWidgets('all container-matched skeletons render cleanly in light and dark modes', (
    tester,
  ) async {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: const Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    AtmaChapterSkeleton(),
                    AtmaVerseSkeleton(),
                    AtmaListSkeleton(itemCount: 2, hasLeadingThumbnail: true),
                    AtmaFeedCardSkeleton(itemCount: 1),
                    AtmaQuizSkeleton(),
                    AtmaBookCoverSkeleton(width: 60, height: 90),
                    AtmaChapterOutlineSkeleton(itemCount: 2),
                    AtmaWordChipsSkeleton(),
                    AtmaCalendarSkeleton(itemCount: 2),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('QuickReadView shows shimmer skeleton while scripture is loading', (
    tester,
  ) async {
    final app = AppController(catalog)..enterPreview();
    final scripture = catalog.scriptures.firstWhere((s) => !s.isDirectReading);
    final chapters = catalog.chaptersFor(scripture.id);

    // Construct an unhydrated passage with empty meanings to simulate mid-scroll DB fetch
    final unhydratedPassage = Passage({
      'id': 'unhydrated_test_1',
      'scriptureId': scripture.id,
      'chapterNumber': chapters.first.number,
      'verseNumber': 999,
      'sanskritVerse': 'ॐ',
      'asItIsMeaning': '',
      'vedanticExplanation': '',
    });
    final syntheticChapter = ChapterInfo(
      chapters.first.number,
      chapters.first.title,
      chapters.first.sanskrit,
      chapters.first.summary,
      [unhydratedPassage],
    );

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          home: AtmaLocaleScope(
            language: app.uiLanguage,
            child: Scaffold(
              body: QuickReadView(
                app: app,
                scripture: scripture,
                chapters: [syntheticChapter],
                onOpenToc: () {},
                onBookmarkVerse: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(AtmaTextSkeleton), findsOneWidget);
    expect(find.text('No Content'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });
}
