import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:pay/pay.dart';

import 'dipti_credit_service.dart';

/// Environment for Google Pay Dipa purchases.
enum DipaPaymentEnvironment { test, production }

/// Outcome status of a Dipa purchase attempt.
enum DipaPaymentStatus { succeeded, canceled, failed, unavailable }

/// Simulated card outcomes for the built-in Test GPay sheet.
enum TestGpayOutcome { approve, decline, cancel }

/// Verified or test-validated receipt returned on a successful Dipa purchase.
class DipaPaymentReceipt {
  const DipaPaymentReceipt({
    required this.transactionId,
    required this.packId,
    required this.dipasCredited,
    required this.amountFormatted,
    required this.currencyCode,
    required this.paymentMethodLabel,
    required this.environment,
    required this.verifiedByServer,
    this.isSimulated = false,
  });

  final String transactionId;
  final String packId;
  final int dipasCredited;
  final String amountFormatted;
  final String currencyCode;
  final String paymentMethodLabel;
  final DipaPaymentEnvironment environment;
  final bool verifiedByServer;
  final bool isSimulated;

  bool get isTestMode => environment == DipaPaymentEnvironment.test;
}

/// Result returned by [DipaPaymentService] after a Google Pay or Test GPay attempt.
class DipaPaymentResult {
  const DipaPaymentResult._({
    required this.status,
    this.receipt,
    this.errorMessage,
    this.errorCode,
  });

  const DipaPaymentResult.succeeded(DipaPaymentReceipt receipt)
    : this._(status: DipaPaymentStatus.succeeded, receipt: receipt);

  const DipaPaymentResult.canceled({String? message})
    : this._(
        status: DipaPaymentStatus.canceled,
        errorMessage: message ?? 'Payment canceled. No Dipas were charged.',
        errorCode: 'paymentCanceled',
      );

  const DipaPaymentResult.failed({required String message, String? code})
    : this._(
        status: DipaPaymentStatus.failed,
        errorMessage: message,
        errorCode: code,
      );

  const DipaPaymentResult.unavailable({required String message, String? code})
    : this._(
        status: DipaPaymentStatus.unavailable,
        errorMessage: message,
        errorCode: code,
      );

  final DipaPaymentStatus status;
  final DipaPaymentReceipt? receipt;
  final String? errorMessage;
  final String? errorCode;
}

/// Thrown when the user cancels the native Google Pay authorization sheet.
class DipaPaymentCanceledException implements Exception {
  const DipaPaymentCanceledException([
    this.message = 'User canceled payment authorization.',
  ]);

  final String message;

  @override
  String toString() => 'DipaPaymentCanceledException: $message';
}

/// Runtime / build-time configuration for Google Pay Dipa pack purchases.
///
/// Debug builds default to Google Pay's `TEST` environment with Google's sample
/// `example` gateway so the real native Google Pay Test Sheet works immediately.
/// Release builds default to `PRODUCTION` with empty gateway/merchant credentials
/// unless provided via `--dart-define`, preventing test purchases in production.
class DipaPaymentConfig {
  const DipaPaymentConfig({
    required this.environment,
    required this.gateway,
    required this.gatewayMerchantId,
    required this.merchantId,
    required this.merchantName,
    required this.currencyCode,
    required this.countryCode,
    required this.verifyUrl,
  });

  static const String _envOverride = String.fromEnvironment(
    'GPAY_ENVIRONMENT',
    defaultValue: '',
  );
  static const String _gatewayOverride = String.fromEnvironment(
    'GPAY_GATEWAY',
    defaultValue: '',
  );
  static const String _gatewayMerchantIdOverride = String.fromEnvironment(
    'GPAY_GATEWAY_MERCHANT_ID',
    defaultValue: '',
  );
  static const String _merchantIdOverride = String.fromEnvironment(
    'GPAY_MERCHANT_ID',
    defaultValue: '',
  );
  static const String _merchantNameOverride = String.fromEnvironment(
    'GPAY_MERCHANT_NAME',
    defaultValue: 'AtmaDeepa',
  );
  static const String _currencyCodeOverride = String.fromEnvironment(
    'GPAY_CURRENCY_CODE',
    defaultValue: 'INR',
  );
  static const String _countryCodeOverride = String.fromEnvironment(
    'GPAY_COUNTRY_CODE',
    defaultValue: 'IN',
  );
  static const String _verifyUrlOverride = String.fromEnvironment(
    'DIPA_PAYMENT_VERIFY_URL',
    defaultValue: '',
  );

