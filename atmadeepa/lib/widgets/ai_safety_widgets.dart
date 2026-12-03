import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/acharya_service.dart';
import '../ui_components.dart';

/// Standard reasons surfaced when a seeker flags an AI response.
const List<String> kAiReportReasons = [
  'Offensive or harmful',
  'Inaccurate scripture or quote',
  'Unsafe or inappropriate advice',
  'Hallucination or off-topic',
  'Other',
];

/// Presents an in-app reporting sheet for any AI-generated response.
Future<void> showAiReportSheet(
  BuildContext context,
  AppController app, {
  required String surface,
  required String messageId,
  required String responseExcerpt,
  String? model,
}) async {
  final reason = await showGlassBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AtmaText(
              'Report AI response',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            AtmaText(
              'Help us keep Acharya-AI safe, accurate, and grounded in scripture.',
              style: TextStyle(fontSize: 13, color: AtmaColors.muted(context)),
            ),
            const SizedBox(height: 12),
            for (final item in kAiReportReasons)
              ListTile(
                key: ValueKey('ai-report-reason-$item'),
                contentPadding: EdgeInsets.zero,
                title: AtmaText(item),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.pop(sheet, item),
              ),
          ],
        ),
      ),
    ),
  );
  if (reason == null || !context.mounted) return;
  await app.reportAiResponse(
    surface: surface,
    messageId: messageId,
    reason: reason,
    responseExcerpt: responseExcerpt,
    model: model,
  );
  if (context.mounted) {
    showMessage(
      context,
      'Report submitted. Thank you for helping keep Acharya-AI safe.',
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
