import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/reader_screen.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/cloud_sync_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/backend_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    for (final family in ['Mulish', 'GoogleSans']) {
      await (FontLoader(
        family,
      )..addFont(rootBundle.load('assets/fonts/$family-Variable.ttf'))).load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    catalog = await LocalCatalog.load();
  });

  testWidgets(
    'Verse reading milestone counts only when page is scrolled completely from top to bottom',
    (tester) async {
      tester.view.physicalSize = const Size(420, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final identity = TestIdentity();
      await identity.signUp('reader@example.test', 'test-password', 'Seeker');
      final auth = AuthService(identity: identity);
      await auth.init();
      final app = AppController(
        catalog,
        auth: auth,
        syncService: CloudSyncService(store: TestStore()),
      )..enterPreview();
      addTearDown(app.dispose);
      addTearDown(auth.dispose);

      app.openPassage('gita_2_47');

      await tester.pumpWidget(
        AtmaLocaleScope(
          language: AppLanguage.english,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: const Locale('en'),
            supportedLocales: const [Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: atmaTheme(Brightness.dark, AppLanguage.english),
            home: ReaderScreen(app: app),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Just opening the verse page should NOT count toward milestone progress.
      expect(app.dipti.sankalpa.distinctVerses, 0);
      expect(app.dipti.unclaimedMilestoneCount, 0);

      // Find the vertical CustomScrollView for gita_2_47.
      final scrollableFinder = find.descendant(
        of: find.byKey(const ValueKey('reader_content_list_gita_2_47')),
        matching: find.byType(Scrollable),
      );
      expect(scrollableFinder, findsWidgets);

      final scrollableState = tester.state<ScrollableState>(
        scrollableFinder.first,
      );
      final position = scrollableState.position;
      expect(position.maxScrollExtent, greaterThan(50.0));

      // 2. Scroll halfway down: still should NOT count.
      position.jumpTo(position.maxScrollExtent * 0.5);
      await tester.pump();
      expect(app.dipti.sankalpa.distinctVerses, 0);

      // 3. Scroll completely to the bottom: NOW it counts!
      position.jumpTo(position.maxScrollExtent);
      await tester.pump();
      expect(app.dipti.sankalpa.distinctVerses, 1);
      expect(app.dipti.unclaimedMilestoneCount, 1);

      // 4. Scrolling up and back down does not double-count.
      position.jumpTo(0);
      await tester.pump();
      position.jumpTo(position.maxScrollExtent);
      await tester.pump();
      expect(app.dipti.sankalpa.distinctVerses, 1);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    },
  );
}