  factory DipaPaymentConfig.fromEnvironment({bool? releaseMode}) {
    final isRelease = releaseMode ?? kReleaseMode;
    final rawEnv = _envOverride.trim().toUpperCase();
    final env = rawEnv == 'TEST'
        ? 'TEST'
        : rawEnv == 'PRODUCTION'
        ? 'PRODUCTION'
        : (isRelease ? 'PRODUCTION' : 'TEST');
    final isTest = env == 'TEST';

    return DipaPaymentConfig(
      environment: env,
      gateway: _gatewayOverride.isNotEmpty
          ? _gatewayOverride
          : (isTest ? 'example' : ''),
      gatewayMerchantId: _gatewayMerchantIdOverride.isNotEmpty
          ? _gatewayMerchantIdOverride
          : (isTest ? 'exampleGatewayMerchantId' : ''),
      merchantId: _merchantIdOverride,
      merchantName: _merchantNameOverride,
      currencyCode: _currencyCodeOverride.toUpperCase(),
      countryCode: _countryCodeOverride.toUpperCase(),
      verifyUrl: _verifyUrlOverride.trim(),
    );
  }

  final String environment;
  final String gateway;
  final String gatewayMerchantId;
  final String merchantId;
  final String merchantName;
  final String currencyCode;
  final String countryCode;
  final String verifyUrl;

  DipaPaymentEnvironment get parsedEnvironment =>
      environment.toUpperCase() == 'TEST'
      ? DipaPaymentEnvironment.test
      : DipaPaymentEnvironment.production;

  bool get isTestEnvironment =>
      parsedEnvironment == DipaPaymentEnvironment.test;

  bool get isProductionConfigured =>
      !isTestEnvironment &&
      gateway.isNotEmpty &&
      gatewayMerchantId.isNotEmpty &&
      merchantId.isNotEmpty &&
      verifyUrl.isNotEmpty;

  String amountStringForPack(DipaPack pack) {
    final raw = currencyCode == 'USD' ? pack.priceUsd : pack.priceInr;
    final parsed = double.tryParse(raw.trim());
    if (parsed == null) return '0.00';
    return parsed.toStringAsFixed(2);
  }

  String formattedAmountForPack(DipaPack pack) {
    final amount = amountStringForPack(pack);
    return currencyCode == 'USD' ? '\$$amount' : '₹$amount';
  }

  List<PaymentItem> paymentItemsForPack(DipaPack pack) => [
    PaymentItem(
      label: '${pack.name} (${pack.totalDipas} Dipas)',
      amount: amountStringForPack(pack),
      status: PaymentItemStatus.final_price,
      type: PaymentItemType.total,
    ),
  ];

  /// Builds a Google Pay PaymentDataRequest configuration JSON string
  /// compatible with `package:pay`'s [PaymentConfiguration.fromJsonString].
  String buildGooglePayConfigJson(DipaPack pack) {
    final merchantInfo = <String, dynamic>{
      'merchantName': merchantName,
      if (merchantId.trim().isNotEmpty) 'merchantId': merchantId.trim(),
    };

    final payload = <String, dynamic>{
      'provider': 'google_pay',
      'data': {
        'environment': isTestEnvironment ? 'TEST' : 'PRODUCTION',
        'apiVersion': 2,
        'apiVersionMinor': 0,
        'allowedPaymentMethods': [
          {
            'type': 'CARD',
            'tokenizationSpecification': {
              'type': 'PAYMENT_GATEWAY',
              'parameters': {
                'gateway': gateway,
                'gatewayMerchantId': gatewayMerchantId,
              },
            },
            'parameters': {
              'allowedCardNetworks': [
                'AMEX',
                'DISCOVER',
                'JCB',
                'MASTERCARD',
                'VISA',
              ],
              'allowedAuthMethods': ['PAN_ONLY', 'CRYPTOGRAM_3DS'],
            },
          },
        ],
        'merchantInfo': merchantInfo,
        'transactionInfo': {
          'countryCode': countryCode,
          'currencyCode': currencyCode,
          'totalPriceStatus': 'FINAL',
          'totalPrice': amountStringForPack(pack),
        },
      },
    };
    return jsonEncode(payload);
  }
}

/// Abstract bridge around the native `pay` plugin for testability.
abstract class GooglePayBridge {
  Future<bool> isReadyToPay(PaymentConfiguration configuration);

  Future<Map<String, dynamic>> requestPayment({
    required PaymentConfiguration configuration,
    required List<PaymentItem> paymentItems,
  });
}

