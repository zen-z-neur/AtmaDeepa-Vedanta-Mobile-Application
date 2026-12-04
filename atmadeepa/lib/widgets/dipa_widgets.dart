import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/dipti_credit_service.dart';
import '../ui_components.dart';
import 'access_notice.dart';

/// A minimal, serene Deepa (दीप) oil lamp icon.
///
/// Symbolizes the self-luminous light of pure Consciousness (आत्मदीपः).
/// Renders the minimal [lampAssetPath] asset across all display densities,
/// with [_DipaPainter] kept as an error fallback.
class DipaIcon extends StatelessWidget {
  const DipaIcon({
    super.key,
    this.size = 20,
    this.glow = true,
    this.adaptiveToTheme = false,
    this.animate = true,
    this.forceGifInTest = false,
  });

  static const String gifAssetPath = 'assets/branding/dipa_flame.gif';
  static const String lampAssetPath = 'assets/branding/dipa_lamp.png';

  final double size;
  final bool glow;
  final bool adaptiveToTheme;
  final bool animate;
  final bool forceGifInTest;

  @override
  Widget build(BuildContext context) {
    final paintedFallback = CustomPaint(
      size: Size(size, size),
      painter: _DipaPainter(
        glow: glow,
        brightness: adaptiveToTheme ? Theme.of(context).brightness : null,
      ),
    );
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        lampAssetPath,
        width: size,
        height: size,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => paintedFallback,
      ),
    );
  }
}

class _DipaPainter extends CustomPainter {
  const _DipaPainter({required this.glow, this.brightness});
  final bool glow;
  final Brightness? brightness;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final isDark = brightness == Brightness.dark;

    // 1. Luminous spiritual halo aura
    if (glow) {
      final glowPaint = Paint()
        ..shader =
            RadialGradient(
              colors: [
                const Color(0xFFFFD54F).withValues(alpha: isDark ? 0.38 : 0.30),
                const Color(0xFFFF9800).withValues(alpha: isDark ? 0.18 : 0.12),
                Colors.transparent,
              ],
              stops: const [0.0, 0.55, 1.0],
            ).createShader(
              Rect.fromCircle(
                center: Offset(w * 0.5, h * 0.44),
                radius: w * 0.46,
              ),
            );
      canvas.drawCircle(Offset(w * 0.5, h * 0.44), w * 0.46, glowPaint);
    }

    // 2. Brass / Terracotta diya base with refined curves and flared rim
    // Base saucer path
    final lampPath = Path();
    lampPath.moveTo(w * 0.14, h * 0.60);
    // Left rim lip
    lampPath.quadraticBezierTo(w * 0.08, h * 0.58, w * 0.12, h * 0.68);
    // Bottom bowl curve
    lampPath.cubicTo(
      w * 0.22,
      h * 0.93,
      w * 0.78,
      h * 0.93,
      w * 0.88,
      h * 0.68,
    );
    // Right rim lip
    lampPath.quadraticBezierTo(w * 0.92, h * 0.58, w * 0.86, h * 0.60);
    // Top rim arc curving gently down
    lampPath.quadraticBezierTo(w * 0.50, h * 0.71, w * 0.14, h * 0.60);
    lampPath.close();

