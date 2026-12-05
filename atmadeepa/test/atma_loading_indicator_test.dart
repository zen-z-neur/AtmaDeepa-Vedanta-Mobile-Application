import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/acharya_screen.dart';
import 'package:atmadeepa/widgets/atma_loading_indicator.dart';
import 'package:atmadeepa/widgets/dipa_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/backend_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async => catalog = await LocalCatalog.load());

  testWidgets('page loader centers a proportional diya inside one ring', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AtmaPageLoadingOverlay())),
    );

    expect(
      find.byKey(const ValueKey('atma-page-loading-overlay')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('atma-loading-indicator')),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(DipaIcon), findsOneWidget);
    expect(find.byKey(const ValueKey('atma-loading-diya')), findsOneWidget);
    expect(
      tester.widget<DipaIcon>(find.byType(DipaIcon)).adaptiveToTheme,
      isTrue,
    );
  });

  testWidgets('page overlay uses the active theme surface in both modes', (
    tester,
  ) async {
    const lightSurface = Color(0xFFFBF5EF);
    const darkSurface = Color(0xFF100B09);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFB94F31))
              .copyWith(surface: lightSurface),
        ),
        home: const Scaffold(body: AtmaPageLoadingOverlay()),
      ),
    );
    expect(
      tester
          .widget<ColoredBox>(
            find.byKey(const ValueKey('atma-page-loading-overlay')),
          )
          .color,
      lightSurface,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Theme(
          data: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFFECA07C),
              brightness: Brightness.dark,
            ).copyWith(surface: darkSurface),
          ),
          child: const Scaffold(body: AtmaPageLoadingOverlay()),
        ),
      ),
    );
    expect(
      tester
          .widget<ColoredBox>(
            find.byKey(const ValueKey('atma-page-loading-overlay')),
          )
          .color,
      darkSurface,
    );
  });

  testWidgets('Acharya generation uses the shared diya loader without a bar', (
    tester,
  ) async {
    final app = AppController(catalog, auth: signedInTestAuth());
    app.satsangSending = true;
    app.conversation.add({
      'id': 'pending-question',
      'isUser': true,
      'text': 'What is the Self?',
      'timestamp': DateTime(2026, 11, 1).toIso8601String(),
    });

    await tester.pumpWidget(
      MaterialApp(
        home: AtmaLocaleScope(
          language: app.uiLanguage,
          child: AcharyaScreen(app: app),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(AtmaLoadingIndicator), findsOneWidget);
    expect(find.byKey(const ValueKey('atma-loading-diya')), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });
}
