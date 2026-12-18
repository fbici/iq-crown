/// Types d'articles disponibles en boutique.
enum ShopItemType { avatar, frame, luxury }

/// Rareté d'un article.
enum ShopRarity { common, rare, epic, legendary }

/// Modèle représentant un article de la boutique.
class ShopItem {
  final String id;
  final String name;
  final ShopItemType type;
  final int price;
  final String emoji;
  final ShopRarity rarity;
  final String colorHex;
  final String? imagePath;

  const ShopItem({
    required this.id,
    required this.name,
    required this.type,
    required this.price,
    required this.emoji,
    this.rarity = ShopRarity.common,
    this.colorHex = '#FFFFFF',
    this.imagePath,
  });

  String get rarityLabel {
    switch (rarity) {
      case ShopRarity.common:
        return 'Commun';
      case ShopRarity.rare:
        return 'Rare';
      case ShopRarity.epic:
        return 'Épique';
      case ShopRarity.legendary:
        return 'Légendaire';
    }
  }
}
