import 'package:flutter/material.dart';
import '../core/constants/app_sizes.dart';
import '../models/category_model.dart';
import 'app_card.dart';

/// Tuile représentant une catégorie de quiz sur l'écran d'accueil.
class CategoryTile extends StatelessWidget {
  final CategoryModel category;
  final VoidCallback onTap;

  const CategoryTile({
    super.key,
    required this.category,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: category.isLocked ? null : onTap,
      showBorder: true,
      child: Opacity(
        opacity: category.isLocked ? 0.5 : 1.0,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(category.icon, size: AppSizes.iconSizeLg, color: category.color),
            const SizedBox(height: AppSizes.sm),
            Text(
              category.name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: AppSizes.fontMd,
              ),
            ),
            const SizedBox(height: AppSizes.xs),
            Text(
              '${category.questionCount} questions',
              style: const TextStyle(
                fontSize: AppSizes.fontSm,
                color: Colors.grey,
              ),
            ),
            if (category.isLocked)
              const Icon(Icons.lock, size: 16, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
