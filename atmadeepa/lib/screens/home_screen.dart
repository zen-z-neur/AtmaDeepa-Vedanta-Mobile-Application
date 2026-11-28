import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../content_catalog.dart';
import '../services/daily_shloka_service.dart';
import '../services/dipti_credit_service.dart';
import '../services/sadhana_practices_data.dart';
import '../services/sadhana_journey.dart';
import '../services/vedantic_concepts_data.dart';
import '../ui_components.dart';
import '../widgets/access_notice.dart';
import '../widgets/dipa_widgets.dart';
import '../widgets/home_explore_section.dart';
import '../widgets/home_sadhana_section.dart';
import '../widgets/inner_state_guidance_section.dart';
import '../widgets/notification_inbox_popup.dart';
import '../widgets/scripture_sync_card.dart';
import 'streak_screen.dart';
import '../widgets/vedantic_concept_art.dart';

String _homeCopy(
  BuildContext context, {
  required String english,
  required String hindi,
  required String nepali,
}) => switch (context.appLanguage) {
  AppLanguage.english => english,
  AppLanguage.hindi => hindi,
  AppLanguage.nepali => nepali,
};

/// An elegant, vibrant, and contemplative Home dashboard inspired by the
/// Vedapath spiritual companion model, tailored specifically for Advaita Vedanta.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.app});
  final AppController app;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  AppController get app => widget.app;
  late final ScrollController _scrollController;
  static final _scrollKey = const AppRoute(Destination.home).routeKey;

  @override
  void initState() {
    super.initState();
    // Nested carousels can share a PageStorage ancestry with the Home list.
    // Keep the vertical position in the existing session-only route storage.
    _scrollController = ScrollController(
      initialScrollOffset: app.getScrollOffset(_scrollKey),
      keepScrollOffset: false,
    )..addListener(_rememberScrollPosition);
    app.speechService.addListener(_onSpeechChange);
    unawaited(app.recordDailyAppOpen());
  }

  @override
  void dispose() {
    app.speechService.removeListener(_onSpeechChange);
    _scrollController.dispose();
    super.dispose();
  }

  void _onSpeechChange() {
    if (mounted) setState(() {});
  }

  void _rememberScrollPosition() {
    if (_scrollController.hasClients) {
      app.saveScrollOffset(_scrollKey, _scrollController.offset);
    }
  }

  Passage? _randomVerse;

  Passage _getActiveVerse(ContentCatalog catalog) {
    if (_randomVerse != null) return _randomVerse!;
    if (catalog.passages.isEmpty) return app.current;
    try {
      return DailyShlokaService.getTodaysPassage(catalog);
    } catch (_) {
      return catalog.passages.first;
    }
  }

  void _onRandomShloka() {
    try {
      final active = _getActiveVerse(app.catalog);
      final randomPassage = DailyShlokaService.getRandomPassage(
        app.catalog,
        excludeId: active.id,
      );
      setState(() {
        _randomVerse = randomPassage;
      });
    } catch (_) {}
  }

  void _onResetToToday() {
    setState(() {
      _randomVerse = null;
    });
  }

  SadhanaPractice? _randomPractice;

  SadhanaPractice _getActivePractice() {
    return _randomPractice ?? SadhanaJourney.todayPractice(app);
  }

  void _onRandomPractice() {
    final active = _getActivePractice();
    final next = SadhanaPracticesData.randomPractice(excludeId: active.id);
    setState(() {
      _randomPractice = next;
    });
  }

  void _onResetPracticeToToday() {
    setState(() {
      _randomPractice = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([app, app.auth, app.connectivity]),
      builder: (context, _) {
        final activeVerse = _getActiveVerse(app.catalog);
        final isRandom = _randomVerse != null;
        final restricted = app.isLimitedAccessMode;

        return Scaffold(
          appBar: PageHeader(
            title: _homeCopy(
              context,
              english: 'Atmadeepa',
              hindi: 'आत्मदीपः',
              nepali: 'आत्मदीपः',
            ),
            actions: [
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  StreakBalancePill(
                    app: app,
                    compact: true,
                    showCount: false,
                    onTap: restricted
                        ? () => showFeatureUnavailableSheet(
                            context: context,
                            app: app,
                            feature: RestrictedFeature.milestones,
                          )
                        : () => app.go(Destination.streak),
                  ),
                  const SizedBox(width: 2),
                  DipaBalancePill(
                    app: app,
                    compact: true,
                    showCount: false,
                    onTap: restricted
                        ? () => showFeatureUnavailableSheet(
                            context: context,
                            app: app,
                            feature: RestrictedFeature.dipa,
                          )
                        : () => showDipaOfferingsSheet(
                            context: context,
                            app: app,
                          ),
                  ),
                  const SizedBox(width: 2),
                  TopNotificationBellButton(app: app),
                  const SizedBox(width: 2),
                  _TopProfileAvatarButton(app: app),
                ],
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: ContentList(
            pageStorageKey: const PageStorageKey('home-scroll'),
            controller: _scrollController,
            cacheExtent: 1500,
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 130),
            children: [
              // 1. Warm Vedic Greeting & Rhythm Card
              _SeekerGreetingBanner(app: app),
              if (restricted) ...[
                const SizedBox(height: 6),
                AccessRestrictionBanner(app: app),
              ],
              const SizedBox(height: 14),

              // 2. Today's Sadhana (Shloka of the Day Hero)
              _KeepAliveSection(
                child: _TodaysSadhanaCard(
                  app: app,
                  verse: activeVerse,
                  isRandom: isRandom,
                  onRandomPressed: _onRandomShloka,
                  onResetPressed: _onResetToToday,
                ),
              ),
              const SizedBox(height: 14),

              // 3. Continue Reading (Pick up where you left off)
              _KeepAliveSection(child: _ResumeCard(app: app)),
              const SizedBox(height: 10),

              // A daily practice near the reading entrance, before the longer discoveries.
              HomeSadhanaSection(
                app: app,
                practice: _getActivePractice(),
                isRandom: _randomPractice != null,
                onShuffle: _onRandomPractice,
                onResetToToday: _onResetPracticeToToday,
              ),

              // 4. "What is Present?" — Vedantic Inner State & Guidance
              InnerStateWheelSection(app: app),
              const SizedBox(height: 10),

              // 5. Sacred Scriptures Bookshelf (Horizontal Carousel)
              _KeepAliveSection(child: _SacredBookshelfSection(app: app)),
              const SizedBox(height: 10),

              // 6. Classical Analogy of the Day (Vedanta Nyaya)
              _AnalogyOfTheDayCard(app: app),
              const SizedBox(height: 10),

              // 8. Library entrance and everyday study shortcuts.
              HomeExploreSection(app: app),
              const SizedBox(height: 24),

              // 10. Scripture Content Updates / Sync Status
              ScriptureSyncCard(app: app),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}

/// Circular Profile Access button for the PageHeader top-right
class _TopProfileAvatarButton extends StatelessWidget {
  const _TopProfileAvatarButton({required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app.auth,
      builder: (context, _) {
        final user = app.auth.currentUser;
        final name = (user?.displayName.trim().isNotEmpty ?? false)
            ? user!.displayName
            : 'Seeker';

        return Padding(
          padding: const EdgeInsets.only(right: 6, left: 4),
          child: Semantics(
            button: true,
            label: context.tr('Profile & Settings'),
            child: InkWell(
              onTap: () => app.go(Destination.profile),
              borderRadius: BorderRadius.circular(22),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AtmaColors.headingContrast(context)
                        .withValues(alpha: 0.65),
                    width: 1.6,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AtmaColors.accent(context).withValues(alpha: 0.18),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: SeekerAvatar(
                    avatarUrl: user?.avatarUrl,
                    displayName: name,
                    gender: user?.gender,
                    size: 34,
                    fallbackToEmblem: false,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 1. Warm Vedic Greeting — Namaskaram Seeker !
class _SeekerGreetingBanner extends StatelessWidget {
  const _SeekerGreetingBanner({required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app.auth,
      builder: (context, _) {
        final user = app.auth.currentUser;
        final rawName = user?.displayName.trim();
        final hasCustomName =
            rawName != null &&
            rawName.isNotEmpty &&
            rawName.toLowerCase() != 'seeker' &&
            rawName != 'साधक';

        final greetingText = switch (context.appLanguage) {
          AppLanguage.english =>
            hasCustomName ? 'Namaskaram, $rawName !' : 'Namaskaram Seeker !',
          AppLanguage.hindi =>
            hasCustomName ? 'नमस्कारम्, $rawName !' : 'नमस्कारम् साधक !',
          AppLanguage.nepali =>
            hasCustomName ? 'नमस्कार, $rawName !' : 'नमस्कार साधक !',
        };

        return Padding(
          padding: const EdgeInsets.fromLTRB(4, 14, 4, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AtmaText(
                greetingText,
                translate: false,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  height: 1.2,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              _HomeDateTimeBadge(app: app),
            ],
          ),
        );
      },
    );
  }
}

/// Minimal, elegant live Date & Time display showing both English and Nepali dates
class _HomeDateTimeBadge extends StatefulWidget {
  const _HomeDateTimeBadge({required this.app});
  final AppController app;

  @override
  State<_HomeDateTimeBadge> createState() => _HomeDateTimeBadgeState();
}

class _HomeDateTimeBadgeState extends State<_HomeDateTimeBadge> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Refresh periodically so time remains accurate
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.app,
      builder: (context, _) {
        final formatted = NepaliDateService.formatNow(
          script: widget.app.uiLanguage == AppLanguage.english
              ? AppDateScript.english
              : AppDateScript.nepali,
          language: widget.app.uiLanguage,
        );
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final textColor = isDark
            ? const Color(0xFFC4B8AC)
            : const Color(0xFF6B635A);
        final dotColor = isDark ? Colors.white24 : Colors.black26;

        return Padding(
          padding: const EdgeInsets.only(left: 0, top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Line 1: Date in current language (Weekday, BS Date · AD Date)
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 2,
                children: [
                  Text(
                    '${formatted.weekdayStr}, ${formatted.bsDateStr}',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                  Text(
                    '·',
                    style: TextStyle(
                      color: dotColor,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    formatted.adDateStr,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: textColor.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              // Line 2: Time displayed separately in a new line
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(
                    Icons.access_time_rounded,
                    size: 13,
                    color: AtmaColors.headingContrast(context)
                        .withValues(alpha: 0.8),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    formatted.timeStr,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                      color: textColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 2. Today's Sadhana (Shloka of the Day - Hero Card)
class _TodaysSadhanaCard extends StatelessWidget {
  const _TodaysSadhanaCard({
    required this.app,
    required this.verse,
    this.isRandom = false,
    this.onRandomPressed,
    this.onResetPressed,
  });

  final AppController app;
  final Passage verse;
  final bool isRandom;
  final VoidCallback? onRandomPressed;
  final VoidCallback? onResetPressed;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCurrentlyChanting =
        app.isChanting && app.activeChantingVerseId == verse.id;

    return RepaintBoundary(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Heading outside the card consistent with other sections, with icon-only toggle right-aligned
          Row(
            children: [
              Expanded(
                child: SectionLabel(
                  isRandom
                      ? _homeCopy(
                          context,
                          english: 'RANDOM SHLOKA',
                          hindi: 'अनियमित श्लोक',
                          nepali: 'अनियमित श्लोक',
                        )
                      : _homeCopy(
                          context,
                          english: 'TODAY\'S SHLOKA',
                          hindi: 'आज का श्लोक',
                          nepali: 'आजको श्लोक',
                        ),
                ),
              ),
              if ((isRandom ? onResetPressed : onRandomPressed) != null)
                IconButton(
                  tooltip: isRandom
                      ? context.tr("Today's Shloka")
                      : context.tr('Random Shloka from Sacred Pool'),
                  onPressed: isRandom ? onResetPressed : onRandomPressed,
                  icon: Icon(
                    isRandom ? Icons.today_rounded : Icons.shuffle_rounded,
                    size: 22,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          // Divine manuscript verse card with matching gradient and zero border
          Container(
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
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // ── Scripture name · verse reference (centered at top) ──
                  Builder(
                    builder: (context) {
                      Scripture? scripture;
                      try {
                        scripture = app.catalog.scripture(verse.scriptureId);
                      } catch (_) {}
                      final title =
                          scripture?.titleFor(app.uiLanguage) ??
                          verse.scriptureId;
                      final english = app.uiLanguage == AppLanguage.english;
                      final location = '${verse.chapter}.${verse.number}';
                      final label =
                          '$title $location (${english ? 'Shloka' : 'श्लोक'} ${verse.number})';
                      final heading = english
                          ? label
                          : NepaliDateService.toDevanagariDigits(label);
                      return Column(
                        children: [
                          Text(
                            heading,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.9,
                              color: isDark
                                  ? AtmaColors.primaryDark
                                  : AtmaColors.primaryLight,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            height: 1,
                            width: 40,
                            decoration: BoxDecoration(
                              color:
                                  (isDark
                                          ? AtmaColors.primaryDark
                                          : AtmaColors.primaryLight)
                                      .withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(1),
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                      );
                    },
                  ),

                  // ── Sanskrit verse only ──
                  SelectableText(
                    verse.original,
                    textAlign: TextAlign.center,
                    scrollPhysics: const NeverScrollableScrollPhysics(),
                    style: AtmaType.scripture(
                      size: 18.5,
                      weight: FontWeight.w600,
                      height: 1.55,
                      color: isDark
                          ? const Color(0xFFFFF6EE)
                          : const Color(0xFF1E1008),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── Action Row ──
                  Row(
                    children: [
                      // "Read" — icon + label, rounded shape
                      Expanded(
                        child: AtmaFilledButton.icon(
                          onPressed: () => app.openPassage(verse.id),
                          icon: const Icon(Icons.menu_book_outlined, size: 18),
                          label: const AtmaText('Read'),
                          style: FilledButton.styleFrom(
                            shape: const StadiumBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Audio recitation toggle — consistent shape
                      IconButton.filledTonal(
                        style: IconButton.styleFrom(
                          shape: const StadiumBorder(),
                        ),
                        tooltip: isCurrentlyChanting
                            ? context.tr('Stop recitation')
                            : context.tr('Listen to recitation'),
                        onPressed: () async {
                          if (isCurrentlyChanting) {
                            await app.stopChant();
                          } else {
                            if (app.requiresDipaForChant &&
                                !app.canPlayAiChant) {
                              showInsufficientDipaDialog(
                                context: context,
                                app: app,
                                action: DiptiAction.shlokaRecitation,
                                onContinueWithDeviceTts: () async {
                                  final err = await app.playVerseWithDeviceTts(
                                    verse,
                                  );
                                  if (err != null && context.mounted) {
                                    showMessage(
                                      context,
                                      err,
                                      icon: Icons.volume_off_rounded,
                                    );
                                  }
                                },
                              );
                              return;
                            }
                            final err = await app.playVerseChant(verse);
                            if (err != null && context.mounted) {
                              showMessage(
                                context,
                                err,
                                icon: Icons.volume_off_rounded,
                              );
                            }
                          }
                        },
                        icon: Icon(
                          isCurrentlyChanting
                              ? Icons.stop_circle_rounded
                              : Icons.volume_up_rounded,
                          size: 21,
                          color: isCurrentlyChanting
                              ? Theme.of(context).colorScheme.error
                              : Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 8),

                      // AI Acharya — auto_awesome icon, consistent shape
                      IconButton.filledTonal(
                        style: IconButton.styleFrom(
                          shape: const StadiumBorder(),
                        ),
                        tooltip: context.tr('Inquire with Acharya'),
                        onPressed: () {
                          if (app.isLimitedAccessMode) {
                            showFeatureUnavailableSheet(
                              context: context,
                              app: app,
                              feature: RestrictedFeature.acharya,
                            );
                            return;
                          }
                          app.go(Destination.acharya, id: verse.id);
                        },
                        icon: const Icon(Icons.auto_awesome, size: 20),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        style: IconButton.styleFrom(
                          shape: const StadiumBorder(),
                        ),
                        tooltip: isRandom
                            ? context.tr('Another Random Shloka')
                            : context.tr("Today's Shloka"),
                        onPressed: isRandom ? onRandomPressed : null,
                        icon: Icon(
                          Icons.refresh_rounded,
                          size: 21,
                          color: isRandom
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).disabledColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SacredSparkles extends StatefulWidget {
  const _SacredSparkles({required this.symbol});
  final String symbol;

  @override
  State<_SacredSparkles> createState() => _SacredSparklesState();
}

class _SacredSparklesState extends State<_SacredSparkles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isTest = WidgetsBinding.instance.runtimeType.toString().contains(
      'Test',
    );
    if (MediaQuery.disableAnimationsOf(context) || isTest) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Opacity(
        opacity: .28 + (_controller.value * .42),
        child: Transform.scale(
          scale: .92 + (_controller.value * .14),
          child: child,
        ),
      ),
      child: Text(
        widget.symbol,
        style: TextStyle(
          color: AtmaColors.gold,
          fontSize: widget.symbol == '✦' ? 14 : 18,
          fontWeight: FontWeight.w700,
          shadows: const [Shadow(color: Color(0x99D9B780), blurRadius: 8)],
        ),
      ),
    ),
  );
}

String _formatTimeAgo(BuildContext context, DateTime dt) {
  final diff = DateTime.now().difference(dt);
  if (diff.inSeconds < 60) return context.tr('Just now');
  if (diff.inMinutes < 60) return context.tr('${diff.inMinutes} minutes ago');
  if (diff.inHours < 24) return context.tr('${diff.inHours} hours ago');
  return '${dt.month}/${dt.day}/${dt.year}';
}

/// 3. Continue Reading Card (Pick up where you left off)
class _ResumeCard extends StatelessWidget {
  const _ResumeCard({required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return RepaintBoundary(
      child: Semantics(
        button: true,
        label: context.tr('Continue reading'),
        child: AtmaPressable(
          radius: 20,
          child: AtmaGlass(
            radius: 20,
            dense: true,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: app.resumeReading,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Row(
                    children: [
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          BookThumbnail(
                            assetPath: app.currentScripture.coverAssetPath,
                            width: 58,
                            height: 84,
                            elevation: 4.5,
                            fallbackSymbol: app.currentScripture.symbol,
                            fallbackTitle: app.currentScripture.latinMonogram,
                          ),
                          const SizedBox(height: 5),
                          Builder(
                            builder: (context) {
                              final ts = app
                                  .positionTimestamps[app.currentScripture.id];
                              final timeStr = ts != null
                                  ? _formatTimeAgo(
                                      context,
                                      DateTime.fromMillisecondsSinceEpoch(ts),
                                    )
                                  : context.tr('Just now');
                              return Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.history_rounded,
                                    size: 11,
                                    color: AtmaColors.muted(context)
                                        .withValues(alpha: 0.8),
                                  ),
                                  const SizedBox(width: 3),
                                  AtmaText(
                                    timeStr,
                                    translate: false,
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: AtmaColors.muted(context)
                                          .withValues(alpha: 0.85),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.history_rounded,
                                  size: 14,
                                  color: AtmaColors.headingContrast(context),
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: AtmaText(
                                    'Continue reading',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium
                                        ?.copyWith(
                                          color: AtmaColors.headingContrast(
                                            context,
                                          ),
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            AtmaText(
                              app.uiLanguage == AppLanguage.english
                                  ? app.currentScripture.title
                                  : app.currentScripture.sanskrit,
                              translate: false,
                              style: AtmaType.scripture(
                                size: 18,
                                weight: FontWeight.w600,
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 3),
                            AtmaText(
                              app.uiLanguage == AppLanguage.english
                                  ? '${app.currentScripture.title} · ${app.current.location}'
                                  : '${context.tr('Verse')} ${context.localizeNumbers(app.current.location)}',
                              translate: false,
                              style: TextStyle(
                                fontSize: 12,
                                color: AtmaColors.muted(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Tooltip(
                        message: context.tr('Listen to Grantha Vaani'),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            key: const ValueKey('home_resume_grantha_vaani'),
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => app.openGranthaVaani(
                              scriptureId: app.currentScripture.id,
                              verseId: app.current.id,
                            ),
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isDark
                                    ? AtmaColors.elevatedDark
                                    : AtmaColors.elevatedLight,
                                border: Border.all(
                                  color: AtmaColors.accent(context)
                                      .withValues(alpha: 0.3),
                                  width: 1,
                                ),
                              ),
                              child: Icon(
                                Icons.headphones_rounded,
                                color: scheme.primary,
                                size: 19,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isDark
                              ? AtmaColors.elevatedDark
                              : AtmaColors.elevatedLight,
                          border: Border.all(
                            color: AtmaColors.accent(context)
                                .withValues(alpha: 0.3),
                            width: 1,
                          ),
                        ),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          color: scheme.primary,
                          size: 19,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 4. "What is Present?" — Vedantic Inner State & Guidance (Inspired by Vedapath's Navarasa flow)
/// 5. Sacred Scriptures Bookshelf (Horizontal Carousel like Vedapath)
class _SacredBookshelfSection extends StatelessWidget {
  const _SacredBookshelfSection({required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    final coreScriptures = app.catalog.scriptures
        .where((s) => s.isCoreVedanta)
        .toList();
    final scriptures = coreScriptures.isNotEmpty
        ? coreScriptures
        : app.catalog.scriptures;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: SectionLabel(
                _homeCopy(
                  context,
                  english: 'SACRED TEXTS',
                  hindi: 'पवित्र ग्रन्थ',
                  nepali: 'पवित्र ग्रन्थहरू',
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => app.go(Destination.darshanam),
              icon: const Icon(Icons.arrow_forward_rounded, size: 16),
              label: const AtmaText('View all'),
            ),
          ],
        ),
        SizedBox(
          height: 175,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: AtmaScrollPhysics.elastic,
            scrollCacheExtent: const ScrollCacheExtent.pixels(600),
            itemCount: math.min(8, scriptures.length),
            separatorBuilder: (context, index) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final scripture = scriptures[index];
              return KeyedSubtree(
                key: ValueKey('bookshelf_${scripture.id}'),
                child: _BookShelfItem(
                  scripture: scripture,
                  onTap: () => app.go(Destination.scripture, id: scripture.id),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BookShelfItem extends StatelessWidget {
  const _BookShelfItem({required this.scripture, required this.onTap});
  final Scripture scripture;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${scripture.title}, ${scripture.totalVerses} verses',
      child: AtmaPressable(
        radius: 14,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: 112,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                BookThumbnail(
                  assetPath: scripture.coverAssetPath,
                  width: 62,
                  height: 90,
                  elevation: 4.5,
                  fallbackSymbol: scripture.symbol,
                  fallbackTitle: scripture.latinMonogram,
                ),
                const SizedBox(height: 8),
                AtmaText(
                  scripture.titleFor(context.appLanguage),
                  translate: false,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                AtmaText(
                  '${context.localizeNumbers(scripture.totalVerses)} ${context.tr(scripture.totalVerses == 1 ? "verse" : "verses")}',
                  translate: false,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: AtmaColors.muted(context),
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

/// 6. Classical Concepts & Metaphors Sliding Carousel
class _AnalogyOfTheDayCard extends StatefulWidget {
  const _AnalogyOfTheDayCard({required this.app});
  final AppController app;

  @override
  State<_AnalogyOfTheDayCard> createState() => _AnalogyOfTheDayCardState();
}

class _AnalogyOfTheDayCardState extends State<_AnalogyOfTheDayCard> {
  late final PageController _pageController;
  late final List<VedanticConcept> _concepts;
  int _currentPage = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _concepts = VedanticConceptsData.featuredFive;
    _currentPage = math.Random().nextInt(_concepts.length);
    _pageController = PageController(initialPage: _currentPage);

    // Auto-advance randomly every 10 seconds with smooth sliding animation
    _timer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final next =
          (_currentPage + 1 + math.Random().nextInt(_concepts.length - 1)) %
          _concepts.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = AtmaColors.accent(context);
    final surfaceBg = isDark
        ? const Color(0xFF211B17)
        : const Color(0xFFFFFAF2);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(
          _homeCopy(
            context,
            english: 'VEDANTIC CONCEPTS & ANALOGIES',
            hindi: 'वेदान्त सिद्धान्त एवं दृष्टान्त',
            nepali: 'वेदान्त सिद्धान्त र दृष्टान्त',
          ),
        ),
        Container(
          height: 140,
          decoration: BoxDecoration(
            color: surfaceBg,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.05),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  physics: AtmaScrollPhysics.elastic,
                  itemCount: _concepts.length,
                  onPageChanged: (idx) {
                    if (mounted) setState(() => _currentPage = idx);
                  },
                  itemBuilder: (context, index) {
                    final concept = _concepts[index];

                    return InkWell(
                      onTap: () {
                        if (widget.app.isLimitedAccessMode) {
                          showFeatureUnavailableSheet(
                            context: context,
                            app: widget.app,
                            feature: RestrictedFeature.concepts,
                          );
                          return;
                        }
                        widget.app.go(Destination.concept, id: concept.id);
                      },
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 14, 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // 1. Picture on the side (square 1:1 format, borderless, rounded)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: SizedBox(
                                width: 84,
                                height: 84,
                                child: VedanticConceptArt(
                                  conceptId: concept.id,
                                  width: 84,
                                  height: 84,
                                  borderRadius: 16,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),

                            // 2. Heading text beside it (Minimal & elegant)
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  // Category label
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        concept.category.icon,
                                        size: 11.5,
                                        color: accent,
                                      ),
                                      const SizedBox(width: 4.5),
                                      Text(
                                        concept.category.labelFor(
                                          context.appLanguage ==
                                              AppLanguage.english,
                                        ),
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: accent,
                                          letterSpacing: 0.2,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),

                                  // Single-language title based on setting
                                  Text(
                                    context.appLanguage == AppLanguage.english
                                        ? concept.standardTitle
                                        : concept.sanskritTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.2,
                                          color: isDark
                                              ? Colors.white
                                              : Colors.black,
                                        ),
                                  ),
                                  const SizedBox(height: 2),

                                  // 1-line short meaning
                                  Text(
                                    concept.englishMeaning,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AtmaColors.muted(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Arrow indicator
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 14,
                              color: accent.withValues(alpha: 0.7),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Minimal footer with subtle dots and Explore action
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 14, 8),
                child: Row(
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(_concepts.length, (i) {
                        final active = i == _currentPage;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.only(right: 5),
                          width: active ? 16 : 5,
                          height: 4,
                          decoration: BoxDecoration(
                            color: active
                                ? accent
                                : AtmaColors.muted(context)
                                      .withValues(alpha: 0.28),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        );
                      }),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () {
                        if (widget.app.isLimitedAccessMode) {
                          showFeatureUnavailableSheet(
                            context: context,
                            app: widget.app,
                            feature: RestrictedFeature.concepts,
                          );
                          return;
                        }
                        widget.app.go(Destination.concepts);
                      },
                      icon: Icon(
                        Icons.arrow_forward_rounded,
                        size: 14,
                        color: accent,
                      ),
                      iconAlignment: IconAlignment.end,
                      label: Text(
                        _homeCopy(
                          context,
                          english: 'Explore',
                          hindi: 'देखें',
                          nepali: 'हेर्नुहोस्',
                        ),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: accent,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _KeepAliveSection extends StatefulWidget {
  const _KeepAliveSection({required this.child});
  final Widget child;

  @override
  State<_KeepAliveSection> createState() => _KeepAliveSectionState();
}

class _KeepAliveSectionState extends State<_KeepAliveSection>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
