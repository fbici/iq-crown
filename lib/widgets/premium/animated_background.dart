import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Fond cinématique animé (starfield scintillant + nébuleuses dorée et
/// bleu royal en orbite lente) — vocabulaire visuel du splash IQ Crown.
class AnimatedStarfieldBackground extends StatefulWidget {
  final Widget child;

  const AnimatedStarfieldBackground({super.key, required this.child});

  @override
  State<AnimatedStarfieldBackground> createState() =>
      _AnimatedStarfieldBackgroundState();
}

class _AnimatedStarfieldBackgroundState
    extends State<AnimatedStarfieldBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return CustomPaint(
            painter: _StarfieldPainter(_controller.value),
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }
}

class _StarfieldPainter extends CustomPainter {
  final double t;
  late final List<_Star> _stars;

  _StarfieldPainter(this.t) {
    final rng = math.Random(42);
    _stars = List.generate(70, (_) {
      return _Star(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        size: 0.6 + rng.nextDouble() * 1.6,
        phase: rng.nextDouble() * math.pi * 2,
        speed: 0.5 + rng.nextDouble() * 1.5,
        gold: rng.nextDouble() < 0.3,
      );
    });
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final base = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF05060F), Color(0xFF0D1226), Color(0xFF05060F)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, base);

    // Nébuleuse dorée (orbite lente).
    final n1 = Offset(
      w * (0.5 + 0.10 * math.sin(t * math.pi * 2)),
      h * (0.28 + 0.05 * math.cos(t * math.pi * 2)),
    );
    canvas.drawCircle(
      n1,
      w * 0.5,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.gold.withValues(alpha: 0.12),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: n1, radius: w * 0.5)),
    );

    // Nébuleuse bleu royal (orbite opposée).
    final n2 = Offset(
      w * (0.55 + 0.12 * math.cos(t * math.pi * 2 + 1.7)),
      h * (0.76 + 0.06 * math.sin(t * math.pi * 2 + 1.7)),
    );
    canvas.drawCircle(
      n2,
      w * 0.55,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF4169E1).withValues(alpha: 0.14),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: n2, radius: w * 0.55)),
    );

    // Étoiles : scintillement + dérive lente vers le haut.
    for (final s in _stars) {
      final twinkle = 0.25 +
          0.55 * (0.5 + 0.5 * math.sin(t * math.pi * 2 * s.speed + s.phase));
      final y = ((s.y - t * 0.04 * s.speed) % 1.0 + 1.0) % 1.0;
      canvas.drawCircle(
        Offset(s.x * w, y * h),
        s.size,
        Paint()
          ..color = (s.gold ? AppColors.gold : Colors.white)
              .withValues(alpha: twinkle),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StarfieldPainter old) => old.t != t;
}

class _Star {
  final double x, y, size, phase, speed;
  final bool gold;
  const _Star({
    required this.x,
    required this.y,
    required this.size,
    required this.phase,
    required this.speed,
    required this.gold,
  });
}
