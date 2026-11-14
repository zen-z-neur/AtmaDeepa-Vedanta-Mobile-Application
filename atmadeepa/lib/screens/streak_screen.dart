import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:nepali_utils/nepali_utils.dart';
import 'package:share_plus/share_plus.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/dipti_credit_service.dart';
import '../ui_components.dart';
import '../widgets/reward_entry.dart';
import '../services/daily_streak.dart';

class StreakFlame extends StatelessWidget {
  const StreakFlame({
    super.key,
    this.size = 88,
    this.animate = true,
    this.forceGifInTest = true,
  });

  static const String gifAssetPath = 'assets/branding/streak_flame.gif';

  final double size;
  final bool animate;
  final bool forceGifInTest;

  @override
  Widget build(BuildContext context) {
    final fallback = ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (rect) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFD28F), Color(0xFFED8B45), Color(0xFFBD4C2C)],
      ).createShader(rect),
      child: Icon(
        Icons.local_fire_department_rounded,
        size: size,
        color: Colors.white,
      ),
    );
    if (!animate) return fallback;
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        gifAssetPath,
        width: size,
        height: size,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

/// Borderless top-bar streak indicator matching [DipaBalancePill] size and design,
/// featuring a circular weekly progress ring around a prominently centered flame icon.
class StreakBalancePill extends StatelessWidget {
  const StreakBalancePill({
    super.key,
    required this.app,
    this.onTap,
    this.compact = false,
  });