    final lampGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: isDark
          ? const [
              Color(0xFFFFB74D), // Polished brass highlight
              Color(0xFFE65100), // Rich copper body
              Color(0xFF8D2B00), // Deep warm shadow
            ]
          : const [Color(0xFFFFCC80), Color(0xFFF57C00), Color(0xFFA53700)],
    );

    final lampPaint = Paint()
      ..shader = lampGradient.createShader(
        Rect.fromLTWH(w * 0.10, h * 0.58, w * 0.80, h * 0.38),
      );
    canvas.drawPath(lampPath, lampPaint);

    // Diya oil pool inside rim
    final oilPath = Path();
    oilPath.moveTo(w * 0.16, h * 0.61);
    oilPath.quadraticBezierTo(w * 0.50, h * 0.68, w * 0.84, h * 0.61);
    oilPath.quadraticBezierTo(w * 0.50, h * 0.73, w * 0.16, h * 0.61);
    oilPath.close();

    final oilPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFE082), Color(0xFFFFB300), Color(0xFFFF8F00)],
      ).createShader(Rect.fromLTWH(w * 0.16, h * 0.60, w * 0.68, h * 0.14));
    canvas.drawPath(oilPath, oilPaint);

    // Golden rim highlight stroke
    final rimStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.1, w * 0.052)
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFF9C4), Color(0xFFFFD54F), Color(0xFFFF8F00)],
      ).createShader(Rect.fromLTWH(w * 0.12, h * 0.58, w * 0.76, h * 0.15));

    final rimPath = Path();
    rimPath.moveTo(w * 0.14, h * 0.61);
    rimPath.quadraticBezierTo(w * 0.50, h * 0.71, w * 0.86, h * 0.61);
    canvas.drawPath(rimPath, rimStroke);

    // 3. Sacred Tejas Flame (Self-luminous flame rising from the wick)
    final flamePath = Path();
    flamePath.moveTo(w * 0.50, h * 0.63);
    // Left flame curve with organic teardrop taper
    flamePath.cubicTo(
      w * 0.26,
      h * 0.53,
      w * 0.30,
      h * 0.27,
      w * 0.50,
      h * 0.07,
    );
    // Right flame curve
    flamePath.cubicTo(
      w * 0.70,
      h * 0.27,
      w * 0.74,
      h * 0.53,
      w * 0.50,
      h * 0.63,
    );
    flamePath.close();

    final outerFlamePaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, 0.40),
        radius: 0.88,
        colors: [
          Color(0xFFFFFFFF), // Pure white spiritual core (Brahmavidya)
          Color(0xFFFFF176), // Radiant gold
          Color(0xFFFF9800), // Saffron prana
          Color(0xFFE64A19), // Fiery warmth
        ],
        stops: [0.0, 0.32, 0.68, 1.0],
      ).createShader(Rect.fromLTWH(w * 0.25, h * 0.07, w * 0.50, h * 0.58));

    canvas.drawPath(flamePath, outerFlamePaint);

    // Inner Jyoti core (sacred white-gold teardrop)
    final innerFlamePath = Path();
    innerFlamePath.moveTo(w * 0.50, h * 0.58);
    innerFlamePath.cubicTo(
      w * 0.38,
      h * 0.50,
      w * 0.40,
      h * 0.34,
      w * 0.50,
      h * 0.22,
    );
    innerFlamePath.cubicTo(
      w * 0.60,
      h * 0.34,
      w * 0.62,
      h * 0.50,
      w * 0.50,
      h * 0.58,
    );
    innerFlamePath.close();

    final innerFlamePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [Color(0xFFFFFDE7), Color(0xFFFFFFFF)],
      ).createShader(Rect.fromLTWH(w * 0.38, h * 0.22, w * 0.24, h * 0.36));

    canvas.drawPath(innerFlamePath, innerFlamePaint);
  }

  @override
  bool shouldRepaint(covariant _DipaPainter oldDelegate) =>
      oldDelegate.glow != glow || oldDelegate.brightness != brightness;
}

/// Elegant balance pill indicator showing the user's Dipa offering balance.
///
/// Modeled after the screenshot design with a golden rounded pill,
/// glowing deepa lamp icon, and bold balance digits.
/// Tapping it opens the Dipa Hub screen.
class DipaBalancePill extends StatelessWidget {
  const DipaBalancePill({
    super.key,
    required this.app,
    this.onTap,
    this.compact = false,
    this.showCount = false,
  });

