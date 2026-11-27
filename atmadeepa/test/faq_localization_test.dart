import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_localizations.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/acharya_screen.dart';
import 'package:atmadeepa/ui_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/backend_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async {
    catalog = await LocalCatalog.load();
  });

  Widget buildTestApp(AppController app) => MaterialApp(
    builder: (context, child) => AtmaLocaleScope(
      language: app.uiLanguage,
      child: child ?? const SizedBox.shrink(),
    ),
    home: AnimatedBuilder(
      animation: app,
      builder: (context, _) => AcharyaScreen(app: app),
    ),
  );

  group('FAQ Language Localization', () {
    test(
      'FaqJsonX extension returns correct localized text for each language',
      () {
        final faq = catalog.faqs.first;
        expect(faq.faqQuestionFor(AppLanguage.nepali), faq['questionNepali']);
        expect(faq.faqQuestionFor(AppLanguage.english), faq['questionEnglish']);
        expect(faq.faqQuestionFor(AppLanguage.hindi), faq['questionHindi']);

        expect(faq.faqAnswerFor(AppLanguage.nepali), faq['quickAnswerNepali']);
        expect(
          faq.faqAnswerFor(AppLanguage.english),
          faq['quickAnswerEnglish'],
        );
        expect(faq.faqAnswerFor(AppLanguage.hindi), faq['quickAnswerHindi']);

        // Non-empty guarantees
        expect(faq.faqQuestionFor(AppLanguage.nepali), isNotEmpty);
        expect(faq.faqAnswerFor(AppLanguage.nepali), isNotEmpty);
      },
    );

    test(
      'effectiveFaqLanguage prioritizes UI language or reading language',
      () {
        final app = AppController(catalog);
        addTearDown(app.dispose);

        // Default English
        expect(app.effectiveFaqLanguage, AppLanguage.english);

        // UI set to Nepali
        app.uiLanguage = AppLanguage.nepali;
        expect(app.effectiveFaqLanguage, AppLanguage.nepali);

        // UI is English, but reading language is Nepali
        app.uiLanguage = AppLanguage.english;
        app.readingLanguage = AppLanguage.nepali;
        expect(app.effectiveFaqLanguage, AppLanguage.nepali);

        // UI set to Hindi
        app.uiLanguage = AppLanguage.hindi;
        app.readingLanguage = AppLanguage.english;
        expect(app.effectiveFaqLanguage, AppLanguage.hindi);
      },
    );

    testWidgets(
      'AcharyaScreen displays suggested inquiries in Nepali when UI language is Nepali',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final app = AppController(catalog, auth: signedInTestAuth());
        addTearDown(app.dispose);
        app.uiLanguage = AppLanguage.nepali;

        await tester.pumpWidget(buildTestApp(app));
        await tester.pumpAndSettle();

        final firstFaq = catalog.faqs.first;
        final nepaliQ = firstFaq['questionNepali'] as String;
        final englishQ = firstFaq['questionEnglish'] as String;

        // Verify Nepali question is listed in suggested inquiries
        expect(find.text(nepaliQ), findsOneWidget);
        // Verify English question is NOT displayed
        expect(find.text(englishQ), findsNothing);

        // Tap the suggested inquiry to ask
        await tester.tap(find.text(nepaliQ));
        await tester.pumpAndSettle();

        // Verify conversation has the answer in Nepali rendered via CleanCommentaryView
        final nepaliA = firstFaq['quickAnswerNepali'] as String;
        final commentary = tester.widget<CleanCommentaryView>(
          find.byType(CleanCommentaryView),
        );
        expect(commentary.text, contains(nepaliA));

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 1));
      },
    );

    testWidgets(
      'FAQ sheet displays questions and categories in Nepali when opened',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final app = AppController(catalog, auth: signedInTestAuth());
        addTearDown(app.dispose);
        app.uiLanguage = AppLanguage.nepali;

        await tester.pumpWidget(buildTestApp(app));
        await tester.pumpAndSettle();

        // Open the FAQ sheet
        await tester.tap(find.byIcon(Icons.help_outline_rounded).first);
        await tester.pumpAndSettle();

        // Verify sheet title in Nepali
        expect(find.text('मननका प्रश्न'), findsOneWidget);

        // Verify category chip in Nepali
        expect(find.text('सबै प्रश्नहरू'), findsOneWidget);

        // Verify search input placeholder in Nepali
        expect(find.text('प्रश्न खोज्नुहोस्'), findsOneWidget);

        // Verify first question in the sheet list is in Nepali
        final firstFaq = catalog.faqs.first;
        final nepaliQ = firstFaq['questionNepali'] as String;
        expect(find.text(nepaliQ), findsWidgets);

        // Tap the FAQ item
        await tester.tap(find.text(nepaliQ).last);
        await tester.pumpAndSettle();

        // Sheet is closed and answer is added to conversation in Nepali
        final nepaliA = firstFaq['quickAnswerNepali'] as String;
        final commentary = tester.widget<CleanCommentaryView>(
          find.byType(CleanCommentaryView),
        );
        expect(commentary.text, contains(nepaliA));
      },
    );

    testWidgets(
      'AcharyaScreen displays suggested inquiries in English when UI language is English',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final app = AppController(catalog, auth: signedInTestAuth());
        addTearDown(app.dispose);
        app.uiLanguage = AppLanguage.english;

        await tester.pumpWidget(buildTestApp(app));
        await tester.pumpAndSettle();

        final firstFaq = catalog.faqs.first;
        final englishQ = firstFaq['questionEnglish'] as String;
        final nepaliQ = firstFaq['questionNepali'] as String;

        // Verify English question is listed
        expect(find.text(englishQ), findsOneWidget);
        expect(find.text(nepaliQ), findsNothing);
      },
    );
  });
}
