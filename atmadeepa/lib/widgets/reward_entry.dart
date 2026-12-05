import 'package:flutter/material.dart';

import '../app_localizations.dart';
import '../app_theme.dart';
import '../ui_components.dart';
import 'dipa_widgets.dart';

/// Shared minimal, borderless visual language for ways to earn Dipas.
class RewardEntry extends StatelessWidget {
  const RewardEntry({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.reward,
    required this.onTap,
    this.completed = false,
    this.busy = false,
  });
  final String title;
  final String subtitle;
  final IconData icon;
  final int? reward;
  final VoidCallback? onTap;
  final bool completed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = AtmaColors.accent(context);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AtmaColors.surfaceDark : AtmaColors.surfaceLight,
        borderRadius: BorderRadius.circular(AtmaTokens.radiusLg),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AtmaTokens.radiusLg),
          onTap: busy ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  child: Center(child: Icon(icon, color: accent, size: 20)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AtmaText(
                        title,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        AtmaText(
                          subtitle,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (busy)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else ...[
                  if (reward != null) DipaRewardAmount(amount: reward!),
                  if (completed)
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Icon(Icons.check_rounded, color: accent, size: 17),
                    ),
                  const SizedBox(width: 2),
                  Icon(Icons.chevron_right_rounded, color: accent, size: 20),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DipaRewardAmount extends StatelessWidget {
  const DipaRewardAmount({super.key, required this.amount, this.color});
  final int amount;
  final Color? color;
  @override
  Widget build(BuildContext context) => Semantics(
    label: '${context.localizeNumbers('$amount')} ${context.tr('Dipas')}',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AtmaText(
          context.localizeNumbers('+$amount'),
          translate: false,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            color: color ?? AtmaColors.accent(context),
          ),
        ),
        const SizedBox(width: 4),
        const DipaIcon(size: 20),
      ],
    ),
  );
}