  final AppController app;
  final VoidCallback? onTap;
  final bool compact;
  final bool showCount;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([app, app.dipti]),
      builder: (context, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final balance = app.diptiBalance;
        final iconSize = showCount ? (compact ? 22.0 : 24.0) : 26.0;
        final fontSize = compact ? 15.0 : 17.0;

        final iconWidget = DipaIcon(
          size: iconSize,
          glow: false,
          adaptiveToTheme: true,
        );

        return Material(
          color: Colors.transparent,
          child: InkWell(
            key: const ValueKey('dipa-balance-pill'),
            borderRadius: BorderRadius.circular(20),
            onTap:
                onTap ??
                () => showDipaOfferingsSheet(context: context, app: app),
            child: showCount
                ? Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 4 : 6,
                      vertical: compact ? 2 : 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        iconWidget,
                        const SizedBox(width: 5),
                        Text(
                          context.localizeNumbers('$balance'),
                          style: TextStyle(
                            fontSize: fontSize,
                            fontWeight: FontWeight.w800,
                            height: 1.0,
                            letterSpacing: 0.2,
                            color: isDark
                                ? const Color(0xFFF3ECE6)
                                : const Color(0xFF1A1A1A),
                          ),
                        ),
                      ],
                    ),
                  )
                : SizedBox(
                    width: 38,
                    height: 38,
                    child: Center(child: iconWidget),
                  ),
          ),
        );
      },
    );
  }
}

/// Minimal badge displaying the Dipa offering cost (e.g. "6 🪔" or "🪔 2 Dipas").
class DipaCostBadge extends StatelessWidget {
  const DipaCostBadge({
    super.key,
    required this.cost,
    this.label,
    this.size = 14,
    this.iconFirst = false,
    this.minimal = false,
    this.showIcon = true,
  });

  final int cost;
  final String? label;
  final double size;
  final bool iconFirst;
  final bool minimal;
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor = Theme.of(context).colorScheme.onSurface;

    final textWidget = AtmaText(
      label ?? '$cost',
      style: TextStyle(
        fontSize: size * 0.95,
        fontWeight: FontWeight.w700,
        color: primaryTextColor,
      ),
    );

    final iconWidget = DipaIcon(size: size);

    if (minimal) {
      if (!showIcon) return textWidget;
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: iconFirst
            ? [iconWidget, const SizedBox(width: 5), textWidget]
            : [textWidget, const SizedBox(width: 5), iconWidget],
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF381F12) : const Color(0xFFFFF0E0),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFFE88A3C)
              .withValues(alpha: isDark ? 0.55 : 0.45),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFE88A3C)
                .withValues(alpha: isDark ? 0.18 : 0.08),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: showIcon
          ? Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: iconFirst
                  ? [iconWidget, const SizedBox(width: 4), textWidget]
                  : [textWidget, const SizedBox(width: 4), iconWidget],
            )
          : textWidget,
    );
  }
}

/// Elegant, professional offering status badge presented at the bottom
/// of any completed AI operation (Acharya dissection, commentary, meditation, satsang).
class DipaOfferingStatusBadge extends StatelessWidget {
  const DipaOfferingStatusBadge({
    super.key,
    required this.app,
    this.dipaOffered = 2,
    this.dipaRemaining,
    this.isOffline = false,
    this.isCustomApiKey = false,
    this.showIcon = true,
  });

  final AppController app;
  final int dipaOffered;
  final int? dipaRemaining;
  final bool isOffline;
  final bool isCustomApiKey;
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final remaining = dipaRemaining ?? app.diptiBalance;
    final effectiveLang = app.uiLanguage != AppLanguage.english
        ? app.uiLanguage
        : (context.appLanguage != AppLanguage.english
              ? context.appLanguage
              : app.readingLanguage);

