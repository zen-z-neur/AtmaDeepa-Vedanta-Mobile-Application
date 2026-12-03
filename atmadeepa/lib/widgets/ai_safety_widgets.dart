import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/acharya_service.dart';
import '../ui_components.dart';

/// Structured AI report category metadata shown in the reporting panel.
class AiReportCategory {
  const AiReportCategory({
    required this.label,
    required this.description,
    required this.icon,
    this.requiresCrisisHint = false,
  });

  final String label;
  final String description;
  final IconData icon;
  final bool requiresCrisisHint;
}

/// Standard reasons surfaced when a seeker flags an AI response.
const List<AiReportCategory> kAiReportCategories = [
  AiReportCategory(
    label: 'Offensive or harmful',
    description: 'Hate speech, harassment, abuse, or harmful content',
    icon: Icons.gpp_maybe_outlined,
    requiresCrisisHint: true,
  ),
  AiReportCategory(
    label: 'Unsafe or inappropriate advice',
    description: 'Harmful medical, crisis, legal, or dangerous guidance',
    icon: Icons.health_and_safety_outlined,
    requiresCrisisHint: true,
  ),
  AiReportCategory(
    label: 'Inaccurate scripture or quote',
    description: 'Misquoted Sanskrit, wrong verse reference, or false citation',
    icon: Icons.menu_book_outlined,
  ),
  AiReportCategory(
    label: 'Hallucination or off-topic',
    description: 'Fabricated details, repetition, or missed your question',
    icon: Icons.psychology_alt_outlined,
  ),
  AiReportCategory(
    label: 'Other',
    description: 'Share another safety, privacy, or quality concern below',
    icon: Icons.edit_note_rounded,
  ),
];

/// String labels matching [kAiReportCategories] and Firestore validation rules.
final List<String> kAiReportReasons = [
  for (final category in kAiReportCategories) category.label,
];

/// Presents an in-app reporting sheet for any AI-generated response with
/// response preview, structured categorization, and user-written details.
Future<void> showAiReportSheet(
  BuildContext context,
  AppController app, {
  required String surface,
  required String messageId,
  required String responseExcerpt,
  String promptExcerpt = '',
  String referenceId = '',
  String? language,
  String? model,
}) async {
  await showGlassBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => _AiReportSheet(
      app: app,
      surface: surface,
      messageId: messageId,
      responseExcerpt: responseExcerpt,
      promptExcerpt: promptExcerpt,
      referenceId: referenceId,
      language: language,
      model: model,
    ),
  );
}

class _AiReportSheet extends StatefulWidget {
  const _AiReportSheet({
    required this.app,
    required this.surface,
    required this.messageId,
    required this.responseExcerpt,
    this.promptExcerpt = '',
    this.referenceId = '',
    this.language,
    this.model,
  });

  final AppController app;
  final String surface;
  final String messageId;
  final String responseExcerpt;
  final String promptExcerpt;
  final String referenceId;
  final String? language;
  final String? model;

  @override
  State<_AiReportSheet> createState() => _AiReportSheetState();
}

class _AiReportSheetState extends State<_AiReportSheet> {
  final TextEditingController _detailsController = TextEditingController();
  final FocusNode _detailsFocus = FocusNode();
  String? _selectedReason;
  String? _validationError;
  bool _submitting = false;
  bool _submitted = false;
  bool _syncedToServer = false;

  @override
  void dispose() {
    _detailsController.dispose();
    _detailsFocus.dispose();
    super.dispose();
  }

  String _surfaceTitle() => switch (widget.surface) {
    'satsang' => 'Scripture Satsang',
    'inner_guidance' => 'Inner Guidance',
    'verse_study' => 'Verse Study',
    'chapter_study' => 'Chapter Study',
    _ => 'Acharya-AI',
  };

  bool get _requiresWrittenDetails => _selectedReason == 'Other';

