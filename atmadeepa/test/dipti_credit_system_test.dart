import 'package:atmadeepa/app_controller.dart';
import 'package:atmadeepa/app_theme.dart';
import 'package:atmadeepa/content_catalog.dart';
import 'package:atmadeepa/screens/acharya_screen.dart';
import 'package:atmadeepa/screens/dipa_hub_screen.dart';
import 'package:atmadeepa/services/dipti_credit_service.dart';
import 'package:atmadeepa/widgets/ai_settings_panel.dart';
import 'package:atmadeepa/widgets/ai_verse_study.dart';
import 'package:atmadeepa/widgets/dipa_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCatalog catalog;

  setUpAll(() async => catalog = await LocalCatalog.load());

  group('Dīpti (दीप्ति) Credit System Core Mechanics', () {
    test('New seeker receives initial 48 Dīpti welcome gift', () {
      final dipti = DiptiCreditService();
      expect(dipti.balance, equals(48));
      expect(dipti.hasEnough(DiptiAction.acharyaChat), isTrue);
      expect(dipti.hasEnough(DiptiAction.shlokaRecitation), isTrue);
    });

    test('Dīpti actions reflect analyzed spiritual compute costs', () {
      expect(DiptiAction.acharyaChat.cost, equals(5));
      expect(DiptiAction.shlokaRecitation.cost, equals(7));
      expect(DiptiAction.verseCommentary.cost, equals(5));
      expect(DiptiAction.nididhyasana.cost, equals(6));
      expect(DiptiAction.quickBreakdown.cost, equals(3));
    });

    test('Consuming Dīpti deducts balance and records transaction history', () {
      final dipti = DiptiCreditService(initialBalance: 10);
      final consumed = dipti.consume(
        DiptiAction.acharyaChat,
        note: 'Sadhana query',
      );
      expect(consumed, isTrue);
      expect(dipti.balance, equals(5));
      expect(dipti.history.length, equals(1));
      expect(dipti.history.first.amount, equals(-5));
      expect(dipti.history.first.balanceAfter, equals(5));
    });

    test('Insufficient Dīpti returns false and protects balance', () {
      final dipti = DiptiCreditService(initialBalance: 1);
      final consumed = dipti.consume(
        DiptiAction.shlokaRecitation,
      ); // requires 7
      expect(consumed, isFalse);
      expect(dipti.balance, equals(1));
      expect(dipti.history, isEmpty);
    });

    test('Replenish and reset correctly restore Dīpti for testing', () {
      final dipti = DiptiCreditService(initialBalance: 5);
      dipti.replenish(50, reason: 'Testing Top Up');
      expect(dipti.balance, equals(55));
      dipti.resetTo(50, reason: 'Reset');
      expect(dipti.balance, equals(50));
    });

    test('Serialization and deserialization preserve balance and history', () {
      final original = DiptiCreditService(initialBalance: 30);
      original.consume(DiptiAction.acharyaChat, note: 'Upanishad question');
      final json = original.toJson();

      final restored = DiptiCreditService();
      restored.loadFromJson(json);
      expect(restored.balance, equals(25));
      expect(restored.history.length, equals(1));
      expect(
        restored.history.first.actionName,
        equals(DiptiAction.acharyaChat.label),
      );
    });
  });

  group('AppController Dual AI Mode Switching', () {
    test('AppController supports Dīpti Credits and Manual API Key modes', () {
      final app = AppController(catalog);
      addTearDown(app.dispose);

      expect(app.aiAccessMode, equals(AiAccessMode.diptiCredits));
      expect(app.diptiBalance, equals(0)); // Guest starts with 0

      app.setAiAccessMode(AiAccessMode.customKey);
      expect(app.aiAccessMode, equals(AiAccessMode.customKey));

      app.setAiAccessMode(AiAccessMode.diptiCredits);
      expect(app.aiAccessMode, equals(AiAccessMode.diptiCredits));
    });

    test('Managed API key can be set for developer unlimited access', () {
      final app = AppController(catalog);
      addTearDown(app.dispose);

      app.setManagedApiKey('test-unlimited-gemini-key');
      expect(app.managedApiKey, equals('test-unlimited-gemini-key'));
    });
  });

  group('Modern Acharya Screen UI', () {
    testWidgets('Acharya screen displays Dīpti pill indicator in header', (
      tester,
    ) async {
      final app = AppController(catalog)..enterPreview();
      addTearDown(app.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: atmaTheme(Brightness.dark),
          home: Scaffold(body: AcharyaScreen(app: app)),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Dīpti pill in header shows current balance
      expect(find.text('${app.diptiBalance}'), findsWidgets);

      // Verify composer contains modern indicators and buttons
      expect(
        find.byKey(const ValueKey('acharya-rounded-composer')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('acharya-send-button')), findsOneWidget);
      expect(find.text('45 Dipa'), findsOneWidget);
    });

    testWidgets(
      'AI Settings Panel allows 1-tap switching between Dīpti and Manual Key',
      (tester) async {
        final app = AppController(catalog)..enterPreview();
        addTearDown(app.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: atmaTheme(Brightness.dark),
            home: Scaffold(
              body: SingleChildScrollView(child: AiSettingsPanel(app: app)),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Verify Dīpti Credits tab is visible and active by default
        expect(find.text('Dīpti Credits'), findsOneWidget);
        expect(find.text('Manual API Key'), findsOneWidget);
        expect(find.text('Ātma-Dīpti Balance'), findsOneWidget);
        expect(find.text('Top Up +50 Dīpti'), findsOneWidget);

        // Switch to Manual API Key tab
        await tester.tap(find.text('Manual API Key'));
        await tester.pumpAndSettle();

        expect(app.aiAccessMode, equals(AiAccessMode.customKey));
        expect(find.text('AI Provider'), findsOneWidget);
        expect(find.text('Test connection'), findsOneWidget);

        // Switch back to Dīpti Credits tab
        await tester.tap(find.text('Dīpti Credits'));
        await tester.pumpAndSettle();

        expect(app.aiAccessMode, equals(AiAccessMode.diptiCredits));
        expect(find.text('Ātma-Dīpti Balance'), findsOneWidget);
      },
    );
  });

  group('Dipa Offering System & Daily Check-in Mechanics', () {
    test('Daily check-in starts at Day 1, randomly awards 7, 14, or 21 Dipas, and prevents double claiming', () {
      final dipti = DiptiCreditService(initialBalance: 50);
      expect(dipti.canClaimDailyCheckIn, isTrue);
      expect(dipti.checkInStreak, equals(0));

      final reward = dipti.claimDailyCheckIn();
      expect([7, 14, 21].contains(reward), isTrue);
      expect(dipti.balance, equals(50 + reward));
      expect(dipti.checkInStreak, equals(1));
      expect(dipti.canClaimDailyCheckIn, isFalse);

      final secondClaim = dipti.claimDailyCheckIn();
      expect(secondClaim, equals(0));
      expect(dipti.balance, equals(50 + reward));
    });

    test('Sankalpa challenges award Dipas and cannot be claimed twice', () {
      final dipti = DiptiCreditService(initialBalance: 50);
      expect(dipti.completedChallenges, isEmpty);

      final success = dipti.completeChallenge('gita_contemplation');
      expect(success, isTrue);
      expect(dipti.balance, equals(85)); // 50 + 35
      expect(dipti.completedChallenges.contains('gita_contemplation'), isTrue);

      final repeat = dipti.completeChallenge('gita_contemplation');
      expect(repeat, isFalse);
      expect(dipti.balance, equals(85));
    });

    test('Seeker referral code awards 50 Dipas upon valid entry', () {
      final dipti = DiptiCreditService(initialBalance: 20);
      final success = dipti.redeemInviteCode('VEDANTA');
      expect(success, isTrue);
      expect(dipti.balance, equals(70)); // 20 + 50

      final duplicate = dipti.redeemInviteCode('VEDANTA');
      expect(duplicate, isFalse);
      expect(dipti.balance, equals(70));
    });

    test('Purchasing Dipa offerings pack awards base + bonus Dipas', () {
      final dipti = DiptiCreditService(initialBalance: 10);
      final pack = DipaPack.standardPacks.firstWhere(
        (p) => p.id == 'pack_sadhana',
      );
      dipti.purchasePack(pack);
      expect(dipti.balance, equals(10 + pack.totalDipas));
      expect(dipti.history.first.actionName, contains(pack.name));
    });
  });

  group('Dipa Hub Screen UI & Interactions', () {
    testWidgets(
      'Dipa Hub displays balance, 7-day daily check-in row, and shop tabs',
      (tester) async {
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
            theme: atmaTheme(Brightness.dark),
            home: Scaffold(body: DipaHubScreen(app: app)),
          ),
        );
        await tester.pumpAndSettle();

        // Verify title & balance pill
        expect(find.text('Dipa Offerings'), findsOneWidget);
        expect(find.byKey(const ValueKey('dipa-balance-pill')), findsOneWidget);

        // Verify tabs & default Rewards tab
        expect(find.byType(TabBar), findsOneWidget);
        expect(find.text('Daily Check-in'), findsOneWidget);
        expect(find.text('Sankalpa Challenge'), findsOneWidget);

        // Switch to Shop tab
        await tester.tap(find.text('🪔 Shop & Offer'));
        await tester.pumpAndSettle();

        expect(find.text('Sādhana Light'), findsWidgets);
        expect(
          find.text('Akhaṇḍa Dīpa Patron', skipOffstage: false),
          findsWidgets,
        );
      },
    );
  });

  group('AI Commentary & Guided Nididhyasana Dipa Cost Display', () {
    testWidgets(
      'AiVerseStudy displays Dipa cost badge on commentary and contemplation buttons',
      (tester) async {
        final app = AppController(catalog)..enterPreview();
        addTearDown(app.dispose);

        final verse = catalog.passages.first;

        await tester.pumpWidget(
          MaterialApp(
            theme: atmaTheme(Brightness.dark),
            home: Scaffold(
              body: SingleChildScrollView(
                child: AiVerseStudy(
                  app: app,
                  verse: verse,
                  contemplation: false,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Verify commentary action button exists without inline Dipa cost badge
        expect(
          find.byKey(const ValueKey('commentary_ai_action')),
          findsOneWidget,
        );
        expect(find.byType(DipaCostBadge), findsNothing);
        expect(find.byType(DipaOfferingStatusBadge), findsNothing);
      },
    );
  });

  group('Minimal Insufficient Dipa Dialog Redesign', () {
    testWidgets(
      'InsufficientDipaDialog renders minimal UI with Get Dipa Credits and Device TTS options',
      (tester) async {
        final app = AppController(catalog)..enterPreview();
        addTearDown(app.dispose);

        bool continuedWithDeviceTts = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: atmaTheme(Brightness.dark),
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    showInsufficientDipaDialog(
                      context: context,
                      app: app,
                      action: DiptiAction.shlokaRecitation,
                      onContinueWithDeviceTts: () {
                        continuedWithDeviceTts = true;
                      },
                    );
                  },
                  child: const Text('Show Dialog'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tap to open dialog
        await tester.tap(find.text('Show Dialog'));
        await tester.pumpAndSettle();

        // Verify minimal dialog components
        expect(find.byType(InsufficientDipaDialog), findsOneWidget);
        expect(find.text('Dipa Offering Needed'), findsOneWidget);
        expect(find.text('Required: 7 Dipas'), findsOneWidget);
        expect(find.text('Get Dipa Credits'), findsOneWidget);
        expect(find.text('Continue with Device TTS'), findsOneWidget);

        // Tap "Continue with Device TTS"
        await tester.tap(find.text('Continue with Device TTS'));
        await tester.pumpAndSettle();

        // Dialog is dismissed and callback executed
        expect(find.byType(InsufficientDipaDialog), findsNothing);
        expect(continuedWithDeviceTts, isTrue);
      },
    );

    testWidgets(
      'showDipaOfferingsSheet renders minimal, borderless, high-contrast UI',
      (tester) async {
        final app = AppController(catalog)..enterPreview();
        addTearDown(app.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: atmaTheme(Brightness.light),
            home: Scaffold(
              body: Builder(
                builder: (ctx) => Center(
                  child: ElevatedButton(
                    onPressed: () =>
                        showDipaOfferingsSheet(context: ctx, app: app),
                    child: const Text('Open Dipa Sheet'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open Dipa Sheet'));
        await tester.pumpAndSettle();

        // 1. Minimal header & open balance with onSurface typography (NOT orange)
        expect(find.text('Dipa Offering'), findsOneWidget);
        final titleText = tester.widget<Text>(find.text('Dipa Offering'));
        expect(titleText.style?.color, isNot(const Color(0xFFE86A35)));
        expect(titleText.style?.color, isNot(const Color(0xFFE9783D)));

        expect(
          find.text('Sacred exchange for contemplation & Vedic inquiry'),
          findsNothing,
        );
        expect(find.text('Available Dipa Balance'), findsNothing);
        expect(find.text('${app.diptiBalance}'), findsWidgets);
        expect(find.text('Dipas'), findsOneWidget);

        // 2. 4 offering items (headings & icons only, no descriptions)
        expect(find.text('Acharya Dialogue'), findsOneWidget);
        expect(find.text('Divine AI Chanting'), findsOneWidget);
        expect(find.text('Vedantic Commentary'), findsOneWidget);
        expect(find.text('Guided Nididhyasana'), findsOneWidget);
        expect(find.textContaining('per inquiry'), findsNothing);
        expect(find.textContaining('per shloka recitation'), findsNothing);
        expect(find.textContaining('per meditation guide'), findsNothing);

        // Verify item title typography is not orange
        final itemTitleText = tester.widget<Text>(
          find.text('Acharya Dialogue'),
        );
        expect(itemTitleText.style?.color, isNot(const Color(0xFFE86A35)));

        // 3. Single pair of bottom actions
        expect(find.text('AI Settings'), findsOneWidget);
        expect(find.text('Dipa Offerings'), findsOneWidget);
      },
    );
  });
}