    final String text;
    if (isOffline) {
      text = switch (effectiveLang) {
        AppLanguage.nepali => 'अफलाइन ज्ञान · ० दीप खर्च',
        AppLanguage.hindi => 'ऑफ़लाइन ज्ञान · ० दीप व्यय',
        AppLanguage.english => 'Offline wisdom · 0 Dīpas deducted',
      };
    } else if (isCustomApiKey) {
      text = switch (effectiveLang) {
        AppLanguage.nepali => 'व्यक्तिगत कुञ्जी · ० दीप खर्च',
        AppLanguage.hindi => 'स्वयं कुंजी · ० दीप व्यय',
        AppLanguage.english => 'Self-provided API key · 0 Dīpas deducted',
      };
    } else {
      final offeredStr = effectiveLang != AppLanguage.english
          ? NepaliDateService.toDevanagariDigits('$dipaOffered')
          : '$dipaOffered';
      final remainingStr = effectiveLang != AppLanguage.english
          ? NepaliDateService.toDevanagariDigits('$remaining')
          : '$remaining';
      text = switch (effectiveLang) {
        AppLanguage.nepali =>
          '$offeredStr दीप अर्पण समर्पित · $remainingStr बाँकी',
        AppLanguage.hindi =>
          '$offeredStr दीप अर्पण समर्पित · $remainingStr शेष',
        AppLanguage.english =>
          '$offeredStr Dīpa ${dipaOffered == 1 ? "offering" : "offerings"} dedicated · $remainingStr remaining',
      };
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF261912) : const Color(0xFFF9F2E9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFE88A3C)
              .withValues(alpha: isDark ? 0.35 : 0.25),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (showIcon) ...[const DipaIcon(size: 14), const SizedBox(width: 7)],
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? const Color(0xFFDFCEBE)
                    : const Color(0xFF6E5646),
                letterSpacing: 0.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Minimal, elegant capsule-type pill switch for offering confirmations.
class CapsuleSwitch extends StatelessWidget {
  const CapsuleSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Semantics(
      toggled: value,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          width: 48,
          height: 26,
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            gradient: value
                ? const LinearGradient(
                    colors: [Color(0xFFE88A3C), Color(0xFFD93E1A)],
                  )
                : null,
            color: value
                ? null
                : (isDark ? const Color(0xFF2E2018) : const Color(0xFFEDE0D4)),
            border: Border.all(
              color: value
                  ? const Color(0xFFE88A3C).withValues(alpha: 0.8)
                  : (isDark
                        ? const Color(0xFF452E20)
                        : const Color(0xFFD8C7B8)),
              width: 1.0,
            ),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: value
                    ? Colors.white
                    : (isDark
                          ? const Color(0xFF8A776A)
                          : const Color(0xFFA59486)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.22),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: value
                  ? Center(
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFFD93E1A),
                        ),
                      ),
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// Minimal bottom sheet to confirm a Dipa offering before proceeding.
class _ConfirmDipaOfferingDialog extends StatefulWidget {
  const _ConfirmDipaOfferingDialog({
    required this.app,
    required this.action,
    this.title,
    this.note,
    this.confirmLabel,
  });

  final AppController app;
  final DiptiAction action;
  final String? title;
  final String? note;
  final String? confirmLabel;

