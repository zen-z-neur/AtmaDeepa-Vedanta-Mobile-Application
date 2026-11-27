import 'package:flutter/material.dart';

/// The same simple diya silhouette as Android's monochrome status-bar icon.
class NotificationLampIcon extends StatelessWidget {
  const NotificationLampIcon({super.key, required this.color, this.size = 24});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _LampPainter(color));
}

class _LampPainter extends CustomPainter {
  const _LampPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final paint = Paint()..color = color;
    final flame = Path()
      ..moveTo(12.6, 2)
      ..cubicTo(12.9, 5.2, 16, 6.1, 16, 9)
      ..cubicTo(16, 11.2, 14.2, 13, 12, 13)
      ..cubicTo(9.8, 13, 8, 11.2, 8, 9)
      ..cubicTo(8, 6.8, 10, 5, 10, 5)
      ..cubicTo(9.8, 7.2, 11, 7.8, 11.5, 8.2)
      ..cubicTo(12.6, 6.4, 11.7, 4.4, 12.6, 2)
      ..close();
    final bowl = Path()
      ..moveTo(3, 14)
      ..lineTo(21, 14)
      ..cubicTo(19.5, 18, 16.4, 20, 12, 20)
      ..cubicTo(7.6, 20, 4.5, 18, 3, 14)
      ..close();
    canvas.drawPath(flame, paint);
    canvas.drawPath(bowl, paint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(8, 21, 8, 1),
        const Radius.circular(.5),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(_LampPainter oldDelegate) => color != oldDelegate.color;
}
