import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_sizes.dart';
import '../core/utils/helpers.dart';

/// Widget d'affichage du score avec animation possible.
class ScoreDisplay extends StatelessWidget {
  final int score;
  final String label;
  final bool isLarge;

  const ScoreDisplay({
    super.key,
    required this.score,
    this.label = 'Score',
    this.isLarge = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: isLarge ? AppSizes.fontMd : AppSizes.fontSm,
            color: AppColors.textSecondary,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: AppSizes.xs),
        Text(
          Helpers.formatScore(score),
          style: TextStyle(
            fontSize: isLarge ? AppSizes.fontDisplay : AppSizes.fontXxl,
            fontWeight: FontWeight.bold,
            color: AppColors.gold,
          ),
        ),
      ],
    );
  }
}
