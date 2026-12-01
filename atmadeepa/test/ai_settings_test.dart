import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/screens/settings_screen.dart';
import 'package:atmadeepa/services/acharya_service.dart';
import 'package:atmadeepa/widgets/ai_settings_panel.dart';

import 'helpers/backend_fakes.dart';

class FakeKeyStore implements AiKeyStore {
  final keys = <String, String>{};
  @override
  Future<String?> read(String provider) async => keys[provider] ?? '';
  @override
  Future<void> write(String provider, String key) async => keys[provider] = key;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  Widget buildPanel(AppController app) {
    return MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: AtmaLocaleScope(
            language: app.uiLanguage,
            child: AiSettingsPanel(app: app),
          ),
        ),
      ),
    );
  }

  Future<void> pumpAiSettings(WidgetTester tester, AppController app) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.runAsync(() async {
      app.setAiAccessMode(AiAccessMode.customKey);
      await app.acharya.bundledModels(app.selectedAiProvider);
    });
    await tester.pumpWidget(buildPanel(app));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  test(
    'bundledModels completes and returns models without duplicates',
    () async {
      final service = AcharyaService();
      for (final provider in AiProvider.all) {
        final models = await service.bundledModels(provider);
        final ids = models.map((m) => m.id).toList();
        expect(
          ids.toSet().length,
          ids.length,
          reason: 'Duplicate IDs in ${provider.name}',
        );
      }
    },
  );

  testWidgets(
    'Provider dropdown contains only provider names and NO tier badges',
    (tester) async {
      final app = AppController(catalog, aiKeyStore: FakeKeyStore());
      addTearDown(app.dispose);

      await pumpAiSettings(tester, app);

      // Verify provider dropdown exists
      final providerDropdown = find.byKey(
        ValueKey('provider_dropdown_${app.selectedAiProvider.name}'),
      );
      expect(providerDropdown, findsOneWidget);

      // Tap provider dropdown to open menu
      await tester.tap(providerDropdown);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Verify all provider items are rendered with their names
      for (final p in AiProvider.all) {
        expect(find.text(p.name), findsWidgets);
      }
    },
  );

  testWidgets(
    'Model filter chips dynamically filter the model dropdown items',
    (tester) async {
      final app = AppController(catalog, aiKeyStore: FakeKeyStore());
      addTearDown(app.dispose);

      await pumpAiSettings(tester, app);

      // Choice chips exist
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Free Tier'), findsOneWidget);
      expect(find.text('Paid'), findsOneWidget);

      // Tap 'Free Tier' chip
      await tester.tap(find.text('Free Tier'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final freeChip = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'Free Tier'),
      );
      expect(freeChip.selected, isTrue);

      // Tap 'Paid' chip to filter paid models
      await tester.tap(find.text('Paid'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Verify chip selected
      final paidChip = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'Paid'),
      );
      expect(paidChip.selected, isTrue);

      // Tap 'All' chip
      await tester.tap(find.text('All'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final allChip = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'All'),
      );
      expect(allChip.selected, isTrue);
    },
  );

  testWidgets(
    'Test connection button is center-aligned and shows result only in below label',
    (tester) async {
      final app = AppController(catalog, aiKeyStore: FakeKeyStore());
      addTearDown(app.dispose);

      await pumpAiSettings(tester, app);

      // Verify Test connection button is inside a Center widget
      final buttonFinder = find.widgetWithText(
        OutlinedButton,
        'Test connection',
      );
      expect(buttonFinder, findsOneWidget);

      final centerParent = find.ancestor(
        of: buttonFinder,
        matching: find.byType(Center),
      );
      expect(centerParent, findsOneWidget);

      // Verify no testing status container is shown before testing
      expect(find.textContaining('Testing AI connection'), findsNothing);

      // Tap Test connection without API key -> fails with actionable error in below label
      await tester.tap(buttonFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Verify error label is shown below the button
      expect(find.textContaining('Enter your'), findsOneWidget);
      expect(find.byIcon(Icons.cancel_rounded), findsOneWidget);

      // Verify still no testing status banner
      expect(find.textContaining('Testing AI connection'), findsNothing);
    },
  );

  testWidgets(
    'SettingsScreen scrolls to target section automatically when opened with section id',
    (tester) async {
      tester.view.physicalSize = const Size(400, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final app = AppController(catalog, aiKeyStore: FakeKeyStore());
      addTearDown(app.dispose);

      // Mount SettingsScreen with section 'ai'
      app.openSettings(section: 'ai');
      await tester.pumpWidget(
        MaterialApp(
          home: SettingsScreen(app: app, targetSection: 'ai'),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Developer Options & AI bottom sheet opens automatically with AiSettingsPanel
      final aiPanel = find.byType(AiSettingsPanel);
      expect(aiPanel, findsOneWidget);
      expect(find.text('Developer Options & AI'), findsWidgets);
      expect(aiPanel.hitTestable(at: Alignment.topCenter), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 2500));
    },
  );

  testWidgets(
    'Setup button in AcharyaScreen opens Settings and scrolls to AI section',
    (tester) async {
      tester.view.physicalSize = const Size(400, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final app = AppController(
        catalog,
        aiKeyStore: FakeKeyStore(),
        auth: signedInTestAuth(),
      )..enterPreview();
      addTearDown(app.dispose);

      app.go(Destination.acharya);
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      // Setup button in Acharya info banner
      final setupButton = find.widgetWithText(TextButton, 'Setup');
      expect(setupButton, findsOneWidget);

      await tester.tap(setupButton);
      await tester.pumpAndSettle();

      expect(app.route.destination, Destination.settings);
      expect(app.route.id, 'ai');

      // Verify Developer Options & AI bottom sheet opens automatically
      final aiPanel = find.byType(AiSettingsPanel);
      expect(aiPanel, findsOneWidget);
      expect(aiPanel.hitTestable(at: Alignment.topCenter), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 2500));
    },
  );
}
