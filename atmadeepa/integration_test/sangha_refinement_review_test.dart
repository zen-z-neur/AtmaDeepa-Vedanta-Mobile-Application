import 'package:integration_test/integration_test.dart';

import '../test/helpers/sangha_refinement_journey.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  bool converted = false;
  registerSanghaRefinementJourney(
    capture: (name, tester) async {
      if (!converted) {
        await binding.convertFlutterSurfaceToImage();
        converted = true;
      }
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 400));
      await binding.takeScreenshot(name);
    },
  );
}
