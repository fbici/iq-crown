import 'package:flutter/material.dart';

/// État visuel du bouton hexagonal.
enum HexButtonState { defaultState, selected, correct, wrong, dimmed }

/// Bouton de réponse en forme hexagonale avec gradient stroke.
class HexagonalButton extends StatelessWidget {
  final String label;
  final String text;
  final HexButtonState state;
  final VoidCallback? onTap;
  final bool showCorrectLabel;

  const HexagonalButton({
    super.key,
    required this.label,
    required this.text,
    this.state = HexButtonState.defaultState,
    this.onTap,
    this.showCorrectLabel = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: state == HexButtonState.dimmed ? null : onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 250),
        opacity: state == HexButtonState.dimmed ? 0.3 : 1.0,
        child: SizedBox(
          height: 56,
          child: CustomPaint(
            painter: _HexPainter(state: state),
            child: ClipPath(
              clipper: _HexClipper(),
              child: Container(
                decoration: BoxDecoration(
                  color: _getBackgroundColor(),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Row(
                  children: [
                    _buildLabel(),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        text,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: _getTextColor(),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (showCorrectLabel)
                      Text(
                        '← Correct',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _getTextColor().withValues(alpha: 0.65),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel() {
    final colors = _getLabelColors();
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: colors.$1.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: Text(
          state == HexButtonState.correct
              ? '✓'
              : state == HexButtonState.wrong
                  ? '✗'
                  : label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            color: colors.$1,
          ),
        ),
      ),
    );
  }

  (Color, Color) _getLabelColors() {
    return switch (state) {
      HexButtonState.selected => (const Color(0xFFFFD700), const Color(0xFFFF8C00)),
      HexButtonState.correct => (const Color(0xFF00FF88), const Color(0xFF00C866)),
      HexButtonState.wrong => (const Color(0xFFFF2D55), const Color(0xFFCC0033)),
      HexButtonState.dimmed => (Colors.white24, Colors.white12),
      HexButtonState.defaultState => (const Color(0xFF00D4FF), const Color(0xFF4169E1)),
    };
  }

  Color _getBackgroundColor() {
    return switch (state) {
      HexButtonState.selected => const Color(0xFF321C00).withValues(alpha: 0.92),
      HexButtonState.correct => const Color(0xFF002612).withValues(alpha: 0.92),
      HexButtonState.wrong => const Color(0xFF280005).withValues(alpha: 0.92),
      HexButtonState.dimmed => const Color(0xFF001237).withValues(alpha: 0.5),
      HexButtonState.defaultState => const Color(0xFF001237).withValues(alpha: 0.88),
    };
  }

  Color _getTextColor() {
    return switch (state) {
      HexButtonState.selected => const Color(0xFFFFD700),
      HexButtonState.correct => const Color(0xFF00FF88),
      HexButtonState.wrong => Colors.white30,
      HexButtonState.dimmed => Colors.white24,
      HexButtonState.defaultState => Colors.white,
    };
  }
}

class _HexClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    const indent = 22.0;
    path
      ..moveTo(indent, 0)
      ..lineTo(size.width - indent, 0)
      ..lineTo(size.width, size.height / 2)
      ..lineTo(size.width - indent, size.height)
      ..lineTo(indent, size.height)
      ..lineTo(0, size.height / 2)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _HexPainter extends CustomPainter {
  final HexButtonState state;

  _HexPainter({required this.state});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final gradient = LinearGradient(colors: _getGradientColors());
    paint.shader = gradient.createShader(
      Rect.fromLTWH(0, 0, size.width, size.height),
    );

    final path = Path();
    const indent = 22.0;
    path
      ..moveTo(indent, 0)
      ..lineTo(size.width - indent, 0)
      ..lineTo(size.width, size.height / 2)
      ..lineTo(size.width - indent, size.height)
      ..lineTo(indent, size.height)
      ..lineTo(0, size.height / 2)
      ..close();

    canvas.drawPath(path, paint);
  }

  List<Color> _getGradientColors() {
    return switch (state) {
      HexButtonState.selected => [const Color(0xFFFFD700), const Color(0xFFFF8C00)],
      HexButtonState.correct => [const Color(0xFF00FF88), const Color(0xFF00C866)],
      HexButtonState.wrong => [const Color(0xFFFF2D55), const Color(0xFFCC0033)],
      HexButtonState.dimmed => [
          Colors.white.withValues(alpha: 0.07),
          Colors.white.withValues(alpha: 0.03),
        ],
      HexButtonState.defaultState => [const Color(0xFF00D4FF), const Color(0xFF4169E1)],
    };
  }

  @override
  bool shouldRepaint(covariant _HexPainter oldDelegate) => oldDelegate.state != state;
}
