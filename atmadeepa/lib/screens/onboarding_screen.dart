import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../ui_components.dart';

/// A concise highlight row shown beneath each onboarding page description.
class OnboardingPoint {
  const OnboardingPoint(this.icon, this.label, [this.detail]);

  final IconData icon;
  final String label;
  final String? detail;
}

/// Content model for a single page of the minimal editorial onboarding flow.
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

/// Four focused, product-led onboarding pages replacing the legacy 8-slide deck.
const onboardingPages = <OnboardingPageData>[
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
        Icons.wifi_off_rounded,
        'Scriptures stay available offline',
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
    ],
  ),
  OnboardingPageData(
    id: 'practise',
    sanskrit: 'साधना',
    eyebrow: 'PRACTISE',
    headline: 'A small practice, every day',
    body:
        'Guided meditations, a quiet timer with bells and ambient sound, and gentle guidance for the state of mind you arrive in.',
    points: [
      OnboardingPoint(
        Icons.self_improvement_rounded,
        'Guided daily practices',
      ),
      OnboardingPoint(
        Icons.cloud_sync_outlined,
        'Sync across devices',
      ),
    ],
  ),
];

Color _editorialInk(bool isDark) =>
    isDark ? const Color(0xFFF4EDE6) : const Color(0xFF1C1613);

Color _editorialMuted(bool isDark) =>
    isDark ? const Color(0xFFA89C93) : const Color(0xFF6B5E56);

Color _editorialSurface(bool isDark) =>
    isDark ? const Color(0xFF1A120E) : const Color(0xFFFFFDFB);

Color _editorialHairline(bool isDark) => isDark
    ? AtmaColors.outlineDark.withValues(alpha: 0.45)
    : AtmaColors.outlineLight.withValues(alpha: 0.85);