/// Default Android Google Pay bridge backed by `package:pay` and its Android
/// `plugins.flutter.io/pay/payment_result` EventChannel.
class PluginGooglePayBridge implements GooglePayBridge {
  const PluginGooglePayBridge();

  static const EventChannel _paymentResultChannel = EventChannel(
    'plugins.flutter.io/pay/payment_result',
  );

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<bool> isReadyToPay(PaymentConfiguration configuration) async {
    if (!_isAndroid) return false;
    try {
      final client = Pay({PayProvider.google_pay: configuration});
      return await client.userCanPay(PayProvider.google_pay);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Map<String, dynamic>> requestPayment({
    required PaymentConfiguration configuration,
    required List<PaymentItem> paymentItems,
  }) async {
    if (!_isAndroid) {
      throw PlatformException(
        code: 'unsupportedPlatform',
        message: 'Native Google Pay is only supported on Android.',
      );
    }

    final completer = Completer<Map<String, dynamic>>();
    late final StreamSubscription<dynamic> subscription;

    // Android's pay plugin requires the EventChannel listener to be active
    // before showPaymentSelector is invoked.
    subscription = _paymentResultChannel.receiveBroadcastStream().listen(
      (event) {
        if (completer.isCompleted) return;
        if (event is String) {
          try {
            final decoded = jsonDecode(event);
            if (decoded is Map) {
              completer.complete(Map<String, dynamic>.from(decoded));
            } else {
              completer.completeError(
                const FormatException('Unexpected Google Pay payload format.'),
              );
            }
          } catch (e) {
            completer.completeError(e);
          }
        } else if (event is Map) {
          completer.complete(Map<String, dynamic>.from(event));
        } else {
          completer.completeError(
            const FormatException('Empty Google Pay payload.'),
          );
        }
      },
      onError: (Object error) {
        if (completer.isCompleted) return;
        if (error is PlatformException &&
            (error.code == 'paymentCanceled' ||
                (error.message?.toLowerCase().contains('cancel') ?? false))) {
          completer.completeError(
            DipaPaymentCanceledException(
              error.message ?? 'User canceled payment authorization.',
            ),
          );
          return;
        }
        completer.completeError(error);
      },
    );

    try {
      final client = Pay({PayProvider.google_pay: configuration});
      await client.showPaymentSelector(PayProvider.google_pay, paymentItems);
      return await completer.future.timeout(
        const Duration(minutes: 3),
        onTimeout: () => throw TimeoutException(
          'Google Pay authorization timed out. Please try again.',
        ),
      );
    } finally {
      await subscription.cancel();
    }
  }
}

/// End-to-end payment coordinator for purchasing Dipa packs via Google Pay
/// (`TEST` or `PRODUCTION`) and the built-in Test GPay simulator.
class DipaPaymentService {
  DipaPaymentService({
    DipaPaymentConfig? config,
    GooglePayBridge? bridge,
    http.Client? httpClient,
    DateTime Function()? clock,
  }) : config = config ?? DipaPaymentConfig.fromEnvironment(),
       _bridge = bridge ?? const PluginGooglePayBridge(),
       _httpClient = httpClient ?? http.Client(),
       _clock = clock ?? DateTime.now;

  final DipaPaymentConfig config;
  final GooglePayBridge _bridge;
  final http.Client _httpClient;
  final DateTime Function() _clock;
  int _nonce = 0;

  bool get isTestEnvironment => config.isTestEnvironment;

  bool get canUseNativeConfig =>
      config.isTestEnvironment || config.isProductionConfigured;

  PaymentConfiguration buildPaymentConfiguration(DipaPack pack) =>
      PaymentConfiguration.fromJsonString(
        config.buildGooglePayConfigJson(pack),
      );

  /// Checks whether the device supports native Google Pay for [pack].
  Future<bool> isNativeGooglePayAvailable(DipaPack pack) async {
    if (!canUseNativeConfig) return false;
    try {
      final paymentConfig = buildPaymentConfiguration(pack);
      return await _bridge.isReadyToPay(paymentConfig);
    } catch (_) {
      return false;
    }
  }

  /// Launches the native Google Pay sheet (in TEST or PRODUCTION environment),
  /// verifies the returned payment token, and returns a [DipaPaymentResult].
  Future<DipaPaymentResult> purchaseWithGooglePay({
    required DipaPack pack,
    required String userId,
    String? idToken,
  }) async {
    if (!canUseNativeConfig) {
      return const DipaPaymentResult.unavailable(
        code: 'gpay_not_configured',
        message: 'Google Pay production credentials are not configured for this build.',
      );
    }

    try {
      final paymentConfig = buildPaymentConfiguration(pack);
      final ready = await _bridge.isReadyToPay(paymentConfig);
      if (!ready) {
        return const DipaPaymentResult.unavailable(
          code: 'gpay_unavailable',
          message:
              'Google Pay is not available on this device or Google account.',
        );
      }

      final paymentData = await _bridge.requestPayment(
        configuration: paymentConfig,
        paymentItems: config.paymentItemsForPack(pack),
      );

      return await _verifyAndFinalize(
        pack: pack,
        userId: userId,
        idToken: idToken,
        paymentData: paymentData,
        isSimulated: false,
      );
    } on DipaPaymentCanceledException catch (e) {
      return DipaPaymentResult.canceled(message: e.message);
    } on PlatformException catch (e) {
      if (e.code == 'paymentCanceled') {
        return DipaPaymentResult.canceled(message: e.message);
      }
      return DipaPaymentResult.failed(
        code: e.code,
        message: e.message?.trim().isNotEmpty == true
            ? e.message!.trim()
            : 'Google Pay could not complete the payment.',
      );
    } on TimeoutException catch (e) {
      return DipaPaymentResult.failed(
        code: 'timeout',
        message: e.message ?? 'Google Pay timed out. Please try again.',
      );
    } catch (e) {
      return DipaPaymentResult.failed(
        code: 'gpay_error',
        message: 'Google Pay error: $e',
      );
    }
  }

  /// Runs the built-in Test GPay flow (only allowed in `TEST` environment),
  /// producing a realistic Google Pay v2 test token payload on approval and
  /// routing it through the same verification and receipt pipeline.
  Future<DipaPaymentResult> simulateTestGpayPurchase({
    required DipaPack pack,
    required String userId,
    String? idToken,
    TestGpayOutcome outcome = TestGpayOutcome.approve,
  }) async {
    if (!config.isTestEnvironment) {
      return const DipaPaymentResult.unavailable(
        code: 'test_mode_disabled',
        message: 'Test GPay Simulator is only available in TEST mode.',
      );
    }

    switch (outcome) {
      case TestGpayOutcome.cancel:
        return const DipaPaymentResult.canceled(
          message: 'Test GPay payment canceled.',
        );
      case TestGpayOutcome.decline:
        return const DipaPaymentResult.failed(
          code: 'test_card_declined',
          message: 'Test payment declined (Mastercard •••• 0004). Select Visa •••• 1111 to approve.',
        );
      case TestGpayOutcome.approve:
        final paymentData = <String, dynamic>{
          'apiVersion': 2,
          'apiVersionMinor': 0,
          'paymentMethodData': {
            'type': 'CARD',
            'description': 'Visa •••• 1111',
            'info': {
              'cardNetwork': 'VISA',
              'cardDetails': '1111',
              'assuranceDetails': {
                'accountVerified': true,
                'cardHolderAuthenticated': true,
              },
            },
            'tokenizationData': {
              'type': 'PAYMENT_GATEWAY',
              'token': jsonEncode({
                'signature': 'TEST_GPAY_SIMULATOR_SIGNATURE',
                'protocolVersion': 'ECv2',
                'signedMessage':
                    'test_token_${pack.id}_${_clock().millisecondsSinceEpoch}',
              }),
            },
          },
        };
        return _verifyAndFinalize(
          pack: pack,
          userId: userId,
          idToken: idToken,
          paymentData: paymentData,
          isSimulated: true,
        );
    }
  }

  Future<DipaPaymentResult> _verifyAndFinalize({
    required DipaPack pack,
    required String userId,
    required String? idToken,
    required Map<String, dynamic> paymentData,
    required bool isSimulated,
  }) async {
    final token = _extractToken(paymentData);
    if (token.isEmpty) {
      return const DipaPaymentResult.failed(
        code: 'missing_token',
        message: 'Google Pay did not return a payment token.',
      );
    }

    final methodLabel = _extractPaymentMethodLabel(
      paymentData,
      isSimulated: isSimulated,
    );
    final txId = _nextTransactionId(pack);

    if (config.verifyUrl.isNotEmpty) {
      try {
        final uri = Uri.parse(config.verifyUrl);
        final headers = <String, String>{
          'Content-Type': 'application/json',
          if (idToken != null && idToken.trim().isNotEmpty)
            'Authorization': 'Bearer ${idToken.trim()}',
        };
        final response = await _httpClient
            .post(
              uri,
              headers: headers,
              body: jsonEncode({
                'userId': userId,
                'packId': pack.id,
                'idempotencyKey': txId,
                'environment': config.environment,
                'currencyCode': config.currencyCode,
                'amount': config.amountStringForPack(pack),
                'simulated': isSimulated,
                'paymentData': paymentData,
              }),
            )
            .timeout(const Duration(seconds: 20));

        if (response.statusCode >= 200 && response.statusCode < 300) {
          final decoded = jsonDecode(response.body) as Map<String, dynamic>;
          if (decoded['verified'] == true) {
            final serverTxId = (decoded['transactionId'] as String? ?? txId)
                .replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
            return DipaPaymentResult.succeeded(
              DipaPaymentReceipt(
                transactionId: serverTxId.isEmpty ? txId : serverTxId,
                packId: pack.id,
                dipasCredited:
                    (decoded['dipasCredited'] as num?)?.toInt() ??
                    pack.totalDipas,
                amountFormatted: config.formattedAmountForPack(pack),
                currencyCode: config.currencyCode,
                paymentMethodLabel: methodLabel,
                environment: config.parsedEnvironment,
                verifiedByServer: true,
                isSimulated: isSimulated,
              ),
            );
          }
          return DipaPaymentResult.failed(
            code: 'verification_rejected',
            message:
                (decoded['error'] as String?) ??
                'Payment verification was rejected.',
          );
        }

        if (response.statusCode >= 400 && response.statusCode < 500) {
          String message =
              'Payment verification failed (${response.statusCode}).';
          try {
            final errJson = jsonDecode(response.body);
            if (errJson is Map && errJson['error'] is String) {
              message = errJson['error'] as String;
            }
          } catch (_) {}
          return DipaPaymentResult.failed(
            code: 'http_${response.statusCode}',
            message: message,
          );
        }

        if (!config.isTestEnvironment) {
          return DipaPaymentResult.failed(
            code: 'server_error_${response.statusCode}',
            message:
                'Server verification is temporarily unavailable (${response.statusCode}).',
          );
        }
      } catch (e) {
        if (!config.isTestEnvironment) {
          return DipaPaymentResult.failed(
            code: 'verification_unreachable',
            message: 'Could not reach payment verification server: $e',
          );
        }
        debugPrint(
          '[DipaPaymentService] TEST mode offline/local fallback (server verify skipped): $e',
        );
      }
    } else if (!config.isTestEnvironment) {
      return const DipaPaymentResult.failed(
        code: 'missing_verify_url',
        message: 'Production payment verification endpoint is not configured.',
      );
    }

    return DipaPaymentResult.succeeded(
      DipaPaymentReceipt(
        transactionId: txId,
        packId: pack.id,
        dipasCredited: pack.totalDipas,
        amountFormatted: config.formattedAmountForPack(pack),
        currencyCode: config.currencyCode,
        paymentMethodLabel: methodLabel,
        environment: config.parsedEnvironment,
        verifiedByServer: false,
        isSimulated: isSimulated,
      ),
    );
  }

  String _nextTransactionId(DipaPack pack) {
    _nonce = (_nonce + 1) % 100000;
    final cleanPack = pack.id.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final suffix = math.max(0, _nonce).toString().padLeft(5, '0');
    return 'gpay_${cleanPack}_${_clock().microsecondsSinceEpoch}_$suffix';
  }

  static String _extractToken(Map<String, dynamic> paymentData) {
    final methodData = paymentData['paymentMethodData'];
    if (methodData is! Map) return '';
    final tokenization = methodData['tokenizationData'];
    if (tokenization is! Map) return '';
    final token = tokenization['token'];
    return token is String ? token.trim() : '';
  }

  static String _extractPaymentMethodLabel(
    Map<String, dynamic> paymentData, {
    required bool isSimulated,
  }) {
    final methodData = paymentData['paymentMethodData'];
    if (methodData is Map) {
      final desc = methodData['description'];
      if (desc is String && desc.trim().isNotEmpty) {
        return isSimulated ? 'Test GPay (${desc.trim()})' : desc.trim();
      }
      final info = methodData['info'];
      if (info is Map) {
        final network = (info['cardNetwork'] as String? ?? '').trim();
        final digits = (info['cardDetails'] as String? ?? '').trim();
        if (network.isNotEmpty || digits.isNotEmpty) {
          final label = [
            if (network.isNotEmpty) network,
            if (digits.isNotEmpty) '•••• $digits',
          ].join(' ');
          return isSimulated ? 'Test GPay ($label)' : label;
        }
      }
    }
    return isSimulated ? 'Test GPay Simulator' : 'Google Pay';
  }
}
