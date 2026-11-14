import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../ui_components.dart';
import 'dipa_widgets.dart';

/// Minimal, borderless Daily Check-in strip with a horizontally slidable
/// calendar window (up to 1 week backward and 1 week forward) and manual Dipa claim.
class DailyCheckInCard extends StatefulWidget {
  const DailyCheckInCard({
    super.key,
    required this.app,
    this.onOpenStreak,
    this.onClaim,
  });

  final AppController app;
  final VoidCallback? onOpenStreak;
  final VoidCallback? onClaim;

  @override
  State<DailyCheckInCard> createState() => _DailyCheckInCardState();
}

class _DailyCheckInCardState extends State<DailyCheckInCard> {
  late final PageController _pageController;
  int _pageIndex = 1; // 0 = past week (-7..-1), 1 = current (-3..+3), 2 = next (+1..+7)

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 1);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  List<DateTime> _datesForPage(DateTime today, int page) {
    final baseOffset = switch (page) {
      0 => -7,
      1 => -3,
      _ => 1,
    };
    return List.generate(
      7,
      (i) => DateTime(today.year, today.month, today.day + baseOffset + i),
    );
  }

  String _rangeLabel(BuildContext context, List<DateTime> dates) {
    final first = dates.first;
    final last = dates.last;
    final m1 = context.tr(_months[first.month - 1]);
    final m2 = context.tr(_months[last.month - 1]);
    final d1 = context.localizeNumbers('${first.day}');
    final d2 = context.localizeNumbers('${last.day}');
    return first.month == last.month ? '$m1 $d1–$d2' : '$m1 $d1 – $m2 $d2';
  }

  void _slideTo(int target) {
    final clamped = target.clamp(0, 2);
    if (!_pageController.hasClients) {
      setState(() => _pageIndex = clamped);
      return;
    }
    _pageController.animateToPage(
      clamped,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return ListenableBuilder(
      listenable: Listenable.merge([app, app.dipti]),
      builder: (context, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final streak = app.dipti.streak;
        final now = streak.now;
        final today = DateTime(now.year, now.month, now.day);
        final claimedToday = streak.claimedToday;
        final canClaim = app.dipti.canClaimDailyCheckIn;
        final todayReward = streak.todayReward;
        final accent = AtmaColors.accent(context);

        final claimedGreen = isDark
            ? const Color(0xFF66BB6A)
            : const Color(0xFF2E7D32);
        final surfaceColor = claimedToday
            ? (isDark ? const Color(0xFF132218) : const Color(0xFFEEF7F0))
            : (isDark ? const Color(0xFF1E1612) : const Color(0xFFF8F2EA));
        final surfaceBorder = claimedToday
            ? Border.all(
                color: claimedGreen.withValues(alpha: isDark ? 0.35 : 0.25),
                width: 1,
              )
            : Border.all(
                color: isDark
                    ? const Color(0xFF64483A).withValues(alpha: 0.35)
                    : const Color(0xFFD9C6B8).withValues(alpha: 0.50),
                width: 1,
              );
        final titleColor = isDark
            ? const Color(0xFFF3ECE6)
            : const Color(0xFF1A1A1A);
        final subtitleColor = isDark
            ? const Color(0xFFA5988E)
            : const Color(0xFF756A60);

        void handleClaim() {
          if (widget.onClaim != null) {
            widget.onClaim!();
            return;
          }
          if (!streak.visitedToday && app.isOffline) {
            showMessage(
              context,
              'Connect to the internet to check in and keep your streak.',
            );
            return;
          }
          app.dipti.claimDailyCheckIn();
        }

        final visibleDates = _datesForPage(today, _pageIndex);

        return Container(
          key: const ValueKey('daily-check-in-entry'),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: surfaceColor,
            border: surfaceBorder,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Row: Icon + Title + Streak & Controls + Claim Button
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: (claimedToday ? claimedGreen : accent)
                          .withValues(alpha: isDark ? 0.20 : 0.12),
                    ),
                    child: Icon(
                      Icons.event_available_outlined,
                      size: 20,
                      color: claimedToday ? claimedGreen : accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AtmaText(
                          'Daily Check-in',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: titleColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(
                              Icons.local_fire_department_rounded,
                              size: 13,
                              color: AtmaColors.primaryDark,
                            ),
                            const SizedBox(width: 3),
                            Flexible(
                              child: AtmaText(
                                'Day ${context.localizeNumbers('${streak.count}')} Streak',
                                translate: false,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: subtitleColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (canClaim && !claimedToday)
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: const ValueKey('daily-check-in-claim'),
                        borderRadius: BorderRadius.circular(18),
                        onTap: handleClaim,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            gradient: AtmaColors.actionFill(context),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const DipaIcon(size: 15),
                              const SizedBox(width: 5),
                              AtmaText(
                                '+${context.localizeNumbers('$todayReward')}',
                                translate: false,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const AtmaText(
                                'Claim',
                                style: TextStyle(
                                  fontSize: 12,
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
                    Container(
                      key: const ValueKey('daily-check-in-claimed-badge'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: claimedGreen.withValues(
                          alpha: isDark ? 0.22 : 0.14,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: claimedGreen.withValues(
                            alpha: isDark ? 0.35 : 0.25,
                          ),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            size: 14,
                            color: claimedGreen,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '+${context.localizeNumbers('$todayReward')} Claimed',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: claimedGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),

              // Date Range Slider Bar with Chevrons
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GestureDetector(
                    key: const ValueKey('daily-checkin-prev'),
                    onTap: _pageIndex > 0
                        ? () => _slideTo(_pageIndex - 1)
                        : null,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.chevron_left_rounded,
                        size: 20,
                        color: _pageIndex > 0
                            ? subtitleColor
                            : subtitleColor.withValues(alpha: 0.25),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _rangeLabel(context, visibleDates),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: subtitleColor,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(width: 4),
                  GestureDetector(
                    key: const ValueKey('daily-checkin-next'),
                    onTap: _pageIndex < 2
                        ? () => _slideTo(_pageIndex + 1)
                        : null,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: _pageIndex < 2
                            ? subtitleColor
                            : subtitleColor.withValues(alpha: 0.25),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // Horizontally Slidable 3-Week Calendar Strip (-7 days to +7 days)
              SizedBox(
                height: 84,
                child: PageView.builder(
                  key: const ValueKey('daily-checkin-slider'),
                  controller: _pageController,
                  itemCount: 3,
                  onPageChanged: (idx) => setState(() => _pageIndex = idx),
                  itemBuilder: (context, pageIdx) {
                    final weekDates = _datesForPage(today, pageIdx);
                    return Row(
                      children: List.generate(7, (i) {
                        final date = weekDates[i];
                        final diffDays = date.difference(today).inDays;
                        final isToday = diffDays == 0;
                        final isFuture = diffDays > 0;
                        final isClaimed = app.dipti.isDateClaimed(date);
                        final weekdayLabel = _weekdays[date.weekday - 1];
                        final monthStr = context.tr(_months[date.month - 1]);
                        final dayStr = context.localizeNumbers('${date.day}');
                        final dateLabel = '$monthStr $dayStr';

                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: i < 6 ? 5 : 0),
                            child: _CalendarCheckInTile(
                              key: pageIdx == _pageIndex
                                  ? ValueKey('daily-checkin-day-${i + 1}')
                                  : null,
                              weekdayLabel: weekdayLabel,
                              dateLabel: dateLabel,
                              rewardAmount: isToday ? todayReward : 15,
                              isToday: isToday,
                              isClaimed: isClaimed,
                              isFuture: isFuture,
                              isDark: isDark,
                              accent: accent,
                              claimedGreen: claimedGreen,
                              onTap: isToday && canClaim && !claimedToday
                                  ? handleClaim
                                  : null,
                            ),
                          ),
                        );
                      }),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CalendarCheckInTile extends StatelessWidget {
  const _CalendarCheckInTile({
    super.key,
    required this.weekdayLabel,
    required this.dateLabel,
    required this.rewardAmount,
    required this.isToday,
    required this.isClaimed,
    required this.isFuture,
    required this.isDark,
    required this.accent,
    required this.claimedGreen,
    this.onTap,
  });

  final String weekdayLabel;
  final String dateLabel;
  final int rewardAmount;
  final bool isToday;
  final bool isClaimed;
  final bool isFuture;
  final bool isDark;
  final Color accent;
  final Color claimedGreen;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bg = isClaimed
        ? claimedGreen.withValues(alpha: isDark ? 0.22 : 0.14)
        : isToday
        ? accent.withValues(alpha: isDark ? 0.24 : 0.14)
        : (isDark
              ? Colors.white.withValues(alpha: 0.04)
              : Colors.black.withValues(alpha: 0.03));

    final border = isClaimed
        ? Border.all(
            color: claimedGreen.withValues(alpha: isDark ? 0.45 : 0.35),
            width: 1,
          )
        : isToday
        ? Border.all(
            color: AtmaColors.primaryCta,
            width: 1.6,
          )
        : Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.black.withValues(alpha: 0.06),
            width: 0.8,
          );

    final dayColor = isClaimed
        ? claimedGreen
        : isToday
        ? (isDark ? Colors.white : AtmaColors.primaryLight)
        : (isDark ? const Color(0xFFE6DDD5) : const Color(0xFF2B241F));

    final subColor = isClaimed
        ? claimedGreen
        : isToday
        ? accent
        : (isDark ? const Color(0xFF8C7E73) : const Color(0xFF8D8177));

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
          decoration: BoxDecoration(
            color: bg,
            border: border,
            borderRadius: BorderRadius.circular(14),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  weekdayLabel,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: subColor,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  dateLabel,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: dayColor,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 5),
                if (isClaimed)
                  Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: claimedGreen,
                  )
                else if (isToday)
                  const DipaIcon(size: 18, glow: true)
                else if (isFuture)
                  Opacity(
                    opacity: 0.55,
                    child: const DipaIcon(size: 14, glow: false),
                  )
                else
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: subColor.withValues(alpha: 0.35),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
