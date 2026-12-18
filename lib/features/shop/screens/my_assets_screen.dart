import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../models/shop_item.dart';
import '../providers/shop_provider.dart';

/// Page affichant tous les biens achetés par l'utilisateur dans la boutique.
class MyAssetsScreen extends StatelessWidget {
  const MyAssetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Mes Biens'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Consumer<ShopProvider>(
        builder: (context, shop, _) {
          final ownedAvatars = shop.ownedAvatars;
          final ownedFrames = shop.ownedFrames;
          final ownedLuxury = shop.ownedLuxury;
          final totalOwned = ownedAvatars.length + ownedFrames.length + ownedLuxury.length;

          if (totalOwned == 0) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.shopping_bag_outlined, color: AppColors.textMuted, size: 64),
                  const SizedBox(height: AppSizes.md),
                  const Text(
                    'Aucun bien pour le moment',
                    style: TextStyle(
                      fontSize: AppSizes.fontLg,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSizes.sm),
                  const Text(
                    'Visitez la boutique pour acheter\navatars, cadres et objets de luxe.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: AppSizes.fontSm,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            );
          }

          return CustomScrollView(
            slivers: [
              if (ownedAvatars.isNotEmpty) ...[
                _buildSectionHeader('Avatars', Icons.face_rounded, ownedAvatars.length),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSizes.md),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      childAspectRatio: 0.9,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    delegate: SliverChildBuilderDelegate(
                  (context, index) => _buildAssetCard(context, ownedAvatars[index], shop, isAvatar: true),
                  childCount: ownedAvatars.length,
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: AppSizes.lg)),
              ],
              if (ownedFrames.isNotEmpty) ...[
                _buildSectionHeader('Cadres', Icons.dashboard_rounded, ownedFrames.length),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSizes.md),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      childAspectRatio: 0.9,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _buildAssetCard(context, ownedFrames[index], shop),
                      childCount: ownedFrames.length,
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: AppSizes.lg)),
              ],
              if (ownedLuxury.isNotEmpty) ...[
                _buildSectionHeader('Objets de Luxe', Icons.diamond_rounded, ownedLuxury.length),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSizes.md),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      childAspectRatio: 0.9,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _buildAssetCard(context, ownedLuxury[index], shop),
                      childCount: ownedLuxury.length,
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: AppSizes.xxl)),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, int count) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.md, vertical: AppSizes.sm),
        child: Row(
          children: [
            Icon(icon, color: AppColors.gold, size: 20),
            const SizedBox(width: AppSizes.sm),
            Text(
              title,
              style: const TextStyle(
                fontSize: AppSizes.fontLg,
                fontWeight: FontWeight.bold,
                color: AppColors.white,
              ),
            ),
            const SizedBox(width: AppSizes.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.gold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAssetCard(BuildContext context, ShopItem item, ShopProvider shop, {bool isAvatar = false}) {
    final isEquipped = shop.isEquipped(item.id);
    final color = _rarityColor(item.rarity);

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1A1E31),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isEquipped ? AppColors.gold : color.withValues(alpha: 0.3),
          width: isEquipped ? 2 : 1,
        ),
        boxShadow: isEquipped
            ? [BoxShadow(color: AppColors.gold.withValues(alpha: 0.2), blurRadius: 10)]
            : [],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 48,
            height: 48,
            child: item.imagePath != null
                ? Image.asset(
                    item.imagePath!,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return Text(item.emoji, style: const TextStyle(fontSize: 36));
                    },
                  )
                : Text(item.emoji, style: const TextStyle(fontSize: 36)),
          ),
          const SizedBox(height: 6),
          Text(
            item.name,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            item.rarityLabel,
            style: TextStyle(fontSize: 9, color: color, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          if (isEquipped)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Équipé ✓',
                style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.gold),
              ),
            )
          else if (isAvatar)
            GestureDetector(
              onTap: () async {
                await shop.equipItem(item);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${item.name} équipé !'),
                      backgroundColor: AppColors.gold,
                      duration: const Duration(seconds: 1),
                    ),
                  );
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.gold, Color(0xFFFF8C00)],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Équiper',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Color _rarityColor(ShopRarity rarity) {
    switch (rarity) {
      case ShopRarity.common:
        return Colors.white54;
      case ShopRarity.rare:
        return const Color(0xFF3B82F6);
      case ShopRarity.epic:
        return const Color(0xFF8B5CF6);
      case ShopRarity.legendary:
        return const Color(0xFFF59E0B);
    }
  }
}
