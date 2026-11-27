import 'dart:async';

import 'package:flutter/material.dart';

import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/acharya_service.dart';
import '../ui_components.dart';
import 'atma_loading_indicator.dart';

/// Shows the small recovery prompt used when an AI request cannot reach the
/// provider or takes too long.
Future<bool> showAiRequestFailureDialog(
  BuildContext context, {
  required AcharyaFailureKind kind,
}) async {
  final retry = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      final offline = kind == AcharyaFailureKind.offline;
      return AlertDialog(
        title: Text(offline ? 'No internet connection' : 'Request timed out'),
        content: Text(
          offline
              ? 'Connect to the internet to continue with Acharya AI.'
              : 'The AI request took too long. You can try again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          AtmaFilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Try again'),
          ),
        ],
      );
    },
  );
  return retry == true;
}

/// The contemplative context for Acharya-AI's response processing card.
enum AcharyaContemplationMode {
  satsang,
  innerGuidance,
  verseCommentary,
  nididhyasana,
  conceptDissection,
}

/// A sleek, single-line, luminous contemplation status shown while Acharya-AI
/// reflects and prepares a response across all screens.
class AcharyaContemplationCard extends StatefulWidget {
  const AcharyaContemplationCard({
    super.key,
    this.mode = AcharyaContemplationMode.satsang,
    this.language,
    this.retryAttempt = 0,
    this.maxRetries = 3,
    this.onCancel,
    this.margin = const EdgeInsets.only(top: 4, bottom: 10),
  });

  final AcharyaContemplationMode mode;
  final AppLanguage? language;
  final int retryAttempt;
  final int maxRetries;
  final VoidCallback? onCancel;
  final EdgeInsetsGeometry margin;

  @override
  State<AcharyaContemplationCard> createState() =>
      _AcharyaContemplationCardState();
}

