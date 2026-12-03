import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../services/cloud_asset_manager.dart';

/// Bespoke, sacred artistic canvas illustrations for each Vedantic Concept & Nyāya.
/// Renders rich, painterly compositions with warm saffron/gold/terracotta/indigo palettes.
class VedanticConceptArt extends StatelessWidget {
  const VedanticConceptArt({
    super.key,
    required this.conceptId,
    this.width,
    this.height,
    this.borderRadius = 16,
    this.fit = BoxFit.cover,
  });

  final String conceptId;
  final double? width;
  final double? height;
  final double borderRadius;
  final BoxFit fit;

  static String assetPathFor(String conceptId) {
    return 'assets/concepts/concept_$conceptId.webp';
  }

  @override
  Widget build(BuildContext context) {
    final assetPath = assetPathFor(conceptId);

    Widget image = CloudAssetManager.instance.buildImage(
      assetPath: assetPath,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (context, error, stackTrace) {
        return SizedBox(
          width: width ?? 92,
          height: height ?? 92,
          child: CustomPaint(
            painter: _VedanticConceptArtPainter(conceptId: conceptId),
          ),
        );
      },
    );

    if (borderRadius > 0) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: image,
      );
    }
    return image;
  }
}

class _VedanticConceptArtPainter extends CustomPainter {
  const _VedanticConceptArtPainter({required this.conceptId});

  final String conceptId;

  @override
  void paint(Canvas canvas, Size size) {
    switch (conceptId) {
      case 'drik_drishya':
        _paintDrikDrishya(canvas, size);
        break;
      case 'adhyasa':
        _paintAdhyasa(canvas, size);
        break;
      case 'karya_karana':
        _paintKaryaKarana(canvas, size);
        break;
      case 'ghatakasha':
        _paintGhatakasha(canvas, size);
        break;
      case 'avastha_traya':
        _paintAvasthaTraya(canvas, size);
        break;
      case 'pratibimba':
        _paintPratibimba(canvas, size);
        break;
      case 'satya_mithya':
        _paintSatyaMithya(canvas, size);
        break;
      case 'pancha_koshas':
        _paintPanchaKoshas(canvas, size);
        break;
      case 'karma_ishvara':
        _paintKarmaIshvara(canvas, size);
        break;
      case 'arundhati':
        _paintArundhati(canvas, size);
        break;
      default:
        _paintDrikDrishya(canvas, size);
    }
  }

