import 'dart:async';

import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../quiz/daily_quiz_service.dart';
import '../quiz/quiz_copy.dart';
import '../ui_components.dart';
import 'dipa_widgets.dart';
import 'reward_entry.dart';

/// Visually differentiated Daily Quiz card shared by Home and Dipa Offerings.
///
/// Clearly distinguishes between:
/// 1. Claimed (Emerald/Sage Green completed card with check badge)
/// 2. Completed & Ready to Claim (Warm glowing amber highlight with Claim badge)
/// 3. In Progress / Unstarted (Clean contemplative surface with question count)
class DailyQuizCard extends StatefulWidget {
  const DailyQuizCard({super.key, required this.app});
  final AppController app;

  @override
  State<DailyQuizCard> createState() => _DailyQuizCardState();
}

class _DailyQuizCardState extends State<DailyQuizCard>
    with WidgetsBindingObserver {
  Timer? _midnight;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _schedule();
  }

  void _schedule() {
    _midnight?.cancel();
    final now = DateTime.now();
    _midnight = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      () {
        if (mounted) setState(() {});
        _schedule();
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() {});
      _schedule();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnight?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.app.dipti,
    builder: (context, _) {
      final quiz = widget.app.dipti.quiz;
      final lang = context.appLanguage;
      String copy(String text) => quizCopy(lang, text);
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final accent = AtmaColors.accent(context);

      final isComplete = quiz.todayComplete;
      final isClaimed = quiz.todayRewardClaimed;
      final isReadyToClaim = isComplete && !isClaimed;
      final answered = quiz.todayAnswered;

      final status = isComplete
          ? 'Completed'
          : answered > 0
          ? 'Resume'
          : 'Start';

      final claimedGreen = isDark
          ? const Color(0xFF66BB6A)
          : const Color(0xFF2E7D32);
      final readyAmber = isDark
          ? const Color(0xFFFFB74D)
          : const Color(0xFFD97706);

      final List<Color> cardGradient;
      final Color stateAccent;
      final String badgeText;

      if (isClaimed) {
        cardGradient = isDark
            ? const [Color(0xFF182C1E), Color(0xFF111F15)]
            : const [Color(0xFFE8F5EC), Color(0xFFDDF0E3)];
        stateAccent = claimedGreen;
        badgeText = copy('Reward claimed');
      } else if (isReadyToClaim) {
        cardGradient = isDark
            ? const [Color(0xFF362113), Color(0xFF24160D)]
            : const [Color(0xFFFFF3E4), Color(0xFFFDE6CB)];
        stateAccent = readyAmber;
        badgeText = copy('Ready to claim');
      } else {
        cardGradient = isDark
            ? const [AtmaColors.elevatedDark, AtmaColors.surfaceDark]
            : [
                AtmaColors.surfaceLight,
                AtmaColors.accentTintLight.withValues(alpha: 0.60),
              ];
        stateAccent = accent;
        badgeText = copy(status);
      }

      final titleColor = isDark
          ? AtmaColors.textPrimaryDark
          : AtmaColors.textPrimaryLight;
      final subtitleColor = AtmaColors.muted(context);

      return Semantics(
        label:
            '${copy('Daily quiz')}, ${copy(status)}, ${copy('${DailyQuizService.perfectReward} Dipas for 3/3')}',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: const ValueKey('daily-quiz-entry'),
            borderRadius: BorderRadius.circular(18),
            onTap: () => widget.app.go(Destination.dailyQuiz),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: cardGradient,
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: stateAccent.withValues(
                        alpha: isDark ? 0.22 : 0.13,
                      ),
                    ),
                    child: Icon(
                      isClaimed
                          ? Icons.verified_rounded
                          : isReadyToClaim
                          ? Icons.redeem_rounded
                          : Icons.quiz_outlined,
                      color: stateAccent,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            AtmaText(
                              copy('Daily quiz'),
                              translate: false,
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: titleColor,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: stateAccent.withValues(
                                  alpha: isDark ? 0.22 : 0.14,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: AtmaText(
                                badgeText,
                                translate: false,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: stateAccent,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        AtmaText(
                          copy('3 questions'),
                          translate: false,
                          style: TextStyle(
                            fontSize: 12,
                            color: isClaimed ? stateAccent : subtitleColor,
                            fontWeight: isClaimed
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                        if (!isComplete && answered > 0) ...[
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: answered / 3,
                              minHeight: 4,
                              color: stateAccent,
                              backgroundColor: stateAccent.withValues(
                                alpha: 0.15,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (isReadyToClaim && widget.app.auth.isAuthenticated)
                    AtmaFilledButton(
                      key: const ValueKey('daily-quiz-card-claim'),
                      onPressed: () {
                        widget.app.dipti.claimQuizReward();
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AtmaColors.primaryCta,
                        foregroundColor: AtmaColors.onAction,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 7,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AtmaText(
                            '+${context.localizeNumbers('${DailyQuizService.perfectReward}')}',
                            translate: false,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const DipaIcon(size: 16, animate: false),
                        ],
                      ),
                    )
                  else ...[
                    DipaRewardAmount(
                      amount: DailyQuizService.perfectReward,
                      color: isClaimed ? claimedGreen : stateAccent,
                    ),
                    if (isClaimed)
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: Icon(
                          Icons.check_rounded,
                          color: claimedGreen,
                          size: 18,
                        ),
                      ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: isClaimed ? claimedGreen : subtitleColor,
                      size: 20,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