class _AcharyaContemplationCardState extends State<AcharyaContemplationCard>
    with SingleTickerProviderStateMixin {
  int _elapsedSeconds = 0;
  int _retryElapsedSeconds = 0;
  late final DateTime _startedAt;
  DateTime? _retryStartedAt;
  Timer? _elapsedTimer;
  late final AnimationController _auraController;

  String _statusLabelFor(AppLanguage lang) {
    return switch (lang) {
      AppLanguage.nepali => 'आचार्य-AI जवाफ दिँदै हुनुहुन्छ…',
      AppLanguage.hindi => 'आचार्य-AI उत्तर दे रहे हैं…',
      AppLanguage.english => 'Acharya-AI is responding…',
    };
  }

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now();
    if (widget.retryAttempt > 0) {
      _retryStartedAt = DateTime.now();
    }
    _auraController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final now = DateTime.now();
      setState(() {
        _elapsedSeconds = now.difference(_startedAt).inSeconds;
        if (_retryStartedAt != null) {
          _retryElapsedSeconds = now.difference(_retryStartedAt!).inSeconds;
        }
      });
    });
  }

  @override
  void didUpdateWidget(covariant AcharyaContemplationCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.retryAttempt != oldWidget.retryAttempt) {
      if (widget.retryAttempt > 0) {
        _retryStartedAt = DateTime.now();
        _retryElapsedSeconds = 0;
      } else {
        _retryStartedAt = null;
        _retryElapsedSeconds = 0;
      }
    }
  }

  @override
  void dispose() {
    _elapsedTimer?.cancel();
    _auraController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.language ?? context.appLanguage;
    final isRetrying = widget.retryAttempt > 0;
    final statusText = _statusLabelFor(lang);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = AtmaColors.accent(context);
    final gold = AtmaColors.gold;

    final titleColor = isDark
        ? const Color(0xFFFAF3EB)
        : const Color(0xFF23150C);
    final subtitleColor = isDark
        ? const Color(0xFFC8B9AC)
        : const Color(0xFF66564B);

    final stopLabel = switch (lang) {
      AppLanguage.hindi => 'रोकें',
      AppLanguage.nepali => 'रोक्नुहोस्',
      AppLanguage.english => 'Stop',
    };

    return Padding(
      padding: widget.margin,
      child: AnimatedBuilder(
        animation: _auraController,
        builder: (context, _) {
          final pulse = Curves.easeInOutSine.transform(_auraController.value);
          final borderAlpha = isDark
              ? (0.24 + pulse * 0.22)
              : (0.20 + pulse * 0.18);
          final glowAlpha = isDark
              ? (0.10 + pulse * 0.10)
              : (0.05 + pulse * 0.07);

          return Container(
            key: const ValueKey('acharya-contemplation-card'),
            width: double.infinity,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [
                        const Color(0xFF261A13),
                        Color.lerp(
                          const Color(0xFF1C130E),
                          const Color(0xFF2D1C13),
                          pulse,
                        )!,
                      ]
                    : [
                        const Color(0xFFFFFCF8),
                        Color.lerp(
                          const Color(0xFFFAF1E6),
                          const Color(0xFFFFF5E6),
                          pulse,
                        )!,
                      ],
              ),
              border: Border.all(
                color: Color.lerp(
                  accent,
                  gold,
                  pulse,
                )!.withValues(alpha: borderAlpha),
                width: 1.1,
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: glowAlpha),
                  blurRadius: 10 + pulse * 6,
                  spreadRadius: pulse * 0.5,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Miniature Sacred Diya Loader
                      const Padding(
                        padding: EdgeInsets.only(right: 10),
                        child: AtmaLoadingIndicator(size: 24, strokeWidth: 1.8),
                      ),
                      // Single straightforward status
                      Expanded(
                        child: Text(
                          statusText,
                          key: ValueKey('status_${lang.name}'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: titleColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Total elapsed seconds capsule
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: (isDark ? Colors.white : Colors.black)
                              .withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: (isDark ? Colors.white : Colors.black)
                                .withValues(alpha: 0.08),
                            width: 0.6,
                          ),
                        ),
                        child: Text(
                          '${_elapsedSeconds}s',
                          key: const ValueKey('acharya-total-elapsed'),
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: subtitleColor,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      // Optional mini stop button
                      if (widget.onCancel != null) ...[
                        const SizedBox(width: 8),
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            key: const ValueKey('acharya-contemplation-stop'),
                            onTap: widget.onCancel,
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withValues(
                                  alpha: isDark ? 0.22 : 0.12,
                                ),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: accent.withValues(alpha: 0.38),
                                  width: 0.8,
                                ),
                              ),
                              child: Tooltip(
                                message: stopLabel,
                                child: Icon(
                                  Icons.stop_rounded,
                                  size: 15,
                                  color: accent,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (isRetrying)
                  Padding(
                    padding: const EdgeInsets.only(
                      left: 48,
                      right: 14,
                      bottom: 8,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Retrying ${widget.retryAttempt}/${widget.maxRetries}',
                            key: ValueKey(
                              'retry_${widget.retryAttempt}_${widget.maxRetries}',
                            ),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: subtitleColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: (isDark ? Colors.white : Colors.black)
                                .withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: (isDark ? Colors.white : Colors.black)
                                  .withValues(alpha: 0.07),
                              width: 0.6,
                            ),
                          ),
                          child: Text(
                            '${_retryElapsedSeconds}s',
                            key: const ValueKey('acharya-retry-elapsed'),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: subtitleColor,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                LinearProgressIndicator(
                  minHeight: 2.5,
                  backgroundColor: accent.withValues(
                    alpha: isDark ? 0.10 : 0.08,
                  ),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    Color.lerp(accent, gold, pulse)!,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Compact, live request status with elapsed seconds (delegates to the sacred
/// contemplation card so all AI surfaces share the elevated visual identity).
class AiThinkingStatus extends StatelessWidget {
  const AiThinkingStatus({
    super.key,
    this.label = 'Thinking…',
    this.mode = AcharyaContemplationMode.satsang,
    this.onCancel,
  });

  final String label;
  final AcharyaContemplationMode mode;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) =>
      AcharyaContemplationCard(mode: mode, onCancel: onCancel);
}
