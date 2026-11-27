import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../sangha/circle_practice.dart';
import '../sangha/sangha_models.dart';
import '../sangha/sangha_service.dart';
import '../sangha/sangha_widgets.dart';
import '../services/practice_milestone.dart';
import '../screens/login_screen.dart';
import '../ui_components.dart';
import 'access_notice.dart';
import 'dipa_widgets.dart';

enum BadgeShape {
  circle,
  hexagon,
  octagon,
  shield,
  arch,
  diamond,
  petal,
  bell,
  seal,
  lotus;

  Path getPath(Rect rect) {
    return switch (this) {
      BadgeShape.circle => Path()..addOval(rect),
      BadgeShape.hexagon => _hexagon(rect),
      BadgeShape.octagon => _octagon(rect),
      BadgeShape.shield => _shield(rect),
      BadgeShape.arch => _arch(rect),
      BadgeShape.diamond => _diamond(rect),
      BadgeShape.petal => _petal(rect),
      BadgeShape.bell => _bell(rect),
      BadgeShape.seal => _seal(rect),
      BadgeShape.lotus => _lotus(rect),
    };
  }

  static Path _hexagon(Rect rect) {
    final path = Path();
    final cx = rect.center.dx;
    final cy = rect.center.dy;
    final r = math.min(rect.width, rect.height) / 2;
    for (int i = 0; i < 6; i++) {
      final angle = (60 * i - 30) * math.pi / 180;
      final x = cx + r * math.cos(angle);
      final y = cy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    return path;
  }

  static Path _octagon(Rect rect) {
    final path = Path();
    final l = rect.left;
    final t = rect.top;
    final r = rect.right;
    final b = rect.bottom;
    final c = rect.width * 0.28;

    path.moveTo(l + c, t);
    path.lineTo(r - c, t);
    path.lineTo(r, t + c);
    path.lineTo(r, b - c);
    path.lineTo(r - c, b);
    path.lineTo(l + c, b);
    path.lineTo(l, b - c);
    path.lineTo(l, t + c);
    path.close();
    return path;
  }

  static Path _shield(Rect rect) {
    final path = Path();
    final w = rect.width;
    final h = rect.height;
    final l = rect.left;
    final t = rect.top;
    final r = rect.right;
    final b = rect.bottom;
    final cx = rect.center.dx;
    final rTop = w * 0.12;

    path.moveTo(l + rTop, t);
    path.lineTo(r - rTop, t);
    path.quadraticBezierTo(r, t, r, t + rTop);
    path.lineTo(r, t + h * 0.52);
    path.cubicTo(r, t + h * 0.78, cx + w * 0.16, b, cx, b);
    path.cubicTo(cx - w * 0.16, b, l, t + h * 0.78, l, t + h * 0.52);
    path.lineTo(l, t + rTop);
    path.quadraticBezierTo(l, t, l + rTop, t);
    path.close();
    return path;
  }

  static Path _arch(Rect rect) {
    final path = Path();
    final l = rect.left;
    final t = rect.top;
    final r = rect.right;
    final b = rect.bottom;
    final w = rect.width;
    final rBot = w * 0.14;

    path.moveTo(l, t + w * 0.44);
    path.arcToPoint(Offset(r, t + w * 0.44), radius: Radius.circular(w * 0.44));
    path.lineTo(r, b - rBot);
    path.quadraticBezierTo(r, b, r - rBot, b);
    path.lineTo(l + rBot, b);
    path.quadraticBezierTo(l, b, l, b - rBot);
    path.close();
    return path;
  }

  static Path _diamond(Rect rect) {
    final path = Path();
    final cx = rect.center.dx;
    final cy = rect.center.dy;
    final l = rect.left;
    final t = rect.top;
    final r = rect.right;
    final b = rect.bottom;
    final cr = rect.width * 0.10;

    path.moveTo(cx - cr, t + cr);
    path.quadraticBezierTo(cx, t, cx + cr, t + cr);
    path.lineTo(r - cr, cy - cr);
    path.quadraticBezierTo(r, cy, r - cr, cy + cr);
    path.lineTo(cx + cr, b - cr);
    path.quadraticBezierTo(cx, b, cx - cr, b - cr);
    path.lineTo(l + cr, cy + cr);
    path.quadraticBezierTo(l, cy, l + cr, cy - cr);
    path.close();
    return path;
  }

  static Path _petal(Rect rect) {
    final path = Path();
    final l = rect.left;
    final t = rect.top;
    final r = rect.right;
    final b = rect.bottom;
    final sharp = rect.width * 0.48;
    final blunt = rect.width * 0.14;

    path.moveTo(l + sharp, t);
    path.lineTo(r - blunt, t);
    path.quadraticBezierTo(r, t, r, t + blunt);
    path.lineTo(r, b - sharp);
    path.quadraticBezierTo(r, b, r - sharp, b);
    path.lineTo(l + blunt, b);
    path.quadraticBezierTo(l, b, l, b - blunt);
    path.lineTo(l, t + sharp);
    path.quadraticBezierTo(l, t, l + sharp, t);
    path.close();
    return path;
  }

  static Path _bell(Rect rect) {
    final path = Path();
    final w = rect.width;
    final l = rect.left;
    final t = rect.top;
    final r = rect.right;
    final b = rect.bottom;
    final cx = rect.center.dx;
    path.moveTo(cx, t);
    path.cubicTo(
      r - w * .10,
      t + w * .08,
      r - w * .12,
      b - w * .27,
      r,
      b - w * .14,
    );
    path.quadraticBezierTo(cx, b, l, b - w * .14);
    path.cubicTo(l + w * .12, b - w * .27, l + w * .10, t + w * .08, cx, t);
    path.close();
    return path;
  }

  static Path _seal(Rect rect) {
    final path = Path();
    final radius = math.min(rect.width, rect.height) / 2;
    for (int i = 0; i < 16; i++) {
      final angle = -math.pi / 2 + i * math.pi / 8;
      final r = i.isEven ? radius : radius * .86;
      final point =
          rect.center + Offset(math.cos(angle) * r, math.sin(angle) * r);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    return path;
  }

  static Path _lotus(Rect rect) {
    final path = Path();
    final l = rect.left;
    final t = rect.top;
    final r = rect.right;
    final b = rect.bottom;
    final cx = rect.center.dx;
    final w = rect.width;
    final h = rect.height;
    path.moveTo(cx, t);
    path.cubicTo(r - w * .04, t + h * .20, r, t + h * .72, cx, b);
    path.cubicTo(l, t + h * .72, l + w * .04, t + h * .20, cx, t);
    path.close();
    return path;
  }
}

extension on PracticePath {
  BadgeShape get shape => switch (this) {
    PracticePath.shloka => BadgeShape.circle,
    PracticePath.scripture => BadgeShape.arch,
    PracticePath.parayana => BadgeShape.petal,
    PracticePath.reflection => BadgeShape.octagon,
    PracticePath.quiz => BadgeShape.hexagon,
    PracticePath.sankalpa => BadgeShape.diamond,
    PracticePath.chanting => BadgeShape.bell,
    PracticePath.acharya => BadgeShape.seal,
    PracticePath.innerGuidance => BadgeShape.lotus,
    PracticePath.sadhana => BadgeShape.circle,
    PracticePath.streak => BadgeShape.shield,
  };
}

(dynamic, Color) getBadgeVisual(PracticeMilestone badge) {
  final path = badge.path;
  final target = badge.target;

  final tint = switch (path) {
    PracticePath.shloka => const Color(0xFFD97706),
    PracticePath.parayana => const Color(0xFFC2410C),
    PracticePath.scripture => const Color(0xFFB45309),
    PracticePath.reflection => const Color(0xFF0D9488),
    PracticePath.quiz => const Color(0xFF7C3AED),
    PracticePath.sankalpa => const Color(0xFF059669),
    PracticePath.chanting => const Color(0xFF2563A8),
    PracticePath.acharya => const Color(0xFF5B50A5),
    PracticePath.innerGuidance => const Color(0xFFB34F72),
    PracticePath.sadhana => const Color(0xFF0E8A7D),
    PracticePath.streak => const Color(0xFFEA580C),
  };

  final dynamic icon = switch (path) {
    PracticePath.shloka => switch (target) {
      1 => Icons.menu_book_rounded,
      3 || 5 || 10 => Icons.spa_rounded,
      18 || 27 => Icons.brightness_7_rounded,
      _ => 'ॐ',
    },
    PracticePath.quiz => switch (target) {
      3 => Icons.lightbulb_rounded,
      7 => Icons.psychology_rounded,
      15 => Icons.balance_rounded,
      30 => Icons.self_improvement_rounded,
      60 => Icons.explore_rounded,
      108 || 180 || 365 => 'ॐ',
      _ => Icons.psychology_alt_rounded,
    },
    PracticePath.reflection => switch (target) {
      1 => Icons.edit_note_rounded,
      3 => Icons.auto_stories_rounded,
      7 => Icons.insights_rounded,
      18 => Icons.menu_book_rounded,
      36 => Icons.self_improvement_rounded,
      54 => Icons.history_edu_rounded,
      _ => 'ॐ',
    },
    PracticePath.sankalpa => switch (target) {
      1 => Icons.spa_rounded,
      3 => Icons.nature_people_rounded,
      7 => Icons.self_improvement_rounded,
      18 => Icons.park_rounded,
      30 => Icons.shield_rounded,
      54 => Icons.favorite_rounded,
      _ => 'ॐ',
    },
    PracticePath.streak => switch (target) {
      7 => Icons.local_fire_department_rounded,
      10 => Icons.whatshot_rounded,
      18 => Icons.all_inclusive_rounded,
      30 => Icons.wb_sunny_rounded,
      60 => Icons.brightness_high_rounded,
      90 => Icons.flare_rounded,
      180 => Icons.fireplace_rounded,
      _ => 'ॐ',
    },
    PracticePath.scripture => switch (target) {
      2 => Icons.menu_book_rounded,
      3 => Icons.auto_stories_rounded,
      5 => Icons.account_balance_rounded,
      8 => Icons.temple_hindu_rounded,
      12 => Icons.library_books_rounded,
      _ => 'ॐ',
    },
    PracticePath.parayana => 'ॐ',
    PracticePath.chanting => switch (target) {
      1 => Icons.hearing_rounded,
      3 || 7 => Icons.graphic_eq_rounded,
      18 || 36 => Icons.waves_rounded,
      54 || 108 => Icons.music_note_rounded,
      _ => 'ॐ',
    },
    PracticePath.acharya => switch (badge.metric) {
      PracticeMetric.acharyaDialogueDepth => Icons.forum_rounded,
      _ => target <= 7 ? Icons.question_answer_rounded : Icons.school_rounded,
    },
    PracticePath.innerGuidance => switch (badge.metric) {
      PracticeMetric.innerGuidancePractices => Icons.spa_rounded,
      _ =>
        target <= 7
            ? Icons.favorite_outline_rounded
            : Icons.self_improvement_rounded,
    },
    PracticePath.sadhana => switch (target) {
      1 => Icons.self_improvement_rounded,
      3 || 7 => Icons.spa_rounded,
      18 || 36 => Icons.wb_twilight_rounded,
      54 => Icons.brightness_5_rounded,
      _ => 'ॐ',
    },
  };

  return (icon, tint);
}

String milestoneGoal(BuildContext context, PracticeMilestone badge) {
  final source = switch (badge.path) {
    PracticePath.shloka when badge.target == 1 => 'Read your first shloka.',
    PracticePath.shloka => 'Read {n} different shlokas.',
    PracticePath.scripture => 'Read a passage from each of {n} scriptures.',
    PracticePath.parayana => 'Read all {n} passages in this scripture.',
    PracticePath.reflection when badge.target == 1 =>
      'Save a reflection on a passage.',
    PracticePath.reflection =>
      'Save a reflection on each of {n} different passages.',
    PracticePath.quiz => 'Complete the daily quiz on {n} different days.',
    PracticePath.sankalpa when badge.target == 1 =>
      'Complete your first daily Sankalpa triad.',
    PracticePath.sankalpa =>
      'Complete the daily Sankalpa triad on {n} different days.',
    PracticePath.chanting when badge.target == 1 =>
      'Listen to your first generated chant.',
    PracticePath.chanting => 'Listen to {n} generated chants.',
    PracticePath.acharya
        when badge.metric == PracticeMetric.acharyaDialogueDepth =>
      'Continue one Acharya dialogue for {n} thoughtful exchanges.',
    PracticePath.acharya when badge.target == 1 =>
      'Complete your first inquiry with AI Acharya.',
    PracticePath.acharya => 'Complete {n} inquiries with AI Acharya.',
    PracticePath.innerGuidance
        when badge.metric == PracticeMetric.innerGuidancePractices =>
      'Complete the three-step practice for {n} different inner states.',
    PracticePath.innerGuidance when badge.target == 1 =>
      'Complete your first Inner Guidance exchange.',
    PracticePath.innerGuidance => 'Complete {n} Inner Guidance exchanges.',
    PracticePath.sadhana when badge.target == 1 =>
      'Complete your first Sadhana practice.',
    PracticePath.sadhana => 'Complete {n} Sadhana practices.',
    PracticePath.streak => 'Practice for {n} consecutive days.',
  };
  return context
      .tr(source)
      .replaceAll('{n}', context.localizeNumbers('${badge.target}'));
}

class _BadgeMedallionPainter extends CustomPainter {
  const _BadgeMedallionPainter({
    required this.shape,
    required this.tint,
    required this.earned,
    required this.isDark,
    required this.glowPulse,
  });

  final BadgeShape shape;
  final Color tint;
  final bool earned;
  final bool isDark;
  final double glowPulse;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final outerPath = shape.getPath(rect.deflate(2));
    final innerPath = shape.getPath(rect.deflate(size.width * 0.08));

    if (earned) {
      // 1. Dynamic or steady outer glow
      final glowPaint = Paint()
        ..color = tint.withValues(alpha: 0.28 + 0.30 * glowPulse)
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          size.width * (0.07 + 0.09 * glowPulse),
        );
      canvas.drawPath(outerPath, glowPaint);

      // 2. Outer metallic bezel
      final outerGradient = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(tint, Colors.white, 0.75)!,
          tint,
          Color.lerp(tint, Colors.black, 0.28)!,
          Color.lerp(tint, Colors.white, 0.60)!,
        ],
        stops: const [0.0, 0.35, 0.75, 1.0],
      );
      final outerFillPaint = Paint()..shader = outerGradient.createShader(rect);
      canvas.drawPath(outerPath, outerFillPaint);

