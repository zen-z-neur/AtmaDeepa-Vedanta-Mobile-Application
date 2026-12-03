import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../ui_components.dart';

/// A highlight bullet shown beneath each onboarding page description.
class OnboardingPoint {
  const OnboardingPoint(this.icon, this.label, [this.detail]);

  final IconData icon;
  final String label;
  final String? detail;
}

/// Content model for a single page of the editorial onboarding tour.
class OnboardingPageData {
  const OnboardingPageData({
    required this.id,
    required this.sanskrit,
    required this.eyebrow,
    required this.headline,
    required this.body,
    required this.points,
  });

  final String id;
  final String sanskrit;
  final String eyebrow;
  final String headline;
  final String body;
  final List<OnboardingPoint> points;
}

/// Ordered pages introducing ĀtmaDīpa's major capabilities.
const onboardingPages = <OnboardingPageData>[
  OnboardingPageData(
    id: 'intro',
    sanskrit: 'स्वागतम्',
    eyebrow: 'WELCOME',
    headline: 'A quiet place to study Vedanta',
    body:
        'Read the source texts, ask questions, practise daily and walk with fellow seekers, all in one calm space.',
    points: [
      OnboardingPoint(
        Icons.translate_rounded,
        'Interface in English, Hindi and Nepali',
      ),
      OnboardingPoint(
        Icons.wifi_off_rounded,
        'Scriptures stay available offline',
      ),
      OnboardingPoint(
        Icons.spa_outlined,
        'Made for slow, daily study',
      ),
    ],
  ),
  OnboardingPageData(
    id: 'read',
    sanskrit: 'स्वाध्यायः',
    eyebrow: 'READ',
    headline: 'The texts, as they were written',
    body:
        'Upaniṣads, the Bhagavad Gītā, the Brahma Sūtras and classic prakaraṇa texts. Each verse comes with transliteration, word meanings and commentary.',
    points: [
      OnboardingPoint(
        Icons.view_agenda_outlined,
        'Arrange verse layers your way',
      ),
      OnboardingPoint(
        Icons.translate_outlined,
        'Sanskrit vocabulary with roots',
      ),
      OnboardingPoint(
        Icons.bookmark_border_rounded,
        'Bookmarks, notes and search',
      ),
    ],
  ),
  OnboardingPageData(
    id: 'listen',
    sanskrit: 'श्रवणम्',
    eyebrow: 'LISTEN',
    headline: 'Hear every verse recited',
    body:
        'Grantha Vāṇī reads the Sanskrit aloud, verse after verse, and can follow each one with its meaning in your language.',
    points: [
      OnboardingPoint(
        Icons.record_voice_over_outlined,
        'Clear Sanskrit recitation',
      ),
      OnboardingPoint(
        Icons.subtitles_outlined,
        'Meaning after each verse',
      ),
      OnboardingPoint(
        Icons.queue_music_outlined,
        'Plays a whole chapter',
      ),
    ],
  ),
  OnboardingPageData(
    id: 'ask',
    sanskrit: 'जिज्ञासा',
    eyebrow: 'ASK',
    headline: 'Ask, and be pointed to the source',
    body:
        'Acharya AI answers your questions on Vedanta and shows the verses behind each answer, so you can read them yourself.',
    points: [
      OnboardingPoint(
        Icons.format_quote_outlined,
        'Answers cite their verses',
      ),
      OnboardingPoint(
        Icons.mic_none_rounded,
        'Ask by voice or text',
      ),
      OnboardingPoint(
        Icons.menu_book_outlined,
        'Study any verse in depth',
      ),
    ],
  ),
  OnboardingPageData(
    id: 'practise',
    sanskrit: 'साधना',
    eyebrow: 'PRACTISE',
    headline: 'Practise, not only read',
    body:
        'Guided meditations, a quiet timer with bells and ambient sound, and gentle guidance for the state of mind you arrive in.',
    points: [
      OnboardingPoint(
        Icons.self_improvement_rounded,
        'Guided daily practices',
      ),
      OnboardingPoint(
        Icons.timer_outlined,
        'Timer with bells and soundscapes',
      ),
      OnboardingPoint(
        Icons.favorite_border_rounded,
        'Guidance for how you feel today',
      ),
    ],
  ),
  OnboardingPageData(
    id: 'daily',
    sanskrit: 'नित्यम्',
    eyebrow: 'EVERY DAY',
    headline: 'A small practice, every day',
    body:
        'A verse for each day, a short quiz, a sankalpa to keep and a streak that honours your effort. Dīpas earned along the way power Acharya AI and recitation.',
    points: [
      OnboardingPoint(
        Icons.wb_twilight_rounded,
        'Verse of the day',
      ),
      OnboardingPoint(
        Icons.quiz_outlined,
        'Daily quiz and sankalpa',
      ),
      OnboardingPoint(
        Icons.local_fire_department_outlined,
        'Streaks, milestones and Dīpas',
      ),
    ],
  ),
  OnboardingPageData(
    id: 'sangha',
    sanskrit: 'सङ्घः',
    eyebrow: 'TOGETHER',
    headline: 'Walk the path with others',
    body:
        'Join study circles, talk through verses, keep streaks together and open private rooms with friends you invite.',
    points: [
      OnboardingPoint(
        Icons.forum_outlined,
        'Circles and discussions',
      ),
      OnboardingPoint(
        Icons.lock_outline_rounded,
        'Private rooms by invitation',
      ),
      OnboardingPoint(
        Icons.shield_outlined,
        'Moderated and respectful',
      ),
    ],
  ),
  OnboardingPageData(
    id: 'ready',
    sanskrit: 'आरम्भः',
    eyebrow: 'BEGIN',
    headline: 'Ready when you are',
    body:
        'Sign in to keep your progress in sync, or continue as a guest. Either way, the scriptures work offline.',
    points: [
      OnboardingPoint(
        Icons.cloud_sync_outlined,
        'Sync across devices',
        'Bookmarks, notes and progress are backed up when you sign in.',
      ),
      OnboardingPoint(
        Icons.notifications_none_rounded,
        'Reminders, only if you want them',
        'We ask before sending any. Change them anytime in Settings.',
      ),
      OnboardingPoint(
        Icons.lock_outline_rounded,
        'Private by default',
        'Your notes and reading history stay with your account.',
      ),
    ],
  ),
];