/// Minimal, modern product-led editorial onboarding experience.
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
        curve: const Cubic(0.16, 1.0, 0.3, 1.0),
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
        curve: const Cubic(0.16, 1.0, 0.3, 1.0),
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
    final primaryInk = _editorialInk(isDark);
    final mutedInk = _editorialMuted(isDark);
    final hairline = _editorialHairline(isDark);
    final accent = AtmaColors.accent(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final isLast = _selected == onboardingPages.length - 1;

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
          body: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
            builder: (context, opacity, child) =>
                Opacity(opacity: opacity, child: child),
            child: SafeArea(
              child: Column(
                children: [
                  // Minimal top bar: tabular step index on left, quiet Skip on right
                  Padding(
                    padding: const EdgeInsets.fromLTRB(28, 12, 16, 0),
                    child: Row(
                      children: [
                        Semantics(
                          label: _stepSemanticsLabel(
                            context,
                            _selected + 1,
                            onboardingPages.length,
                          ),
                          child: ExcludeSemantics(
                            child: Text(
                              '0${_selected + 1} / 0${onboardingPages.length}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.0,
                                color: mutedInk.withValues(alpha: 0.78),
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                        AnimatedOpacity(
                          opacity: isLast ? 0 : 1,
                          duration: reduceMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 200),
                          child: IgnorePointer(
                            ignoring: isLast,
                            child: TextButton(
                              onPressed: widget.app.completeOnboarding,
                              style: TextButton.styleFrom(
                                foregroundColor: mutedInk,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                              ),
                              child: const AtmaText(
                                'Skip',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Editorial pages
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

                  // Minimal dot indicator + thumb-zone navigation
                  Padding(
                    padding: const EdgeInsets.fromLTRB(28, 6, 28, 22),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Restrained pill-dot progress indicator
                          AnimatedBuilder(
                            animation: _pages,
                            builder: (context, _) {
                              final page =
                                  _pages.hasClients &&
                                      _pages.position.hasContentDimensions
                                  ? (_pages.page ?? _selected.toDouble())
                                  : _selected.toDouble();
                              return Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  for (
                                    var i = 0;
                                    i < onboardingPages.length;
                                    i++
                                  ) ...[
                                    Builder(
                                      builder: (_) {
                                        final active =
                                            (1 - (page - i).abs()).clamp(
                                              0.0,
                                              1.0,
                                            );
                                        return Container(
                                          height: 4,
                                          width: 5 + (15 * active),
                                          margin: const EdgeInsets.symmetric(
                                            horizontal: 3.5,
                                          ),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              2,
                                            ),
                                            color: Color.lerp(
                                              hairline,
                                              accent,
                                              active,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 18),

                          // Back + Primary CTA
                          Row(
                            children: [
                              AnimatedSize(
                                duration: reduceMotion
                                    ? Duration.zero
                                    : const Duration(milliseconds: 220),
                                curve: Curves.easeOutCubic,
                                child: _selected > 0
                                    ? Padding(
                                        padding: const EdgeInsets.only(
                                          right: 12,
                                        ),
                                        child: SizedBox(
                                          width: 52,
                                          height: 52,
                                          child: Material(
                                            color: Colors.transparent,
                                            child: InkWell(
                                              onTap: _previousPage,
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              child: Tooltip(
                                                message: context.tr('Back'),
                                                child: Container(
                                                  decoration: BoxDecoration(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          14,
                                                        ),
                                                    border: Border.all(
                                                      color: hairline,
                                                      width: 1,
                                                    ),
                                                  ),
                                                  alignment: Alignment.center,
                                                  child: Icon(
                                                    Icons.arrow_back_rounded,
                                                    size: 19,
                                                    color: primaryInk,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      )
                                    : const SizedBox.shrink(),
                              ),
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
                                color: mutedInk.withValues(alpha: 0.8),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryInk = _editorialInk(isDark);
    final mutedInk = _editorialMuted(isDark);
    final accent = AtmaColors.accent(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 560;

        return AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final page =
                controller.hasClients && controller.position.hasContentDimensions
                ? (controller.page ?? index.toDouble())
                : index.toDouble();
            final delta = index - page;
            final t = (1 - delta.abs()).clamp(0.0, 1.0);
            final opacity = 0.25 + 0.75 * Curves.easeOut.transform(t);

            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: 28,
                vertical: compact ? 12 : 20,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: math.max(0, constraints.maxHeight - 40),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Opacity(
                      opacity: opacity,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Product-led minimal preview card with subtle depth parallax
                          Transform.translate(
                            offset: Offset(delta * 16, 0),
                            child: _OnboardingPreviewSurface(
                              id: data.id,
                              isDark: isDark,
                              primaryInk: primaryInk,
                              mutedInk: mutedInk,
                              accent: accent,
                            ),
                          ),
                          SizedBox(height: compact ? 22 : 30),

                          // Editorial text block
                          Transform.translate(
                            offset: Offset(delta * 28, 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Quiet Sanskrit chapter marker
                                Text(
                                  data.sanskrit,
                                  style: AtmaType.scripture(
                                    size: 15,
                                    color: accent,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),

                                // Refined editorial headline
                                Semantics(
                                  header: true,
                                  child: AtmaText(
                                    data.headline,
                                    style: TextStyle(
                                      fontSize: constraints.maxWidth < 360
                                          ? 24
                                          : 28,
                                      fontWeight: FontWeight.w500,
                                      height: 1.2,
                                      letterSpacing: -0.4,
                                      color: primaryInk,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // Calm readable body copy
                                AtmaText(
                                  data.body,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    height: 1.6,
                                    color: mutedInk,
                                  ),
                                ),
                                const SizedBox(height: 18),

                                // Quiet, unadorned highlights (no gradient pills)
                                for (final point in data.points)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        Icon(
                                          point.icon,
                                          size: 15,
                                          color: accent.withValues(alpha: 0.9),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: AtmaText(
                                            point.label,
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w500,
                                              height: 1.4,
                                              color: primaryInk.withValues(
                                                alpha: 0.88,
                                              ),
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
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Minimal, flat-hairline product previews showing real Vedantic utility
/// instead of generic Material icon circles.
class _OnboardingPreviewSurface extends StatelessWidget {
  const _OnboardingPreviewSurface({
    required this.id,
    required this.isDark,
    required this.primaryInk,
    required this.mutedInk,
    required this.accent,
  });

  final String id;
  final bool isDark;
  final Color primaryInk;
  final Color mutedInk;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final surface = _editorialSurface(isDark);
    final hairline = _editorialHairline(isDark);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: hairline, width: 1),
      ),
      child: switch (id) {
        'read' => _buildVersePreview(hairline),
        'listen' => _buildRecitationPreview(hairline),
        'ask' => _buildAcharyaPreview(hairline),
        'practise' => _buildPracticePreview(hairline),
        _ => _buildVersePreview(hairline),
      },
    );
  }

  Widget _buildVersePreview(Color hairline) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AtmaText(
          'Bhagavad Gītā · 2.47',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
            color: accent,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'कर्मण्येवाधिकारस्ते मा फलेषु कदाचन',
          style: AtmaType.scripture(
            size: 16.5,
            height: 1.65,
            color: primaryInk,
            weight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 14),
        Container(height: 1, color: hairline),
        const SizedBox(height: 12),
        Wrap(
          spacing: 14,
          runSpacing: 6,
          children: [
            _WordGloss(
              sanskrit: 'कर्मणि',
              meaningKey: 'in action',
              ink: primaryInk,
              muted: mutedInk,
            ),
            _WordGloss(
              sanskrit: 'अधिकारः',
              meaningKey: 'the right',
              ink: primaryInk,
              muted: mutedInk,
            ),
            _WordGloss(
              sanskrit: 'फलेषु',
              meaningKey: 'in the fruits',
              ink: primaryInk,
              muted: mutedInk,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRecitationPreview(Color hairline) {
    const barHeights = <double>[
      8,
      14,
      20,
      12,
      24,
      16,
      10,
      22,
      18,
      11,
      19,
      13,
      9,
      16,
      22,
      14,
      10,
      15,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AtmaText(
              'Grantha Vāṇī',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
                color: accent,
              ),
            ),
            Text('·', style: TextStyle(color: hairline)),
            AtmaText(
              'Īśāvāsya Upaniṣad · 1',
              style: TextStyle(fontSize: 11.5, color: mutedInk),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'ईशावास्यमिदं सर्वं यत्किञ्च जगत्यां जगत्',
          style: AtmaType.scripture(
            size: 16,
            height: 1.65,
            color: primaryInk,
            weight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: 0.12),
                border: Border.all(
                  color: accent.withValues(alpha: 0.35),
                  width: 1,
                ),
              ),
              alignment: Alignment.center,
              child: Icon(Icons.play_arrow_rounded, size: 17, color: accent),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: SizedBox(
                height: 24,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    for (var i = 0; i < barHeights.length; i++)
                      Container(
                        width: 2.2,
                        height: barHeights[i],
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(1.5),
                          color: i < 8 ? accent : hairline,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAcharyaPreview(Color hairline) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : Colors.black.withValues(alpha: 0.035),
              borderRadius: BorderRadius.circular(12),
            ),
            child: AtmaText(
              'What does “Tat tvam asi” point to?',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: primaryInk,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        AtmaText(
          'Ācārya',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
            color: accent,
          ),
        ),
        const SizedBox(height: 4),
        AtmaText(
          'To the oneness of your innermost Self with Brahman, as Uddālaka teaches Śvetaketu.',
          style: TextStyle(fontSize: 13, height: 1.5, color: mutedInk),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: hairline, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.menu_book_outlined, size: 12, color: accent),
              const SizedBox(width: 6),
              Flexible(
                child: AtmaText(
                  'Chāndogya Upaniṣad 6.8.7',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: primaryInk,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPracticePreview(Color hairline) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: AtmaText(
                'Breath awareness',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: primaryInk,
                ),
              ),
            ),
            Text(
              '05:00',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: accent,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: SizedBox(
            height: 2.5,
            child: Stack(
              children: [
                Container(color: hairline),
                FractionallySizedBox(
                  widthFactor: 0.42,
                  child: Container(color: accent),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AtmaText('Guided', style: TextStyle(fontSize: 12, color: mutedInk)),
            Text('·', style: TextStyle(color: hairline)),
            AtmaText('Timer', style: TextStyle(fontSize: 12, color: mutedInk)),
            Text('·', style: TextStyle(color: hairline)),
            AtmaText('Sound', style: TextStyle(fontSize: 12, color: mutedInk)),
            Text('·', style: TextStyle(color: hairline)),
            AtmaText(
              '12-day streak',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: accent,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _WordGloss extends StatelessWidget {
  const _WordGloss({
    required this.sanskrit,
    required this.meaningKey,
    required this.ink,
    required this.muted,
  });

  final String sanskrit;
  final String meaningKey;
  final Color ink;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          sanskrit,
          style: AtmaType.scripture(
            size: 12.5,
            color: ink,
            weight: FontWeight.w600,
          ),
        ),
        AtmaText(
          meaningKey,
          style: TextStyle(fontSize: 11.5, color: muted),
        ),
      ],
    );
  }
}
