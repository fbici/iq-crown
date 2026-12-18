import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';

/// Tuile de statistique standardisée du Design System IQ Crown.
class IqStatTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const IqStatTile({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.color = AppColors.accentBlue,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppSizes.animationDuration,
        curve: Curves.easeInOut,
        padding: const EdgeInsets.all(AppSizes.space16),
        decoration: BoxDecoration(
          color: AppColors.backgroundCard,
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          border: Border.all(
            color: color.withValues(alpha: 0.2),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildCoinIcon(icon, color, AppSizes.iconSize),
            const SizedBox(height: AppSizes.space8),
            Text(
              value,
              style: TextStyle(
                fontSize: AppSizes.fontXl,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: AppSizes.space4),
            Text(
              label,
              style: const TextStyle(
                fontSize: AppSizes.fontSm,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoinIcon(IconData icon, Color color, double size) {
    if (icon == Icons.monetization_on_rounded) {
      return Image.asset(
        'assets/images/coins/dollar.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
      );
    }
    return Icon(icon, color: color, size: size);
  }
}
