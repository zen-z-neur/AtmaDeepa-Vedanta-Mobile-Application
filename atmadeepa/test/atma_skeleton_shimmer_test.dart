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

  testWidgets('AtmaImageFrameTransition shows shimmer placeholder and fades smoothly to loaded image', (
    tester,
  ) async {
    Widget buildHarness({required int? frame, required bool sync}) {
      return MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 120,
            height: 160,
            child: Builder(
              builder: (context) => atmaImageFrameTransition(
                context: context,
                frame: frame,
                wasSynchronouslyLoaded: sync,
                placeholder: (_) =>
                    const AtmaBookCoverSkeleton(width: 120, height: 160),
                child: const ColoredBox(
                  key: ValueKey('loaded_image_child'),
                  color: Colors.amber,
                ),
              ),
            ),
          ),
        ),
      );
    }

    // 1. Unloaded frame shows shimmer skeleton behind zero-opacity child.
    await tester.pumpWidget(buildHarness(frame: null, sync: false));
    expect(find.byType(AtmaBookCoverSkeleton), findsOneWidget);
    final initialOpacity = tester.widget<AnimatedOpacity>(
      find.byType(AnimatedOpacity),
    );
    expect(initialOpacity.opacity, 0.0);

    // 2. First decoded frame animates opacity smoothly to 1.0, then drops Stack.
    await tester.pumpWidget(buildHarness(frame: 0, sync: false));
    final fadedOpacity = tester.widget<AnimatedOpacity>(
      find.byType(AnimatedOpacity),
    );
    expect(fadedOpacity.opacity, 1.0);

    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('loaded_image_child')), findsOneWidget);
    expect(find.byType(AtmaBookCoverSkeleton), findsNothing);
    expect(find.byType(AnimatedOpacity), findsNothing);

    // 3. Synchronously cached frames bypass fade and skeleton wrappers.
    await tester.pumpWidget(buildHarness(frame: 0, sync: true));
    expect(find.byKey(const ValueKey('loaded_image_child')), findsOneWidget);
    expect(find.byType(AtmaImageFrameTransition), findsNothing);
    expect(find.byType(AtmaBookCoverSkeleton), findsNothing);
  });

  testWidgets('AtmaSmoothReveal animates once and settles without lingering tickers', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AtmaSmoothReveal(
            animate: true,
            child: Text('Loaded Meaning', key: ValueKey('reveal_child')),
          ),
        ),
      ),
    );
    final revealFinder = find.byType(AtmaSmoothReveal);
    expect(
      find.descendant(
        of: revealFinder,
        matching: find.byType(FadeTransition),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: revealFinder,
        matching: find.byType(SlideTransition),
      ),
      findsOneWidget,
    );

    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('reveal_child')), findsOneWidget);
    expect(
      find.descendant(
        of: revealFinder,
        matching: find.byType(FadeTransition),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: revealFinder,
        matching: find.byType(SlideTransition),
      ),
      findsNothing,
    );

    // Toggling animate false -> true starts a fresh bottom-up reveal.
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AtmaSmoothReveal(
            animate: false,
            child: Text('Skeleton', key: ValueKey('reveal_transition_child')),
          ),
        ),
      ),
    );
    expect(
      find.descendant(
        of: find.byType(AtmaSmoothReveal),
        matching: find.byType(SlideTransition),
      ),
      findsNothing,
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AtmaSmoothReveal(
            animate: true,
            child: Text('Loaded', key: ValueKey('reveal_transition_child')),
          ),
        ),
      ),
    );
    expect(
      find.descendant(
        of: find.byType(AtmaSmoothReveal),
        matching: find.byType(SlideTransition),
      ),
      findsOneWidget,
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(AtmaSmoothReveal),
        matching: find.byType(SlideTransition),
      ),
      findsNothing,
    );
  });

  testWidgets('Hydrated split scripture short-circuits per-verse API fetches and clears skeletons', (
    tester,
  ) async {
    final app = AppController(catalog)..enterPreview();
    addTearDown(app.dispose);
    final verse = catalog.passages.firstWhere(
      (p) => p.meaningStrict('ne').isEmpty,
    );

    expect(app.hasAttemptedVerseFetch(verse.id, 'ne'), isFalse);
    await app.fetchVerseForLanguage(
      verse.id,
      'ne',
      notify: false,
      requireCommentary: false,
    );
    expect(app.hasAttemptedVerseFetch(verse.id, 'ne'), isTrue);
    expect(app.isVerseLoading(verse.id, 'ne'), isFalse);
  });
}
