import 'package:flutter/material.dart';

class BarberPole extends StatelessWidget {
  final double height;
  final double width;

  const BarberPole({
    super.key,
    this.height = 140,
    this.width = 80,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(width, height),
      painter: _BarberPolePainter(),
    );
  }
}

class _BarberPolePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(24));

    final basePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawRRect(rrect, basePaint);

    final clipPath = Path()..addRRect(rrect);
    canvas.save();
    canvas.clipPath(clipPath);

    final stripeWidth = size.width * 0.55;
    final stripePaints = [
      Paint()..color = const Color(0xFFE11D48),
      Paint()..color = const Color(0xFF0EA5E9),
      Paint()..color = const Color(0xFFE11D48),
      Paint()..color = const Color(0xFF0EA5E9),
    ];

    double startX = -size.width;
    for (int i = 0; i < 6; i++) {
      final paint = stripePaints[i % stripePaints.length];
      final path = Path()
        ..moveTo(startX, 0)
        ..lineTo(startX + stripeWidth, 0)
        ..lineTo(startX + stripeWidth + size.width, size.height)
        ..lineTo(startX + size.width, size.height)
        ..close();
      canvas.drawPath(path, paint);
      startX += stripeWidth * 0.6;
    }

    canvas.restore();

    final capPaint = Paint()..color = const Color(0xFF0F172A);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(6, -6, size.width - 12, 16),
        const Radius.circular(12),
      ),
      capPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(6, size.height - 12, size.width - 12, 18),
        const Radius.circular(12),
      ),
      capPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
