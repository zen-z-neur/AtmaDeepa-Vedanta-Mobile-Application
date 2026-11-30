import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/dipti_credit_service.dart';
import '../services/sankalpa_service.dart';
import '../ui_components.dart';
import '../widgets/access_notice.dart';
import '../widgets/dipa_widgets.dart';
import '../widgets/reward_entry.dart';
import 'inner_state_guidance_screen.dart';

/// Dedicated Today's Sankalpa Screen.
///
/// Minimal, modern, borderless UI displaying only today's 3 randomly circulated
/// daily Sankalpa practices (1 Easy, 1 Medium, 1 Hard), live progress,
/// individual claim options, and the daily Triad completion Dipa bonus.
class SankalpaScreen extends StatefulWidget {
  const SankalpaScreen({super.key, required this.app, this.initialTab = 0});

  final AppController app;
  final int initialTab;

  @override
  State<SankalpaScreen> createState() => _SankalpaScreenState();
}

class _SankalpaScreenState extends State<SankalpaScreen> {
  AppController get app => widget.app;

  IconData _iconForName(String name) => switch (name) {
    'menu_book' => Icons.menu_book_rounded,
    'auto_stories' => Icons.auto_stories_rounded,
    'wb_sunny' => Icons.wb_sunny_outlined,
    'diamond' => Icons.diamond_outlined,
    'light_mode' => Icons.light_mode_outlined,
    'school' => Icons.school_outlined,
    'visibility' => Icons.visibility_outlined,
    'auto_awesome' => Icons.auto_awesome_outlined,
    'local_fire_department' => Icons.local_fire_department_outlined,
    'park' => Icons.park_outlined,
    'spa' => Icons.spa_outlined,
    'library_books' => Icons.library_books_outlined,
    'record_voice_over' => Icons.record_voice_over_outlined,
    'graphic_eq' => Icons.graphic_eq_rounded,
    'music_note' => Icons.music_note_rounded,
    'self_improvement' => Icons.self_improvement_rounded,
    'psychology' => Icons.psychology_outlined,
    'edit_note' => Icons.edit_note_rounded,
    'quiz' => Icons.quiz_outlined,
    'forum' => Icons.forum_outlined,
    'chat_bubble_outline' => Icons.chat_bubble_outline_rounded,
    'groups' => Icons.groups_outlined,
    'diversity_3' => Icons.diversity_3_rounded,
    'stars' => Icons.stars_rounded,
    'workspace_premium' => Icons.workspace_premium_outlined,
    'all_inclusive' => Icons.all_inclusive_rounded,
    'verified' => Icons.verified_outlined,
    _ => Icons.self_improvement_rounded,
  };

  void _navigateToChallengeAction(SankalpaChallenge challenge) {
    switch (challenge.actionDestination) {
      case 'scripture':
        if (challenge.actionTargetId != null) {
          app.openScripture(challenge.actionTargetId!);
        } else {
          app.resumeReading();
        }
      case 'granthaVaani':
        app.openGranthaVaani();
      case 'acharya':
        app.go(Destination.acharya);
      case 'sadhana':
        app.go(Destination.sadhana);
      case 'innerState':
        Navigator.of(context).push(
          AtmaPageRoute<void>(
            builder: (_) => InnerStateGuidanceScreen(app: app),
          ),
        );
      case 'dailyQuiz':
        app.go(Destination.dailyQuiz);
      case 'sangha':
        app.go(Destination.sangha);
      case 'reader':
      default:
        app.resumeReading();
    }
  }

