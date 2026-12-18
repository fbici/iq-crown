import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_sizes.dart';

/// Bouton principal de l'application avec variantes (filled, outlined, text).
enum AppButtonType { filled, outlined, text }

class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final AppButtonType type;
  final IconData? icon;
  final bool isLoading;
  final Color? color;

  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.type = AppButtonType.filled,
    this.icon,
    this.isLoading = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    switch (type) {
      case AppButtonType.filled:
        return _buildFilled();
      case AppButtonType.outlined:
        return _buildOutlined();
      case AppButtonType.text:
        return _buildText();
    }
  }

  Widget _buildFilled() {
    return SizedBox(
      width: double.infinity,
      height: AppSizes.buttonHeight,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color ?? AppColors.gold,
          foregroundColor: AppColors.background,
        ),
        child: _buildChild(),
      ),
    );
  }

  Widget _buildOutlined() {
    return SizedBox(
      width: double.infinity,
      height: AppSizes.buttonHeight,
      child: OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: color ?? AppColors.gold,
          side: BorderSide(color: color ?? AppColors.gold, width: 1.5),
        ),
        child: _buildChild(),
      ),
    );
  }

  Widget _buildText() {
    return TextButton(
      onPressed: isLoading ? null : onPressed,
      child: _buildChild(),
    );
  }

  Widget _buildChild() {
    if (isLoading) {
      return const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColors.background,
        ),
      );
    }
    if (icon != null) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: AppSizes.iconSize),
          const SizedBox(width: AppSizes.sm),
          Text(label),
        ],
      );
    }
    return Text(label);
  }
}
