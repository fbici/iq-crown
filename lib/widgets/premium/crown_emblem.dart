import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Couronne dorée vectorielle premium (courbes douces, perles bleu royal,
/// bandeau serti de pierres). Sert notamment d'emblème à la popup de
/// récompense quotidienne.
class CrownEmblem extends StatefulWidget {
  final double size;
  final bool animate;

  const CrownEmblem({super.key, this.size = 96, this.animate = true});

  @override
  State<CrownEmblem> createState() => _CrownEmblemState();
}

class _CrownEmblemState extends State<CrownEmblem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmer;

  @override
  void initState() {
    super.initState();
    _shimmer = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    if (widget.animate) _shimmer.repeat();
  }

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    return SizedBox(
      width: size,
      height: size * 0.78,
      child: widget.animate
          ? AnimatedBuilder(
              animation: _shimmer,
              builder: (context, _) => CustomPaint(
                painter: _CrownPainter(shimmer: _shimmer.value),
              ),
            )
          : const CustomPaint(painter: _CrownPainter(shimmer: 0)),
    );
  }
}

/// Peintre de couronne : silhouette à 3 pointes en courbes de Bézier,
/// bandeau arrondi, or dégradé, perles et pierres bleu royal scintillantes.
class _CrownPainter extends CustomPainter {
  final double shimmer;

  const _CrownPainter({required this.shimmer});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    Offset p(double x, double y) => Offset(x * w, y * h);

    // ── Silhouette : 3 pointes, vallées en courbes douces ──
    final body = Path()
      ..moveTo(p(0.07, 0.74).dx, p(0.07, 0.74).dy) // bas gauche
      ..lineTo(p(0.07, 0.30).dx, p(0.07, 0.30).dy) // pointe gauche
      ..quadraticBezierTo(
        p(0.15, 0.50).dx, p(0.15, 0.50).dy,
        p(0.28, 0.54).dx, p(0.28, 0.54).dy, // vallée gauche
      )
      ..quadraticBezierTo(
        p(0.38, 0.30).dx, p(0.38, 0.30).dy,
        p(0.50, 0.07).dx, p(0.50, 0.07).dy, // pointe centrale
      )
      ..quadraticBezierTo(
        p(0.62, 0.30).dx, p(0.62, 0.30).dy,
        p(0.72, 0.54).dx, p(0.72, 0.54).dy, // vallée droite
      )
      ..quadraticBezierTo(
        p(0.85, 0.50).dx, p(0.85, 0.50).dy,
        p(0.93, 0.30).dx, p(0.93, 0.30).dy, // pointe droite
      )
      ..lineTo(p(0.93, 0.74).dx, p(0.93, 0.74).dy)
      ..close();

    // ── Bandeau inférieur ──
    final band = RRect.fromRectAndRadius(
      Rect.fromLTWH(0.04 * w, 0.72 * h, 0.92 * w, 0.23 * h),
      Radius.circular(0.07 * h),
    );

    // ── Remplissage or dégradé ──
    final fill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.goldLight,
          AppColors.gold,
          AppColors.goldDark,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(body, fill);
    canvas.drawRRect(band, fill);

    // ── Contour blanc discret ──
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, w * 0.014)
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white.withValues(alpha: 0.55);
    canvas.drawPath(body, outline);
    canvas.drawRRect(band, outline);

    // ── Perles sur les pointes ──
    final pearls = [
      p(0.07, 0.235),
      p(0.50, 0.045),
      p(0.93, 0.235),
    ];
    for (var i = 0; i < pearls.length; i++) {
      final r = w * (i == 1 ? 0.065 : 0.055);
      _drawGem(canvas, pearls[i], r, i);
    }

    // ── Pierres serties sur le bandeau ──
    final gems = [p(0.28, 0.835), p(0.50, 0.835), p(0.72, 0.835)];
    for (var i = 0; i < gems.length; i++) {
      _drawGem(canvas, gems[i], w * 0.05, i + 3);
    }
  }

  void _drawGem(Canvas canvas, Offset c, double r, int index) {
    final spark = 0.5 + 0.5 * math.sin(shimmer * math.pi * 4 + index * 1.1);
    // Pierre bleu royal.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF6C8FFF),
            const Color(0xFF4169E1),
            const Color(0xFF2B4BC9),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    // Sertissage or.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, r * 0.22)
        ..color = AppColors.goldDark,
    );
    // Éclat spéculaire.
    canvas.drawCircle(
      Offset(c.dx - r * 0.30, c.dy - r * 0.30),
      r * 0.28,
      Paint()..color = Colors.white.withValues(alpha: 0.35 + 0.55 * spark),
    );
  }

  @override
  bool shouldRepaint(covariant _CrownPainter old) => old.shimmer != shimmer;
}
