import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';

/// Dialogue standardisé du Design System IQ Crown.
class IqDialog extends StatelessWidget {
  final String title;
  final String message;
  final String? primaryAction;
  final String? secondaryAction;
  final VoidCallback? onPrimaryAction;
  final VoidCallback? onSecondaryAction;
  final IconData? icon;
  final Color? iconColor;

  const IqDialog({
    super.key,
    required this.title,
    required this.message,
    this.primaryAction,
    this.secondaryAction,
    this.onPrimaryAction,
    this.onSecondaryAction,
    this.icon,
    this.iconColor,
  });

  static Future<void> show({
    required BuildContext context,
    required String title,
    required String message,
    String? primaryAction,
    String? secondaryAction,
    VoidCallback? onPrimaryAction,
    VoidCallback? onSecondaryAction,
    IconData? icon,
    Color? iconColor,
  }) {
    return showDialog(
      context: context,
      builder: (context) => IqDialog(
        title: title,
        message: message,
        primaryAction: primaryAction ?? 'OK',
        secondaryAction: secondaryAction,
        onPrimaryAction: onPrimaryAction ?? () => Navigator.pop(context),
        onSecondaryAction: onSecondaryAction,
        icon: icon,
        iconColor: iconColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.backgroundCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.space24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: (iconColor ?? AppColors.gold).withValues(alpha: 0.15),
                ),
                child: Icon(
                  icon,
                  color: iconColor ?? AppColors.gold,
                  size: 32,
                ),
              ),
              const SizedBox(height: AppSizes.space16),
            ],
            Text(
              title,
              style: const TextStyle(
                fontSize: AppSizes.fontLg,
                fontWeight: FontWeight.bold,
                color: AppColors.white,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSizes.space8),
            Text(
              message,
              style: const TextStyle(
                fontSize: AppSizes.fontMd,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSizes.space24),
            Row(
              children: [
                if (secondaryAction != null) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onSecondaryAction ?? () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        side: BorderSide(
                          color: AppColors.textMuted.withValues(alpha: 0.3),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: AppSizes.space12),
                      ),
                      child: Text(secondaryAction!),
                    ),
                  ),
                  const SizedBox(width: AppSizes.space12),
                ],
                Expanded(
                  child: ElevatedButton(
                    onPressed: onPrimaryAction,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: AppColors.background,
                      padding: const EdgeInsets.symmetric(vertical: AppSizes.space12),
                    ),
                    child: Text(primaryAction ?? 'OK'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
