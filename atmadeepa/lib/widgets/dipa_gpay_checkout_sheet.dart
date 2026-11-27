import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/atma_ai_config.dart';
import '../services/dipa_payment_service.dart';
import '../services/dipti_credit_service.dart';
import '../ui_components.dart';
import 'dipa_widgets.dart';

/// Displays the Google Pay / Test GPay checkout sheet for [pack].
///
/// Returns a [DipaPaymentResult] when the user completes or cancels payment,
/// or `null` if the sheet is dismissed before completing.
Future<DipaPaymentResult?> showDipaGpayCheckoutSheet({
  required BuildContext context,
  required DipaPack pack,
  required String userId,
  required DipaPaymentService paymentService,
  Future<String?> Function()? idTokenProvider,
}) {
  return showGlassBottomSheet<DipaPaymentResult>(
    context: context,
    isScrollControlled: true,
    builder: (sheetCtx) => _DipaGpayCheckoutSheet(
      pack: pack,
      userId: userId,
      paymentService: paymentService,
      idTokenProvider: idTokenProvider,
    ),
  );
}

class _DipaGpayCheckoutSheet extends StatefulWidget {
  const _DipaGpayCheckoutSheet({
    required this.pack,
    required this.userId,
    required this.paymentService,
    this.idTokenProvider,
  });

  final DipaPack pack;
  final String userId;
  final DipaPaymentService paymentService;
  final Future<String?> Function()? idTokenProvider;

  @override
  State<_DipaGpayCheckoutSheet> createState() => _DipaGpayCheckoutSheetState();
}