  /// 1. Dṛk-Dṛśya Viveka: The Theatre Lamp (Ranga-Dīpa) illuminating a cosmic stage
  void _paintDrikDrishya(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1A100C), Color(0xFF2D1910), Color(0xFF140B08)],
        ).createShader(rect),
    );

    final center = Offset(size.width * 0.5, size.height * 0.46);
    // Warm concentric radiance of the Witness
    for (final r in [0.55, 0.38, 0.22]) {
      canvas.drawCircle(
        center,
        size.shortestSide * r,
        Paint()
          ..shader =
              RadialGradient(
                colors: [
                  const Color(0xFFFFB74D).withValues(alpha: 0.26),
                  const Color(0xFFE88A3C).withValues(alpha: 0.0),
                ],
              ).createShader(
                Rect.fromCircle(center: center, radius: size.shortestSide * r),
              ),
      );
    }

    // Subtle witness eye arc at the top
    final arcPaint = Paint()
      ..color = const Color(0xFFFFD584).withValues(alpha: 0.32)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final arcPath = Path()
      ..moveTo(size.width * 0.18, size.height * 0.34)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * 0.14,
        size.width * 0.82,
        size.height * 0.34,
      );
    canvas.drawPath(arcPath, arcPaint);

    // Golden Diya Flame
    final flamePath = Path()
      ..moveTo(size.width * 0.5, size.height * 0.24)
      ..quadraticBezierTo(
        size.width * 0.62,
        size.height * 0.44,
        size.width * 0.5,
        size.height * 0.56,
      )
      ..quadraticBezierTo(
        size.width * 0.38,
        size.height * 0.44,
        size.width * 0.5,
        size.height * 0.24,
      );
    canvas.drawPath(
      flamePath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFF6D6), Color(0xFFFFB347), Color(0xFFE06D1B)],
        ).createShader(rect),
    );

    // Terracotta Diya Bowl
    final bowlPath = Path()
      ..moveTo(size.width * 0.26, size.height * 0.58)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * 0.78,
        size.width * 0.74,
        size.height * 0.58,
      )
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * 0.63,
        size.width * 0.26,
        size.height * 0.58,
      );
    canvas.drawPath(bowlPath, Paint()..color = const Color(0xFFC26438));

    // Subtle stage ripples below
    for (int i = 0; i < 2; i++) {
      final y = size.height * (0.78 + i * 0.09);
      canvas.drawLine(
        Offset(size.width * (0.22 - i * 0.05), y),
        Offset(size.width * (0.78 + i * 0.05), y),
        Paint()
          ..color = const Color(0xFFFFCC80).withValues(alpha: 0.25 - i * 0.08)
          ..strokeWidth = 1.1
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  /// 2. Adhyāsa & Vivarta: Rope & Serpent in Twilight
  void _paintAdhyasa(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF141824), Color(0xFF231A1B), Color(0xFF2E1D14)],
        ).createShader(rect),
    );

    // Diagonal beam of lamp-light revealing the truth
    final beamPath = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width * 0.55, 0)
      ..lineTo(0, size.height)
      ..lineTo(size.width * 0.65, size.height)
      ..close();
    canvas.drawPath(
      beamPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            const Color(0xFFFFCC80).withValues(alpha: 0.24),
            const Color(0xFFE88A3C).withValues(alpha: 0.03),
          ],
        ).createShader(rect),
    );

    // Shadowy phantom serpent curve in upper twilight
    final shadowSerpent = Path()
      ..moveTo(size.width * 0.20, size.height * 0.65)
      ..cubicTo(
        size.width * 0.15,
        size.height * 0.30,
        size.width * 0.68,
        size.height * 0.45,
        size.width * 0.56,
        size.height * 0.18,
      );
    canvas.drawPath(
      shadowSerpent,
      Paint()
        ..color = const Color(0xFF90A4AE).withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );

    // Warm golden-hemp coiled rope below in clarity
    final ropePaint = Paint()
      ..color = const Color(0xFFE69A4C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.6
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < 3; i++) {
      final rRect = Rect.fromCenter(
        center: Offset(size.width * 0.52, size.height * (0.68 - i * 0.06)),
        width: size.width * (0.58 - i * 0.12),
        height: size.height * (0.22 - i * 0.04),
      );
      canvas.drawArc(rRect, 0.2, math.pi * 1.65, false, ropePaint);
    }
  }

  /// 3. Kārya-Kāraṇa Ananyatva: Clay & Pots (Mṛttikā)
  void _paintKaryaKarana(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2B1810), Color(0xFF432315), Color(0xFF1E100A)],
        ).createShader(rect),
    );

    // Warm sun/earth disk behind
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.42),
      size.shortestSide * 0.34,
      Paint()..color = const Color(0xFFFFB74D).withValues(alpha: 0.16),
    );

    // Tall terracotta pitcher (left-center)
    final pot1 = Path()
      ..moveTo(size.width * 0.34, size.height * 0.32)
      ..lineTo(size.width * 0.46, size.height * 0.32)
      ..cubicTo(
        size.width * 0.58,
        size.height * 0.46,
        size.width * 0.56,
        size.height * 0.72,
        size.width * 0.40,
        size.height * 0.76,
      )
      ..cubicTo(
        size.width * 0.24,
        size.height * 0.72,
        size.width * 0.22,
        size.height * 0.46,
        size.width * 0.34,
        size.height * 0.32,
      );
    canvas.drawPath(
      pot1,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFD97948), Color(0xFFA84B24)],
        ).createShader(rect),
    );

    // Smaller earthen bowl (right-foreground)
    final pot2 = Path()
      ..moveTo(size.width * 0.52, size.height * 0.56)
      ..lineTo(size.width * 0.78, size.height * 0.56)
      ..quadraticBezierTo(
        size.width * 0.82,
        size.height * 0.78,
        size.width * 0.65,
        size.height * 0.79,
      )
      ..quadraticBezierTo(
        size.width * 0.48,
        size.height * 0.78,
        size.width * 0.52,
        size.height * 0.56,
      );
    canvas.drawPath(pot2, Paint()..color = const Color(0xFFE89958));

    // Golden clay strata lines uniting all forms
    for (int i = 0; i < 2; i++) {
      final y = size.height * (0.84 + i * 0.06);
      canvas.drawLine(
        Offset(size.width * 0.16, y),
        Offset(size.width * 0.84, y),
        Paint()
          ..color = const Color(0xFFFFCC80).withValues(alpha: 0.35 - i * 0.12)
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  /// 4. Ghaṭākāśa-Mahākāśa: Pot-Space & Infinite Cosmos
  void _paintGhatakasha(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0E1324), Color(0xFF1D1829), Color(0xFF2A1B17)],
        ).createShader(rect),
    );

    // Cosmic stars inside and outside the pot (indivisible space)
    final starPaint = Paint()..color = const Color(0xFFFFE0A3);
    final stars = [
      const Offset(0.22, 0.22),
      const Offset(0.76, 0.18),
      const Offset(0.50, 0.25),
      const Offset(0.46, 0.54),
      const Offset(0.56, 0.62),
      const Offset(0.28, 0.72),
      const Offset(0.80, 0.68),
    ];
    for (final s in stars) {
      canvas.drawCircle(
        Offset(size.width * s.dx, size.height * s.dy),
        1.5,
        starPaint,
      );
    }

    // Translucent dotted terracotta pot outline showing space is unbroken
    final potPath = Path()
      ..moveTo(size.width * 0.38, size.height * 0.34)
      ..lineTo(size.width * 0.62, size.height * 0.34)
      ..cubicTo(
        size.width * 0.78,
        size.height * 0.48,
        size.width * 0.74,
        size.height * 0.76,
        size.width * 0.50,
        size.height * 0.80,
      )
      ..cubicTo(
        size.width * 0.26,
        size.height * 0.76,
        size.width * 0.22,
        size.height * 0.48,
        size.width * 0.38,
        size.height * 0.34,
      );
    canvas.drawPath(
      potPath,
      Paint()
        ..color = const Color(0xFFE88A3C).withValues(alpha: 0.18)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      potPath,
      Paint()
        ..color = const Color(0xFFFFB74D).withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
  }

  /// 5. Avasthā-Traya & Turīya: Waking Sun, Dream Moon, Deep Sleep & The Fourth
  void _paintAvasthaTraya(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1F1410), Color(0xFF171826), Color(0xFF0E101A)],
        ).createShader(rect),
    );

    // Three overlapping circles for Waking, Dream, Deep Sleep
    final radii = size.shortestSide * 0.17;
    final c1 = Offset(size.width * 0.30, size.height * 0.46);
    final c2 = Offset(size.width * 0.50, size.height * 0.36);
    final c3 = Offset(size.width * 0.70, size.height * 0.46);

    canvas.drawCircle(
      c1,
      radii,
      Paint()..color = const Color(0xFFE88A3C).withValues(alpha: 0.35),
    );
    canvas.drawCircle(
      c2,
      radii,
      Paint()..color = const Color(0xFFFFCC80).withValues(alpha: 0.30),
    );
    canvas.drawCircle(
      c3,
      radii,
      Paint()..color = const Color(0xFF7986CB).withValues(alpha: 0.32),
    );

    // Unbroken Golden Thread of Turīya running beneath and through all three
    final turiyaPath = Path()
      ..moveTo(size.width * 0.12, size.height * 0.68)
      ..quadraticBezierTo(
        size.width * 0.50,
        size.height * 0.56,
        size.width * 0.88,
        size.height * 0.68,
      );
    canvas.drawPath(
      turiyaPath,
      Paint()
        ..color = const Color(0xFFFFD584)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    // Central luminous bindu of Turīya
    canvas.drawCircle(
      Offset(size.width * 0.50, size.height * 0.62),
      3.5,
      Paint()..color = const Color(0xFFFFF3D1),
    );
  }

  /// 6. Pratibimba Vāda: One Sun Reflected in Water Pots
  void _paintPratibimba(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2D1910), Color(0xFF1F1619), Color(0xFF111822)],
        ).createShader(rect),
    );

    // Radiant Sun at top center
    final sunCenter = Offset(size.width * 0.5, size.height * 0.28);
    canvas.drawCircle(
      sunCenter,
      size.shortestSide * 0.24,
      Paint()..color = const Color(0xFFFFB74D).withValues(alpha: 0.22),
    );
    canvas.drawCircle(
      sunCenter,
      size.shortestSide * 0.13,
      Paint()..color = const Color(0xFFFFE094),
    );

    // Water ripples & three small reflected suns below
    for (final x in [0.26, 0.50, 0.74]) {
      final refCenter = Offset(size.width * x, size.height * 0.70);
      canvas.drawOval(
        Rect.fromCenter(
          center: refCenter,
          width: size.width * 0.20,
          height: size.height * 0.11,
        ),
        Paint()
          ..color = const Color(0xFFFFCC80).withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      canvas.drawCircle(
        refCenter,
        3.2,
        Paint()..color = const Color(0xFFFFD584),
      );
    }
  }

  /// 7. Satya-Mithyā & Trikāla-Abādhita: Ocean & Transient Waves
  void _paintSatyaMithya(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1A1412), Color(0xFF1C2331), Color(0xFF101722)],
        ).createShader(rect),
    );

    // Changeless golden horizon line (Satya)
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.34),
      size.shortestSide * 0.18,
      Paint()..color = const Color(0xFFFFCA7A).withValues(alpha: 0.85),
    );

    // Flowing waves below (Mithyā - name & form of one water)
    for (int i = 0; i < 3; i++) {
      final y = size.height * (0.56 + i * 0.12);
      final wave = Path()
        ..moveTo(size.width * 0.12, y)
        ..cubicTo(
          size.width * 0.35,
          y - 8,
          size.width * 0.65,
          y + 8,
          size.width * 0.88,
          y,
        );
      canvas.drawPath(
        wave,
        Paint()
          ..color = Color.lerp(
            const Color(0xFFFFCC80),
            const Color(0xFF64B5F6),
            i * 0.35,
          )!.withValues(alpha: 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  /// 8. Pañcha-Kośa Viveka: Five Concentric Luminous Sheaths
  void _paintPanchaKoshas(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1D120D), Color(0xFF2B1911), Color(0xFF140C09)],
        ).createShader(rect),
    );

    final center = Offset(size.width * 0.5, size.height * 0.5);
    for (int i = 5; i >= 1; i--) {
      final radius = size.shortestSide * (0.08 * i);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = const Color(0xFFFFB74D)
              .withValues(alpha: 0.08 + (6 - i) * 0.05)
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = const Color(0xFFFFD584)
              .withValues(alpha: 0.25 + (6 - i) * 0.1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
    }
    // Innermost Self-luminous Atman
    canvas.drawCircle(center, 4.0, Paint()..color = const Color(0xFFFFF8E7));
  }

  /// 9. Karma, Īśvara & Dharma: Cosmic Lotus / Wheel of Order (Ṛta)
  void _paintKarmaIshvara(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF24150E), Color(0xFF361E12), Color(0xFF180E0A)],
        ).createShader(rect),
    );

    final center = Offset(size.width * 0.5, size.height * 0.5);
    final wheelRadius = size.shortestSide * 0.32;
    final strokePaint = Paint()
      ..color = const Color(0xFFFFCC80).withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    canvas.drawCircle(center, wheelRadius, strokePaint);
    canvas.drawCircle(center, wheelRadius * 0.45, strokePaint);

    for (int i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;
      canvas.drawLine(
        Offset(
          center.dx + math.cos(angle) * (wheelRadius * 0.45),
          center.dy + math.sin(angle) * (wheelRadius * 0.45),
        ),
        Offset(
          center.dx + math.cos(angle) * wheelRadius,
          center.dy + math.sin(angle) * wheelRadius,
        ),
        strokePaint,
      );
    }
    canvas.drawCircle(center, 3.5, Paint()..color = const Color(0xFFFFF3D1));
  }

  /// 10. Arundhatī-Darśana Nyāya: Stepping-stone Stars Leading to Subtle Arundhatī
  void _paintArundhati(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0D1322), Color(0xFF191D30), Color(0xFF241918)],
        ).createShader(rect),
    );

    final p1 = Offset(size.width * 0.24, size.height * 0.72);
    final p2 = Offset(size.width * 0.48, size.height * 0.52);
    final p3 = Offset(size.width * 0.72, size.height * 0.30);

    // Subtle pointer arc from coarse star to subtle star
    final path = Path()
      ..moveTo(p1.dx, p1.dy)
      ..quadraticBezierTo(p2.dx, p2.dy, p3.dx, p3.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFFFCC80).withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );

    // Stepping-stone stars
    canvas.drawCircle(p1, 4.2, Paint()..color = const Color(0xFFE88A3C));
    canvas.drawCircle(p2, 3.4, Paint()..color = const Color(0xFFFFCC80));

    // Subtle, radiant Arundhatī star with halo
    canvas.drawCircle(
      p3,
      11,
      Paint()..color = const Color(0xFFFFF3D1).withValues(alpha: 0.22),
    );
    canvas.drawCircle(p3, 2.8, Paint()..color = const Color(0xFFFFFFFF));
  }

  @override
  bool shouldRepaint(covariant _VedanticConceptArtPainter oldDelegate) {
    return oldDelegate.conceptId != conceptId;
  }
}