  @override
  State<_ConfirmDipaOfferingDialog> createState() =>
      _ConfirmDipaOfferingDialogState();
}

class _ConfirmDipaOfferingDialogState
    extends State<_ConfirmDipaOfferingDialog> {
  late bool _autoOffer;

  @override
  void initState() {
    super.initState();
    _autoOffer = widget.app.autoOfferDipa;
  }

  String _actionSubtitle(DiptiAction action) {
    return switch (action) {
      DiptiAction.shlokaRecitation => 'Vedic Sanskrit Chanting',
      DiptiAction.acharyaChat => 'Contemplative Dialogue with Acharya',
      DiptiAction.innerGuidance => 'Personal Inner-State Counseling',
      DiptiAction.verseCommentary ||
      DiptiAction.verseCommentaryShort ||
      DiptiAction.verseCommentaryLong => 'Traditional Vedantic Purport',
      DiptiAction.conceptDissection => 'Advaitic Concept & Doubt Analysis',
      DiptiAction.nididhyasana => 'Inner Contemplation & Nididhyāsana',
      DiptiAction.quizFollowUp => 'Daily Quiz Verse Clarification',
      _ => 'Contemplative AI Inquiry',
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headingColor = isDark
        ? const Color(0xFFFAF5EE)
        : const Color(0xFF1E1714);

    final balance = widget.app.diptiBalance;
    final cost = widget.action.cost;
    final remainingAfter = balance - cost;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Header: Action icon, Title, Brief subtitle & Close button
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: isDark
                          ? const [
                              Color(0x66FF9800),
                              Color(0x22E65100),
                              Colors.transparent,
                            ]
                          : const [
                              Color(0x44FFB74D),
                              Color(0x15FF7A00),
                              Colors.transparent,
                            ],
                    ),
                  ),
                  child: const Center(child: DipaIcon(size: 24, glow: true)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AtmaText(
                        widget.title ?? widget.action.label,
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                          color: headingColor,
                        ),
                      ),
                      const SizedBox(height: 1.5),
                      AtmaText(
                        _actionSubtitle(widget.action),
                        style: TextStyle(
                          fontSize: 12,
                          color: AtmaColors.muted(context),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(false),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Dipa Offering Card (Minimal, vibrant, intuitive)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF261A14)
                    : const Color(0xFFF7F0E6),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF452D20)
                      : const Color(0xFFE5D7C7),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  const DipaIcon(size: 22, glow: true),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              '$cost Dipas',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: headingColor,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'offering',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AtmaColors.muted(context),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Balance: $balance · After: $remainingAfter Dipas',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? const Color(0xFFB5A89E)
                                : const Color(0xFF6E6359),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            if (widget.note != null && widget.note!.trim().isNotEmpty) ...[
              Text(
                widget.note!,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.4,
                  color: AtmaColors.muted(context),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Capsule-Type Switch: "Always offer automatically"
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF221610).withValues(alpha: 0.6)
                    : const Color(0xFFF3ECE2).withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF382318)
                      : const Color(0xFFE6D8CA),
                  width: 0.8,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.bolt_rounded,
                    size: 19,
                    color: AtmaColors.accent(context),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AtmaText(
                          'Always offer automatically',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: headingColor,
                          ),
                        ),
                        const SizedBox(height: 1),
                        AtmaText(
                          'Do not prompt next time',
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark
                                ? const Color(0xFFA5978B)
                                : const Color(0xFF756A5F),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  CapsuleSwitch(
                    value: _autoOffer,
                    onChanged: (val) {
                      setState(() => _autoOffer = val);
                      widget.app.setAutoOfferDipa(val);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      side: BorderSide(
                        color: isDark
                            ? const Color(0xFF4A3528)
                            : const Color(0xFFDCCFBF),
                        width: 1.0,
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(false),
                    child: AtmaText(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? const Color(0xFFDFCEBE)
                            : const Color(0xFF5A4D42),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: AtmaFilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const DipaIcon(size: 15),
                        const SizedBox(width: 6),
                        Flexible(
                          child: AtmaText(
                            widget.confirmLabel ??
                                'Offer $cost ${cost == 1 ? "Dipa" : "Dipas"}',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Checks whether a Dipa offering should proceed.
///
/// If [app.autoOfferDipa] is true, returns true immediately.
/// If balance is insufficient, presents [showInsufficientDipaDialog] with options to
/// get free rewards or buy offerings, and returns false.
/// If [app.autoOfferDipa] is false, displays a serene confirmation sheet sliding from below
/// with a capsule-style switch allowing the seeker to enable auto-offer.
Future<bool> confirmDipaOffering({
  required BuildContext context,
  required AppController app,
  required DiptiAction action,
  VoidCallback? onContinueWithDeviceTts,
  String? customTitle,
  String? customNote,
  String? confirmLabel,
  bool alwaysConfirm = false,
}) async {
  if (app.aiAccessMode != AiAccessMode.diptiCredits) {
    return true;
  }

  if (!app.dipti.hasEnough(action)) {
    await showInsufficientDipaDialog(
      context: context,
      app: app,
      action: action,
      onContinueWithDeviceTts: onContinueWithDeviceTts,
    );
    return false;
  }

  if (app.autoOfferDipa && !alwaysConfirm) {
    return true;
  }

  final confirmed = await showGlassBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _ConfirmDipaOfferingDialog(
      app: app,
      action: action,
      title: customTitle,
      note: customNote,
      confirmLabel: confirmLabel,
    ),
  );

  return confirmed == true;
}

/// Minimal, elegant bottom sheet displayed from below when Dipa (दीप) credit is insufficient
/// for invoking AI actions (AI Sanskrit Chanting, Acharya dialogue, Commentary, Nididhyāsana).
///
/// Features a serene glowing beacon, concise balance-vs-required card,
/// and two primary CTAs for getting free Dipas (rewards) or purchasing Dipas (store).
Future<void> showInsufficientDipaDialog({
  required BuildContext context,
  required AppController app,
  required DiptiAction action,
  VoidCallback? onContinueWithDeviceTts,
  String? title,
  String? message,
}) {
  return showGlassBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => InsufficientDipaDialog(
      app: app,
      action: action,
      onContinueWithDeviceTts: onContinueWithDeviceTts,
      title: title,
      message: message,
    ),
  );
}

class InsufficientDipaDialog extends StatelessWidget {
  const InsufficientDipaDialog({
    super.key,
    required this.app,
    required this.action,
    this.onContinueWithDeviceTts,
    this.title,
    this.message,
  });

  final AppController app;
  final DiptiAction action;
  final VoidCallback? onContinueWithDeviceTts;
  final String? title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headingColor = isDark
        ? const Color(0xFFFAF5EE)
        : const Color(0xFF1E1714);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Header Row with Icon, Title, and Close Button
            Row(
              children: [
                const DipaIcon(size: 26, glow: true),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AtmaText(
                        title ?? 'Dipa Offering Needed',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                          color: headingColor,
                        ),
                      ),
                      const SizedBox(height: 1.5),
                      AtmaText(
                        message ?? 'Insufficient Dipas for this inquiry',
                        style: TextStyle(
                          fontSize: 12,
                          color: AtmaColors.muted(context),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Minimal Requirement Card: Required vs. Available
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF261A14)
                    : const Color(0xFFF7F0E6),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF452D20)
                      : const Color(0xFFE5D7C7),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  const DipaIcon(size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Required: ${action.cost} Dipas  ·  Balance: ${app.diptiBalance}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: headingColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Actions: Get for Free (Rewards & Awards) vs. Buy Dipas (Store)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      side: BorderSide(
                        color: isDark
                            ? const Color(0xFF5A3D2C)
                            : const Color(0xFFDCCFBF),
                        width: 1.1,
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(context).pop();
                      app.openDipaHub(initialTab: 0);
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.card_giftcard_rounded,
                          size: 16,
                          color: AtmaColors.accent(context),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: AtmaText(
                            'Get for Free',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? const Color(0xFFFAF5EE)
                                  : const Color(0xFF332924),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: AtmaColors.actionFill(context),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFD93E1A)
                              .withValues(alpha: isDark ? 0.35 : 0.22),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () {
                          Navigator.of(context).pop();
                          app.openDipaHub(initialTab: 1);
                        },
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 8,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              DipaIcon(size: 15),
                              SizedBox(width: 6),
                              Flexible(
                                child: AtmaText(
                                  'Buy Dipas',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AtmaColors.onAction,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Optional Audio Action: "Continue with Device TTS"
            if (onContinueWithDeviceTts != null) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      vertical: 11,
                      horizontal: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    side: BorderSide(
                      color: isDark
                          ? const Color(0xFF4A3528)
                          : const Color(0xFFDCCFBF),
                      width: 1.1,
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(context).pop();
                    onContinueWithDeviceTts!();
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.phone_android_rounded,
                        size: 17,
                        color: isDark
                            ? const Color(0xFFE8DDD2)
                            : const Color(0xFF4A3E34),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Continue with Device TTS',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? const Color(0xFFE8DDD2)
                                : const Color(0xFF4A3E34),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Minimal, serene bottom sheet displaying the seeker's Dipa balance
/// and offering rates across contemplative AI capabilities.
Future<void> showDipaOfferingsSheet({
  required BuildContext context,
  required AppController app,
}) {
  return showGlassBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => _DipaOfferingsSheet(app: app),
  );
}

class _DipaOfferingsSheet extends StatelessWidget {
  const _DipaOfferingsSheet({required this.app});

  final AppController app;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryTextColor = theme.colorScheme.onSurface;
    final mutedTextColor = AtmaColors.muted(context);

    return ListenableBuilder(
      listenable: Listenable.merge([app, app.dipti]),
      builder: (sheetContext, _) {
        final balance = app.diptiBalance;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Minimal Header: Icon + Heading + Close
                  Row(
                    children: [
                      const DipaIcon(size: 24, glow: true),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AtmaText(
                          'Dipa Offering',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: primaryTextColor,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.close_rounded,
                          size: 22,
                          color: primaryTextColor.withValues(alpha: 0.75),
                        ),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 36,
                        ),
                        tooltip: 'Close',
                        onPressed: () => Navigator.pop(sheetContext),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Open, borderless Dipa Balance
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        context.localizeNumbers(balance),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: primaryTextColor,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(width: 6),
                      AtmaText(
                        'Dipas',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: mutedTextColor,
                        ),
                      ),
                    ],
                  ),
                  Divider(
                    height: 24,
                    thickness: 0.7,
                    color: AtmaColors.line(context).withValues(alpha: 0.20),
                  ),

                  // Complete AI Offering Cost Rows (Icon + Heading + Dynamic Cost)
                  _DipaCostTile(
                    icon: Icons.graphic_eq_rounded,
                    title: 'Divine AI Chanting',
                    cost: DiptiAction.shlokaRecitation.cost,
                  ),
                  _DipaCostTile(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: 'Acharya Dialogue',
                    cost: DiptiAction.acharyaChat.cost,
                  ),
                  _DipaCostTile(
                    icon: Icons.favorite_border_rounded,
                    title: 'Inner-State Guidance',
                    cost: DiptiAction.innerGuidance.cost,
                  ),
                  _DipaCostTile(
                    icon: Icons.menu_book_outlined,
                    title: 'Vedantic Commentary',
                    cost: DiptiAction.verseCommentary.cost,
                    badgeLabel:
                        '${context.localizeNumbers('${DiptiAction.verseCommentaryShort.cost}')}–${context.localizeNumbers('${DiptiAction.verseCommentaryLong.cost}')}',
                  ),
                  _DipaCostTile(
                    icon: Icons.psychology_outlined,
                    title: 'Concept Dissection',
                    cost: DiptiAction.conceptDissection.cost,
                  ),
                  _DipaCostTile(
                    icon: Icons.self_improvement_rounded,
                    title: 'Guided Nididhyasana',
                    cost: DiptiAction.nididhyasana.cost,
                  ),
                  _DipaCostTile(
                    icon: Icons.quiz_outlined,
                    title: 'Quiz AI Explanation',
                    cost: DiptiAction.quizFollowUp.cost,
                  ),

                  const SizedBox(height: 14),
                  if (app.isLimitedAccessMode) ...[
                    AccessRestrictionBanner(app: app, compact: true),
                    const SizedBox(height: 14),
                  ],

                  // Bottom Actions: AI Settings & Dipa Offerings (Rewards)
                  Row(
                    children: [
                      Expanded(
                        child: AtmaFilledButton.tonalIcon(
                          style: ButtonStyle(
                            foregroundColor: WidgetStatePropertyAll(
                              primaryTextColor,
                            ),
                          ),
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            app.openSettings(section: 'ai');
                          },
                          icon: const Icon(Icons.settings_outlined, size: 18),
                          label: const AtmaText(
                            'AI Settings',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AtmaFilledButton.icon(
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            if (app.isLimitedAccessMode) {
                              showFeatureUnavailableSheet(
                                context: context,
                                app: app,
                                feature: RestrictedFeature.dipa,
                              );
                              return;
                            }
                            app.openDipaHub();
                          },
                          icon: const Icon(
                            Icons.card_giftcard_rounded,
                            size: 18,
                          ),
                          label: const AtmaText(
                            'Dipa Offerings',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DipaCostTile extends StatelessWidget {
  const _DipaCostTile({
    required this.icon,
    required this.title,
    required this.cost,
    this.badgeLabel,
  });

  final IconData icon;
  final String title;
  final int cost;
  final String? badgeLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryTextColor = theme.colorScheme.onSurface;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 21, color: primaryTextColor.withValues(alpha: 0.75)),
          const SizedBox(width: 14),
          Expanded(
            child: AtmaText(
              title,
              style:
                  theme.textTheme.titleSmall?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.1,
                    color: primaryTextColor,
                  ) ??
                  TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.1,
                    color: primaryTextColor,
                  ),
            ),
          ),
          const SizedBox(width: 12),
          DipaCostBadge(
            cost: cost,
            label: badgeLabel ?? context.localizeNumbers('$cost'),
            minimal: true,
            size: 15,
          ),
        ],
      ),
    );
  }
}
