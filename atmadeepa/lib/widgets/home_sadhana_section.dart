import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/sadhana_journey.dart';
import '../services/sadhana_practices_data.dart';
import '../ui_components.dart';
import 'access_notice.dart';
import 'sadhana_atmosphere.dart';

class HomeSadhanaSection extends StatelessWidget {
  const HomeSadhanaSection({
    super.key,
    required this.app,
    required this.practice,
    required this.isRandom,
    required this.onShuffle,
    required this.onResetToToday,
  });

  final AppController app;
  final SadhanaPractice practice;
  final bool isRandom;
  final VoidCallback onShuffle;
  final VoidCallback onResetToToday;

  @override
  Widget build(BuildContext context) {
    final outerAccent = AtmaColors.accent(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: SectionLabel(
                isRandom ? 'RANDOM PRACTICE' : "TODAY'S PRACTICE",
              ),
            ),
            if (isRandom)
              IconButton(
                key: const ValueKey('home-practice-today-btn'),
                tooltip: context.tr("Today's Practice"),
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.today_rounded, size: 19, color: outerAccent),
                onPressed: onResetToToday,
              ),
            IconButton(
              key: const ValueKey('home-practice-shuffle-btn'),
              tooltip: context.tr('Random Practice'),
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.shuffle_rounded, size: 19, color: outerAccent),
              onPressed: onShuffle,
            ),
          ],
        ),
        Builder(builder: _practicePortalCard),
      ],
    );
  }

  Widget _practicePortalCard(BuildContext context) {
    final lang = context.appLanguage;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final doneToday =
        !app.isLimitedAccessMode && app.isSadhanaDoneToday(practice.id);
    final repeatCount = app.sadhanaCountFor(practice.id);
    final durationStr = switch (lang) {
      AppLanguage.english =>
        '${context.localizeNumbers(practice.durationMinutes)} min',
      AppLanguage.hindi || AppLanguage.nepali =>
        '${context.localizeNumbers(practice.durationMinutes)} मि.',
    };
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;

    final inkColor = isDark ? const Color(0xFFFFF6EE) : const Color(0xFF1E1008);
    final mutedColor = isDark
        ? SadhanaPalette.muted
        : const Color(0xFF6B4E3B);
    final accentColor = isDark ? SadhanaPalette.gold : primary;
    final softAccentColor = isDark
        ? SadhanaPalette.goldSoft
        : const Color(0xFF8C4A22);
    final sageColor = isDark ? SadhanaPalette.sage : const Color(0xFF3E6B48);

    return Container(
      key: const ValueKey('home-daily-practice-card'),
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF381F15), Color(0xFF26130B)]
              : const [Color(0xFFFFF1E5), Color(0xFFF9D8C2)],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 380),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.025),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: SizedBox(
          key: ValueKey('home-sadhana-portal-${practice.id}-$doneToday'),
          width: double.infinity,
          child: Stack(
            children: [
              Positioned(
                right: 10,
                bottom: 2,
                child: IgnorePointer(
                  child: SadhanaMeditatingSilhouette(
                    key: ValueKey('home-silhouette-${practice.id}'),
                    size: 124,
                    opacity: largeText ? 0.35 : 0.94,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SadhanaLotusEmblem(size: 16, showAura: false),
                            const SizedBox(width: 6),
                            Flexible(
                              child: AtmaText(
                                practice.category.labelFor(lang).toUpperCase(),
                                translate: false,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.1,
                                  color: accentColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text('·', style: TextStyle(color: mutedColor)),
                        AtmaText(
                          durationStr,
                          translate: false,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: mutedColor,
                          ),
                        ),
                        if (doneToday) ...[
                          Text('·', style: TextStyle(color: mutedColor)),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                size: 13,
                                color: sageColor,
                              ),
                              const SizedBox(width: 4),
                              AtmaText(
                                'Done today',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: sageColor,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 10),
                    AtmaText(
                      practice.titleFor(lang),
                      translate: false,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        height: 1.28,
                        color: inkColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: EdgeInsets.only(right: largeText ? 8 : 114),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (doneToday)
                            AtmaText(
                              practice.category.carryIntoDay,
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.48,
                                color: mutedColor,
                              ),
                            )
                          else
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                AtmaText(
                                  practice.sourceRefFor(lang),
                                  translate: false,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: softAccentColor,
                                  ),
                                ),
                                if (repeatCount > 0)
                                  AtmaText(
                                    '· ${switch (lang) {
                                      AppLanguage.english => '${context.localizeNumbers(repeatCount)}× practiced',
                                      AppLanguage.hindi => '${context.localizeNumbers(repeatCount)} बार अभ्यासरत',
                                      AppLanguage.nepali => '${context.localizeNumbers(repeatCount)} पटक अभ्यास',
                                    }}',
                                    translate: false,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: sageColor,
                                    ),
                                  ),
                              ],
                            ),
                          const SizedBox(height: 16),
                          AtmaFilledButton.icon(
                            key: const ValueKey('home-practice-begin-btn'),
                            style: FilledButton.styleFrom(
                              shape: const StadiumBorder(),
                            ),
                            onPressed: () {
                              if (app.isLimitedAccessMode) {
                                showFeatureUnavailableSheet(
                                  context: context,
                                  app: app,
                                  feature: RestrictedFeature.sadhana,
                                );
                                return;
                              }
                              app.go(Destination.sadhana, id: practice.id);
                            },
                            icon: const Icon(
                              Icons.self_improvement_rounded,
                              size: 18,
                            ),
                            label: AtmaText(
                              doneToday
                                  ? 'Revisit this practice'
                                  : 'Begin Practice',
                            ),
                          ),
                          const SizedBox(height: 2),
                          TextButton.icon(
                            key: const ValueKey('home-practice-explore-btn'),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 4,
                              ),
                            ),
                            onPressed: () {
                              if (app.isLimitedAccessMode) {
                                showFeatureUnavailableSheet(
                                  context: context,
                                  app: app,
                                  feature: RestrictedFeature.sadhana,
                                );
                                return;
                              }
                              app.go(Destination.sadhana);
                            },
                            icon: Icon(
                              Icons.explore_outlined,
                              size: 15,
                              color: accentColor,
                            ),
                            label: AtmaText(
                              'Explore Practices',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: accentColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
