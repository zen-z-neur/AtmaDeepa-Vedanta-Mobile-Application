import 'dart:io';
import 'dart:ui' as ui;

import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/acharya_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    final fonts = {
      'Mulish': 'Mulish-Variable.ttf',
      'GoogleSans': 'GoogleSans-Variable.ttf',
      'NotoSerifDevanagari': 'NotoSerifDevanagari-Variable.ttf',
      'NotoSansDevanagari': 'NotoSansDevanagari-Variable.ttf',
    };
    for (final entry in fonts.entries) {
      final file = File('assets/fonts/${entry.value}');
      if (file.existsSync()) {
        final bytes = await file.readAsBytes();
        await (FontLoader(
          entry.key,
        )..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
      }
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    catalog = await LocalCatalog.load();
  });

  testWidgets(
    'capture Acharya screen and verify scroll behavior on containers',
    (tester) async {
      tester.view.physicalSize = const Size(420, 920);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final app = AppController(catalog);
      addTearDown(app.dispose);

      // Seed realistic conversation with structured Acharya response
      app.conversation.add({
        'id': 'user_1',
        'isUser': true,
        'text': 'How to overcome overthinking and restless anxiety according to Advaita Vedanta?',
        'timestamp': DateTime.now().toIso8601String(),
      });

      app.conversation.add({
        'id': 'acharya_1',
        'isUser': false,
        'text': 'You are not your fleeting thoughts; you are the changeless witness (Sakshi) in whose presence thoughts appear and disappear. Abide peacefully as the seer, not the seen.',
        'timestamp': DateTime.now().toIso8601String(),
        'structured': {
          'satsangOpening': 'Om Shantih. Thoughts are ripples upon the surface; you are the serene ocean depth.',
          'discourse': 'Vedanta teaches the discrimination between the Seer (Drg) and the Seen (Drsya). Thoughts, worries, and mental agitation are objects known to you (Drsya). The pure Awareness knowing them (Drg) remains forever unblemished, luminous, and whole.',
          'drishtanta': 'Just as clouds drift across the boundless sky without staining or clinging to space, mental agitation passes through your awareness without touching your true nature.',
          'sadhanaPointer': 'When anxious overthinking arises, do not fight or suppress the storm. Gently ask: "To whom does this thought appear?" Turn attention back to the silent Knower.',
          'referencedVerses': [
            {
              'scriptureId': 'gita',
              'scriptureName': 'Bhagavad Gita',
              'chapter': 2,
              'verse': 47,
              'reference': 'Bhagavad Gita 2.47',
              'sanskrit': 'कर्मण्येवाधिकारस्ते मा फलेषु कदाचन ।',
              'meaning': 'Your right is to action alone, never to its fruits. Let not the fruits of action be your motive.',
              'relevance': 'This shloka dissolves anxious overthinking by releasing grasping of outcomes.',
            },
            {
              'scriptureId': 'gita',
              'scriptureName': 'Bhagavad Gita',
              'chapter': 2,
              'verse': 20,
              'reference': 'Bhagavad Gita 2.20',
              'sanskrit':
                  'न जायते म्रियते वा कदाचिन्नायं भूत्वा भविता वा न भूयः ।',
              'meaning': 'The Self is never born, nor does it ever die. Unborn, eternal, and ever-present.',
              'relevance': 'Points directly to the changeless, fear-free Witness consciousness.',
            },
          ],
        },
      });

      final boundaryKey = GlobalKey();

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            useMaterial3: true,
            fontFamily: 'Mulish',
            brightness: Brightness.light,
            scaffoldBackgroundColor: const Color(0xFFFAF7F2),
          ),
          home: AtmaLocaleScope(
            language: AppLanguage.english,
            child: RepaintBoundary(
              key: boundaryKey,
              child: AcharyaScreen(app: app),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> capture(String filename) async {
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          final boundary =
              boundaryKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 2.0);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final dir = Directory('artifacts/ui_review')
            ..createSync(recursive: true);
          final file = File('${dir.path}/$filename');
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      // 1. Capture initial conversation view with containers
      await capture('acharya_01_conversation_containers.png');

      // Verify all SelectableText instances have NeverScrollableScrollPhysics
      final selectableTexts = tester.widgetList<SelectableText>(
        find.byType(SelectableText),
      );
      expect(selectableTexts, isNotEmpty);
      for (final st in selectableTexts) {
        expect(
          st.scrollPhysics,
          isA<NeverScrollableScrollPhysics>(),
          reason: 'SelectableText in container must have NeverScrollableScrollPhysics to prevent internal rubber scrolling',
        );
      }

      // Verify main page ListView has elastic bounce
      final listViews = tester.widgetList<ListView>(find.byType(ListView));
      final mainListView = listViews.firstWhere((lv) => lv.controller != null);
      expect(mainListView.physics, equals(AtmaScrollPhysics.elastic));

      // 2. Drag directly ON the container/message card to verify parent scrolls without internal rubber bounce
      final firstCard = find.byType(SelectableText).first;
      await tester.drag(firstCard, const Offset(0, -320));
      await tester.pumpAndSettle();
      await capture('acharya_02_scrolled_overall_page.png');

      // 3. Clear conversation and rebuild to show home state with suggestion pills & stream filters
      app.conversation.clear();
      app.changed();
      await tester.pumpAndSettle();
      await capture('acharya_03_satsang_home_boxes.png');

      // Verify SingleChildScrollView instances (suggestion pills & stream filters) have ClampingScrollPhysics
      final singleChildScrollViews = tester.widgetList<SingleChildScrollView>(
        find.byType(SingleChildScrollView),
      );
      for (final scv in singleChildScrollViews) {
        if (scv.scrollDirection == Axis.horizontal) {
          expect(
            scv.physics,
            isA<ClampingScrollPhysics>(),
            reason: 'Horizontal scroll in containers must have ClampingScrollPhysics without rubber bounce',
          );
        }
      }

      // 4. Switch to Inner Guidance tab
      final innerTabFinder = find.text('Inner Guidance');
      expect(innerTabFinder, findsOneWidget);
      await tester.tap(innerTabFinder);
      await tester.pumpAndSettle();
      await capture('acharya_04_inner_guidance.png');
    },
  );
}
