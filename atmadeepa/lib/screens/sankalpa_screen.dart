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

/// Dedicated Sankalpa Challenges Screen.
///
/// Minimal, borderless, single-language UI presenting:
/// 1. Today's 3 Active Challenges (1 Easy, 1 Medium, 1 Hard) with auto-tracking.
/// 2. Whole Scriptures (Pārāyaṇa) — locked against manual start; unlocked & tracked by progression algorithm.
/// 3. Challenge Pool — locked against manual start; unlocked automatically via daily Easy/Medium/Hard rotation.
class SankalpaScreen extends StatefulWidget {
  const SankalpaScreen({super.key, required this.app, this.initialTab = 0});

  final AppController app;
  final int initialTab;

  @override
  State<SankalpaScreen> createState() => _SankalpaScreenState();
}

class _SankalpaScreenState extends State<SankalpaScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  SankalpaDifficulty? _selectedDifficultyFilter;

  AppController get app => widget.app;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 2),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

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
      case 'acharya':
        app.go(Destination.acharya);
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
            ? const Color(0xFFF3ECE6)
            : const Color(0xFF1A1A1A);
        final subtitleColor = isDark
            ? const Color(0xFFA5988E)
            : const Color(0xFF6B6560);
        final accent = AtmaColors.accent(context);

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
              'Sankalpa Challenges',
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
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
                  child: TabBar(
                    controller: _tabController,
                    indicatorColor: accent,
                    indicatorWeight: 2.4,
                    indicatorSize: TabBarIndicatorSize.label,
                    dividerColor: Colors.transparent,
                    labelColor: accent,
                    unselectedLabelColor: subtitleColor,
                    labelStyle: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                    unselectedLabelStyle: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 13.5,
                    ),
                    tabs: [
                      Tab(text: context.tr("Today's 3")),
                      Tab(text: context.tr('Whole Scriptures')),
                      Tab(text: context.tr('Challenge Pool')),
                    ],
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildTodayTriadTab(
                        context,
                        isDark: isDark,
                        titleColor: titleColor,
                        subtitleColor: subtitleColor,
                      ),
                      _buildParayanaTab(
                        context,
                        isDark: isDark,
                        titleColor: titleColor,
                        subtitleColor: subtitleColor,
                      ),
                      _buildPoolExplorerTab(
                        context,
                        isDark: isDark,
                        titleColor: titleColor,
                        subtitleColor: subtitleColor,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTodayTriadTab(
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        // Minimal Hero Triad Status Row (no heavy border)
        Container(
          key: const ValueKey('sankalpa-hero-card'),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: onCooldown
                ? (isDark ? const Color(0xFF14261B) : const Color(0xFFEAF7EE))
                : (isDark
                      ? AtmaColors.surfaceDark.withValues(alpha: 0.80)
                      : AtmaColors.surfaceLight.withValues(alpha: 0.88)),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const DipaIcon(size: 38),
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
                        const SizedBox(height: 2),
                        AtmaText(
                          onCooldown
                              ? 'Next triad in ${_cooldownRemainingLabel(sankalpa.now)}'
                              : '1 Easy · 1 Medium · 1 Hard',
                          translate: !onCooldown,
                          style: TextStyle(
                            fontSize: 12,
                            color: onCooldown ? claimedGreen : subtitleColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  DipaRewardAmount(
                    amount: triadReward,
                    color: onCooldown ? claimedGreen : accent,
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 3-Step Triad Progress Bar
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: List.generate(3, (i) {
                        final done = onCooldown || i < completedCount;
                        return Expanded(
                          child: Container(
                            height: 5,
                            margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: done
                                  ? (onCooldown ? claimedGreen : accent)
                                  : (isDark
                                        ? const Color(0xFF34261E)
                                        : const Color(0xFFE5DCD0)),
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

              if (onCooldown) ...[
                const SizedBox(height: 10),
                Row(
                  key: const ValueKey('sankalpa-cooldown-banner'),
                  children: [
                    Icon(Icons.schedule_rounded, size: 15, color: claimedGreen),
                    const SizedBox(width: 6),
                    Expanded(
                      child: AtmaText(
                        'Cooldown · Renews in ${_cooldownRemainingLabel(sankalpa.now)}',
                        translate: false,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: claimedGreen,
                        ),
                      ),
                    ),
                  ],
                ),
              ] else if (allDone) ...[
                const SizedBox(height: 12),
                AtmaFilledButton.icon(
                  key: const ValueKey('sankalpa-claim-triad'),
                  onPressed: () {
                    app.dipti.claimDailySankalpaTriad();
                  },
                  icon: const DipaIcon(size: 18, animate: false),
                  label: AtmaText(
                    '+${context.localizeNumbers('$triadReward')}',
                    translate: false,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // The 3 Active Challenge Cards (1 Easy, 1 Medium, 1 Hard)
        for (var i = 0; i < progressList.length; i++) ...[
          _SankalpaChallengeCard(
            key: ValueKey('sankalpa-daily-card-$i'),
            progress: progressList[i],
            icon: _iconForName(progressList[i].challenge.iconName),
            isDark: isDark,
            titleColor: titleColor,
            subtitleColor: subtitleColor,
            allowAction: !onCooldown,
            onActionTap: () =>
                _navigateToChallengeAction(progressList[i].challenge),
          ),
          const SizedBox(height: 10),
        ],

        const SizedBox(height: 12),

        // Tomorrow's Preview (Minimal)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(
            children: [
              Icon(Icons.wb_twilight_rounded, size: 16, color: subtitleColor),
              const SizedBox(width: 6),
              AtmaText(
                'Tomorrow',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: subtitleColor,
                ),
              ),
              const Spacer(),
              Icon(Icons.lock_clock_outlined, size: 14, color: subtitleColor),
            ],
          ),
        ),
        for (final next in sankalpa.tomorrowChallenges)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Row(
              children: [
                Icon(
                  _iconForName(next.iconName),
                  size: 16,
                  color: subtitleColor,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AtmaText(
                    next.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: subtitleColor,
                    ),
                  ),
                ),
                _DifficultyBadge(
                  difficulty: next.difficulty,
                  isDark: isDark,
                  compact: true,
                ),
                const SizedBox(width: 8),
                DipaRewardAmount(amount: next.reward),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildParayanaTab(
    BuildContext context, {
    required bool isDark,
    required Color titleColor,
    required Color subtitleColor,
  }) {
    final dipti = app.dipti;
    final sankalpa = dipti.sankalpa;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 2, 4, 12),
          child: Row(
            children: [
              Icon(Icons.lock_outline_rounded, size: 16, color: subtitleColor),
              const SizedBox(width: 8),
              Expanded(
                child: AtmaText(
                  'Whole Scripture Pārāyaṇa',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: subtitleColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 12,
                      color: subtitleColor,
                    ),
                    const SizedBox(width: 4),
                    AtmaText(
                      'Auto-unlocks',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: subtitleColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        for (final challenge in SankalpaChallenge.parayanaPool) ...[
          _SankalpaChallengeCard(
            key: ValueKey('parayana-card-${challenge.id}'),
            progress: sankalpa.progressFor(
              challenge,
              completedChallengeIds: dipti.completedChallenges,
            ),
            icon: _iconForName(challenge.iconName),
            isDark: isDark,
            titleColor: titleColor,
            subtitleColor: subtitleColor,
            // Whole Scripture challenges are locked against manual Begin button
            allowAction: false,
            forceLockedBadge: true,
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildPoolExplorerTab(
    BuildContext context, {
    required bool isDark,
    required Color titleColor,
    required Color subtitleColor,
  }) {
    final dipti = app.dipti;
    final sankalpa = dipti.sankalpa;
    final allChallenges = SankalpaChallenge.dailyPool.where((c) {
      if (_selectedDifficultyFilter == null) return true;
      return c.difficulty == _selectedDifficultyFilter;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        // Minimal Difficulty Filter Pills
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterPill(
                label: 'All',
                selected: _selectedDifficultyFilter == null,
                color: AtmaColors.accent(context),
                isDark: isDark,
                onTap: () => setState(() => _selectedDifficultyFilter = null),
              ),
              const SizedBox(width: 8),
              for (final diff in SankalpaDifficulty.values) ...[
                _FilterPill(
                  label: diff.label,
                  selected: _selectedDifficultyFilter == diff,
                  color: _DifficultyBadge.colorFor(diff, isDark),
                  isDark: isDark,
                  onTap: () => setState(() => _selectedDifficultyFilter = diff),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        for (final challenge in allChallenges) ...[
          _SankalpaChallengeCard(
            key: ValueKey('pool-card-${challenge.id}'),
            progress: sankalpa.progressFor(
              challenge,
              completedChallengeIds: dipti.completedChallenges,
            ),
            icon: _iconForName(challenge.iconName),
            isDark: isDark,
            titleColor: titleColor,
            subtitleColor: subtitleColor,
            // Challenge pool items are locked; cannot manually click Begin
            allowAction: false,
            forceLockedBadge: true,
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.color,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: isDark ? 0.22 : 0.14)
              : (isDark
                    ? AtmaColors.elevatedDark.withValues(alpha: 0.72)
                    : AtmaColors.surfaceLight.withValues(alpha: 0.84)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: AtmaText(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected
                ? color
                : (isDark ? const Color(0xFFA5988E) : const Color(0xFF6B6560)),
          ),
        ),
      ),
    );
  }
}

class _DifficultyBadge extends StatelessWidget {
  const _DifficultyBadge({
    required this.difficulty,
    required this.isDark,
    this.compact = false,
  });

  final SankalpaDifficulty difficulty;
  final bool isDark;
  final bool compact;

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
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 7,
        vertical: compact ? 1.5 : 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.20 : 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: AtmaText(
        difficulty.label,
        style: TextStyle(
          fontSize: compact ? 9.5 : 10,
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
    this.allowAction = false,
    this.forceLockedBadge = false,
    this.onActionTap,
  });

  final SankalpaProgress progress;
  final IconData icon;
  final bool isDark;
  final Color titleColor;
  final Color subtitleColor;
  final bool allowAction;
  final bool forceLockedBadge;
  final VoidCallback? onActionTap;

  @override
  Widget build(BuildContext context) {
    final challenge = progress.challenge;
    final completed = progress.isCompleted;
    final locked =
        !completed && (progress.isLocked || forceLockedBadge || !allowAction);
    final inProgress = !completed && !locked && progress.current > 0;
    final accent = AtmaColors.accent(context);
    final claimedGreen = isDark
        ? const Color(0xFF66BB6A)
        : const Color(0xFF2E7D32);

    final stateColor = completed
        ? claimedGreen
        : locked
        ? subtitleColor
        : accent;
    final cardBg = completed
        ? (isDark ? const Color(0xFF14261B) : const Color(0xFFEAF7EE))
        : (isDark
              ? AtmaColors.surfaceDark.withValues(alpha: 0.78)
              : AtmaColors.surfaceLight.withValues(alpha: 0.88));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: stateColor.withValues(alpha: isDark ? 0.20 : 0.12),
                ),
                child: Icon(
                  completed
                      ? Icons.check_rounded
                      : locked
                      ? Icons.lock_outline_rounded
                      : icon,
                  size: 18,
                  color: stateColor,
                ),
              ),
              const SizedBox(width: 11),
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
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: subtitleColor.withValues(
                              alpha: isDark ? 0.16 : 0.10,
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: AtmaText(
                            completed ? 'Done' : challenge.categoryTag,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: completed ? claimedGreen : subtitleColor,
                            ),
                          ),
                        ),
                        if (locked)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.lock_rounded,
                                size: 11,
                                color: subtitleColor,
                              ),
                              const SizedBox(width: 3),
                              Flexible(
                                child: AtmaText(
                                  progress.lockReason ?? 'Locked',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: subtitleColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    AtmaText(
                      challenge.title,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: locked
                            ? titleColor.withValues(alpha: 0.78)
                            : titleColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    AtmaText(
                      challenge.description,
                      style: TextStyle(fontSize: 11.5, color: subtitleColor),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              DipaRewardAmount(
                amount: challenge.reward,
                color: completed ? claimedGreen : accent,
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Compact progress bar + step count + optional action pill
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: completed ? 1.0 : progress.fraction,
                    minHeight: 4.5,
                    color: completed ? claimedGreen : stateColor,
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
                  color: completed ? claimedGreen : subtitleColor,
                ),
              ),
              if (allowAction &&
                  !completed &&
                  !locked &&
                  onActionTap != null) ...[
                const SizedBox(width: 8),
                InkWell(
                  onTap: onActionTap,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.22 : 0.13),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AtmaText(
                          inProgress ? 'Continue' : 'Begin',
                          style: TextStyle(
                            fontSize: 11,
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
