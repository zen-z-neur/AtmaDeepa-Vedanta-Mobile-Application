import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:atmadeepa/services/cloud_sync_service.dart';
import 'package:atmadeepa/ui_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../test/helpers/backend_fakes.dart';

void main() {
  const reviewPrefix = String.fromEnvironment(
    'UI_REVIEW_PREFIX',
    defaultValue: 'glass',
  );
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('all page families and glass overlay review', (tester) async {
    await WakelockPlus.enable();
    final identity = TestIdentity();
    final app = AppController(
      await LocalCatalog.load(),
      auth: AuthService(identity: identity),
      syncService: CloudSyncService(store: TestStore()),
    );
    Future<void> capture(String name) async {
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: name);
      await binding.takeScreenshot('${reviewPrefix}_$name');
    }

    Future<void> closeOverlay() async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    Future<void> reveal(Finder finder) async {
      if (finder.hitTestable().evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          finder,
          280,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .first,
        );
        await tester.pumpAndSettle();
      }
    }

    await tester.pumpWidget(
      AtmadipaApp(controller: app, autoAdvanceSplash: false),
    );
    await binding.convertFlutterSurfaceToImage();
    await tester.pump(const Duration(milliseconds: 2500));
    await binding.takeScreenshot('${reviewPrefix}_00_splash');
    app.finishSplash();
    await capture('01_language');
    app.completeLanguageSelection(AppLanguage.english);
    await capture('02_onboarding');
    await tester.tap(find.text('Continue'));
    await capture('03_onboarding_reader');
    await tester.tap(find.text('Continue'));
    await capture('04_onboarding_inquiry');
    app.completeOnboarding();
    await capture('05_welcome');
    app.completeWelcome(null);
    await capture('06_sign_in');
    await tester.tap(find.text('Create Account'));
    await capture('07_create_account');
    app.enterPreview();
    await capture('08_home');
    app.go(Destination.darshanam);
    await capture('09_library');
    app.go(Destination.category, category: ScriptureCategory.upanishads);
    await capture('10_category');
    await tester.tap(find.text('108 Upanishads'));
    await capture('11_upanishad_canon');
    app.go(Destination.scripture, id: 'isha');
    await capture('12_scripture');
    app.openPassage('gita_2_47');
    await capture('13_reader');
    await tester.tap(find.byTooltip('Table of contents'));
    await capture('14_reader_drawer');
    await closeOverlay();
    await tester.tap(find.byTooltip('Reader options'));
    await capture('15_reader_options_blur');
    expect(
      tester
          .widget<ImageFiltered>(
            find.byKey(const ValueKey('background-overlay-blur')),
          )
          .enabled,
      isTrue,
    );
    await tester.tap(find.text('Shloka size'));
    await capture('16_size_sheet_blur');
    await closeOverlay();
    showLayerEditor(tester.element(find.byType(AtmaNavigationDock)), app);
    await capture('17_layout_sheet_blur');
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Reader options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Go to verse'));
    await capture('18_jump_dialog_blur');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Enter full screen'));
    await capture('19_reader_fullscreen');
    await reveal(find.byKey(const ValueKey('verse_layer_word_breakdown')));
    await capture('20_word_study');
    await tester.tap(find.byTooltip('Exit full screen'));
    app.toggleSaved('gita_2_47');
    app.go(Destination.saved);
    await capture('21_saved');
    app.go(Destination.dictionary);
    await capture('22_vocabulary');
    app.go(
      Destination.wordDetail,
      id: app.catalog.dictionary.first['id'] as String,
    );
    await capture('23_word_detail');
    app.go(Destination.search, id: 'Brahman');
    await capture('24_search');
    app.go(Destination.concepts);
    await capture('25_concepts');
    app.go(Destination.concept, id: app.catalog.concepts.first['id'] as String);
    await capture('26_concept_detail');
    app.go(Destination.acharya, id: 'gita_2_47');
    await capture('27_acharya');
    await tester.tap(find.text('FAQ'));
    await capture('28_faq_sheet_blur');
    await closeOverlay();
    for (final section in [
      'language',
      'appearance',
      'layout',
      'audio',
      'ai',
      'sync',
      'privacy',
      'about',
    ]) {
      app.openSettings(section: section);
      await capture('29_settings_$section');
    }
    app.go(Destination.profile);
    await capture('30_profile_guest');
    // An in-memory identity only: no sign-in or real account edits occur.
    identity.currentUser = UserModel(
      id: 'visual-review',
      email: 'review@example.invalid',
      displayName: 'Seeker',
      createdAt: DateTime.utc(2026),
      avatarUrl: 'preset:om',
    );
    app.changed();
    await capture('31_profile');
    await reveal(find.text('Edit Profile & Spiritual Details'));
    await tester.tap(find.text('Edit Profile & Spiritual Details'));
    await capture('32_profile_edit_blur');
    await closeOverlay();
    for (final language in [AppLanguage.hindi, AppLanguage.nepali]) {
      app.setUiLanguage(language);
      app.home();
      await capture('33_home_${language.code}');
      app.openPassage('gita_2_47');
      await capture('34_reader_${language.code}');
    }
    app.setUiLanguage(AppLanguage.english);
    app.setTheme(ThemeMode.light);
    app.home();
    await capture('35_home_light');
    app.openPassage('gita_2_47');
    await capture('36_reader_light');
    app.setTheme(ThemeMode.dark);
    app.home();
    await capture('37_final_home');
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
    await WakelockPlus.disable();
  });
}
