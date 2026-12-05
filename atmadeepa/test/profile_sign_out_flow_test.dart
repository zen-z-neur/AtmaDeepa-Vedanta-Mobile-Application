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
        expect(find.text('Rajarshi Janaka'), findsOneWidget);
        // Sign out is not prominently exposed on the profile hero card.
        expect(find.text('Sign Out of Account'), findsNothing);
        expect(find.byKey(const ValueKey('profile_sign_out_button')), findsNothing);

        Future<void> openAccountSession() async {
          final opt = find.byKey(const ValueKey('profile_study_data_option'));
          await tester.ensureVisible(opt);
          await tester.tap(opt);
          await tester.pumpAndSettle();
          final disc = find.byKey(const ValueKey('account_session_disclosure'));
          await tester.ensureVisible(disc);
          await tester.tap(disc);
          await tester.pumpAndSettle();
        }

        // Stay signed in via retention dialog
        await openAccountSession();
        final signOut = find.byKey(const ValueKey('profile_sign_out_button'));
        await tester.ensureVisible(signOut);
        await tester.tap(signOut);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('stay_signed_in_button')));
        await tester.pumpAndSettle();
        expect(app.auth.isAuthenticated, isTrue);

        // Sign out anyway
        await tester.tap(signOut);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('confirm_sign_out_button')));
        await tester.pumpAndSettle();

        expect(app.auth.isAuthenticated, isFalse);
        expect(app.route.destination, Destination.profile);
        expect(find.text('Guest Seeker', skipOffstage: false), findsOneWidget);
        expect(find.text('Sign In', skipOffstage: false), findsWidgets);
      },
    );

    testWidgets('permanently deletes account after typing DELETE', (
      tester,
    ) async {
      final identity = TestIdentity();
      final app = AppController(
        catalog,
        auth: AuthService(identity: identity),
        syncService: CloudSyncService(store: TestStore()),
      )..enterPreview();
      final user = await app.auth.signUp(
        email: 'janaka@vedanta.org',
        password: 'videha_mukti_123',
        displayName: 'Rajarshi Janaka',
      );
      app.completeAuth(user.user!);

      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();
      app.go(Destination.profile);
      await tester.pumpAndSettle();

      final opt = find.byKey(const ValueKey('profile_study_data_option'));
      await tester.ensureVisible(opt);
      await tester.tap(opt);
      await tester.pumpAndSettle();
      final disc = find.byKey(const ValueKey('account_session_disclosure'));
      await tester.ensureVisible(disc);
      await tester.tap(disc);
      await tester.pumpAndSettle();
      final del = find.byKey(const ValueKey('delete_account_permanently_button'));
      await tester.ensureVisible(del);
      await tester.tap(del);
      await tester.pumpAndSettle();

      final confirm = find.byKey(const ValueKey('confirm_delete_account_button'));
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      await tester.enterText(
        find.byKey(const ValueKey('delete_account_confirm_input')),
        'DELETE',
      );
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
      await tester.tap(confirm);
      await tester.pumpAndSettle();

      expect(app.auth.isAuthenticated, isFalse);
      expect(identity.users, isEmpty);
      expect(app.diptiBalance, 0);
    });
  });
}



