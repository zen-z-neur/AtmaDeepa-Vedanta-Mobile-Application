import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:atmadeepa/ui_components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/cloud_sync_service.dart';
import 'package:atmadeepa/screens/dipa_hub_screen.dart';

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
  testWidgets('transaction history and signed-out privacy', (tester) async {
    tester.view.physicalSize = const Size(420, 920);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final auth = AuthService(identity: TestIdentity());
    await auth.signUp(
      email: 'review@test.org',
      password: 'password123',
      displayName: 'Seeker',
    );
    final app = AppController(
      catalog,
      auth: auth,
      syncService: CloudSyncService(store: TestStore()),
    );
    addTearDown(app.dispose);
    await app.recordDailyAppOpen();
    for (var i = 0; i < 8; i++) {
      app.dipti.replenish(20, reason: 'Rewarded ad');
    }
    await app.triggerCloudSync();
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          builder: (context, child) => AtmaBackdrop(child: child!),
          theme: atmaTheme(Brightness.dark),
          home: DipaHubScreen(app: app),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Recent Transactions'),
      400,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    Future<void> capture(String name) async {
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final picture = await boundary.toImage(pixelRatio: 2);
        final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
        Directory('artifacts/private_data').createSync(recursive: true);
        await File('artifacts/private_data/$name.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
        picture.dispose();
      });
    }

    await capture('transactions');
    await tester.tap(find.text('View all'));
    await tester.pumpAndSettle();
    expect(find.text('Dipa Transactions'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await capture('history');
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await app.signOut();
    await tester.pumpAndSettle();
    expect(find.text('Sign In Required'), findsOneWidget);
    expect(find.text('Recent Transactions'), findsNothing);
    await capture('guest');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