/// Minimal, modern editorial onboarding tour highlighting ĀtmaDīpa's major
/// capabilities without visual clutter.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.app});

  final AppController app;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pages = PageController();
  int _selected = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _previousPage() {
    if (_selected <= 0) return;
    final target = _selected - 1;
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(target);
    } else {
      _pages.animateToPage(
        target,
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _nextPage() {
    if (_selected >= onboardingPages.length - 1) {
      widget.app.completeOnboarding();
      return;
    }
    final target = _selected + 1;
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(target);
    } else {
      _pages.animateToPage(
        target,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    }
  }

  String _stepSemanticsLabel(BuildContext context, int step, int total) {
    return switch (context.appLanguage) {
      AppLanguage.english => 'Step $step of $total',
      AppLanguage.hindi || AppLanguage.nepali => 'चरण $step / $total',
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasBg = isDark ? AtmaColors.canvasDark : AtmaColors.canvasLight;
    final primaryInk = isDark
        ? AtmaColors.textPrimaryDark
        : AtmaColors.textPrimaryLight;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final isLast = _selected == onboardingPages.length - 1;
    final brandLabel = context.appLanguage == AppLanguage.english
        ? 'ĀtmaDīpa'
        : 'आत्मदीप';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: canvasBg,
            systemNavigationBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
          ),
      child: PopScope(
        canPop: _selected == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _previousPage();
        },
        child: Scaffold(
          backgroundColor: canvasBg,
          body: DecoratedBox(
            decoration: BoxDecoration(
              gradient: AtmaColors.backgroundGradient(context),
            ),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              builder: (context, opacity, child) =>
                  Opacity(opacity: opacity, child: child),
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 12, 12, 0),
                      child: Row(
                        children: [
                          Image.asset(
                            'assets/branding/logo_mark_transparent.webp',
                            width: 26,
                            height: 26,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: AtmaText(
                              brandLabel,
                              translate: false,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.2,
                                color: primaryInk,
                              ),
                            ),
                          ),
                          AnimatedOpacity(
                            opacity: isLast ? 0 : 1,
                            duration: reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 200),
                            child: IgnorePointer(
                              ignoring: isLast,
                              child: TextButton(
                                onPressed: widget.app.completeOnboarding,
                                child: const AtmaText('Skip'),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
                      child: Semantics(
                        label: _stepSemanticsLabel(
                          context,
                          _selected + 1,
                          onboardingPages.length,
                        ),
                        child: AnimatedBuilder(
                          animation: _pages,
                          builder: (context, _) {
                            final page =
                                _pages.hasClients &&
                                    _pages.position.hasContentDimensions
                                ? (_pages.page ?? _selected.toDouble())
                                : _selected.toDouble();
                            return Row(
                              children: [
                                for (
                                  var i = 0;
                                  i < onboardingPages.length;
                                  i++
                                )
                                  Expanded(
                                    child: Container(
                                      height: 2,
                                      margin: EdgeInsets.only(
                                        right: i < onboardingPages.length - 1
                                            ? 4
                                            : 0,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AtmaColors.line(context),
                                        borderRadius: BorderRadius.circular(1),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: FractionallySizedBox(
                                        alignment:
                                            AlignmentDirectional.centerStart,
                                        widthFactor: (page - i + 1).clamp(
                                          0.0,
                                          1.0,
                                        ),
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            color: AtmaColors.accent(context),
                                            borderRadius: BorderRadius.circular(
                                              1,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                    Expanded(
                      child: PageView.builder(
                        controller: _pages,
                        itemCount: onboardingPages.length,
                        onPageChanged: (i) {
                          setState(() => _selected = i);
                          HapticFeedback.selectionClick();
                        },
                        itemBuilder: (context, index) => _OnboardingPage(
                          data: onboardingPages[index],
                          index: index,
                          controller: _pages,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              AnimatedOpacity(
                                opacity: _selected > 0 ? 1 : 0,
                                duration: reduceMotion
                                    ? Duration.zero
                                    : const Duration(milliseconds: 200),
                                child: IgnorePointer(
                                  ignoring: _selected == 0,
                                  child: SizedBox(
                                    width: 48,
                                    height: 48,
                                    child: IconButton(
                                      onPressed: _previousPage,
                                      tooltip: context.tr('Back'),
                                      icon: Icon(
                                        Icons.arrow_back_rounded,
                                        size: 20,
                                        color: primaryInk,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: SizedBox(
                                  height: 52,
                                  child: AtmaFilledButton(
                                    onPressed: _nextPage,
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Flexible(
                                          child: AtmaText(
                                            isLast
                                                ? 'Begin your journey'
                                                : 'Continue',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        const Icon(
                                          Icons.arrow_forward_rounded,
                                          size: 18,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (isLast) ...[
                            const SizedBox(height: 10),
                            AtmaText(
                              'You can replay this tour from Settings.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: AtmaColors.muted(context),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.data,
    required this.index,
    required this.controller,
  });

  final OnboardingPageData data;
  final int index;
  final PageController controller;

  Widget _emblemForPage(String id, Color accent) {
    return switch (id) {
      'intro' || 'ready' => Image.asset(
        'assets/branding/logo_mark_transparent.webp',
        width: 56,
        height: 56,
        fit: BoxFit.contain,
      ),
      'read' => Icon(Icons.auto_stories_outlined, size: 36, color: accent),
      'listen' => Icon(Icons.graphic_eq_rounded, size: 36, color: accent),
      'ask' => Icon(Icons.auto_awesome_outlined, size: 36, color: accent),
      'practise' => Icon(
        Icons.self_improvement_rounded,
        size: 36,
        color: accent,
      ),
      'daily' => Icon(Icons.wb_twilight_rounded, size: 36, color: accent),
      'sangha' => Icon(Icons.groups_outlined, size: 36, color: accent),
      _ => Icon(Icons.auto_stories_outlined, size: 36, color: accent),
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryInk = isDark
        ? AtmaColors.textPrimaryDark
        : AtmaColors.textPrimaryLight;
    final accent = AtmaColors.accent(context);
    final muted = AtmaColors.muted(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: 96,
                height: 96,
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      width: 120,
                      height: 120,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            colors: [
                              accent.withValues(alpha: isDark ? 0.20 : 0.14),
                              accent.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                    _emblemForPage(data.id, accent),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  data.sanskrit,
                  style: AtmaType.scripture(
                    size: 16,
                    color: accent,
                    weight: FontWeight.w600,
                  ),
                ),
                if (context.appLanguage == AppLanguage.english)
                  AtmaText(
                    '·  ${data.eyebrow}',
                    translate: false,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.8,
                      color: muted,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Semantics(
              header: true,
              child: AtmaText(
                data.headline,
                style: TextStyle(
                  fontSize: constraints.maxWidth < 360 ? 28 : 34,
                  fontWeight: FontWeight.w300,
                  height: 1.15,
                  letterSpacing: -0.5,
                  color: primaryInk,
                ),
              ),
            ),
            const SizedBox(height: 14),
            AtmaText(
              data.body,
              style: TextStyle(
                fontSize: 15.5,
                height: 1.65,
                color: muted,
              ),
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final point in data.points)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      gradient: LinearGradient(
                        colors: [
                          AtmaColors.tint(context),
                          AtmaColors.tint(context).withValues(
                            alpha: isDark ? 0.55 : 0.65,
                          ),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(point.icon, size: 14, color: accent),
                        const SizedBox(width: 7),
                        Flexible(
                          child: AtmaText(
                            point.label,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: primaryInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        );

        return AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final page =
                controller.hasClients && controller.position.hasContentDimensions
                ? (controller.page ?? index.toDouble())
                : index.toDouble();
            final delta = index - page;
            final t = (1 - delta.abs()).clamp(0.0, 1.0);
            final opacity = 0.20 + 0.80 * Curves.easeOut.transform(t);

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: math.max(0, constraints.maxHeight - 40),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Transform.translate(
                      offset: Offset(delta * 28, 0),
                      child: Opacity(opacity: opacity, child: content),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
