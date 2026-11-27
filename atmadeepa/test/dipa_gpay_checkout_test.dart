import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/dipa_hub_screen.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/cloud_sync_service.dart';
import 'package:atmadeepa/services/dipa_payment_service.dart';
import 'package:atmadeepa/services/dipti_credit_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'dipa_payment_service_test.dart';
import 'helpers/backend_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async => catalog = await LocalCatalog.load());

  Future<AppController> buildAuthedApp() async {
    final auth = AuthService(identity: TestIdentity());
    await auth.signUp(
      email: 'gpay@test.org',
      password: 'password123',
      displayName: 'Seeker',
    );
    return AppController(
      catalog,
      auth: auth,
      syncService: CloudSyncService(store: TestStore()),
    )..enterPreview();
  }

  testWidgets(
    'Shop pack opens GPay checkout and Test Simulator approves/declines/cancels accurately',
    (tester) async {
      tester.view.physicalSize = const Size(420, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final app = await buildAuthedApp();
      addTearDown(app.dispose);
      final initialBalance = app.diptiBalance;

      final paymentService = DipaPaymentService(
        config: DipaPaymentConfig.fromEnvironment(releaseMode: false),
        bridge: FakeGooglePayBridge(ready: false),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: atmaTheme(Brightness.dark),
          home: DipaHubScreen(
            app: app,
            initialTab: 1,
            paymentService: paymentService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('dipa-shop-gpay-test-banner')),
        findsOneWidget,
      );

      // 1. Open Pradipa pack checkout -> Decline test card -> balance unchanged & error shown
      await tester.tap(find.byKey(const ValueKey('dipa_pack_pack_pradipa')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('gpay-test-mode-badge')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('gpay-simulator-card')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('gpay-sim-decline')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('gpay-error-banner')), findsOneWidget);
      expect(app.diptiBalance, initialBalance);

      // 2. Cancel authorization -> closes sheet, balance unchanged
      await tester.tap(find.byKey(const ValueKey('gpay-sim-cancel')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('gpay-simulator-card')), findsNothing);
      expect(app.diptiBalance, initialBalance);

      // 3. Open again -> Approve test card -> credits 50 Dipas
      await tester.tap(find.byKey(const ValueKey('dipa_pack_pack_pradipa')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('gpay-sim-approve')));
      await tester.pumpAndSettle();

      expect(
        app.diptiBalance,
        initialBalance + DipaPack.standardPacks.first.totalDipas,
      );
      expect(app.dipti.history.first.actionName, contains('Pradīpa'));
    },
  );

  testWidgets(
    'Native Google Pay button executes native bridge payment and credits Dipas',
    (tester) async {
      tester.view.physicalSize = const Size(420, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final app = await buildAuthedApp();
      addTearDown(app.dispose);
      final initialBalance = app.diptiBalance;

      final bridge = FakeGooglePayBridge(ready: true);
      final paymentService = DipaPaymentService(
        config: DipaPaymentConfig.fromEnvironment(releaseMode: false),
        bridge: bridge,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: atmaTheme(Brightness.dark),
          home: DipaHubScreen(
            app: app,
            initialTab: 1,
            paymentService: paymentService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('dipa_pack_pack_sadhana')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('gpay-native-pay-button')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('gpay-native-pay-button')));
      await tester.pumpAndSettle();

      expect(bridge.requestCalls, 1);
      expect(app.diptiBalance, initialBalance + 175);
      expect(app.dipti.history.first.note, contains('Visa •••• 4242'));
    },
  );
}
