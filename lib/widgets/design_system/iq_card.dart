import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';

/// Carte standardisée du Design System IQ Crown.
/// Toutes les cartes de l'app doivent utiliser ce composant.
class IqCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final double? width;
  final double? height;
  final bool showBorder;
  final Color? borderColor;
  final Color? backgroundColor;

  const IqCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.onTap,
    this.width,
    this.height,
    this.showBorder = false,
    this.borderColor,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppSizes.animationDuration,
        curve: Curves.easeInOut,
        width: width,
        height: height,
        margin: margin ?? const EdgeInsets.symmetric(
          horizontal: AppSizes.space16,
          vertical: AppSizes.space8,
        ),
        padding: padding ?? const EdgeInsets.all(AppSizes.space16),
        decoration: BoxDecoration(
          color: backgroundColor ?? AppColors.backgroundCard,
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          border: showBorder
              ? Border.all(
                  color: borderColor ?? AppColors.accentBlue.withValues(alpha: 0.3),
                  width: 1,
                )
              : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}
