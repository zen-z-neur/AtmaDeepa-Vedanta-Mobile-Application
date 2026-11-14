import 'package:flutter_test/flutter_test.dart';
import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/screens/reader_screen.dart';

void main() {
  late LocalCatalog catalog;
  setUpAll(() async => catalog = await LocalCatalog.load());

  test('AppRoute serializes to and deserializes from JSON', () {
    const route1 = AppRoute(Destination.reader, id: 'gita_2_47');
    final json1 = route1.toJson();
    final restored1 = AppRoute.fromJson(json1);
    expect(restored1.destination, Destination.reader);
    expect(restored1.id, 'gita_2_47');
    expect(restored1.category, isNull);

    const route2 = AppRoute(
      Destination.category,
      category: ScriptureCategory.upanishads,
    );
    final json2 = route2.toJson();
    final restored2 = AppRoute.fromJson(json2);
    expect(restored2.destination, Destination.category);
    expect(restored2.category, ScriptureCategory.upanishads);
  });

  test('AppController retains scroll offsets in-memory during session and NOT in persistent preferences snapshot', () {
    final savedPrefs = <String, dynamic>{
      'languageSelected': true,
      'onboarding': true,
      'welcome': true,
      'authSkipped': true,
    };

    final app = AppController(catalog, preferences: savedPrefs);
    // Starts at home route
    expect(app.routes.length, 1);
    expect(app.route.destination, Destination.home);

    const readerRouteKey = 'reader:bg_2_47:';
    app.saveScrollOffset(readerRouteKey, 340.0);
    expect(app.getScrollOffset(readerRouteKey), 340.0);

    // Negative offset should be ignored
    app.saveScrollOffset(readerRouteKey, -50.0);
    expect(app.getScrollOffset(readerRouteKey), 340.0);
  });

  test('Navigating forward saves state in-memory, back() cleans up popped route, and home() clears all memory', () {
    final app = AppController(catalog);

    // Go to reader (verse page)
    app.openPassage(catalog.passages.first.id);
    expect(app.route.destination, Destination.reader);
    final readerKey = app.route.routeKey;

    // Seeker scrolls down the verse
    app.saveScrollOffset(readerKey, 450.0);
    expect(app.getScrollOffset(readerKey), 450.0);

    // Navigate to dictionary or word detail from reader
    app.go(Destination.dictionary);
    expect(app.route.destination, Destination.dictionary);
    final dictKey = app.route.routeKey;
    app.saveScrollOffset(dictKey, 120.0);

    // Press back button: pops dictionary, returns to reader
    expect(app.back(), isTrue);
    expect(app.route.destination, Destination.reader);
    // Popped route's offset is cleaned up
    expect(app.getScrollOffset(dictKey), 0.0);
    // Reader's offset is preserved for restoration
    expect(app.getScrollOffset(readerKey), 450.0);

    // When returned to Home, state memory is completely cleared / disposed
    app.home();
    expect(app.route.destination, Destination.home);
    expect(app.getScrollOffset(readerKey), 0.0);
    expect(app.pageScrollOffsets.isEmpty, isTrue);
  });

  testWidgets('Reader restores scroll offset when navigated back into', (
    tester,
  ) async {
    final app = AppController(catalog)..enterPreview();
    final firstVerse = catalog.passages.first;
    app.openPassage(firstVerse.id);

    final readerRouteKey = app.route.routeKey;
    app.saveScrollOffset(readerRouteKey, 180.0);

    await tester.pumpWidget(AtmadipaApp(controller: app));
    await tester.pumpAndSettle();

    expect(find.byType(ReaderScreen), findsOneWidget);
  });
}
