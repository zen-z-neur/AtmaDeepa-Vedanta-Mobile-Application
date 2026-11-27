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
    final cardGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? const [AtmaColors.elevatedDark, AtmaColors.surfaceDark]
          : [
              AtmaColors.surfaceLight,
              AtmaColors.accentTintLight.withValues(alpha: 0.55),
            ],
    );

    return Container(
      decoration: BoxDecoration(
        gradient: cardGradient,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: busy ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: isDark ? 0.20 : 0.12),
                  ),
                  child: Icon(icon, color: accent, size: 19),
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
