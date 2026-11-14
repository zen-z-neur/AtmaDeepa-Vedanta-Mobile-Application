import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('welcome contains only the identity block and auto-continues', (
    tester,
  ) async {
    final catalog = await LocalCatalog.load();
    final app = AppController(catalog)..finishSplash();
    await tester.pumpWidget(
      AtmadipaApp(controller: app, autoAdvanceSplash: false),
    );
    app.completeOnboarding();
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Vedanta — ĀtmaDīpa'), findsOneWidget);
    expect(find.textContaining('Oṃ pūrṇam adaḥ pūrṇam idaṃ'), findsOneWidget);
    expect(find.text('Choose your intention · सङ्कल्प'), findsNothing);
    expect(find.text('Enter Sanctuary · प्रवेशः'), findsNothing);

    await binding.convertFlutterSurfaceToImage();
    await tester.pump();
    await binding.takeScreenshot('04_welcome_minimal');

    await tester.pump(const Duration(milliseconds: 1900));
    await tester.pumpAndSettle();
    expect(app.stage, StartupStage.ready);
    expect(find.text('EXPLORE'), findsOneWidget);
  });
}
