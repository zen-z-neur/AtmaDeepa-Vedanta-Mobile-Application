import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/ui_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('shared scroll physics retain an elastic, always-scrollable parent', () {
    final physics = AtmaScrollPhysics.elastic;

    expect(physics, isA<BouncingScrollPhysics>());
    expect(physics.parent, isA<AlwaysScrollableScrollPhysics>());
  });

  testWidgets('application and standard page lists use elastic overscroll', (
    tester,
  ) async {
    late ScrollPhysics applicationPhysics;
    await tester.pumpWidget(
      MaterialApp(
        scrollBehavior: const AtmaScrollBehavior(),
        home: Scaffold(
          body: Builder(
            builder: (context) {
              applicationPhysics = ScrollConfiguration.of(context)
                  .getScrollPhysics(context);
              return ContentList(children: const [SizedBox(height: 24)]);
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
  });
}