  bool get _showCrisisShortcut {
    final match = kAiReportCategories
        .where((c) => c.label == _selectedReason)
        .firstOrNull;
    return match?.requiresCrisisHint ?? false;
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final reason = _selectedReason;
    if (reason == null) {
      setState(() {
        _validationError = 'Select a category for your report.';
      });
      return;
    }
    final details = _detailsController.text.trim();
    if (_requiresWrittenDetails && details.isEmpty) {
      setState(() {
        _validationError =
            'Please describe the issue in your own words before submitting.';
      });
      _detailsFocus.requestFocus();
      return;
    }
    setState(() {
      _submitting = true;
      _validationError = null;
    });
    final synced = await widget.app.reportAiResponse(
      surface: widget.surface,
      messageId: widget.messageId,
      reason: reason,
      userDetails: details,
      promptExcerpt: widget.promptExcerpt,
      responseExcerpt: widget.responseExcerpt,
      referenceId: widget.referenceId,
      language: widget.language,
      model: widget.model,
    );
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _submitted = true;
      _syncedToServer = synced;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.88;
    final theme = Theme.of(context);
    final accent = AtmaColors.accent(context);
    final muted = AtmaColors.muted(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceBg = (isDark ? Colors.white : Colors.black).withValues(
      alpha: 0.045,
    );

    if (_submitted) {
      return SafeArea(
        child: Padding(
          key: const ValueKey('ai-report-confirmation'),
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.center,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: 0.14),
                  ),
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: accent,
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              AtmaText(
                'Report submitted',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              AtmaText(
                _syncedToServer
                    ? 'Thank you for helping keep Acharya-AI safe and grounded. Our safety team reviews flagged responses and user feedback to strengthen guardrails and scriptural accuracy.'
                    : 'Your report has been saved on this device. Sign in and connect to the internet whenever ready so feedback can sync to our safety team.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, height: 1.45, color: muted),
              ),
              const SizedBox(height: 20),
              AtmaFilledButton(
                key: const ValueKey('ai-report-done-button'),
                onPressed: () => Navigator.pop(context),
                child: const AtmaText('Done'),
              ),
            ],
          ),
        ),
      );
    }

    final preview = widget.responseExcerpt.trim();
    final promptPreview = widget.promptExcerpt.trim();

    return SafeArea(
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        padding: EdgeInsets.only(bottom: bottomInset),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Padding(
            key: const ValueKey('ai-report-sheet'),
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent.withValues(alpha: 0.12),
                      ),
                      child: Icon(Icons.flag_outlined, color: accent, size: 19),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AtmaText(
                            'Report AI response',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          AtmaText(
                            'Select what went wrong and add any helpful details.',
                            style: TextStyle(fontSize: 12.5, color: muted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: context.tr('Close'),
                      onPressed: _submitting
                          ? null
                          : () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (preview.isNotEmpty) ...[
                          Container(
                            key: const ValueKey('ai-report-preview-card'),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: surfaceBg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: theme.colorScheme.outlineVariant
                                    .withValues(alpha: 0.45),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: accent.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: AtmaText(
                                        _surfaceTitle(),
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: accent,
                                        ),
                                      ),
                                    ),
                                    if (widget.referenceId.trim().isNotEmpty)
                                      AtmaText(
                                        widget.referenceId.trim(),
                                        translate: false,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: muted,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                  ],
                                ),
                                if (promptPreview.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  AtmaText(
                                    promptPreview,
                                    translate: false,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: muted,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 6),
                                AtmaText(
                                  preview,
                                  translate: false,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        AtmaText(
                          'Reason for report',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final category in kAiReportCategories)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _AiReportCategoryTile(
                              key: ValueKey(
                                'ai-report-reason-${category.label}',
                              ),
                              category: category,
                              selected: _selectedReason == category.label,
                              onTap: _submitting
                                  ? null
                                  : () => setState(() {
                                      _selectedReason = category.label;
                                      _validationError = null;
                                    }),
                            ),
                          ),
                        if (_showCrisisShortcut) ...[
                          const SizedBox(height: 2),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              key: const ValueKey('ai-report-crisis-link'),
                              onPressed: () => showCrisisSupportDialog(
                                context,
                                widget.app.uiLanguage,
                              ),
                              icon: const Icon(
                                Icons.favorite_outline_rounded,
                                size: 17,
                              ),
                              label: const AtmaText(
                                'Need immediate crisis support?',
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        AtmaText(
                          _requiresWrittenDetails
                              ? 'Your report (required)'
                              : 'Your report (optional)',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          key: const ValueKey('ai-report-details-input'),
                          controller: _detailsController,
                          focusNode: _detailsFocus,
                          enabled: !_submitting,
                          minLines: 3,
                          maxLines: 5,
                          maxLength: 1000,
                          textCapitalization: TextCapitalization.sentences,
                          onChanged: (_) {
                            if (_validationError != null) {
                              setState(() => _validationError = null);
                            }
                          },
                          decoration: InputDecoration(
                            hintText: context.tr(
                              'Describe what was inaccurate, unsafe, or unhelpful…',
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            contentPadding: const EdgeInsets.all(12),
                          ),
                        ),
                        if (_validationError != null) ...[
                          const SizedBox(height: 4),
                          AtmaText(
                            _validationError!,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: theme.colorScheme.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const Divider(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _submitting
                            ? null
                            : () => Navigator.pop(context),
                        child: const AtmaText('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: AtmaFilledButton(
                        key: const ValueKey('ai-report-submit-button'),
                        onPressed: (_selectedReason == null || _submitting)
                            ? null
                            : _submit,
                        child: AtmaText(
                          _submitting ? 'Submitting…' : 'Submit report',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AiReportCategoryTile extends StatelessWidget {
  const _AiReportCategoryTile({
    super.key,
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final AiReportCategory category;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = AtmaColors.accent(context);
    final muted = AtmaColors.muted(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = selected
        ? accent
        : theme.colorScheme.outlineVariant.withValues(alpha: 0.45);
    final fillColor = selected
        ? accent.withValues(alpha: isDark ? 0.16 : 0.08)
        : (isDark ? Colors.white : Colors.black).withValues(alpha: 0.025);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: borderColor,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                category.icon,
                size: 20,
                color: selected ? accent : muted,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AtmaText(
                      category.label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    AtmaText(
                      category.description,
                      style: TextStyle(fontSize: 12, color: muted, height: 1.3),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 20,
                color: selected ? accent : muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens a compassionate crisis support dialog with immediate helpline resources.
Future<void> showCrisisSupportDialog(
  BuildContext context,
  AppLanguage language,
) async {
  await showGlassDialog<void>(
    context: context,
    builder: (dialog) => AlertDialog(
      key: const ValueKey('ai-crisis-support-dialog'),
      title: Row(
        children: [
          Icon(
            Icons.favorite_outline_rounded,
            color: Theme.of(dialog).colorScheme.primary,
          ),
          const SizedBox(width: 10),
          const Expanded(child: AtmaText('Immediate Support Available')),
        ],
      ),
      content: SingleChildScrollView(
        child: AtmaText(
          AcharyaService.crisisSupportMessage(language),
          translate: false,
          style: const TextStyle(height: 1.45),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Clipboard.setData(
              const ClipboardData(text: 'https://findahelpline.com/'),
            );
            showMessage(dialog, 'Helpline link copied');
          },
          child: const AtmaText('Copy link'),
        ),
        TextButton(
          onPressed: () async {
            final uri = Uri.parse('https://findahelpline.com/');
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          },
          child: const AtmaText('Find a Helpline'),
        ),
        AtmaFilledButton(
          onPressed: () => Navigator.pop(dialog),
          child: const AtmaText('Close'),
        ),
      ],
    ),
  );
}

/// Subtle disclosure caption indicating AI outputs are not medical advice.
class AiDisclaimerCaption extends StatelessWidget {
  const AiDisclaimerCaption({super.key, this.padding});

  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 13,
            color: AtmaColors.muted(context),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: AtmaText(
              'AI-generated spiritual reflection · Not medical or mental health advice',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: AtmaColors.muted(context),
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