      // 3. Inner recessed core
      final innerGradient = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(tint, const Color(0xFF1A120D), 0.72)!,
          const Color(0xFF110A07),
        ],
      );
      final innerFillPaint = Paint()..shader = innerGradient.createShader(rect);
      canvas.drawPath(innerPath, innerFillPaint);

      // 4. Inner metallic stroke
      final innerStrokePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = Color.lerp(tint, Colors.white, 0.50)!.withValues(alpha: 0.65);
      canvas.drawPath(innerPath, innerStrokePaint);
    } else {
      // Minimal elegant stone / sand finish for locked badges
      const stoneBorder = Color(0xFFC7BDB3);
      const stoneOuter = Color(0xFFEDE8E0);
      const stoneInner = Color(0xFFE2DDD5);

      final outerPaint = Paint()..color = stoneOuter;
      canvas.drawPath(outerPath, outerPaint);

      final innerPaint = Paint()..color = stoneInner;
      canvas.drawPath(innerPath, innerPaint);

      final borderPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = stoneBorder;
      canvas.drawPath(outerPath, borderPaint);

      final innerBorderPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = stoneBorder;
      canvas.drawPath(innerPath, innerBorderPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _BadgeMedallionPainter oldDelegate) =>
      oldDelegate.shape != shape ||
      oldDelegate.tint != tint ||
      oldDelegate.earned != earned ||
      oldDelegate.isDark != isDark ||
      oldDelegate.glowPulse != glowPulse;
}

