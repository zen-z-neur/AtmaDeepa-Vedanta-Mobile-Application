import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/cloud_sync_service.dart';

import 'helpers/backend_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  group('Profile Screen Sign Out and Sign In Navigation Flow', () {
    testWidgets(
      'prompts confirmation, shows signing out popup, remains on profile, and stays on profile after signing back in',
      (tester) async {
        final app = AppController(
          catalog,
          auth: AuthService(identity: TestIdentity()),
          syncService: CloudSyncService(store: TestStore()),
        )..enterPreview();

        // 1. Sign up user
        final user = await app.auth.signUp(
          email: 'janaka@vedanta.org',
          password: 'videha_mukti_123',
          displayName: 'Rajarshi Janaka',
        );
        app.completeAuth(user.user!);

        await tester.pumpWidget(AtmadipaApp(controller: app));
        await tester.pumpAndSettle();

        // 2. Navigate to Profile screen
        app.go(Destination.profile);
        await tester.pumpAndSettle();

        expect(app.route.destination, Destination.profile);
        expect(find.text('Sign Out of Account'), findsOneWidget);
        expect(find.text('Rajarshi Janaka'), findsOneWidget);

        // 3. Tap Sign Out -> Confirmation prompt appears
        await tester.tap(find.text('Sign Out of Account'));
        await tester.pumpAndSettle();

        expect(find.text('Sign Out?'), findsOneWidget);

        // 4. Cancel confirmation -> User remains signed in and on profile
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        expect(app.auth.isAuthenticated, isTrue);
        expect(app.route.destination, Destination.profile);
        expect(find.text('Sign Out of Account'), findsOneWidget);

        // 5. Tap Sign Out again -> Confirm sign out
        await tester.tap(find.text('Sign Out of Account'));
        await tester.pumpAndSettle();
        expect(find.text('Sign Out?'), findsOneWidget);

        await tester.tap(find.widgetWithText(FilledButton, 'Sign Out'));

        // Pump frame to finish confirmation dialog dismissal and show "Signing out..." popup
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.textContaining('Signing out'), findsOneWidget);

        // Wait for sign out and dismiss animation to settle
        await tester.pumpAndSettle();

        // 6. Verify user is signed out, pop up is gone, and NOT returned to home
        expect(app.auth.isAuthenticated, isFalse);
        expect(app.route.destination, Destination.profile);
        expect(find.text('Guest Seeker'), findsOneWidget);
        expect(find.text('Sign In to Sync Data'), findsOneWidget);

        // 7. Test signing in from the profile screen
        await tester.tap(find.text('Sign In to Sync Data'));
        await tester.pumpAndSettle();

        // Fill in email and password
        await tester.enterText(
          find.widgetWithText(TextFormField, 'seeker@vedanta.org'),
          'janaka@vedanta.org',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, '••••••••'),
          'videha_mukti_123',
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
        await tester.pumpAndSettle();

        // 8. After sign in, does not return to home, goes back to profile page with updated user
        expect(app.auth.isAuthenticated, isTrue);
        expect(app.route.destination, Destination.profile);
        expect(find.text('Rajarshi Janaka'), findsOneWidget);
        expect(find.text('Sign Out of Account'), findsOneWidget);
      },
    );
  });
}
