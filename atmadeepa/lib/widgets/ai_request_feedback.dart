import 'dart:async';

import 'package:flutter/material.dart';

import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/acharya_service.dart';
import '../ui_components.dart';
import 'atma_loading_indicator.dart';
import 'atma_skeletons.dart';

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

class _AcharyaContemplationCardState extends State<AcharyaContemplationCard> {
  int _elapsedSeconds = 0;
  int _retryElapsedSeconds = 0;
  late final DateTime _startedAt;
  DateTime? _retryStartedAt;
  Timer? _elapsedTimer;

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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.language ?? context.appLanguage;
    final isRetrying = widget.retryAttempt > 0;
    final statusText = _statusLabelFor(lang);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = AtmaColors.accent(context);

    final titleColor = Theme.of(context).colorScheme.onSurface;
    final subtitleColor = Theme.of(context).colorScheme.onSurfaceVariant;

    final stopLabel = switch (lang) {
      AppLanguage.hindi => 'रोकें',
      AppLanguage.nepali => 'रोक्नुहोस्',
      AppLanguage.english => 'Stop',
    };

    return Padding(
      padding: widget.margin,
      child: Container(
        key: const ValueKey('acharya-contemplation-card'),
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AtmaTokens.radiusLg),
          color: isDark ? AtmaColors.surfaceDark : AtmaColors.surfaceLight,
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
                            fontWeight: FontWeight.w500,
                            fontStyle: FontStyle.italic,
                            color: titleColor.withValues(alpha: 0.65),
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
                              fontWeight: FontWeight.w500,
                              fontStyle: FontStyle.italic,
                              color: subtitleColor.withValues(alpha: 0.80),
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
                const Padding(
                  padding: EdgeInsets.fromLTRB(48, 0, 14, 12),
                  child: AtmaTextSkeleton(
                    lines: 2,
                    lineHeight: 11,
                    gap: 7,
                    lastLineFraction: 0.64,
                  ),
                ),
              ],
            ),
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
