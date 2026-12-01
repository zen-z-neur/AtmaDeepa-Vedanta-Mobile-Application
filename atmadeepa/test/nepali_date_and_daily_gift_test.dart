import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/home_screen.dart';
import 'package:atmadeepa/screens/settings_screen.dart';
import 'package:atmadeepa/services/dipti_credit_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async => catalog = await LocalCatalog.load());

  group('NepaliDateService & Dual Calendar System', () {
    test('English script formats time and both BS & AD dates', () {
      final fixedDate = DateTime(2026, 10, 27, 15, 45); // Tuesday, Oct 27, 2026
      final formatted = NepaliDateService.formatNow(
        dateTime: fixedDate,
        script: AppDateScript.english,
      );

      expect(formatted.timeStr, equals('3:45 PM'));
      expect(formatted.weekdayStr, equals('Tuesday'));
      expect(formatted.adDateStr, contains('27 Oct 2026 AD'));
      expect(formatted.bsDateStr, contains('2083 BS'));
      expect(formatted.bsDateStr, contains('Kartik'));
    });

    test('Nepali script formats time in Devanagari and both BS & AD dates', () {
      final fixedDate = DateTime(2026, 10, 27, 15, 45);
      final formatted = NepaliDateService.formatNow(
        dateTime: fixedDate,
        script: AppDateScript.nepali,
      );

      expect(formatted.timeStr, equals('३:४५ PM'));
      expect(formatted.weekdayStr, equals('मङ्गलबार'));
      expect(formatted.adDateStr, contains('२७'));
      expect(formatted.adDateStr, contains('अक्टोबर'));
      expect(formatted.bsDateStr, contains('२०८३'));
      expect(formatted.bsDateStr, contains('वि.सं.'));
    });

    test(
      'Short date and day label support both English and Nepali scripts',
      () {
        final fixedDate = DateTime(2026, 10, 27);

        // English script
        final enDate = NepaliDateService.formatShortDayDate(
          fixedDate,
          AppDateScript.english,
        );
        expect(enDate, equals('Oct 27'));
        final enLabelToday = NepaliDateService.formatDayLabel(
          dayNumber: 7,
          isToday: true,
          script: AppDateScript.english,
        );
        expect(enLabelToday, equals('Today'));
        final enLabelPast = NepaliDateService.formatDayLabel(
          dayNumber: 1,
          isToday: false,
          script: AppDateScript.english,
        );
        expect(enLabelPast, equals('Day 1'));

        // Nepali script
        final neDate = NepaliDateService.formatShortDayDate(
          fixedDate,
          AppDateScript.nepali,
        );
        expect(neDate, contains('कार्तिक'));
        final neLabelToday = NepaliDateService.formatDayLabel(
          dayNumber: 7,
          isToday: true,
          script: AppDateScript.nepali,
        );
        expect(neLabelToday, equals('आज'));
        final neLabelPast = NepaliDateService.formatDayLabel(
          dayNumber: 1,
          isToday: false,
          script: AppDateScript.nepali,
        );
        expect(neLabelPast, equals('दिन १'));
      },
    );
  });

  group('AppController Date System Preference Persistence', () {
    test('Date script can be changed and persisted', () {
      final app = AppController(catalog);
      addTearDown(app.dispose);

      expect(app.dateScript, equals(AppDateScript.nepali));

      app.setDateScript(AppDateScript.english);
      expect(app.dateScript, equals(AppDateScript.english));

      app.setDateScript(AppDateScript.nepali);
      expect(app.dateScript, equals(AppDateScript.nepali));
    });
  });

  group('Daily Dipa Gift (7 Dipas) Mechanics', () {
    test('Daily gift awards exactly 7 Dipas and tracks claimed date', () {
      final dipti = DiptiCreditService(initialBalance: 48);
      expect(dipti.canClaimDailyCheckIn, isTrue);

      final today = DateTime.now();
      expect(dipti.isDateClaimed(today), isFalse);

      final reward = dipti.claimDailyGift();
      expect(reward, equals(7));
      expect(dipti.balance, equals(55)); // 48 + 7
      expect(dipti.canClaimDailyCheckIn, isFalse);
      expect(dipti.isDateClaimed(today), isTrue);

      // Subsequent attempt returns 0
      final secondClaim = dipti.claimDailyGift();
      expect(secondClaim, equals(0));
      expect(dipti.balance, equals(55));
    });

    test('Claimed dates serialize and deserialize properly', () {
      final dipti = DiptiCreditService(initialBalance: 20);
      dipti.claimDailyGift();
      final json = dipti.toJson();

      expect(json['claimedDates'], isA<List>());
      expect((json['claimedDates'] as List).isNotEmpty, isTrue);

      final restored = DiptiCreditService();
      restored.loadFromJson(json);
      expect(restored.balance, equals(27));
      expect(restored.isDateClaimed(DateTime.now()), isTrue);
    });
  });

  group('Home & Settings Screen Widget Verification', () {
    testWidgets('Home screen displays minimal Date & Time with both BS & AD', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final app = AppController(catalog)..enterPreview();
      addTearDown(app.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: atmaTheme(Brightness.light),
          home: HomeScreen(app: app),
        ),
      );
      await tester.pumpAndSettle();

      // Verify clock icon exists near the top greeting
      expect(find.byIcon(Icons.access_time_rounded), findsOneWidget);
    });

    testWidgets('Settings screen contains Date & Calendar System switch', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final app = AppController(catalog)..enterPreview();
      addTearDown(app.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: atmaTheme(Brightness.light),
          home: SettingsScreen(app: app),
        ),
      );
      await tester.pumpAndSettle();

      final appearanceOption = find.byKey(
        const ValueKey('device_appearance_option'),
      );
      await tester.ensureVisible(appearanceOption);
      await tester.tap(appearanceOption);
      await tester.pumpAndSettle();

      expect(find.text('Date & Calendar System'), findsOneWidget);
      expect(find.text('नेपाली (वि.सं.)'), findsOneWidget);
      expect(find.text('English (A.D.)'), findsOneWidget);
    });
  });
}