  final AppController app;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([app, app.dipti]),
      builder: (context, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final count = app.dipti.streak.count;
        final outerCircleSize = compact ? 30.0 : 34.0;
        final iconSize = compact ? 19.0 : 21.0;
        final fontSize = compact ? 15.0 : 17.0;

        // Weekly progress: 1 to 7 days
        final weekDayCount = count % 7 == 0 && count > 0 ? 7 : count % 7;
        final progressFraction = (weekDayCount / 7.0).clamp(0.0, 1.0);

        return Material(
          color: Colors.transparent,
          child: InkWell(
            key: const ValueKey('streak-balance-pill'),
            borderRadius: BorderRadius.circular(22),
            onTap:
                onTap ??
                () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => StreakScreen(app: app),
                  ),
                ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 4 : 6,
                vertical: compact ? 2 : 4,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: outerCircleSize,
                    height: outerCircleSize,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Subtle glowing circular background container
                        Container(
                          width: outerCircleSize,
                          height: outerCircleSize,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: (isDark
                                    ? const Color(0xFFE88A3C)
                                    : const Color(0xFFED7E2E))
                                .withValues(alpha: isDark ? 0.14 : 0.09),
                          ),
                        ),
                        // Circular weekly progress bar
                        CustomPaint(
                          size: Size(outerCircleSize, outerCircleSize),
                          painter: _CircularStreakProgressPainter(
                            progress: progressFraction,
                            isDark: isDark,
                          ),
                        ),
                        // Centered flame icon
                        Center(
                          child: StreakFlame(size: iconSize),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    context.localizeNumbers('$count'),
                    style: TextStyle(
                      fontSize: fontSize,
                      fontWeight: FontWeight.w800,
                      height: 1.0,
                      letterSpacing: 0.2,
                      color: isDark
                          ? const Color(0xFFF3ECE6)
                          : const Color(0xFF1A1A1A),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CircularStreakProgressPainter extends CustomPainter {
  const _CircularStreakProgressPainter({
    required this.progress,
    required this.isDark,
  });

  final double progress;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = size.width * 0.082; // ~2.5px
    final radius = (size.width - strokeWidth) / 2;
    final center = Offset(size.width / 2, size.height / 2);

    // Track circle
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = (isDark ? const Color(0xFFE88A3C) : const Color(0xFFC26E28))
          .withValues(alpha: isDark ? 0.20 : 0.16);

    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    // Glowing active progress arc
    final sweepAngle = 2 * math.pi * progress;
    final startAngle = -math.pi / 2; // Start from 12 o'clock

    final activePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..shader = ui.Gradient.sweep(
        center,
        [
          const Color(0xFFFFB300), // Saffron gold
          const Color(0xFFFF7A00), // Vibrant amber flame
          const Color(0xFFE64A19), // Fiery crimson
          const Color(0xFFFFB300),
        ],
        [0.0, 0.45, 0.90, 1.0],
      );

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CircularStreakProgressPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isDark != isDark;
}

class StreakScreen extends StatefulWidget {
  const StreakScreen({super.key, required this.app});
  final AppController app;
  @override
  State<StreakScreen> createState() => _StreakScreenState();
}

class _StreakScreenState extends State<StreakScreen> {
  late NepaliDateTime _nepaliMonth;
  late DateTime _gregorianMonth;
  bool _isNepaliCalendar = true;

  static const List<String> _enShortMonths = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static const List<String> _neShortMonths = [
    'जन', 'फेब', 'मार्च', 'अप्रि', 'मे', 'जुन',
    'जुल', 'अग', 'सेप्ट', 'अक्टो', 'नोभे', 'डिसे',
  ];

  static const List<String> _nepaliWeekdaysDevanagari = [
    'आइत', 'सोम', 'मङ्गल', 'बुध', 'बिही', 'शुक्र', 'शनि',
  ];

  static const List<String> _nepaliWeekdaysEnglish = [
    'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat',
  ];

  @override
  void initState() {
    super.initState();
    final now = widget.app.dipti.streak.now;
    final nepaliNow = now.toNepaliDateTime();
    _nepaliMonth = NepaliDateTime(nepaliNow.year, nepaliNow.month);
    _gregorianMonth = DateTime(now.year, now.month);
  }

  bool _isCurrentNepaliMonth(NepaliDateTime nowNepali) {
    return _nepaliMonth.year == nowNepali.year &&
        _nepaliMonth.month == nowNepali.month;
  }

  bool _isCurrentGregorianMonth(DateTime nowGregorian) {
    return _gregorianMonth.year == nowGregorian.year &&
        _gregorianMonth.month == nowGregorian.month;
  }

  void _prevMonth() {
    setState(() {
      if (_isNepaliCalendar) {
        if (_nepaliMonth.month == 1) {
          _nepaliMonth = NepaliDateTime(_nepaliMonth.year - 1, 12);
        } else {
          _nepaliMonth = NepaliDateTime(_nepaliMonth.year, _nepaliMonth.month - 1);
        }
      } else {
        _gregorianMonth = DateTime(_gregorianMonth.year, _gregorianMonth.month - 1);
      }
    });
  }

  void _nextMonth(DateTime now) {
    final nowNepali = now.toNepaliDateTime();
    if (_isNepaliCalendar) {
      if (_isCurrentNepaliMonth(nowNepali)) return;
      setState(() {
        if (_nepaliMonth.month == 12) {
          _nepaliMonth = NepaliDateTime(_nepaliMonth.year + 1, 1);
        } else {
          _nepaliMonth = NepaliDateTime(_nepaliMonth.year, _nepaliMonth.month + 1);
        }
      });
    } else {
      if (_isCurrentGregorianMonth(now)) return;
      setState(() {
        _gregorianMonth = DateTime(_gregorianMonth.year, _gregorianMonth.month + 1);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final accent = AtmaColors.accent(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: AtmaText(
          context.tr('Your streak'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: ListenableBuilder(
        listenable: widget.app.dipti,
        builder: (context, _) {
          final streak = widget.app.dipti.streak;
          final now = streak.now;
          final isDevanagari = context.appLanguage != AppLanguage.english;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 36),
            children: [
              _buildHeroFlame(context, streak, isDark, muted, accent, isDevanagari),
              const SizedBox(height: 24),
              _buildSadhanaMilestonesCard(context, streak, isDark, muted, accent),
              const SizedBox(height: 20),
              _buildNepaliCalendarCard(context, streak, now, isDark, muted, accent, isDevanagari),
              const SizedBox(height: 20),
              _buildSadhanaRulesCard(context, isDark, muted, accent, isDevanagari),
              const SizedBox(height: 28),
              _buildMilestonesHeader(context, streak),
              const SizedBox(height: 12),
              if (streak.milestones.isEmpty)
                _buildMilestonesEmpty(context, isDark, muted, accent)
              else
                for (final award in streak.milestones)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: StreakMilestoneCard(
                      key: ValueKey('streak-milestone-${award.id}'),
                      award: award,
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }

  // --- Hero Divine Flame Section ---
  Widget _buildHeroFlame(
    BuildContext context,
    DailyStreak streak,
    bool isDark,
    Color muted,
    Color accent,
    bool isDevanagari,
  ) {
    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 176,
              height: 176,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    accent.withValues(alpha: isDark ? 0.22 : 0.14),
                    const Color(0xFFD97706).withValues(alpha: isDark ? 0.08 : 0.04),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.55, 1.0],
                ),
              ),
            ),
            const StreakFlame(size: 116),
          ],
        ),
        // Positioned streak counter closer to the flame baseline
        Transform.translate(
          offset: const Offset(0, -10),
          child: Column(
            children: [
              AtmaText(
                context.localizeNumbers('${streak.count}'),
                translate: false,
                style: TextStyle(
                  fontSize: 58,
                  height: 1.0,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -2,
                  color: isDark ? const Color(0xFFFFF7ED) : const Color(0xFF1E140F),
                ),
              ),
              const SizedBox(height: 2),
              AtmaText(
                isDevanagari ? 'दिनको अखण्ड साधना' : 'days in a row',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: isDevanagari ? 0.2 : 0.8,
                  color: isDark ? const Color(0xFFF3ECE6) : const Color(0xFF2C241E),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        AtmaText(
          isDevanagari
              ? 'आत्मदीपो भव · आफ्नो प्रकाश आफैँ बन'
              : 'A little light, rekindled every day.',
          style: TextStyle(
            fontSize: 13,
            fontStyle: FontStyle.italic,
            color: muted,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: isDark
                ? AtmaColors.elevatedDark.withValues(alpha: 0.78)
                : AtmaColors.accentTintLight.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.workspace_premium_rounded,
                size: 16,
                color: accent,
              ),
              const SizedBox(width: 6),
              AtmaText(
                isDevanagari ? 'सर्वोत्कृष्ट' : 'Personal best',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: muted,
                ),
              ),
              const SizedBox(width: 6),
              AtmaText(
                context.localizeNumbers('${streak.best}'),
                translate: false,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: isDark ? const Color(0xFFF5EFEA) : const Color(0xFF1C1410),
                ),
              ),
              const SizedBox(width: 4),
              AtmaText(
                isDevanagari ? 'दिन' : 'days',
                style: TextStyle(fontSize: 11.5, color: muted),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --- Substantial, Divine Sadhana Milestones Card ---
  Widget _buildSadhanaMilestonesCard(
    BuildContext context,
    DailyStreak streak,
    bool isDark,
    Color muted,
    Color accent,
  ) {
    final weekProgress = streak.count % 7 == 0 && streak.count > 0 ? 7 : streak.count % 7;
    final monthProgress = streak.count % 30 == 0 && streak.count > 0 ? 30 : streak.count % 30;
    final isDevanagari = context.appLanguage != AppLanguage.english;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1B1410) : const Color(0xFFFAF6F0),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark ? const Color(0xFF38261E) : const Color(0xFFE8DACF),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: isDark ? 0.22 : 0.12),
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 17,
                  color: accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AtmaText(
                  isDevanagari ? 'साधना लक्ष्य' : 'Sadhana Milestones',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.16 : 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: AtmaText(
                  isDevanagari ? 'अखण्ड नियम' : 'Consecutive Days',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // --- 1 Week Streak (7 Days) with 7 Discrete Glowing Capsules ---
          _buildWeeklySegmentedProgress(
            context,
            title: isDevanagari ? '१ हप्ताको साधना' : '1 week streak',
            current: weekProgress,
            goal: 7,
            reward: 50,
            isDark: isDark,
            muted: muted,
            accent: accent,
            isDevanagari: isDevanagari,
          ),

          const SizedBox(height: 22),

          // --- 1 Month Streak (30 Days) with Substantial Glowing Progress Bar ---
          _buildMonthlyContinuousProgress(
            context,
            title: isDevanagari ? '१ महिनाको साधना' : '1 month streak',
            current: monthProgress,
            goal: 30,
            reward: 200,
            isDark: isDark,
            muted: muted,
            accent: accent,
            isDevanagari: isDevanagari,
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklySegmentedProgress(
    BuildContext context, {
    required String title,
    required int current,
    required int goal,
    required int reward,
    required bool isDark,
    required Color muted,
    required Color accent,
    required bool isDevanagari,
  }) {
    final remaining = goal - current;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: AtmaText(
                title,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            DipaRewardAmount(amount: reward),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            AtmaText(
              context.localizeNumbers('$current/$goal'),
              translate: false,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
            const SizedBox(width: 4),
            AtmaText(
              isDevanagari ? 'दिन' : 'days',
              style: TextStyle(fontSize: 11.5, color: muted),
            ),
            const Spacer(),
            AtmaText(
              remaining == 0
                  ? (isDevanagari ? 'सम्पन्न भयो!' : 'Achieved!')
                  : (isDevanagari
                      ? '${context.localizeNumbers('$remaining')} दिन बाँकी'
                      : '$remaining days to award'),
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: remaining == 0 ? accent : muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // 7 distinct glowing capsules for the 7 days of the week
        Row(
          children: List.generate(7, (index) {
            final isFilled = index < current;
            return Expanded(
              child: Container(
                height: 12,
                margin: EdgeInsets.only(right: index == 6 ? 0 : 5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  gradient: isFilled
                      ? const LinearGradient(
                          colors: [Color(0xFFFFB255), Color(0xFFE86A35), Color(0xFFBD4522)],
                        )
                      : null,
                  color: isFilled
                      ? null
                      : (isDark ? const Color(0xFF2C2018) : const Color(0xFFE7DDD0)),
                  border: isFilled
                      ? Border.all(color: const Color(0xFFFFD28F), width: 0.8)
                      : null,
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildMonthlyContinuousProgress(
    BuildContext context, {
    required String title,
    required int current,
    required int goal,
    required int reward,
    required bool isDark,
    required Color muted,
    required Color accent,
    required bool isDevanagari,
  }) {
    final remaining = goal - current;
    final progressFraction = (current / goal).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: AtmaText(
                title,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            DipaRewardAmount(amount: reward),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            AtmaText(
              context.localizeNumbers('$current/$goal'),
              translate: false,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
            const SizedBox(width: 4),
            AtmaText(
              isDevanagari ? 'दिन' : 'days',
              style: TextStyle(fontSize: 11.5, color: muted),
            ),
            const Spacer(),
            AtmaText(
              remaining == 0
                  ? (isDevanagari ? 'सम्पन्न भयो!' : 'Achieved!')
                  : (isDevanagari
                      ? '${context.localizeNumbers('$remaining')} दिन बाँकी'
                      : '$remaining days to award'),
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: remaining == 0 ? accent : muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // Substantial, glowing 14px progress bar
        ClipRRect(
          borderRadius: BorderRadius.circular(100),
          child: Container(
            height: 14,
            width: double.infinity,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF2C2018) : const Color(0xFFE7DDD0),
            ),
            child: Stack(
              children: [
                FractionallySizedBox(
                  widthFactor: progressFraction,
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0xFFFFC56E),
                          Color(0xFFE8783D),
                          Color(0xFFBA4420),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // --- Sacred Sadhana Patra (Nepali / Bikram Sambat Calendar) Card ---
  Widget _buildNepaliCalendarCard(
    BuildContext context,
    DailyStreak streak,
    DateTime now,
    bool isDark,
    Color muted,
    Color accent,
    bool isDevanagari,
  ) {
    final nowNepali = now.toNepaliDateTime();
    final isAtMaxMonth = _isNepaliCalendar
        ? _isCurrentNepaliMonth(nowNepali)
        : _isCurrentGregorianMonth(now);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1B1410).withValues(alpha: 0.88)
            : const Color(0xFFFAF6F1).withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark
              ? const Color(0xFF38261E).withValues(alpha: 0.60)
              : const Color(0xFFE8DACF),
          width: 0.8,
        ),
      ),
      child: Column(
        children: [
          // Header: Month Title, Chevrons & Mode Toggle
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _formatCalendarMonthTitle(isDevanagari),
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        color: isDark ? const Color(0xFFFFF7ED) : const Color(0xFF1E140F),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatCalendarSubtitle(isDevanagari),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
              // Calendar System Toggle Pill (BS / AD)
              Container(
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF281C16) : const Color(0xFFECE2D6),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _calendarTab(
                      label: isDevanagari ? 'वि.सं.' : 'BS',
                      selected: _isNepaliCalendar,
                      isDark: isDark,
                      accent: accent,
                      onTap: () {
                        if (!_isNepaliCalendar) {
                          setState(() => _isNepaliCalendar = true);
                        }
                      },
                    ),
                    _calendarTab(
                      label: isDevanagari ? 'ई.सं.' : 'AD',
                      selected: !_isNepaliCalendar,
                      isDark: isDark,
                      accent: accent,
                      onTap: () {
                        if (_isNepaliCalendar) {
                          setState(() => _isNepaliCalendar = false);
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Previous month',
                onPressed: _prevMonth,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Next month',
                onPressed: isAtMaxMonth ? null : () => _nextMonth(now),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Weekday Labels
          Row(
            children: List.generate(7, (i) {
              final label = _getWeekdayLabel(i, isDevanagari);
              final isSaturday = _isNepaliCalendar ? i == 6 : false;
              return Expanded(
                child: Center(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: isSaturday
                          ? accent.withValues(alpha: 0.85)
                          : muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              );
            }),
          ),

          const SizedBox(height: 10),

          // Days Grid (either Nepali BS or Gregorian AD)
          if (_isNepaliCalendar)
            _buildNepaliDaysGrid(context, streak, nowNepali, isDark, accent, muted, isDevanagari)
          else
            _buildGregorianDaysGrid(context, streak, now, isDark, accent, muted, isDevanagari),

          const SizedBox(height: 12),
          const Divider(height: 1, thickness: 0.8),
          const SizedBox(height: 10),

          // Month Presence Summary Footer
          Row(
            children: [
              Icon(
                Icons.local_fire_department_rounded,
                size: 16,
                color: accent,
              ),
              const SizedBox(width: 6),
              AtmaText(
                _getMonthPresenceText(streak, isDevanagari),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: isDark ? const Color(0xFFF3ECE6) : const Color(0xFF2C241E),
                ),
              ),
              const Spacer(),
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent,
                ),
              ),
              const SizedBox(width: 5),
              AtmaText(
                isDevanagari ? 'अखण्ड साधना' : 'Sacred continuity',
                style: TextStyle(fontSize: 11.5, color: muted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _calendarTab({
    required String label,
    required bool selected,
    required bool isDark,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: selected
              ? (isDark ? const Color(0xFF3E281C) : Colors.white)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected
                ? accent
                : (isDark ? const Color(0xFFB5A196) : const Color(0xFF75655B)),
          ),
        ),
      ),
    );
  }

  String _formatCalendarMonthTitle(bool isDevanagari) {
    if (_isNepaliCalendar) {
      final lang = isDevanagari ? Language.nepali : Language.english;
      final formatted = NepaliDateFormat('MMMM y', lang).format(_nepaliMonth);
      return isDevanagari ? '$formatted वि.सं.' : '$formatted BS';
    } else {
      final locale = MaterialLocalizations.of(context);
      return locale.formatMonthYear(_gregorianMonth);
    }
  }

  String _formatCalendarSubtitle(bool isDevanagari) {
    if (_isNepaliCalendar) {
      final total = _nepaliMonth.totalDays;
      final firstAd = NepaliDateTime(_nepaliMonth.year, _nepaliMonth.month, 1).toDateTime();
      final lastAd = NepaliDateTime(_nepaliMonth.year, _nepaliMonth.month, total).toDateTime();
      if (isDevanagari) {
        final d1 = NepaliDateService.toDevanagariDigits('${firstAd.day}');
        final m1 = _neShortMonths[firstAd.month - 1];
        final d2 = NepaliDateService.toDevanagariDigits('${lastAd.day}');
        final m2 = _neShortMonths[lastAd.month - 1];
        final y = NepaliDateService.toDevanagariDigits('${lastAd.year}');
        return '$d1 $m1 – $d2 $m2 $y ई.सं.';
      } else {
        final m1 = _enShortMonths[firstAd.month - 1];
        final m2 = _enShortMonths[lastAd.month - 1];
        return '${firstAd.day} $m1 – ${lastAd.day} $m2, ${lastAd.year} AD';
      }
    } else {
      return isDevanagari ? 'ईस्वी संवत् क्यालेन्डर' : 'Gregorian Calendar (A.D.)';
    }
  }

  String _getWeekdayLabel(int index, bool isDevanagari) {
    if (_isNepaliCalendar) {
      return isDevanagari
          ? _nepaliWeekdaysDevanagari[index]
          : _nepaliWeekdaysEnglish[index];
    } else {
      final locale = MaterialLocalizations.of(context);
      return locale.narrowWeekdays[(index + locale.firstDayOfWeekIndex) % 7];
    }
  }

  Widget _buildNepaliDaysGrid(
    BuildContext context,
    DailyStreak streak,
    NepaliDateTime nowNepali,
    bool isDark,
    Color accent,
    Color muted,
    bool isDevanagari,
  ) {
    final totalDays = _nepaliMonth.totalDays;
    final firstDay = NepaliDateTime(_nepaliMonth.year, _nepaliMonth.month, 1);
    final offset = (firstDay.weekday - 1) % 7;
    final totalSlots = ((offset + totalDays + 6) ~/ 7) * 7;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: totalSlots,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemBuilder: (context, i) {
        final day = i - offset + 1;
        if (day < 1 || day > totalDays) return const SizedBox.shrink();

        final nepaliDayDate = NepaliDateTime(_nepaliMonth.year, _nepaliMonth.month, day);
        final gregorianEquiv = nepaliDayDate.toDateTime();
        final opened = widget.app.dipti.isDateClaimed(gregorianEquiv) ||
            streak.dates.contains(DailyStreak.key(gregorianEquiv));
        final isToday = nepaliDayDate.year == nowNepali.year &&
            nepaliDayDate.month == nowNepali.month &&
            nepaliDayDate.day == nowNepali.day;
        final isFuture = nepaliDayDate.isAfter(nowNepali);

        return _buildCalendarDayCell(
          context,
          day: day,
          opened: opened,
          isToday: isToday,
          isFuture: isFuture,
          isDark: isDark,
          accent: accent,
          muted: muted,
          isDevanagari: isDevanagari,
        );
      },
    );
  }

  Widget _buildGregorianDaysGrid(
    BuildContext context,
    DailyStreak streak,
    DateTime now,
    bool isDark,
    Color accent,
    Color muted,
    bool isDevanagari,
  ) {
    final locale = MaterialLocalizations.of(context);
    final offset = (_gregorianMonth.weekday - locale.firstDayOfWeekIndex) % 7;
    final totalDays = DateTime(_gregorianMonth.year, _gregorianMonth.month + 1, 0).day;
    final totalSlots = ((offset + totalDays + 6) ~/ 7) * 7;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: totalSlots,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemBuilder: (context, i) {
        final day = i - offset + 1;
        if (day < 1 || day > totalDays) return const SizedBox.shrink();

        final date = DateTime(_gregorianMonth.year, _gregorianMonth.month, day);
        final opened = widget.app.dipti.isDateClaimed(date) ||
            streak.dates.contains(DailyStreak.key(date));
        final isToday = DiptiCreditService.dateKey(date) == DiptiCreditService.dateKey(now);
        final isFuture = date.isAfter(DateTime(now.year, now.month, now.day));

        return _buildCalendarDayCell(
          context,
          day: day,
          opened: opened,
          isToday: isToday,
          isFuture: isFuture,
          isDark: isDark,
          accent: accent,
          muted: muted,
          isDevanagari: isDevanagari,
        );
      },
    );
  }

  Widget _buildCalendarDayCell(
    BuildContext context, {
    required int day,
    required bool opened,
    required bool isToday,
    required bool isFuture,
    required bool isDark,
    required Color accent,
    required Color muted,
    required bool isDevanagari,
  }) {
    final dayStr = context.localizeNumbers('$day');

    // Elegant translucent circular highlights without borders
    Color? backgroundColor;
    if (opened) {
      backgroundColor = accent.withValues(alpha: isDark ? 0.22 : 0.15);
    } else if (isToday) {
      backgroundColor = accent.withValues(alpha: isDark ? 0.12 : 0.08);
    }

    final textColor = opened
        ? accent
        : (isToday
            ? accent
            : (isFuture
                ? muted.withValues(alpha: 0.28)
                : (isDark ? const Color(0xFFE2D6CC) : const Color(0xFF382C24))));

    return Semantics(
      label: '$dayStr, ${opened ? 'App opened' : 'No check-in'}',
      child: ExcludeSemantics(
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: backgroundColor,
            border: null, // Zero borders as specifically requested
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                dayStr,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: (opened || isToday) ? FontWeight.w800 : FontWeight.w500,
                  color: textColor,
                ),
              ),
              if (opened)
                Container(
                  width: 3.5,
                  height: 3.5,
                  margin: const EdgeInsets.only(top: 1.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent,
                  ),
                )
              else if (isToday)
                Container(
                  width: 3,
                  height: 3,
                  margin: const EdgeInsets.only(top: 1.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: 0.5),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _getMonthPresenceText(DailyStreak streak, bool isDevanagari) {
    var count = 0;
    if (_isNepaliCalendar) {
      final total = _nepaliMonth.totalDays;
      for (var d = 1; d <= total; d++) {
        final dt = NepaliDateTime(_nepaliMonth.year, _nepaliMonth.month, d).toDateTime();
        if (widget.app.dipti.isDateClaimed(dt) || streak.dates.contains(DailyStreak.key(dt))) {
          count++;
        }
      }
    } else {
      final total = DateTime(_gregorianMonth.year, _gregorianMonth.month + 1, 0).day;
      for (var d = 1; d <= total; d++) {
        final dt = DateTime(_gregorianMonth.year, _gregorianMonth.month, d);
        if (widget.app.dipti.isDateClaimed(dt) || streak.dates.contains(DailyStreak.key(dt))) {
          count++;
        }
      }
    }

    final localizedCount = context.localizeNumbers('$count');
    if (isDevanagari) {
      return 'यस महिनाको उपस्थिति: $localizedCount दिन';
    } else {
      return 'Active this month: $localizedCount days';
    }
  }

  // --- How Your Streak Grows (Sadhana Principles) ---
  Widget _buildSadhanaRulesCard(
    BuildContext context,
    bool isDark,
    Color muted,
    Color accent,
    bool isDevanagari,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1B1410) : const Color(0xFFFAF6F0),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark ? const Color(0xFF38261E) : const Color(0xFFE8DACF),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.flare_rounded, size: 18, color: accent),
              const SizedBox(width: 8),
              AtmaText(
                isDevanagari ? 'साधना ज्योति नियम' : 'How your streak grows',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildRuleTile(
            icon: Icons.wb_sunny_outlined,
            title: isDevanagari ? 'दैनिक ज्योति · Daily Presence' : 'Daily Rekindling',
            description: isDevanagari
                ? 'पहिलो हप्ता १५ दीपबाट सुरु भई प्रतिदिन ५ दीप बढ्छ। प्रत्येक हप्तापछि वा छुटेपछि दैनिक दीप ५ बाट पुनः सुरु हुन्छ।'
                : 'Your first week starts at 15 Dipas, increasing by 5 each day. After each week or missed day, it restarts at 5.',
            isDark: isDark,
            muted: muted,
            accent: accent,
          ),
          const SizedBox(height: 12),
          _buildRuleTile(
            icon: Icons.workspace_premium_outlined,
            title: isDevanagari ? 'साप्ताहिक सिद्धि · 7-Day Awakening' : '7-Day Bonus (+50 Dipas)',
            description: isDevanagari
                ? 'प्रत्येक ७ लगातार दिनको उपस्थितिमा ५० अतिरिक्त दीप कोसेढुङ्गा पुरस्कार प्राप्त हुन्छ।'
                : 'Earn an extra 50 Dipas every 7 consecutive days of showing up.',
            isDark: isDark,
            muted: muted,
            accent: accent,
          ),
          const SizedBox(height: 12),
          _buildRuleTile(
            icon: Icons.diamond_outlined,
            title: isDevanagari ? 'मासिक साक्षात्कार · 30-Day Illumination' : '30-Day Milestone (+200 Dipas)',
            description: isDevanagari
                ? '३० दिनको अखण्ड उपस्थितिमा २०० दीप विशेष पुरस्कार प्राप्त हुन्छ।'
                : 'Earn an extra 200 Dipas for a full 30-day unbroken streak.',
            isDark: isDark,
            muted: muted,
            accent: accent,
          ),
          const SizedBox(height: 12),
          _buildRuleTile(
            icon: Icons.sync_rounded,
            title: isDevanagari ? 'नियम निरन्तरता · Sacred Continuity' : 'Unbroken Flow',
            description: isDevanagari
                ? 'दिन छुट्दा चालु निरन्तरता मात्र रिसेट हुन्छ; प्राप्त गरिएका दीप र कोसेढुङ्गाहरू सधैँ सुरक्षित रहन्छन्।'
                : 'A missed day resets your active streak; your earned achievements stay with you forever.',
            isDark: isDark,
            muted: muted,
            accent: accent,
          ),
        ],
      ),
    );
  }

  Widget _buildRuleTile({
    required IconData icon,
    required String title,
    required String description,
    required bool isDark,
    required Color muted,
    required Color accent,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          margin: const EdgeInsets.only(top: 2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: accent.withValues(alpha: isDark ? 0.16 : 0.10),
          ),
          child: Icon(icon, size: 16, color: accent),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.45,
                  color: muted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --- Milestones Section ---
  Widget _buildMilestonesHeader(BuildContext context, DailyStreak streak) {
    return Row(
      children: [
        Icon(
          Icons.military_tech_rounded,
          size: 20,
          color: AtmaColors.accent(context),
        ),
        const SizedBox(width: 8),
        AtmaText(
          context.tr('Your milestones'),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }

  Widget _buildMilestonesEmpty(
    BuildContext context,
    bool isDark,
    Color muted,
    Color accent,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1B1410) : const Color(0xFFFAF6F0),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? const Color(0xFF38261E) : const Color(0xFFE8DACF),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.local_fire_department_outlined,
            size: 36,
            color: accent.withValues(alpha: 0.6),
          ),
          const SizedBox(height: 10),
          AtmaText(
            'Your first milestone is waiting. Keep your light alive.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              color: muted,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// The saved achievement is separate from its share control, so exported cards
/// contain only the award and the invitation, without app chrome.
class StreakMilestoneCard extends StatefulWidget {
  const StreakMilestoneCard({super.key, required this.award});
  final StreakMilestone award;
  @override
  State<StreakMilestoneCard> createState() => _StreakMilestoneCardState();
}

class _StreakMilestoneCardState extends State<StreakMilestoneCard> {
  final _capture = GlobalKey();
  final _shareAnchor = GlobalKey();
  bool _sharing = false;

  Future<void> _share() async {
    setState(() => _sharing = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final boundary =
          _capture.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final picture = await boundary.toImage(pixelRatio: 3);
      final png = await picture.toByteData(format: ui.ImageByteFormat.png);
      picture.dispose();
      if (!mounted || png == null) return;
      final box = _shareAnchor.currentContext!.findRenderObject()! as RenderBox;
      const link = String.fromEnvironment('APP_INVITE_URL');
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              png.buffer.asUint8List(),
              mimeType: 'image/png',
              name: 'AtmaDeepa-streak-${widget.award.days}.png',
            ),
          ],
          fileNameOverrides: ['AtmaDeepa-streak-${widget.award.days}.png'],
          text:
              '${context.tr('Keep your light alive. Join me on AtmaDeepa.')} ${context.localizeNumbers('${widget.award.days}')} ${context.tr('days in a row')}.\n${context.tr('Bhagavad Gita · Vedanta · AI Acharya')}${link.isEmpty ? '' : '\n$link'}',
          subject: 'AtmaDeepa',
          sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {
      if (mounted) showMessage(context, 'Could not share. Please try again.');
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final award = widget.award;
    final awardDt = DateTime.parse(award.date);
    final isDevanagari = context.appLanguage != AppLanguage.english;

    String dateDisplay;
    try {
      final nepaliDt = awardDt.toNepaliDateTime();
      if (isDevanagari) {
        final bsFormatted = NepaliDateFormat('d MMMM y', Language.nepali).format(nepaliDt);
        dateDisplay = '$bsFormatted वि.सं.';
      } else {
        final bsFormatted = NepaliDateFormat('d MMMM y', Language.english).format(nepaliDt);
        dateDisplay = '$bsFormatted BS';
      }
    } catch (_) {
      dateDisplay = MaterialLocalizations.of(context).formatMediumDate(awardDt);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RepaintBoundary(
          key: _capture,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF36231A), Color(0xFF160E0B)],
              ),
              border: Border.all(
                color: const Color(0xFF76513B).withValues(alpha: .6),
              ),
            ),
            child: DefaultTextStyle(
              style: Theme.of(context).textTheme.bodyMedium!
                  .copyWith(color: const Color(0xFFF9EFE4)),
              child: Column(
                children: [
                  const AtmaText(
                    'ATMADEEPA',
                    translate: false,
                    style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 4,
                      color: Color(0xFFECA16C),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const StreakFlame(size: 68),
                  AtmaText(
                    context.localizeNumbers('${award.days}'),
                    translate: false,
                    style: const TextStyle(
                      fontSize: 48,
                      height: 1.1,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFF9EFE4),
                    ),
                  ),
                  AtmaText(
                    isDevanagari ? 'दिनको अखण्ड साधना' : 'days in a row',
                    style: const TextStyle(fontSize: 14, color: Color(0xFFF9EFE4)),
                  ),
                  const SizedBox(height: 12),
                  AtmaText(
                    award.isMonthly
                        ? (isDevanagari ? 'अखण्ड मासिक प्रदीप्ति' : 'A month of inner light')
                        : (isDevanagari ? 'साप्ताहिक आत्मजागृति' : 'A week of inner light'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFF9EFE4),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      DipaRewardAmount(
                        amount: award.reward,
                        color: const Color(0xFFF3A467),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    dateDisplay,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFFBFA896),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Divider(color: Color(0xFF584030), height: 1),
                  ),
                  const AtmaText(
                    'Keep your light alive. Join me on AtmaDeepa.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Color(0xFFF9EFE4)),
                  ),
                  const SizedBox(height: 6),
                  const AtmaText(
                    'Bhagavad Gita · Vedanta · AI Acharya',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 10, color: Color(0xFFBFA896)),
                  ),
                ],
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            key: _shareAnchor,
            onPressed: _sharing ? null : _share,
            icon: Icon(
              _sharing
                  ? Icons.hourglass_empty_rounded
                  : Icons.ios_share_rounded,
              size: 17,
            ),
            label: const AtmaText('Share milestone'),
          ),
        ),
      ],
    );
  }
}