class _DipaGpayCheckoutSheetState extends State<_DipaGpayCheckoutSheet> {
  bool _checkingAvailability = true;
  bool _nativeAvailable = false;
  bool _busy = false;
  bool _showSimulator = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _checkNativeGpay();
  }

  Future<void> _checkNativeGpay() async {
    final available = await widget.paymentService.isNativeGooglePayAvailable(
      widget.pack,
    );
    if (!mounted) return;
    setState(() {
      _nativeAvailable = available;
      _checkingAvailability = false;
      // If native GPay is unavailable in TEST mode (e.g. emulator / desktop / test),
      // surface the Test GPay Simulator right away.
      _showSimulator = !available && widget.paymentService.isTestEnvironment;
    });
  }

  Future<String?> _resolveIdToken() async {
    if (widget.idTokenProvider != null) {
      return widget.idTokenProvider!();
    }
    try {
      if (Firebase.apps.isEmpty) return null;
      return await FirebaseAuth.instance.currentUser?.getIdToken();
    } catch (_) {
      return null;
    }
  }

  Future<void> _payWithNativeGooglePay() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _errorMessage = null;
    });
    final idToken = await _resolveIdToken();
    final result = await widget.paymentService.purchaseWithGooglePay(
      pack: widget.pack,
      userId: widget.userId,
      idToken: idToken,
    );
    if (!mounted) return;
    _handleResult(result);
  }

  Future<void> _runTestSimulator(TestGpayOutcome outcome) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _errorMessage = null;
    });
    final idToken = await _resolveIdToken();
    final result = await widget.paymentService.simulateTestGpayPurchase(
      pack: widget.pack,
      userId: widget.userId,
      idToken: idToken,
      outcome: outcome,
    );
    if (!mounted) return;
    _handleResult(result);
  }

  void _handleResult(DipaPaymentResult result) {
    switch (result.status) {
      case DipaPaymentStatus.succeeded:
      case DipaPaymentStatus.canceled:
        Navigator.of(context).pop(result);
      case DipaPaymentStatus.failed:
      case DipaPaymentStatus.unavailable:
        setState(() {
          _busy = false;
          _errorMessage =
              result.errorMessage ?? 'Payment could not be completed.';
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final titleColor = isDark
        ? AtmaColors.textPrimaryDark
        : AtmaColors.textPrimaryLight;
    final mutedColor = AtmaColors.muted(context);
    final accent = AtmaColors.accent(context);
    final isTestMode = widget.paymentService.isTestEnvironment;
    final pack = widget.pack;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          6,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                children: [
                  const DipaIcon(size: 24, glow: true),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AtmaText(
                      pack.name,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: titleColor,
                      ),
                    ),
                  ),
                  if (isTestMode)
                    Container(
                      key: const ValueKey('gpay-test-mode-badge'),
                      margin: const EdgeInsets.only(right: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(
                          alpha: isDark ? 0.22 : 0.16,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.amber.withValues(alpha: 0.45),
                        ),
                      ),
                      child: AtmaText(
                        'TEST MODE',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: isDark
                              ? Colors.amber.shade200
                              : Colors.amber.shade900,
                        ),
                      ),
                    ),
                  IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      size: 22,
                      color: titleColor.withValues(alpha: 0.75),
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    tooltip: context.tr('Close'),
                    onPressed: _busy ? null : () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Pack summary card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF211713)
                      : const Color(0xFFFFF8F1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: accent.withValues(alpha: isDark ? 0.30 : 0.22),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const AtmaText('Dipas'),
                        const SizedBox(width: 12),
                        Flexible(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const DipaIcon(size: 16),
                              const SizedBox(width: 5),
                              Flexible(
                                child: AtmaText(
                                  '${pack.totalDipas}',
                                  translate: false,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                    color: titleColor,
                                  ),
                                ),
                              ),
                              if (pack.bonusDipas > 0) ...[
                                const SizedBox(width: 6),
                                Flexible(
                                  child: AtmaText(
                                    '(${pack.dipaAmount} + ${pack.bonusDipas})',
                                    translate: false,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: mutedColor,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const AtmaText('Amount'),
                        const SizedBox(width: 12),
                        Flexible(
                          child: AtmaText(
                            '${widget.paymentService.config.formattedAmountForPack(pack)} (${pack.formattedPrice})',
                            translate: false,
                            textAlign: TextAlign.end,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                              color: titleColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              if (isTestMode) ...[
                const SizedBox(height: 10),
                AtmaText(
                  'Google Pay TEST environment is active. No real money is charged.',
                  style: TextStyle(
                    fontSize: 12,
                    color: mutedColor,
                    height: 1.35,
                  ),
                ),
              ],

              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  key: const ValueKey('gpay-error-banner'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: isDark ? 0.18 : 0.10),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.red.withValues(alpha: 0.40),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: Colors.redAccent,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AtmaText(
                          _errorMessage!,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? Colors.red.shade200
                                : Colors.red.shade900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),

              if (_checkingAvailability)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                if (_nativeAvailable) ...[
                  _GooglePayActionButton(
                    key: const ValueKey('gpay-native-pay-button'),
                    busy: _busy,
                    isTestMode: isTestMode,
                    priceLabel: widget.paymentService.config
                        .formattedAmountForPack(pack),
                    onPressed: _payWithNativeGooglePay,
                  ),
                  if (isTestMode && AtmaAiConfig.enableDeveloperSettings) ...[
                    const SizedBox(height: 8),
                    TextButton.icon(
                      key: const ValueKey('gpay-toggle-simulator-button'),
                      onPressed: _busy
                          ? null
                          : () => setState(
                              () => _showSimulator = !_showSimulator,
                            ),
                      icon: const Icon(Icons.science_outlined, size: 17),
                      label: AtmaText(
                        _showSimulator
                            ? 'Hide Test GPay Simulator'
                            : 'Open Test GPay Simulator',
                      ),
                    ),
                  ],
                ] else if (!isTestMode ||
                    !AtmaAiConfig.enableDeveloperSettings) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.black.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: AtmaText(
                      'Google Pay is not available on this device or build configuration.',
                      style: TextStyle(fontSize: 13, color: mutedColor),
                    ),
                  ),
                ] else ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AtmaText(
                      'Native Google Pay sheet is unavailable on this device. Use the Test GPay Simulator below to test checkout:',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: mutedColor,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],

                if (isTestMode &&
                    AtmaAiConfig.enableDeveloperSettings &&
                    _showSimulator) ...[
                  const SizedBox(height: 6),
                  _TestGpaySimulatorCard(
                    isDark: isDark,
                    titleColor: titleColor,
                    mutedColor: mutedColor,
                    busy: _busy,
                    amountLabel: widget.paymentService.config
                        .formattedAmountForPack(pack),
                    onSelectOutcome: _runTestSimulator,
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _GooglePayActionButton extends StatelessWidget {
  const _GooglePayActionButton({
    super.key,
    required this.busy,
    required this.isTestMode,
    required this.priceLabel,
    required this.onPressed,
  });

  final bool busy;
  final bool isTestMode;
  final String priceLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1F1F1F) : Colors.black;
    const fg = Colors.white;

    return SizedBox(
      height: 50,
      child: ElevatedButton(
        onPressed: busy ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25),
            side: BorderSide(
              color: Colors.white.withValues(alpha: isDark ? 0.22 : 0.12),
            ),
          ),
        ),
        child: busy
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'G Pay',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: AtmaText(
                      isTestMode
                          ? 'Pay $priceLabel (GPay Test)'
                          : 'Pay $priceLabel with Google Pay',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _TestGpaySimulatorCard extends StatelessWidget {
  const _TestGpaySimulatorCard({
    required this.isDark,
    required this.titleColor,
    required this.mutedColor,
    required this.busy,
    required this.amountLabel,
    required this.onSelectOutcome,
  });

  final bool isDark;
  final Color titleColor;
  final Color mutedColor;
  final bool busy;
  final String amountLabel;
  final ValueChanged<TestGpayOutcome> onSelectOutcome;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('gpay-simulator-card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A191B) : const Color(0xFFF6F6F8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.black.withValues(alpha: 0.10),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.credit_card_rounded, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: AtmaText(
                  'Test GPay Simulator · $amountLabel',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AtmaFilledButton(
            key: const ValueKey('gpay-sim-approve'),
            onPressed: busy
                ? null
                : () => onSelectOutcome(TestGpayOutcome.approve),
            child: busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const AtmaText('Approve · Visa •••• 1111'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            key: const ValueKey('gpay-sim-decline'),
            onPressed: busy
                ? null
                : () => onSelectOutcome(TestGpayOutcome.decline),
            child: const AtmaText('Simulate Card Decline · •••• 0004'),
          ),
          const SizedBox(height: 4),
          TextButton(
            key: const ValueKey('gpay-sim-cancel'),
            onPressed: busy
                ? null
                : () => onSelectOutcome(TestGpayOutcome.cancel),
            child: AtmaText(
              'Cancel Authorization',
              style: TextStyle(color: mutedColor),
            ),
          ),
        ],
      ),
    );
  }
}