class PracticeMedallion extends StatefulWidget {
  const PracticeMedallion(
    this.badge, {
    super.key,
    required this.earned,
    this.unseen = false,
    this.size = 72,
  });

  final PracticeMilestone badge;
  final bool earned;
  final bool unseen;
  final double size;

  @override
  State<PracticeMedallion> createState() => _PracticeMedallionState();
}

class _PracticeMedallionState extends State<PracticeMedallion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isTest = WidgetsBinding.instance.runtimeType.toString().contains(
      'Test',
    );
    if (MediaQuery.disableAnimationsOf(context) || isTest || !widget.unseen) {
      _pulseController.stop();
      _pulseController.value = 0.5;
    } else if (!_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant PracticeMedallion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.unseen && !_pulseController.isAnimating) {
      final isTest = WidgetsBinding.instance.runtimeType.toString().contains(
        'Test',
      );
      if (!isTest && !MediaQuery.disableAnimationsOf(context)) {
        _pulseController.repeat(reverse: true);
      }
    } else if (!widget.unseen && _pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.value = 0.5;
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (visual, tint) = getBadgeVisual(widget.badge);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = widget.earned
        ? const Color(0xfffff2d8)
        : const Color(0xFF756C64);

    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _pulseController,
        builder: (context, _) {
          final pulse = widget.unseen ? _pulseController.value : 0.0;
          return SizedBox(
            width: widget.size,
            height: widget.size,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _BadgeMedallionPainter(
                      shape: widget.badge.path.shape,
                      tint: tint,
                      earned: widget.earned,
                      isDark: dark,
                      glowPulse: pulse,
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(widget.size * 0.14),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (visual is String)
                          Text(
                            visual,
                            style: TextStyle(
                              fontSize: widget.size * .34,
                              fontWeight: FontWeight.w900,
                              color: ink,
                              height: 1.0,
                            ),
                          )
                        else
                          Icon(
                            visual as IconData,
                            size: widget.size * .30,
                            color: ink,
                          ),
                        const SizedBox(height: 2),
                        Text(
                          context.localizeNumbers('${widget.badge.target}'),
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(
                            fontSize: widget.size * .19,
                            fontWeight: FontWeight.w800,
                            color: ink,
                            height: 1.05,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (widget.unseen)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      padding: const EdgeInsets.all(3.0),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFFFB300),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFF8F00)
                                .withValues(alpha: 0.6),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        size: widget.size * 0.16,
                        color: const Color(0xFF1B0B04),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class MilestoneCollection extends StatelessWidget {
  const MilestoneCollection(this.app, {super.key});
  final AppController app;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([app, app.auth, app.connectivity]),
    builder: (context, _) {
      if (app.isLimitedAccessMode) {
        return FeatureUnavailableScaffold(
          app: app,
          feature: RestrictedFeature.milestones,
        );
      }
      return Scaffold(
        appBar: AppBar(title: const AtmaText('Your milestones')),
        body: MilestoneGallery(app),
      );
    },
  );
}

class MilestoneGallery extends StatefulWidget {
  const MilestoneGallery(this.app, {super.key, this.header});
  final AppController app;
  final Widget? header;
  @override
  State<MilestoneGallery> createState() => _MilestoneGalleryState();
}

class _MilestoneGalleryState extends State<MilestoneGallery> {
  String filter = 'All';
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.app.dipti,
    builder: (context, _) {
      final wallet = widget.app.dipti;
      final earned = wallet.badgeDates;
      final badges = PracticeMilestone.all
          .where(
            (b) =>
                filter == 'All' ||
                filter == b.path.label ||
                (filter == 'Earned' && earned.containsKey(b.id)),
          )
          .toList();
      return LayoutBuilder(
        builder: (context, bounds) {
          final width = bounds.maxWidth - 32;
          final columns =
              (width / (108 * MediaQuery.textScalerOf(context).scale(1)))
                  .floor()
                  .clamp(1, 5);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              if (widget.header != null) ...[
                widget.header!,
                const SizedBox(height: 24),
              ],
              Row(
                children: [
                  Expanded(
                    child: AtmaText(
                      'Your collection',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  Text(
                    context.localizeNumbers(
                      '${earned.length} / ${PracticeMilestone.all.length}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: earned.length / PracticeMilestone.all.length,
              ),
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final title in [
                      'All',
                      'Earned',
                      ...PracticePath.values.map((p) => p.label),
                    ])
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: ChoiceChip(
                          showCheckmark: false,
                          label: AtmaText(title),
                          selected: filter == title,
                          onSelected: (_) => setState(() => filter = title),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (!widget.app.auth.isAuthenticated)
                ListTile(
                  title: const AtmaText(
                    'Sign in to save badges and earn Dipas.',
                  ),
                  trailing: TextButton(
                    child: const AtmaText('Sign in'),
                    onPressed: () => Navigator.of(context).push(
                      AtmaPageRoute<void>(
                        builder: (_) => LoginScreen(
                          app: widget.app,
                          isPushed: true,
                          preserveRoute: true,
                        ),
                      ),
                    ),
                  ),
                ),
              if (badges.isEmpty && widget.app.auth.isAuthenticated)
                const AtmaText('Open your first shloka to earn a badge.'),
              for (int start = 0; start < badges.length; start += columns)
                Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final badge in badges.skip(start).take(columns))
                        SizedBox(
                          width: width / columns,
                          child: _badgeTile(
                            context,
                            badge,
                            earned[badge.id] != null,
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      );
    },
  );

  Widget _badgeTile(
    BuildContext context,
    PracticeMilestone badge,
    bool earned,
  ) {
    final progress = math.min(
      widget.app.dipti.practiceProgress(badge),
      badge.target,
    );
    final fraction = context.localizeNumbers('$progress / ${badge.target}');
    return Semantics(
      button: true,
      label:
          '${context.tr(badge.name)}, ${context.tr(earned ? 'Earned' : 'Locked')}',
      hint: earned
          ? context.tr('Share milestone')
          : '${context.tr(badge.path.measure)} · $fraction',
      excludeSemantics: true,
      onTap: () => showMilestone(context, widget.app, badge),
      child: InkWell(
        key: ValueKey('badge-${badge.id}'),
        borderRadius: BorderRadius.circular(16),
        onTap: () => showMilestone(context, widget.app, badge),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Column(
            children: [
              PracticeMedallion(
                badge,
                earned: earned,
                unseen:
                    earned && !widget.app.dipti.isMilestoneClaimed(badge.id),
                size: 82,
              ),
              const SizedBox(height: 8),
              AtmaText(
                badge.name,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: earned
                      ? Theme.of(context).colorScheme.onSurface
                      : AtmaColors.muted(context),
                ),
              ),
              const SizedBox(height: 3),
              if (earned)
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  children: [
                    Icon(
                      Icons.ios_share_rounded,
                      size: 13,
                      color: AtmaColors.accent(context),
                    ),
                    AtmaText(
                      widget.app.dipti.isMilestoneClaimed(badge.id)
                          ? 'Share'
                          : 'Ready to claim',
                      style: TextStyle(
                        fontSize: 12,
                        color: AtmaColors.accent(context),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                )
              else
                Text(
                  fraction,
                  style: TextStyle(
                    color: AtmaColors.muted(context),
                    fontSize: 12,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class AchievementCard extends StatelessWidget {
  const AchievementCard(this.badge, this.date, {super.key});
  final PracticeMilestone badge;
  final String date;
  @override
  Widget build(BuildContext context) {
    const cream = Color(0xfffcf1df);
    final description = milestoneGoal(context, badge);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff473025), Color(0xff201713)],
        ),
      ),
      child: Column(
        children: [
          const Text(
            'ATMADEEPA',
            style: TextStyle(
              color: Color(0xffe2bb95),
              fontSize: 11,
              letterSpacing: 3,
            ),
          ),
          const SizedBox(height: 18),
          PracticeMedallion(badge, earned: true, size: 92),
          const SizedBox(height: 14),
          AtmaText(
            badge.name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: cream,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(color: cream),
          ),
          const SizedBox(height: 16),
          Text(
            '${context.localizeNumbers('+${badge.reward}')} ${context.tr('Dipas')}',
            style: const TextStyle(
              color: Color(0xffffc17e),
              fontWeight: FontWeight.bold,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              MaterialLocalizations.of(context)
                  .formatFullDate(DateTime.parse(date)),
              style: const TextStyle(color: Color(0xffe0cdbb), fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> shareMilestoneToCircle(
  BuildContext context,
  AppController app,
  SharedMilestone card,
) async {
  final owner = app.sangha.uid;
  if (!await ensureSanghaMember(context, app) ||
      !context.mounted ||
      owner == null ||
      owner != app.sangha.uid) {
    return;
  }
  final joined = app.sangha.practiceCircles.entries;
  if (joined.isEmpty) {
    showMessage(context, 'Join a circle to share your achievement.');
    return;
  }
  final circle = await showDialog<String>(
    context: context,
    builder: (dialog) => SimpleDialog(
      title: const AtmaText('Share to Sangha'),
      children: [
        for (final c in joined)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialog, c.key),
            child: AtmaText(
              c.value,
              translate: SanghaCircle.all.any((circle) => circle.id == c.key),
            ),
          ),
      ],
    ),
  );
  if (circle == null || !context.mounted) return;
  try {
    await app.shareCircleMilestone(owner, circle, card);
    if (context.mounted) showMessage(context, 'Shared with your circle.');
  } catch (e) {
    if (context.mounted) showMessage(context, SanghaService.message(e));
  }
}

Future<void> showMilestone(
  BuildContext context,
  AppController app,
  PracticeMilestone badge,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: Colors.transparent,
  barrierColor: Colors.black.withValues(alpha: .68),
  builder: (_) => _BadgeDetails(app, badge),
);

class _BadgeDetails extends StatefulWidget {
  const _BadgeDetails(this.app, this.badge);
  final AppController app;
  final PracticeMilestone badge;
  @override
  State<_BadgeDetails> createState() => _BadgeDetailsState();
}

Future<ShareParams> achievementImageShare(
  RenderRepaintBoundary boundary,
  PracticeMilestone badge,
  String title,
) async {
  final origin = boundary.localToGlobal(Offset.zero) & boundary.size;
  final image = await boundary.toImage(pixelRatio: 3);
  try {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    if (bytes == null) throw StateError('Could not encode achievement card.');
    final filename = 'AtmaDeepa-${badge.id}.png';
    return ShareParams(
      files: [
        XFile.fromData(
          bytes.buffer.asUint8List(),
          mimeType: 'image/png',
          name: filename,
        ),
      ],
      fileNameOverrides: [filename],
      subject: title,
      sharePositionOrigin: origin,
    );
  } finally {
    image.dispose();
  }
}

class _BadgeDetailsState extends State<_BadgeDetails> {
  final capture = GlobalKey();
  bool busy = false;
  Future<void> _share(bool external) async {
    final earnedDay = widget.app.dipti.badgeDates[widget.badge.id];
    if (earnedDay == null || busy) return;
    setState(() => busy = true);
    try {
      final card = SharedMilestone(widget.badge, earnedDay);
      if (!external) {
        await shareMilestoneToCircle(context, widget.app, card);
        return;
      }
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final boundary =
          capture.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final params = await achievementImageShare(
        boundary,
        widget.badge,
        context.tr(widget.badge.name),
      );
      if (mounted) await SharePlus.instance.share(params);
    } catch (_) {
      if (mounted) showMessage(context, 'Could not share. Please try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.app.dipti,
    builder: (context, _) {
      final badge = widget.badge;
      final date = widget.app.dipti.badgeDates[badge.id];
      final progress = math.min(
        widget.app.dipti.practiceProgress(badge),
        badge.target,
      );
      final theme = Theme.of(context);
      final dark = theme.brightness == Brightness.dark;
      return Padding(
        padding: EdgeInsets.only(
          top: 24,
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Dialog(
          backgroundColor: dark
              ? AtmaColors.elevatedDark
              : AtmaColors.elevatedLight,
          surfaceTintColor: Colors.transparent,
          elevation: 12,
          constraints: const BoxConstraints(maxWidth: 400),
          insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
            side: BorderSide(color: AtmaColors.line(context)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(22, 8, 8, 4),
                child: Row(
                  children: [
                    Icon(
                      date == null
                          ? Icons.lock_outline_rounded
                          : Icons.check_circle_outline,
                      size: 17,
                      color: AtmaColors.muted(context),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AtmaText(
                        date == null
                            ? 'Locked'
                            : widget.app.dipti.isMilestoneClaimed(badge.id)
                            ? 'Earned'
                            : 'Ready to claim',
                        style: theme.textTheme.labelLarge,
                      ),
                    ),
                    CloseButton(onPressed: () => Navigator.of(context).pop()),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (date == null)
                        _LockedMilestone(badge, progress)
                      else ...[
                        RepaintBoundary(
                          key: capture,
                          child: AchievementCard(badge, date),
                        ),
                        const SizedBox(height: 18),
                        if (!widget.app.dipti.isMilestoneClaimed(badge.id))
                          AtmaFilledButton.icon(
                            onPressed: () =>
                                widget.app.dipti.claimMilestone(badge.id),
                            icon: const Icon(Icons.redeem_outlined, size: 18),
                            label: AtmaText(
                              "${context.tr('Claim reward')} · ${context.localizeNumbers('${badge.reward}')} ${context.tr('Dipas')}",
                              translate: false,
                            ),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.check_circle_outline,
                                  size: 16,
                                  color: AtmaColors.muted(context),
                                ),
                                const SizedBox(width: 6),
                                AtmaText(
                                  'Reward claimed',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: AtmaColors.muted(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: busy ? null : () => _share(false),
                          icon: const Icon(Icons.groups_outlined, size: 18),
                          label: const AtmaText('Share to Sangha'),
                        ),
                        const SizedBox(height: 10),
                        TextButton.icon(
                          onPressed: busy ? null : () => _share(true),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 12,
                            ),
                            shape: const StadiumBorder(),
                          ),
                          icon: const Icon(Icons.ios_share, size: 18),
                          label: const AtmaText('Share image'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _LockedMilestone extends StatelessWidget {
  const _LockedMilestone(this.badge, this.progress);
  final PracticeMilestone badge;
  final int progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = AtmaColors.muted(context);
    final fraction = context.localizeNumbers('$progress / ${badge.target}');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: AtmaColors.surfaceDark,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 22, 16, 20),
            child: Column(
              children: [
                AtmaText(
                  badge.path.label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: const Color(0xffd6c6b9),
                  ),
                ),
                const SizedBox(height: 12),
                PracticeMedallion(badge, earned: false, size: 96),
                const SizedBox(height: 14),
                AtmaText(
                  badge.name,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: const Color(0xfffcf1df),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  milestoneGoal(context, badge),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: const Color(0xffd6c6b9),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: AtmaText(
                'Your progress',
                style: theme.textTheme.labelLarge,
              ),
            ),
            Text(fraction, style: theme.textTheme.labelLarge),
          ],
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: progress / badge.target,
          color: muted,
          backgroundColor: AtmaColors.line(context),
          borderRadius: BorderRadius.circular(4),
          semanticsLabel: context.tr('Your progress'),
        ),
        const SizedBox(height: 18),
        const Divider(height: 1),
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AtmaText('Reward', style: theme.textTheme.labelLarge),
            Text.rich(
              TextSpan(
                children: [
                  const WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: DipaIcon(
                      size: 23,
                      glow: false,
                      adaptiveToTheme: true,
                    ),
                  ),
                  TextSpan(
                    text:
                        '  ${context.localizeNumbers("${badge.reward}")} ${context.tr("Dipas")}',
                  ),
                ],
              ),
              style: theme.textTheme.titleSmall,
            ),
          ],
        ),
      ],
    );
  }
}
