import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../content_catalog.dart';
import '../services/atma_calendar_repository.dart';
import '../services/atma_calendar_service.dart';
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
import '../widgets/settings_sheets.dart';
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
    return Scaffold(
      appBar: PageHeader(
        title: _homeCopy(
          context,
          english: 'Atmadeepa',
          hindi: 'आत्मदीपः',
          nepali: 'आत्मदीपः',
        ),
        actions: [
          ListenableBuilder(
            listenable: Listenable.merge([app, app.auth, app.connectivity]),
            builder: (context, _) {
              final restricted = app.isLimitedAccessMode;
              return Row(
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
              );
            },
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
          // 0. Minimal Scripture Update Banner (only shown when update is available)
          _ScriptureUpdateAvailableBanner(app: app),
          // 1. Warm Vedic Greeting & Rhythm Card + Restricted Access Banner
          ListenableBuilder(
            listenable: Listenable.merge([app, app.auth, app.connectivity]),
            builder: (context, _) {
              final restricted = app.isLimitedAccessMode;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SeekerGreetingBanner(app: app),
                  if (restricted) ...[
                    const SizedBox(height: 6),
                    AccessRestrictionBanner(app: app),
                  ],
                ],
              );
            },
          ),
          // 1b. Sacred Scripture Occasion / Season Spotlight (DB-driven)
          ListenableBuilder(
            listenable: app,
            builder: (context, _) => _HomeScriptureOccasionBanner(app: app),
          ),
          const SizedBox(height: 14),

          // 2. Today's Sadhana (Shloka of the Day Hero)
          _KeepAliveSection(
            child: ListenableBuilder(
              listenable: Listenable.merge([app, app.connectivity]),
              builder: (context, _) => _TodaysSadhanaCard(
                app: app,
                verse: _getActiveVerse(app.catalog),
                isRandom: _randomVerse != null,
                onRandomPressed: _onRandomShloka,
                onResetPressed: _onResetToToday,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 3. Continue Reading (Pick up where you left off)
          _KeepAliveSection(
            child: ListenableBuilder(
              listenable: app,
              builder: (context, _) => _ResumeCard(app: app),
            ),
          ),
          const SizedBox(height: 10),

          // A daily practice near the reading entrance, before the longer discoveries.
          ListenableBuilder(
            listenable: Listenable.merge([app, app.auth, app.connectivity]),
            builder: (context, _) => HomeSadhanaSection(
              app: app,
              practice: _getActivePractice(),
              isRandom: _randomPractice != null,
              onShuffle: _onRandomPractice,
              onResetToToday: _onResetPracticeToToday,
            ),
          ),

          // 4. "What is Present?" — Vedantic Inner State & Guidance
          InnerStateWheelSection(app: app),
          const SizedBox(height: 10),

          // 5. Sacred Scriptures Bookshelf (Horizontal Carousel)
          _KeepAliveSection(
            child: ListenableBuilder(
              listenable: app,
              builder: (context, _) => _SacredBookshelfSection(app: app),
            ),
          ),
          const SizedBox(height: 10),

          // 6. Classical Analogy of the Day (Vedanta Nyaya)
          _AnalogyOfTheDayCard(app: app),
          const SizedBox(height: 10),

          // 8. Library entrance and everyday study shortcuts.
          ListenableBuilder(
            listenable: Listenable.merge([app, app.auth, app.connectivity]),
            builder: (context, _) => HomeExploreSection(app: app),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

/// Minimal top notification shown before the greeting when a scripture update
/// has been downloaded and is ready to apply.
class _ScriptureUpdateAvailableBanner extends StatelessWidget {
  const _ScriptureUpdateAvailableBanner({required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app.contentSync,
      builder: (context, _) {
        final sync = app.contentSync;
        if (sync.pendingCatalog == null || sync.isBusy) {
          return const SizedBox.shrink();
        }
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final accent = AtmaColors.accent(context);
        return Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 2),
          child: Material(
            color: accent.withValues(alpha: isDark ? 0.14 : 0.08),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: accent.withValues(alpha: 0.25)),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => showOfflineScripturesSheet(context, app),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.auto_stories_outlined,
                      size: 16,
                      color: accent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AtmaText(
                        'Scripture update available',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AtmaColors.primaryCta,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const AtmaText(
                        'Update',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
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
        final snap = AtmaCalendarService.snapshotFor(DateTime.now());
        final repo = AtmaCalendarRepository.instance;
        final region = widget.app.culturalRegion;
        final hasCalendarHighlight =
            repo.eventsOn(snap, region: region).isNotEmpty ||
            repo.activeEarlyReminders(fromDate: snap.ad, region: region).isNotEmpty;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final textColor = isDark
            ? const Color(0xFFC4B8AC)
            : const Color(0xFF6B635A);
        final dotColor = isDark ? Colors.white24 : Colors.black26;
        final isEnglish = widget.app.uiLanguage == AppLanguage.english;
        final lunarCompact = isEnglish
            ? snap.lunar.fullLabelEn
            : snap.lunar.fullLabelDeva;
        final calendarLabel = switch (widget.app.uiLanguage) {
          AppLanguage.english => 'Calendar',
          AppLanguage.hindi => 'पंचांग',
          AppLanguage.nepali => 'पात्रो',
        };

        return Padding(
          padding: const EdgeInsets.only(left: 0, top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Date Stack (tappable -> opens AtmaDeepa Calendar)
              GestureDetector(
                onTap: () => widget.app.go(Destination.calendar),
                behavior: HitTestBehavior.opaque,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Line 1: Weekday, BS Date · AD Date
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
                    const SizedBox(height: 3),
                    // Line 2: Accurate Moon Phase + Lunar Calendar Day Detail
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        _MoonPhaseGlyph(
                          elongationDeg: snap.lunar.elongationDeg,
                          size: 13,
                          litColor: isDark
                              ? const Color(0xFFE8C882)
                              : const Color(0xFFB57F1E),
                          shadowColor: isDark
                              ? const Color(0xFF2C231D)
                              : const Color(0xFFE7DDD0),
                          ringColor: textColor.withValues(alpha: 0.45),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            lunarCompact,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: textColor.withValues(alpha: 0.88),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              // Line 4: Time and Calendar pill together, wrapping cleanly at large text scales
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 4,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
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
                  InkWell(
                    key: const ValueKey('home-open-calendar'),
                    onTap: () => widget.app.go(Destination.calendar),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: AtmaColors.accent(context).withValues(
                          alpha: isDark ? 0.16 : 0.10,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.calendar_month_outlined,
                            size: 13,
                            color: AtmaColors.headingContrast(context),
                          ),
                          const SizedBox(width: 4.5),
                          Text(
                            calendarLabel,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.15,
                              color: AtmaColors.headingContrast(context),
                            ),
                          ),
                          if (hasCalendarHighlight) ...[
                            const SizedBox(width: 5),
                            Container(
                              width: 5.5,
                              height: 5.5,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFFD49B35),
                              ),
                            ),
                          ],
                        ],
                      ),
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

/// Minimal astronomical moon phase disc rendered from Moon-Sun elongation
/// (0° = New Moon, 90° = First Quarter, 180° = Full Moon, 270° = Last Quarter).
class _MoonPhaseGlyph extends StatelessWidget {
  const _MoonPhaseGlyph({
    required this.elongationDeg,
    this.size = 13,
    required this.litColor,
    required this.shadowColor,
    required this.ringColor,
  });

  final double elongationDeg;
  final double size;
  final Color litColor;
  final Color shadowColor;
  final Color ringColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MoonPhasePainter(
          elongationDeg: elongationDeg,
          litColor: litColor,
          shadowColor: shadowColor,
          ringColor: ringColor,
        ),
      ),
    );
  }
}

class _MoonPhasePainter extends CustomPainter {
  const _MoonPhasePainter({
    required this.elongationDeg,
    required this.litColor,
    required this.shadowColor,
    required this.ringColor,
  });

  final double elongationDeg;
  final Color litColor;
  final Color shadowColor;
  final Color ringColor;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    final center = Offset(size.width / 2, size.height / 2);
    final circleRect = Rect.fromCircle(center: center, radius: r);
    final deg = ((elongationDeg % 360.0) + 360.0) % 360.0;
    final waxing = deg < 180.0;
    final cosPhase = math.cos(deg * math.pi / 180.0); // 1 at New, -1 at Full

    canvas.save();
    canvas.clipPath(Path()..addOval(circleRect));

    // Base shadow disc
    canvas.drawCircle(center, r, Paint()..color = shadowColor);

    if (deg >= 3.0 && deg <= 357.0) {
      final litPaint = Paint()..color = litColor;
      final shadowPaint = Paint()..color = shadowColor;

      // Lit half (right side when waxing, left side when waning)
      final halfPath = Path()
        ..addArc(
          circleRect,
          waxing ? -math.pi / 2 : math.pi / 2,
          math.pi,
        )
        ..close();
      canvas.drawPath(halfPath, litPaint);

      // Terminator ellipse (gibbous adds lit ellipse; crescent carves shadow ellipse)
      final rx = r * cosPhase.abs();
      final terminatorRect = Rect.fromCenter(
        center: center,
        width: rx * 2,
        height: r * 2,
      );
      final isGibbous = deg > 90.0 && deg < 270.0;
      canvas.drawOval(terminatorRect, isGibbous ? litPaint : shadowPaint);
    }

    canvas.restore();

    // Subtle crisp outline
    canvas.drawCircle(
      center,
      r - 0.4,
      Paint()
        ..color = ringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
  }

  @override
  bool shouldRepaint(covariant _MoonPhasePainter oldDelegate) =>
      (oldDelegate.elongationDeg - elongationDeg).abs() > 0.5 ||
      oldDelegate.litColor != litColor ||
      oldDelegate.shadowColor != shadowColor;
}

/// 1b. Minimal, DB-driven Homepage Spotlight for culturally & scripturally
/// Distinct, minimal, luminous Home block for special occasions — highlights
/// today's occasion ("Today is Maghe Sankranti", "Today is Vijaya Dashami",
/// "Today is Ekadashi", etc.) and approaching festivals with days remaining
/// ("Maghe Sankranti is approaching · 5 days remaining"), filtered by the
/// seeker's Cultural Region (India / Nepal / Universal).
class _HomeScriptureOccasionBanner extends StatefulWidget {
  const _HomeScriptureOccasionBanner({
    required this.app,
  });
  final AppController app;

  @override
  State<_HomeScriptureOccasionBanner> createState() =>
      _HomeScriptureOccasionBannerState();
}

class _HomeScriptureOccasionBannerState
    extends State<_HomeScriptureOccasionBanner> {
  final Set<String> _dismissedIds = {};

  @override
  Widget build(BuildContext context) {
    final lang = context.appLanguage;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final today = AtmaCalendarService.dateOnly(DateTime.now());
    final todaySnap = AtmaCalendarService.snapshotFor(today);
    final repo = AtmaCalendarRepository.instance;
    final region = widget.app.culturalRegion;

    final spotlights = repo
        .homepageSpotlights(date: today, region: region)
        .where((o) => !_dismissedIds.contains(o.event.id))
        .toList();
    final userActive = repo
        .userEventsOn(today)
        .where((e) => !_dismissedIds.contains('user_${e.id}'))
        .toList();

    if (spotlights.isEmpty && userActive.isEmpty) {
      return const SizedBox.shrink();
    }

    final isUserCard = spotlights.isEmpty;
    final occ = spotlights.isNotEmpty ? spotlights.first : null;
    final extraCount = spotlights.length > 1 ? spotlights.length - 1 : 0;
    final userEv = isUserCard ? userActive.first : null;

    final String dismissKey = isUserCard ? 'user_${userEv!.id}' : occ!.event.id;
    final bool isTodayHighlight = isUserCard || (occ != null && occ.isOngoing);
    final bool isLunar = occ?.event.isLunar ?? false;

    String eyebrowText;
    String pillText;
    String headlineText;
    List<String> scriptureIds;

    if (occ != null) {
      final ev = occ.event;
      final dayIdx = ev.activeDayIndexOn(todaySnap);
      if (occ.isOngoing && ev.durationDays > 1 && dayIdx != null) {
        final dStr = lang == AppLanguage.english
            ? '$dayIdx'
            : NepaliDateService.toDevanagariDigits('$dayIdx');
        final totStr = lang == AppLanguage.english
            ? '${ev.durationDays}'
            : NepaliDateService.toDevanagariDigits('${ev.durationDays}');
        eyebrowText = switch (lang) {
          AppLanguage.english => 'DAY $dStr OF $totStr',
          AppLanguage.nepali => 'दिन $dStr / $totStr',
          AppLanguage.hindi => 'दिवस $dStr / $totStr',
        };
        pillText = AtmaCalendarEvent.compactDaysLabel(0, lang);
        headlineText = ev.todayAnnouncementFor(lang, region: region);
      } else if (occ.isOngoing) {
        eyebrowText = switch (lang) {
          AppLanguage.english => 'SPECIAL DAY',
          AppLanguage.nepali => 'विशेष दिन',
          AppLanguage.hindi => 'विशेष दिवस',
        };
        pillText = AtmaCalendarEvent.compactDaysLabel(0, lang);
        headlineText = ev.todayAnnouncementFor(lang, region: region);
      } else {
        eyebrowText = switch (lang) {
          AppLanguage.english => 'UPCOMING',
          AppLanguage.nepali => 'आगामी पर्व',
          AppLanguage.hindi => 'आगामी अवसर',
        };
        pillText = AtmaCalendarEvent.daysRemainingLabel(occ.daysUntil, lang);
        headlineText = ev.approachingHeadlineFor(lang, region: region);
      }
      scriptureIds = ev.recommendedScriptureIds;
    } else {
      final u = userEv!;
      final dayIdx = u.activeDayIndexOn(today);
      eyebrowText = u.isRange && dayIdx != null
          ? '${u.typeLabel(lang).toUpperCase()} · DAY $dayIdx/${u.totalDays}'
          : u.typeLabel(lang).toUpperCase();
      pillText = AtmaCalendarEvent.compactDaysLabel(0, lang);
      headlineText = u.title;
      scriptureIds = u.linkedScriptureId != null ? [u.linkedScriptureId!] : [];
    }

    Scripture? primaryScripture;
    for (final id in scriptureIds) {
      for (final s in widget.app.catalog.scriptures) {
        if (s.id == id) {
          primaryScripture = s;
          break;
        }
      }
      if (primaryScripture != null) break;
    }

    const gold = Color(0xFFD49B35);
    const deepGold = Color(0xFF9A6208);
    final accentGold = isDark ? const Color(0xFFF0C872) : deepGold;
    final gradientColors = isDark
        ? (isTodayHighlight
            ? const [Color(0xFF4E3613), Color(0xFF2E1E09)]
            : const [Color(0xFF3A2913), Color(0xFF24190B)])
        : (isTodayHighlight
            ? const [Color(0xFFFFF2CE), Color(0xFFFCE09B)]
            : const [Color(0xFFFFF6DC), Color(0xFFFAE9BE)]);

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradientColors,
          ),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.black.withValues(alpha: 0.38)
                  : gold.withValues(alpha: isTodayHighlight ? 0.24 : 0.14),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => widget.app.go(Destination.calendar),
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                children: [
                  Positioned(
                    right: -24,
                    top: -28,
                    child: IgnorePointer(
                      child: Container(
                        width: 110,
                        height: 110,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              gold.withValues(
                                alpha: isDark
                                    ? (isTodayHighlight ? 0.22 : 0.12)
                                    : (isTodayHighlight ? 0.30 : 0.18),
                              ),
                              gold.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Container(
                    key: const ValueKey('home-scripture-occasion-banner'),
                    padding: const EdgeInsets.fromLTRB(16, 13, 12, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top eyebrow + luminous temporary badge + quiet dismiss
                        Row(
                          children: [
                            Icon(
                              isUserCard
                                  ? Icons.bookmark_added_outlined
                                  : (isLunar
                                        ? Icons.nightlight_round
                                        : Icons.wb_sunny_rounded),
                              size: 13.5,
                              color: accentGold,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                eyebrowText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                  color: accentGold,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? gold.withValues(
                                        alpha: isTodayHighlight ? 0.30 : 0.20,
                                      )
                                    : (isTodayHighlight
                                          ? const Color(0xFFD99826)
                                          : gold.withValues(alpha: 0.24)),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: (!isDark && isTodayHighlight)
                                          ? Colors.white
                                          : accentGold,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    pillText,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: (!isDark && isTodayHighlight)
                                          ? Colors.white
                                          : accentGold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 4),
                            InkWell(
                              onTap: () => setState(
                                () => _dismissedIds.add(dismissKey),
                              ),
                              borderRadius: BorderRadius.circular(10),
                              child: Padding(
                                padding: const EdgeInsets.all(3),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 15,
                                  color: accentGold.withValues(alpha: 0.72),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        // Main special day headline (no description)
                        Text(
                          headlineText,
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                            height: 1.26,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        // Minimal borderless action strip
                        if (primaryScripture != null || extraCount > 0) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              if (primaryScripture != null)
                                Flexible(
                                  child: InkWell(
                                    onTap: () => widget.app.openScripture(
                                      primaryScripture!.id,
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 11,
                                        vertical: 5.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? Colors.white.withValues(
                                                alpha: 0.11,
                                              )
                                            : Colors.white.withValues(
                                                alpha: 0.72,
                                              ),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.menu_book_rounded,
                                            size: 12.5,
                                            color: accentGold,
                                          ),
                                          const SizedBox(width: 5.5),
                                          Flexible(
                                            child: Text(
                                              primaryScripture
                                                  .localizedTitle(lang),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurface,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Icon(
                                            Icons.arrow_forward_rounded,
                                            size: 11.5,
                                            color: accentGold,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              const Spacer(),
                              if (extraCount > 0)
                                Text(
                                  '+$extraCount',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: accentGold.withValues(alpha: 0.8),
                                  ),
                                ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 17,
                                color: accentGold.withValues(alpha: 0.8),
                              ),
                            ],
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
                  Text(
                    verse.original,
                    textAlign: TextAlign.center,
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
                  child: Builder(
                    builder: (context) {
                      final lastScripture =
                          app.catalog.scriptures
                              .where((s) => s.id == app.lastScriptureId)
                              .firstOrNull ??
                          app.currentScripture;
                      final isBookOrRitual =
                          lastScripture.isDirectReading ||
                          lastScripture.isRitualVidhi;
                      final lastChapter =
                          int.tryParse(
                            app.positions[lastScripture.id] ?? '',
                          ) ??
                          app.activeDirectChapterNumber;
                      final directCh = isBookOrRitual
                          ? app.catalog.chapterFor(
                              lastScripture.id,
                              lastChapter,
                            )
                          : null;
                      final verseCh = !isBookOrRitual
                          ? app.catalog.chapterFor(
                              lastScripture.id,
                              app.current.chapter,
                            )
                          : null;
                      final verseMainCount = !isBookOrRitual
                          ? app.catalog.mainChapterCountFor(lastScripture.id)
                          : 0;
                      return Row(
                        children: [
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              BookThumbnail(
                                assetPath: lastScripture.coverAssetPath,
                                width: 58,
                                height: 84,
                                elevation: 4.5,
                                fallbackSymbol: lastScripture.symbol,
                                fallbackTitle: lastScripture.latinMonogram,
                              ),
                              const SizedBox(height: 5),
                              Builder(
                                builder: (context) {
                                  final ts =
                                      app.positionTimestamps[lastScripture.id];
                                  final timeStr = ts != null
                                      ? _formatTimeAgo(
                                          context,
                                          DateTime.fromMillisecondsSinceEpoch(
                                            ts,
                                          ),
                                        )
                                      : context.tr('Just now');
                                  return Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.history_rounded,
                                        size: 11,
                                        color: AtmaColors.muted(
                                          context,
                                        ).withValues(alpha: 0.8),
                                      ),
                                      const SizedBox(width: 3),
                                      AtmaText(
                                        timeStr,
                                        translate: false,
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: AtmaColors.muted(
                                            context,
                                          ).withValues(alpha: 0.85),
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
                                      color: AtmaColors.headingContrast(
                                        context,
                                      ),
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
                                  lastScripture.titleFor(app.uiLanguage),
                                  translate: false,
                                  style: AtmaType.scripture(
                                    size: 18,
                                    weight: FontWeight.w600,
                                    height: 1.35,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                AtmaText(
                                  isBookOrRitual
                                      ? (directCh != null && !directCh.isChapter
                                            ? directCh.titleFor(app.uiLanguage)
                                            : '${context.tr('Chapter')} ${context.localizeNumbers(directCh?.effectiveChapterNumber ?? lastChapter)}')
                                      : (verseCh != null && !verseCh.isChapter
                                            ? '${verseCh.titleFor(app.uiLanguage)} · ${context.tr('Verse')} ${context.localizeNumbers(app.current.number)}'
                                            : (app.uiLanguage ==
                                                      AppLanguage.english
                                                  ? '${lastScripture.title} · ${verseMainCount > 1 ? '${verseCh?.effectiveChapterNumber ?? app.current.chapter}.${app.current.number}' : 'Verse ${app.current.number}'}'
                                                  : '${context.tr('Verse')} ${context.localizeNumbers(verseMainCount > 1 ? '${verseCh?.effectiveChapterNumber ?? app.current.chapter}.${app.current.number}' : '${app.current.number}')}')),
                                  translate: false,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AtmaColors.muted(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!isBookOrRitual) ...[
                            const SizedBox(width: 10),
                            Tooltip(
                              message: context.tr('Listen to Grantha Vaani'),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  key: const ValueKey(
                                    'home_resume_grantha_vaani',
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: () => app.openGranthaVaani(
                                    scriptureId: lastScripture.id,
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
                                        color: AtmaColors.accent(
                                          context,
                                        ).withValues(alpha: 0.3),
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
                          ],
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
                                color: AtmaColors.accent(
                                  context,
                                ).withValues(alpha: 0.3),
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
                      );
                    },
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
