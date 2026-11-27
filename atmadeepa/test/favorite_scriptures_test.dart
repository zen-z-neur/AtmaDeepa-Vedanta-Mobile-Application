import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/cloud_sync_service.dart';
import 'package:atmadeepa/ui_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/backend_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  test('toggleFavoriteScripture adds, removes and is kept per account', () {
    final app = AppController(catalog)..enterPreview();
    expect(app.isFavoriteScripture('gita'), isFalse);

    app.toggleFavoriteScripture('gita');
    expect(app.isFavoriteScripture('gita'), isTrue);
    // Favourites never pollute the verse bookmark count.
    expect(app.savedIds, isEmpty);

    app.switchPrivateOwnerForTesting('other-user');
    expect(app.isFavoriteScripture('gita'), isFalse);
    app.toggleFavoriteScripture('mandukya');

    app.switchPrivateOwnerForTesting('guest');
    expect(app.isFavoriteScripture('gita'), isTrue);
    expect(app.isFavoriteScripture('mandukya'), isFalse);

    app.toggleFavoriteScripture('gita');
    expect(app.isFavoriteScripture('gita'), isFalse);
    app.dispose();
  });

  test('favourites persist through the preference snapshot', () async {
    Map<String, dynamic>? written;
    final app = AppController(
      catalog,
      writePreferences: (value) async => written = value,
    )..enterPreview();
    app.toggleFavoriteScripture('katha');
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(written?['favoriteScriptures'], ['katha']);

    final restored = AppController(catalog, preferences: written)
      ..enterPreview();
    expect(restored.isFavoriteScripture('katha'), isTrue);
    app.dispose();
    restored.dispose();
  });

  test('favourites sync to the user database and across devices', () async {
    final store = TestStore();
    final identity = TestIdentity();

    Future<AppController> device() async {
      final auth = AuthService(identity: identity);
      await auth.init();
      return AppController(
        catalog,
        auth: auth,
        syncService: CloudSyncService(store: store),
      );
    }

    final a = await device();
    final result = await a.auth.signUp(
      email: 'fav@vedanta.org',
      password: 'password123',
      displayName: 'Fav Seeker',
    );
    expect(result.success, isTrue);
    a.completeAuth(a.auth.currentUser!);

    a.toggleFavoriteScripture('gita');
    a.toggleFavoriteScripture('isha');
    await a.triggerCloudSync();

    final uid = a.auth.currentUser!.id;
    final cloud = (store.records[uid]!['bookmarks'] as List).cast<String>();
    expect(cloud, containsAll(['fav:gita', 'fav:isha']));

    // A second device signs in and receives the favourites.
    final b = await device();
    b.completeAuth(b.auth.currentUser!);
    await b.triggerCloudSync();
    expect(b.favoriteScriptureIds, {'gita', 'isha'});
    expect(b.savedIds, isEmpty);

    // Removing on device B removes it from the cloud and device A.
    b.toggleFavoriteScripture('isha');
    await b.triggerCloudSync();
    expect(
      (store.records[uid]!['bookmarks'] as List).cast<String>(),
      isNot(contains('fav:isha')),
    );
    await a.triggerCloudSync();
    expect(a.favoriteScriptureIds, {'gita'});

    a.dispose();
    b.dispose();
  });

  testWidgets('hollow star becomes solid and lists the book in My Books', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final app = AppController(catalog)..enterPreview();
    await tester.pumpWidget(AtmadipaApp(controller: app));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('dock-hit-Scriptures')));
    await tester.pumpAndSettle();

    // Nothing is favourited yet: My Books shows the hint.
    expect(find.byKey(const ValueKey('my_books_empty_hint')), findsOneWidget);

    final star = find.byKey(const ValueKey('fav_star_gita'));
    await tester.drag(find.byType(ContentList), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(star, findsOneWidget);
    expect(
      find.descendant(
        of: star,
        matching: find.byIcon(Icons.star_border_rounded),
      ),
      findsOneWidget,
    );

    await tester.ensureVisible(star);
    await tester.tap(star);
    await tester.pumpAndSettle();

    expect(app.isFavoriteScripture('gita'), isTrue);
    expect(find.byKey(const ValueKey('my_books_empty_hint')), findsNothing);
    expect(find.textContaining('added to your favourites'), findsOneWidget);
    // Gita now appears in My Books and in the Prasthana row, both solid.
    expect(find.byKey(const ValueKey('fav_star_gita')), findsWidgets);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('fav_star_gita')).first,
        matching: find.byIcon(Icons.star_rounded),
      ),
      findsOneWidget,
    );

    // Tapping the solid star in My Books removes it again.
    await tester.drag(find.byType(ContentList), const Offset(0, 700));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('fav_star_gita')).first);
    await tester.pumpAndSettle();
    expect(app.isFavoriteScripture('gita'), isFalse);
    expect(find.byKey(const ValueKey('my_books_empty_hint')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });
}
