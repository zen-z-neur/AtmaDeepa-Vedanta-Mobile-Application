import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/main.dart';
import 'package:atmadeepa/screens/startup_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.onlyPumps;
  testWidgets('centered logo glides upward without a downward handoff', (
    tester,
  ) async {
    final timeline = AnimationController(vsync: tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: atmaTheme(Brightness.dark),
        home: const SizedBox.shrink(),
      ),
    );
    final context = tester.element(find.byType(SizedBox).last);
    await precacheImage(
      const AssetImage('assets/branding/logo_round.png'),
      context,
    );
    await precacheImage(
      const AssetImage('assets/branding/logo_round_dark.png'),
      context,
    );
    await precacheImage(
      const AssetImage('assets/branding/splash_background.jpg'),
      context,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: atmaTheme(Brightness.dark),
        home: SplashScreen(revealAnimation: timeline),
      ),
    );
    final logo = find.byKey(const ValueKey('splash-logo'));
    final screen = tester.getSize(find.byType(Scaffold).first);
    final start = tester.getCenter(logo);
    expect(start.dx, closeTo(screen.width / 2, 1));
    expect(start.dy, closeTo(screen.height / 2, 1));
    await binding.convertFlutterSurfaceToImage();
    await tester.pump();
    await binding.takeScreenshot('splash_center');
    timeline.value = .22;
    await tester.pump();
    expect(tester.getCenter(logo).dy, closeTo(start.dy, 1));
    await binding.takeScreenshot('splash_glow_full');
    timeline.value = .50;
    await tester.pump();
    expect(tester.getCenter(logo).dy, lessThan(start.dy));
    await binding.takeScreenshot('splash_glide');
    timeline.value = 1;
    await tester.pump();
    await binding.takeScreenshot('splash_revealed');
    await tester.pumpWidget(const SizedBox.shrink());
    timeline.dispose();

    // Exercise the real timer separately from screenshot I/O wall-clock time.
    final app = AppController(await LocalCatalog.load());
    await tester.pumpWidget(AtmadipaApp(controller: app));
    await tester.pump(
      SplashScreen.displayDuration + const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();
    expect(find.text('Choose Language'), findsWidgets);
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });
}
