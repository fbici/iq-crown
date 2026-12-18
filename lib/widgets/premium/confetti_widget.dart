import 'dart:math';
import 'package:flutter/material.dart';

/// Widget de confettis animés affiché sur bonne réponse.
class ConfettiWidget extends StatefulWidget {
  final bool show;
  final Widget child;

  const ConfettiWidget({
    super.key,
    required this.show,
    required this.child,
  });

  @override
  State<ConfettiWidget> createState() => _ConfettiWidgetState();
}

class _ConfettiWidgetState extends State<ConfettiWidget>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  final List<_ConfettiParticle> _particles = [];
  final _random = Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    if (widget.show) {
      _startConfetti();
    }
  }

  @override
  void didUpdateWidget(ConfettiWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.show && !oldWidget.show) {
      _startConfetti();
    }
  }

  void _startConfetti() {
    _particles.clear();
    for (int i = 0; i < 30; i++) {
      _particles.add(_ConfettiParticle(
        color: _getRandomColor(),
        x: _random.nextDouble(),
        speed: 0.5 + _random.nextDouble() * 1.5,
        angle: _random.nextDouble() * pi * 2,
        size: 3 + _random.nextDouble() * 6,
        rotation: _random.nextDouble() * pi * 2,
        rotationSpeed: (_random.nextDouble() - 0.5) * 10,
      ));
    }
    _controller.forward(from: 0);
  }

  Color _getRandomColor() {
    const colors = [
      Color(0xFF00D4FF),
      Color(0xFF4169E1),
      Color(0xFFFFD700),
      Color(0xFF00FF88),
      Color(0xFFFF006E),
      Color(0xFFFF8C00),
    ];
    return colors[_random.nextInt(colors.length)];
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        widget.child,
        if (widget.show)
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return CustomPaint(
                  painter: _ConfettiPainter(
                    particles: _particles,
                    progress: _controller.value,
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _ConfettiParticle {
  final Color color;
  final double x;
  final double speed;
  final double angle;
  final double size;
  double rotation;
  final double rotationSpeed;

  _ConfettiParticle({
    required this.color,
    required this.x,
    required this.speed,
    required this.angle,
    required this.size,
    required this.rotation,
    required this.rotationSpeed,
  });
}

class _ConfettiPainter extends CustomPainter {
  final List<_ConfettiParticle> particles;
  final double progress;

  _ConfettiPainter({required this.particles, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    for (final particle in particles) {
      final t = progress;
      final opacity = (1 - t).clamp(0.0, 1.0);
      final y = -size.height * 0.3 + size.height * t * particle.speed;
      final x = size.width * particle.x + sin(particle.angle) * 50 * t;

      final paint = Paint()
        ..color = particle.color.withValues(alpha: opacity)
        ..style = PaintingStyle.fill;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(particle.rotation + particle.rotationSpeed * t);

      // Draw rectangle (confetti piece)
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: particle.size,
            height: particle.size * 0.6,
          ),
          const Radius.circular(1),
        ),
        paint,
      );

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
