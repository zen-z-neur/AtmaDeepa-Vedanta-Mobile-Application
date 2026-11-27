import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/screens/startup_screens.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('AtmadipaApp transitions past splash when launched naturally', (
    tester,
  ) async {
    await tester.pumpWidget(const AtmadipaApp(initialSettingsReady: true));
    await tester.pump();

    // Pump forward through splash reveal and display duration
    for (int i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    await tester.pumpAndSettle();
    expect(
      find.byType(SplashScreen),
      findsNothing,
      reason: 'Splash screen should have finished and transitioned',
    );
  });
}
