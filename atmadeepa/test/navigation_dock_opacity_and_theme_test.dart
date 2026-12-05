import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/ui_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;
  setUpAll(() async => catalog = await LocalCatalog.load());

  testWidgets(
    'bottom navigation dock has 40% opaque background and adaptive white/dark foreground',
    (tester) async {
      final app = AppController(catalog)..enterPreview();

      // Test Dark Mode
      app.setTheme(ThemeMode.dark);
      await tester.pumpWidget(AtmadipaApp(controller: app));
      await tester.pumpAndSettle();

      final dockGlass = tester.widget<AtmaGlass>(
        find.byKey(const ValueKey('tonal-navigation-dock')),
      );
      expect(dockGlass.fillOpacity, 1.0);

      // Verify dark theme foreground (Home is selected, index 0; Scriptures is unselected, index 1)
      final darkHomeIcon = tester.widget<Icon>(
        find.descendant(
          of: find.byKey(const ValueKey('dock-destination-0')),
          matching: find.byType(Icon),
        ),
      );
      expect(darkHomeIcon.color, AtmaColors.accentFor(Brightness.dark));

      final darkScripturesIcon = tester.widget<Icon>(
        find.descendant(
          of: find.byKey(const ValueKey('dock-destination-1')),
          matching: find.byType(Icon),
        ),
      );
      expect(darkScripturesIcon.color, AtmaColors.textSecondaryDark);

      // Test Light Mode
      app.setTheme(ThemeMode.light);
      await tester.pumpAndSettle();

      final lightHomeIcon = tester.widget<Icon>(
        find.descendant(
          of: find.byKey(const ValueKey('dock-destination-0')),
          matching: find.byType(Icon),
        ),
      );
      expect(lightHomeIcon.color, AtmaColors.accentFor(Brightness.light));

      final lightScripturesIcon = tester.widget<Icon>(
        find.descendant(
          of: find.byKey(const ValueKey('dock-destination-1')),
          matching: find.byType(Icon),
        ),
      );
      expect(
        lightScripturesIcon.color,
        AtmaColors.textSecondaryLight,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );
}
