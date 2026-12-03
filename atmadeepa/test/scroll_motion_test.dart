import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/ui_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('shared scroll physics use bouncing without always-scrollable parent', () {
    final physics = AtmaScrollPhysics.elastic;

    expect(physics, isA<BouncingScrollPhysics>());
    expect(physics.parent, isNull);
  });

  testWidgets('application and standard page lists do not scroll when content fits', (
    tester,
  ) async {
    late ScrollPhysics applicationPhysics;
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        scrollBehavior: const AtmaScrollBehavior(),
        home: Scaffold(
          body: Builder(
            builder: (context) {
              applicationPhysics = ScrollConfiguration.of(context)
                  .getScrollPhysics(context);
              return ContentList(
                controller: controller,
                children: const [SizedBox(height: 24)],
              );
            },
          ),
        ),
      ),
    );

    expect(applicationPhysics, isA<BouncingScrollPhysics>());
    expect(
      tester.widget<ListView>(find.byType(ListView)).physics,
      isA<BouncingScrollPhysics>(),
    );
    expect(controller.position.maxScrollExtent, 0.0);
    await tester.drag(find.byType(ListView), const Offset(0, -120));
    await tester.pump();
    expect(controller.offset, 0.0);
  });
}