  String _cooldownRemainingLabel(DateTime now) {
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final diff = tomorrow.difference(now);
    final hours = diff.inHours;
    final mins = diff.inMinutes.remainder(60);
    if (hours > 0) {
      return '${hours}h ${mins}m';
    }
    return '${mins}m';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        app,
        app.dipti,
        app.auth,
        app.connectivity,
      ]),
      builder: (context, _) {
        if (app.isLimitedAccessMode) {
          return FeatureUnavailableScaffold(
            app: app,
            feature: RestrictedFeature.sankalpa,
            onBack: () async {
              final popped = await Navigator.of(context).maybePop();
              if (!popped) {
                app.back();
              }
            },
          );
        }

        final isDark = Theme.of(context).brightness == Brightness.dark;
        final titleColor = isDark
            ? AtmaColors.textPrimaryDark
            : AtmaColors.textPrimaryLight;
        final subtitleColor = AtmaColors.muted(context);

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: Icon(
                Icons.chevron_left_rounded,
                size: 28,
                color: titleColor,
              ),
              tooltip: context.tr('Back'),
              onPressed: () async {
                final popped = await Navigator.of(context).maybePop();
                if (!popped) {
                  app.back();
                }
              },
            ),
            title: AtmaText(
              "Today's Sankalpa",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: titleColor,
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: DipaBalancePill(app: app, compact: true),
              ),
            ],
          ),
          body: SafeArea(
            child: _buildTodayBody(
              context,
              isDark: isDark,
              titleColor: titleColor,
              subtitleColor: subtitleColor,
            ),
          ),
        );
      },
    );
  }

  Widget _buildTodayBody(
    BuildContext context, {
    required bool isDark,
    required Color titleColor,
    required Color subtitleColor,
  }) {
    final dipti = app.dipti;
    final sankalpa = dipti.sankalpa;
    final progressList = sankalpa.todayProgressList(dipti.completedChallenges);
    final completedCount = sankalpa.completedTodayCount(
      dipti.completedChallenges,
    );
    final onCooldown = sankalpa.isOnCooldownToday;
    final allDone = completedCount == 3 || onCooldown;
    final triadReward = sankalpa.todayTriadReward;
    final accent = AtmaColors.accent(context);
    final claimedGreen = isDark
        ? const Color(0xFF66BB6A)
        : const Color(0xFF2E7D32);

    final heroGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: onCooldown
          ? (isDark
                ? const [Color(0xFF182C1E), Color(0xFF111F15)]
                : const [Color(0xFFE8F5EC), Color(0xFFDDF0E3)])
          : (isDark
                ? const [AtmaColors.elevatedDark, AtmaColors.surfaceDark]
                : [
                    AtmaColors.surfaceLight,
                    AtmaColors.accentTintLight.withValues(alpha: 0.65),
                  ]),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
      children: [
        // Minimal Hero Summary Card
        Container(
          key: const ValueKey('sankalpa-hero-card'),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: heroGradient,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const DipaIcon(size: 36),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AtmaText(
                          onCooldown ? 'Completed Today' : "Today's Triad",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: titleColor,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            if (onCooldown) ...[
                              Icon(
                                Icons.schedule_rounded,
                                size: 13,
                                color: claimedGreen,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: AtmaText(
                                  '${context.tr('Renews in')} ${_cooldownRemainingLabel(sankalpa.now)}',
                                  translate: false,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: claimedGreen,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ] else
                              Flexible(
                                child: AtmaText(
                                  context
                                      .tr('Complete all 3 for +{n} bonus')
                                      .replaceAll(
                                        '{n}',
                                        context.localizeNumbers(
                                          '${SankalpaState.triadCompletionBonus}',
                                        ),
                                      ),
                                  translate: false,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: subtitleColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  DipaRewardAmount(
                    amount: triadReward,
                    color: onCooldown ? claimedGreen : accent,
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 3-Step Triad Progress Bar
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: List.generate(3, (i) {
                        final done =
                            onCooldown ||
                            (i < progressList.length &&
                                progressList[i].isCompleted);
                        return Expanded(
                          child: Container(
                            height: 5,
                            margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: done
                                  ? (onCooldown ? claimedGreen : accent)
                                  : (isDark
                                        ? Colors.white.withValues(alpha: 0.08)
                                        : Colors.black.withValues(alpha: 0.06)),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(width: 10),
                  AtmaText(
                    context.localizeNumbers(
                      '${onCooldown ? 3 : completedCount}/3',
                    ),
                    translate: false,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: onCooldown ? claimedGreen : titleColor,
                    ),
                  ),
                ],
              ),

              if (allDone && !onCooldown) ...[
                const SizedBox(height: 14),
                AtmaFilledButton.icon(
                  key: const ValueKey('sankalpa-claim-triad'),
                  onPressed: () {
                    app.dipti.claimDailySankalpaTriad();
                  },
                  icon: const DipaIcon(size: 18, animate: false),
                  label: AtmaText(
                    '+${context.localizeNumbers('${SankalpaState.triadCompletionBonus}')}',
                    translate: false,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Today's 3 Randomly Circulated Daily Sankalpa Cards
        for (var i = 0; i < progressList.length; i++) ...[
          _SankalpaChallengeCard(
            key: ValueKey('sankalpa-daily-card-$i'),
            progress: progressList[i],
            icon: _iconForName(progressList[i].challenge.iconName),
            isDark: isDark,
            titleColor: titleColor,
            subtitleColor: subtitleColor,
            onCooldown: onCooldown,
            onClaimTap: () => app.dipti.claimDailyChallenge(
              progressList[i].challenge.id,
            ),
            onActionTap: () =>
                _navigateToChallengeAction(progressList[i].challenge),
          ),
          if (i < progressList.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _DifficultyBadge extends StatelessWidget {
  const _DifficultyBadge({required this.difficulty, required this.isDark});

  final SankalpaDifficulty difficulty;
  final bool isDark;

  static Color colorFor(SankalpaDifficulty difficulty, bool isDark) =>
      switch (difficulty) {
        SankalpaDifficulty.easy =>
          isDark ? const Color(0xFF66BB6A) : const Color(0xFF2E7D32),
        SankalpaDifficulty.medium =>
          isDark ? const Color(0xFFFFB74D) : const Color(0xFFD97706),
        SankalpaDifficulty.hard =>
          isDark ? const Color(0xFFEF5350) : const Color(0xFFC62828),
      };

  @override
  Widget build(BuildContext context) {
    final color = colorFor(difficulty, isDark);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.20 : 0.12),
        borderRadius: BorderRadius.circular(7),
      ),
      child: AtmaText(
        difficulty.label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _SankalpaChallengeCard extends StatelessWidget {
  const _SankalpaChallengeCard({
    super.key,
    required this.progress,
    required this.icon,
    required this.isDark,
    required this.titleColor,
    required this.subtitleColor,
    required this.onCooldown,
    required this.onClaimTap,
    required this.onActionTap,
  });

  final SankalpaProgress progress;
  final IconData icon;
  final bool isDark;
  final Color titleColor;
  final Color subtitleColor;
  final bool onCooldown;
  final VoidCallback onClaimTap;
  final VoidCallback onActionTap;

  @override
  Widget build(BuildContext context) {
    final challenge = progress.challenge;
    final completed = progress.isCompleted || onCooldown;
    final claimed = progress.isClaimed || onCooldown;
    final readyToClaim = completed && !claimed;
    final inProgress = !completed && progress.current > 0;
    final accent = AtmaColors.accent(context);
    final claimedGreen = isDark
        ? const Color(0xFF66BB6A)
        : const Color(0xFF2E7D32);
    final readyAmber = isDark
        ? const Color(0xFFFFB74D)
        : const Color(0xFFD97706);

    final stateColor = claimed
        ? claimedGreen
        : readyToClaim
        ? readyAmber
        : accent;

    final cardGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: claimed
          ? (isDark
                ? const [Color(0xFF182C1E), Color(0xFF111F15)]
                : const [Color(0xFFE8F5EC), Color(0xFFDDF0E3)])
          : readyToClaim
          ? (isDark
                ? const [Color(0xFF362113), Color(0xFF24160D)]
                : const [Color(0xFFFFF3E4), Color(0xFFFDE6CB)])
          : (isDark
                ? const [AtmaColors.elevatedDark, AtmaColors.surfaceDark]
                : [
                    AtmaColors.surfaceLight,
                    AtmaColors.accentTintLight.withValues(alpha: 0.50),
                  ]),
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: cardGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: stateColor.withValues(alpha: isDark ? 0.20 : 0.12),
                ),
                child: Icon(
                  claimed
                      ? Icons.check_rounded
                      : readyToClaim
                      ? Icons.redeem_rounded
                      : icon,
                  size: 19,
                  color: stateColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _DifficultyBadge(
                          difficulty: challenge.difficulty,
                          isDark: isDark,
                        ),
                        AtmaText(
                          claimed ? 'Done' : challenge.categoryTag,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: claimed ? claimedGreen : subtitleColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    AtmaText(
                      challenge.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: titleColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    AtmaText(
                      challenge.description,
                      style: TextStyle(fontSize: 12, color: subtitleColor),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (readyToClaim)
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: ValueKey('sankalpa-claim-${challenge.id}'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: onClaimTap,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        gradient: AtmaColors.actionFill(context),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const DipaIcon(size: 14, animate: false),
                          const SizedBox(width: 4),
                          AtmaText(
                            '+${context.localizeNumbers('${challenge.reward}')}',
                            translate: false,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                DipaRewardAmount(
                  amount: challenge.reward,
                  color: claimed ? claimedGreen : accent,
                ),
            ],
          ),
          if (progress.statuses.length > 1 && !claimed) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final status in progress.statuses)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color:
                          (status.isCompleted ? claimedGreen : subtitleColor)
                              .withValues(alpha: isDark ? 0.14 : 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: AtmaText(
                      '${context.tr(status.requirement.label)} ${context.localizeNumbers('${status.clampedCurrent}/${status.target}')}',
                      translate: false,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: status.isCompleted
                            ? claimedGreen
                            : subtitleColor,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: completed ? 1.0 : progress.fraction,
                    minHeight: 4,
                    color: stateColor,
                    backgroundColor: stateColor.withValues(alpha: 0.14),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              AtmaText(
                context.localizeNumbers(
                  '${completed ? progress.target : progress.current}/${progress.target}',
                ),
                translate: false,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: claimed ? claimedGreen : subtitleColor,
                ),
              ),
              if (!completed) ...[
                const SizedBox(width: 10),
                InkWell(
                  onTap: onActionTap,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.20 : 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AtmaText(
                          inProgress ? 'Continue' : 'Begin',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: accent,
                          ),
                        ),
                        const SizedBox(width: 3),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 13,
                          color: accent,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
