import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import 'pressable_scale.dart';

/// Bouton « verre doré » : halo doré pulsé, contour lumineux et flèche
/// qui glisse en boucle — utilisé pour « Découvrir le créateur ».
class GoldGlassButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const GoldGlassButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  State<GoldGlassButton> createState() => _GoldGlassButtonState();
}

class _GoldGlassButtonState extends State<GoldGlassButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = Curves.easeInOut.transform(_controller.value);
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.gold.withValues(alpha: 0.14 + 0.06 * t),
                  Colors.white.withValues(alpha: 0.05),
                  AppColors.gold.withValues(alpha: 0.08 + 0.05 * (1 - t)),
                ],
              ),
              border: Border.all(
                color: AppColors.gold.withValues(alpha: 0.45 + 0.30 * t),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: 0.18 + 0.14 * t),
                  blurRadius: 22 + 10 * t,
                  spreadRadius: 1 + 2 * t,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: 0.08 + 0.06 * t),
                  blurRadius: 40,
                  spreadRadius: 4,
                ),
              ],
            ),
            child: child,
          );
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.gold.withValues(alpha: 0.15),
                border: Border.all(
                  color: AppColors.gold.withValues(alpha: 0.5),
                ),
              ),
              child: Icon(widget.icon, color: AppColors.gold, size: 18),
            ),
            const SizedBox(width: 12),
            Text(
              widget.label,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: AppColors.gold,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(width: 8),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 1400),
              curve: Curves.easeInOut,
              builder: (context, value, child) => Transform.translate(
                offset: Offset(3 * value, 0),
                child: child,
              ),
              child: Icon(
                Icons.arrow_forward_rounded,
                color: AppColors.gold.withValues(alpha: 0.9),
                size: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
