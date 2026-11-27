import 'dart:convert';

import 'package:atmadeepa/services/dipa_payment_service.dart';
import 'package:atmadeepa/services/dipti_credit_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pay/pay.dart';

class FakeGooglePayBridge implements GooglePayBridge {
  FakeGooglePayBridge({
    this.ready = true,
    this.paymentResponse,
    this.errorToThrow,
  });

  bool ready;
  Map<String, dynamic>? paymentResponse;
  Object? errorToThrow;
  int requestCalls = 0;

  @override
  Future<bool> isReadyToPay(PaymentConfiguration configuration) async => ready;

  @override
  Future<Map<String, dynamic>> requestPayment({
    required PaymentConfiguration configuration,
    required List<PaymentItem> paymentItems,
  }) async {
    requestCalls++;
    if (errorToThrow != null) throw errorToThrow!;
    return paymentResponse ??
        {
          'apiVersion': 2,
          'apiVersionMinor': 0,
          'paymentMethodData': {
            'type': 'CARD',
            'description': 'Visa •••• 4242',
            'info': {'cardNetwork': 'VISA', 'cardDetails': '4242'},
            'tokenizationData': {
              'type': 'PAYMENT_GATEWAY',
              'token': 'examplePaymentMethodToken',
            },
          },
        };
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final sadhanaPack = DipaPack.standardPacks.firstWhere(
    (p) => p.id == 'pack_sadhana',
  );

  group('DipaPaymentConfig', () {
    test(
      'debug defaults to Google Pay TEST environment with example gateway',
      () {
        final config = DipaPaymentConfig.fromEnvironment(releaseMode: false);
        expect(config.isTestEnvironment, isTrue);
        expect(config.environment, 'TEST');
        expect(config.gateway, 'example');
        expect(config.gatewayMerchantId, 'exampleGatewayMerchantId');

        final jsonMap = jsonDecode(
          config.buildGooglePayConfigJson(sadhanaPack),
        ) as Map<String, dynamic>;
        expect(jsonMap['provider'], 'google_pay');
        final data = jsonMap['data'] as Map<String, dynamic>;
        expect(data['environment'], 'TEST');
        expect(data['apiVersion'], 2);
        expect(data['transactionInfo']['totalPrice'], '149.00');
        expect(data['transactionInfo']['currencyCode'], 'INR');
      },
    );

    test(
      'release defaults to PRODUCTION and requires explicit credentials',
      () {
        final config = DipaPaymentConfig.fromEnvironment(releaseMode: true);
        expect(config.isTestEnvironment, isFalse);
        expect(config.environment, 'PRODUCTION');
        expect(config.isProductionConfigured, isFalse);
      },
    );
  });

  group('DipaPaymentService native & simulator flows', () {
    test('native Google Pay returns verified receipt in TEST mode', () async {
      final bridge = FakeGooglePayBridge(ready: true);
      final service = DipaPaymentService(
        config: DipaPaymentConfig.fromEnvironment(releaseMode: false),
        bridge: bridge,
        clock: () => DateTime.utc(2026, 11, 18, 12, 0),
      );

      final result = await service.purchaseWithGooglePay(
        pack: sadhanaPack,
        userId: 'user_1',
      );

      expect(bridge.requestCalls, 1);
      expect(result.status, DipaPaymentStatus.succeeded);
      expect(result.receipt, isNotNull);
      expect(result.receipt!.dipasCredited, 175);
      expect(result.receipt!.isTestMode, isTrue);
      expect(result.receipt!.isSimulated, isFalse);
      expect(result.receipt!.paymentMethodLabel, 'Visa •••• 4242');
      expect(
        RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(result.receipt!.transactionId),
        isTrue,
      );
    });

    test('native Google Pay cancellation maps to canceled status', () async {
      final bridge = FakeGooglePayBridge(
        ready: true,
        errorToThrow: PlatformException(
          code: 'paymentCanceled',
          message: 'User canceled payment authorization',
        ),
      );
      final service = DipaPaymentService(
        config: DipaPaymentConfig.fromEnvironment(releaseMode: false),
        bridge: bridge,
      );

      final result = await service.purchaseWithGooglePay(
        pack: sadhanaPack,
        userId: 'user_1',
      );
      expect(result.status, DipaPaymentStatus.canceled);
      expect(result.receipt, isNull);
    });

    test('unavailable native Google Pay returns unavailable status', () async {
      final bridge = FakeGooglePayBridge(ready: false);
      final service = DipaPaymentService(
        config: DipaPaymentConfig.fromEnvironment(releaseMode: false),
        bridge: bridge,
      );

      final result = await service.purchaseWithGooglePay(
        pack: sadhanaPack,
        userId: 'user_1',
      );
      expect(result.status, DipaPaymentStatus.unavailable);
      expect(bridge.requestCalls, 0);
    });

    test('Test GPay Simulator supports approve, decline, and cancel', () async {
      final service = DipaPaymentService(
        config: DipaPaymentConfig.fromEnvironment(releaseMode: false),
        bridge: FakeGooglePayBridge(ready: false),
      );

      final approved = await service.simulateTestGpayPurchase(
        pack: sadhanaPack,
        userId: 'user_1',
        outcome: TestGpayOutcome.approve,
      );
      expect(approved.status, DipaPaymentStatus.succeeded);
      expect(approved.receipt!.dipasCredited, 175);
      expect(approved.receipt!.isSimulated, isTrue);
      expect(
        approved.receipt!.paymentMethodLabel,
        'Test GPay (Visa •••• 1111)',
      );

      final declined = await service.simulateTestGpayPurchase(
        pack: sadhanaPack,
        userId: 'user_1',
        outcome: TestGpayOutcome.decline,
      );
      expect(declined.status, DipaPaymentStatus.failed);
      expect(declined.receipt, isNull);

      final canceled = await service.simulateTestGpayPurchase(
        pack: sadhanaPack,
        userId: 'user_1',
        outcome: TestGpayOutcome.cancel,
      );
      expect(canceled.status, DipaPaymentStatus.canceled);
      expect(canceled.receipt, isNull);
    });

    test('server verification honors 200 success and 400 rejection', () async {
      const testConfig = DipaPaymentConfig(
        environment: 'TEST',
        gateway: 'example',
        gatewayMerchantId: 'exampleGatewayMerchantId',
        merchantId: '',
        merchantName: 'AtmaDeepa',
        currencyCode: 'INR',
        countryCode: 'IN',
        verifyUrl: 'https://example.test/verifyDipaGpayPurchase',
      );

      final okClient = MockClient((req) async {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        expect(body['packId'], 'pack_sadhana');
        expect(req.headers['Authorization'], 'Bearer fake_jwt');
        return http.Response(
          jsonEncode({
            'verified': true,
            'transactionId': 'srv_gpay_tx_001',
            'dipasCredited': 175,
          }),
          200,
        );
      });

      final okService = DipaPaymentService(
        config: testConfig,
        bridge: FakeGooglePayBridge(ready: true),
        httpClient: okClient,
      );
      final okResult = await okService.purchaseWithGooglePay(
        pack: sadhanaPack,
        userId: 'user_1',
        idToken: 'fake_jwt',
      );
      expect(okResult.status, DipaPaymentStatus.succeeded);
      expect(okResult.receipt!.verifiedByServer, isTrue);
      expect(okResult.receipt!.transactionId, 'srv_gpay_tx_001');

      final rejectClient = MockClient(
        (_) async =>
            http.Response(jsonEncode({'error': 'Invalid payment token.'}), 400),
      );
      final rejectService = DipaPaymentService(
        config: testConfig,
        bridge: FakeGooglePayBridge(ready: true),
        httpClient: rejectClient,
      );
      final rejectResult = await rejectService.purchaseWithGooglePay(
        pack: sadhanaPack,
        userId: 'user_1',
        idToken: 'fake_jwt',
      );
      expect(rejectResult.status, DipaPaymentStatus.failed);
      expect(rejectResult.errorMessage, 'Invalid payment token.');
    });

    test(
      'PRODUCTION mode fails securely if verification endpoint fails',
      () async {
        const prodConfig = DipaPaymentConfig(
          environment: 'PRODUCTION',
          gateway: 'stripe',
          gatewayMerchantId: 'acct_123',
          merchantId: 'BCR2DN4T123',
          merchantName: 'AtmaDeepa',
          currencyCode: 'INR',
          countryCode: 'IN',
          verifyUrl: 'https://example.test/verifyDipaGpayPurchase',
        );

        final failingClient = MockClient(
          (_) async => http.Response('Internal error', 500),
        );
        final service = DipaPaymentService(
          config: prodConfig,
          bridge: FakeGooglePayBridge(ready: true),
          httpClient: failingClient,
        );

        final result = await service.purchaseWithGooglePay(
          pack: sadhanaPack,
          userId: 'user_1',
        );
        expect(result.status, DipaPaymentStatus.failed);
        expect(result.receipt, isNull);
      },
    );
  });

  group('DiptiCreditService purchase idempotency', () {
    test(
      'purchasePackWithReceipt credits once and blocks replay across save/load',
      () {
        final dipti = DiptiCreditService(initialBalance: 10);
        addTearDown(dipti.dispose);

        final first = dipti.purchasePackWithReceipt(
          pack: sadhanaPack,
          transactionId: 'gpay_pack_sadhana_123',
          paymentSummary: 'Visa •••• 1111',
          isTestMode: true,
        );
        expect(first, isTrue);
        expect(dipti.balance, 185);
        expect(dipti.history.first.id, 'gpay_pack_sadhana_123');
        expect(dipti.history.first.note, 'GPay Test · Visa •••• 1111');

        final duplicate = dipti.purchasePackWithReceipt(
          pack: sadhanaPack,
          transactionId: 'gpay_pack_sadhana_123',
          paymentSummary: 'Visa •••• 1111',
          isTestMode: true,
        );
        expect(duplicate, isFalse);
        expect(dipti.balance, 185);

        final saved = dipti.toJson();
        final restored = DiptiCreditService(initialBalance: 0);
        addTearDown(restored.dispose);
        restored.loadFromJson(saved);
        expect(restored.balance, 185);
        expect(restored.hasProcessedPurchase('gpay_pack_sadhana_123'), isTrue);
        expect(
          restored.purchasePackWithReceipt(
            pack: sadhanaPack,
            transactionId: 'gpay_pack_sadhana_123',
            paymentSummary: 'Visa •••• 1111',
            isTestMode: true,
          ),
          isFalse,
        );
      },
    );
  });
}
