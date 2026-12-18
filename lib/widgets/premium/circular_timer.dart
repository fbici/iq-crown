import 'dart:math';
import 'package:flutter/material.dart';

/// Timer circulaire avec arc SVG pour le quiz premium.
class CircularTimer extends StatelessWidget {
  final int secondsRemaining;
  final int totalSeconds;
  final bool isWarning;

  const CircularTimer({
    super.key,
    required this.secondsRemaining,
    required this.totalSeconds,
    this.isWarning = false,
  });

  @override
  Widget build(BuildContext context) {
    final progress = totalSeconds > 0 ? secondsRemaining / totalSeconds : 0.0;
    final color = isWarning ? const Color(0xFFFF2D55) : null;

    return SizedBox(
      width: 58,
      height: 58,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background circle
          SizedBox(
            width: 58,
            height: 58,
            child: CircularProgressIndicator(
              value: 1.0,
              strokeWidth: 6,
              color: Colors.white.withValues(alpha: 0.06),
            ),
          ),
          // Progress arc
          SizedBox(
            width: 58,
            height: 58,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 6,
              strokeCap: StrokeCap.round,
              color: color ?? const Color(0xFF00D4FF),
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation<Color>(
                color ?? const Color(0xFF00D4FF),
              ),
            ),
          ),
          // Timer glow
          if (isWarning)
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFF2D55).withValues(alpha: 0.5),
                    blurRadius: 12,
                    spreadRadius: 0,
                  ),
                ],
              ),
            ),
          // Center content
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$secondsRemaining',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: color ?? Colors.white,
                  height: 1,
                ),
              ),
              Text(
                'sec',
                style: TextStyle(
                  fontSize: 7,
                  fontWeight: FontWeight.w700,
                  color: (color ?? Colors.white).withValues(alpha: 0.45),
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Painter pour un arc animé (alternative si besoin).
class _ArcPainter extends CustomPainter {
  final double progress;
  final Color color;

  _ArcPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 12) / 2;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..color = color;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      2 * pi * progress,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _ArcPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
