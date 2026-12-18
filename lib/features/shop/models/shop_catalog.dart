import 'shop_item.dart';

/// Catalogue complet de la boutique — avatars et frames.
class ShopCatalog {
  static const List<ShopItem> avatars = [
    ShopItem(id: 'robot', name: 'Robot', type: ShopItemType.avatar, price: 200, emoji: '🤖', rarity: ShopRarity.common, imagePath: 'assets/images/avatars/robot.png'),
    ShopItem(id: 'ninja', name: 'Ninja', type: ShopItemType.avatar, price: 500, emoji: '🥷', rarity: ShopRarity.rare, imagePath: 'assets/images/avatars/ninja.png'),
    ShopItem(id: 'astronaute', name: 'Astronaute', type: ShopItemType.avatar, price: 1000, emoji: '🧑‍🚀', rarity: ShopRarity.epic, imagePath: 'assets/images/avatars/astronaute.png'),
    ShopItem(id: 'roi', name: 'Roi', type: ShopItemType.avatar, price: 2000, emoji: '👑', rarity: ShopRarity.epic, imagePath: 'assets/images/avatars/roi.png'),
    ShopItem(id: 'alien', name: 'Alien', type: ShopItemType.avatar, price: 300, emoji: '👾', rarity: ShopRarity.common, imagePath: 'assets/images/avatars/alien.png'),
    ShopItem(id: 'super_heros', name: 'Super-héros', type: ShopItemType.avatar, price: 1500, emoji: '🦸', rarity: ShopRarity.epic, imagePath: 'assets/images/avatars/super_heros.png'),
    ShopItem(id: 'pirate', name: 'Pirate', type: ShopItemType.avatar, price: 800, emoji: '🏴‍☠️', rarity: ShopRarity.rare, imagePath: 'assets/images/avatars/pirate.png'),
    ShopItem(id: 'magicien', name: 'Magicien', type: ShopItemType.avatar, price: 2500, emoji: '🧙', rarity: ShopRarity.legendary, imagePath: 'assets/images/avatars/magicien.png'),
    ShopItem(id: 'dragon', name: 'Dragon', type: ShopItemType.avatar, price: 5000, emoji: '🐉', rarity: ShopRarity.legendary, imagePath: 'assets/images/avatars/dragon.png'),
    ShopItem(id: 'flamme', name: 'Flamme', type: ShopItemType.avatar, price: 400, emoji: '🔥', rarity: ShopRarity.common, imagePath: 'assets/images/avatars/flamme.png'),
    ShopItem(id: 'etoile', name: 'Étoile', type: ShopItemType.avatar, price: 150, emoji: '⭐', rarity: ShopRarity.common, imagePath: 'assets/images/avatars/etoile.png'),
    ShopItem(id: 'couronne', name: 'Couronne', type: ShopItemType.avatar, price: 3000, emoji: '💎', rarity: ShopRarity.legendary, imagePath: 'assets/images/avatars/couronne.png'),
  ];

  static const List<ShopItem> frames = [
    ShopItem(id: 'frame_bronze', name: 'Bronze', type: ShopItemType.frame, price: 100, emoji: '🥉', rarity: ShopRarity.common, colorHex: '#CD7F32'),
    ShopItem(id: 'frame_silver', name: 'Argent', type: ShopItemType.frame, price: 300, emoji: '🥈', rarity: ShopRarity.common, colorHex: '#94A3B8'),
    ShopItem(id: 'frame_gold', name: 'Or', type: ShopItemType.frame, price: 800, emoji: '🥇', rarity: ShopRarity.rare, colorHex: '#F59E0B'),
    ShopItem(id: 'frame_diamond', name: 'Diamant', type: ShopItemType.frame, price: 2000, emoji: '💎', rarity: ShopRarity.epic, colorHex: '#8B5CF6'),
    ShopItem(id: 'frame_platinum', name: 'Platine', type: ShopItemType.frame, price: 1500, emoji: '✨', rarity: ShopRarity.epic, colorHex: '#06B6D4'),
    ShopItem(id: 'frame_neon', name: 'Néon', type: ShopItemType.frame, price: 1000, emoji: '🌈', rarity: ShopRarity.rare, colorHex: '#00FF88'),
    ShopItem(id: 'frame_fire', name: 'Feu', type: ShopItemType.frame, price: 3000, emoji: '🔥', rarity: ShopRarity.legendary, colorHex: '#EF4444'),
    ShopItem(id: 'frame_galaxy', name: 'Galaxie', type: ShopItemType.frame, price: 5000, emoji: '🌌', rarity: ShopRarity.legendary, colorHex: '#6366F1'),
  ];

  static const List<ShopItem> luxury = [
    // ── Montres ──
    ShopItem(id: 'luxury_watch_seiko', name: 'Seiko', type: ShopItemType.luxury, price: 2000, emoji: '⌚', rarity: ShopRarity.common, colorHex: '#C0C0C0', imagePath: 'assets/images/luxury/watch_seiko.png'),
    ShopItem(id: 'luxury_watch_tag', name: 'Tag Heuer', type: ShopItemType.luxury, price: 5000, emoji: '⌚', rarity: ShopRarity.rare, colorHex: '#1E40AF', imagePath: 'assets/images/luxury/watch_tag_heuer.png'),
    ShopItem(id: 'luxury_watch_rolex', name: 'Rolex', type: ShopItemType.luxury, price: 15000, emoji: '⌚', rarity: ShopRarity.epic, colorHex: '#FFD700', imagePath: 'assets/images/luxury/watch_rolex.png'),
    ShopItem(id: 'luxury_watch_patek', name: 'Patek Philippe', type: ShopItemType.luxury, price: 50000, emoji: '⌚', rarity: ShopRarity.legendary, colorHex: '#B8860B', imagePath: 'assets/images/luxury/watch_patek.png'),
    // ── Voitures (10 marques) ──
    ShopItem(id: 'luxury_car_renault', name: 'Ford Mustang Shelby', type: ShopItemType.luxury, price: 3000, emoji: '🚗', rarity: ShopRarity.common, colorHex: '#3B82F6', imagePath: 'assets/images/luxury/car_renault.png'),
    ShopItem(id: 'luxury_car_peugeot', name: 'Chevrolet Corvette ZR1', type: ShopItemType.luxury, price: 5000, emoji: '🚗', rarity: ShopRarity.common, colorHex: '#10B981', imagePath: 'assets/images/luxury/car_peugeot.png'),
    ShopItem(id: 'luxury_car_mercedes', name: 'Mercedes C63', type: ShopItemType.luxury, price: 12000, emoji: '🚗', rarity: ShopRarity.rare, colorHex: '#6B7280', imagePath: 'assets/images/luxury/car_mercedes.png'),
    ShopItem(id: 'luxury_car_bmw', name: 'BMW M4', type: ShopItemType.luxury, price: 15000, emoji: '🏎️', rarity: ShopRarity.rare, colorHex: '#1E40AF', imagePath: 'assets/images/luxury/car_bmw.png'),
    ShopItem(id: 'luxury_car_audi', name: 'Audi RS7', type: ShopItemType.luxury, price: 18000, emoji: '🏎️', rarity: ShopRarity.rare, colorHex: '#DC2626', imagePath: 'assets/images/luxury/car_audi.png'),
    ShopItem(id: 'luxury_car_porsche', name: 'Porsche 911', type: ShopItemType.luxury, price: 30000, emoji: '🏎️', rarity: ShopRarity.epic, colorHex: '#F59E0B', imagePath: 'assets/images/luxury/car_porsche.png'),
    ShopItem(id: 'luxury_car_lambo', name: 'Lamborghini', type: ShopItemType.luxury, price: 55000, emoji: '🏎️', rarity: ShopRarity.legendary, colorHex: '#EAB308', imagePath: 'assets/images/luxury/car_lamborghini.png'),
    ShopItem(id: 'luxury_car_ferrari', name: 'Ferrari F8', type: ShopItemType.luxury, price: 60000, emoji: '🏎️', rarity: ShopRarity.legendary, colorHex: '#EF4444', imagePath: 'assets/images/luxury/car_ferrari.png'),
    ShopItem(id: 'luxury_car_mclaren', name: 'McLaren 720S', type: ShopItemType.luxury, price: 50000, emoji: '🏎️', rarity: ShopRarity.legendary, colorHex: '#F97316', imagePath: 'assets/images/luxury/car_mclaren.png'),
    ShopItem(id: 'luxury_car_bugatti', name: 'Bugatti Chiron', type: ShopItemType.luxury, price: 100000, emoji: '🏎️', rarity: ShopRarity.legendary, colorHex: '#1D4ED8', imagePath: 'assets/images/luxury/car_bugatti.png'),
    // ── Villas (5) ──
    ShopItem(id: 'luxury_villa_apartment', name: 'Appartement', type: ShopItemType.luxury, price: 10000, emoji: '🏢', rarity: ShopRarity.rare, colorHex: '#8B5CF6', imagePath: 'assets/images/luxury/villa_apartment.png'),
    ShopItem(id: 'luxury_villa_moderne', name: 'Villa Moderne', type: ShopItemType.luxury, price: 25000, emoji: '🏡', rarity: ShopRarity.rare, colorHex: '#10B981', imagePath: 'assets/images/luxury/villa_moderne.png'),
    ShopItem(id: 'luxury_villa_ibiza', name: 'Villa Ibiza', type: ShopItemType.luxury, price: 50000, emoji: '🏖️', rarity: ShopRarity.epic, colorHex: '#06B6D4', imagePath: 'assets/images/luxury/villa_ibiza.png'),
    ShopItem(id: 'luxury_villa_miami', name: 'Villa Miami', type: ShopItemType.luxury, price: 80000, emoji: '🌴', rarity: ShopRarity.epic, colorHex: '#F472B6', imagePath: 'assets/images/luxury/villa_miami.png'),
    ShopItem(id: 'luxury_villa_penthouse', name: 'Penthouse Dubai', type: ShopItemType.luxury, price: 150000, emoji: '🏰', rarity: ShopRarity.legendary, colorHex: '#F59E0B', imagePath: 'assets/images/luxury/villa_penthouse.png'),
    // ── Yachts (3) ──
    ShopItem(id: 'luxury_yacht_sessa', name: 'Sessa Fly 40', type: ShopItemType.luxury, price: 30000, emoji: '🛥️', rarity: ShopRarity.rare, colorHex: '#0EA5E9', imagePath: 'assets/images/luxury/yacht_sessa.png'),
    ShopItem(id: 'luxury_yacht_pearl', name: 'Pearl 82', type: ShopItemType.luxury, price: 80000, emoji: '🛥️', rarity: ShopRarity.epic, colorHex: '#0284C7', imagePath: 'assets/images/luxury/yacht_pearl.png'),
    ShopItem(id: 'luxury_yacht_lurssen', name: 'Lürssen Azzam', type: ShopItemType.luxury, price: 200000, emoji: '🛥️', rarity: ShopRarity.legendary, colorHex: '#1E3A5F', imagePath: 'assets/images/luxury/yacht_lurssen.png'),
    // ── Jets Privés (2) ──
    ShopItem(id: 'luxury_jet_citation', name: 'Citation CJ4', type: ShopItemType.luxury, price: 120000, emoji: '✈️', rarity: ShopRarity.epic, colorHex: '#6366F1', imagePath: 'assets/images/luxury/jet_citation.png'),
    ShopItem(id: 'luxury_jet_gulfstream', name: 'Gulfstream G700', type: ShopItemType.luxury, price: 300000, emoji: '✈️', rarity: ShopRarity.legendary, colorHex: '#4338CA', imagePath: 'assets/images/luxury/jet_gulfstream.png'),
  ];

  static List<ShopItem> get all => [...avatars, ...frames, ...luxury];

  static ShopItem? findById(String id) {
    try {
      return all.firstWhere((item) => item.id == id);
    } catch (_) {
      return null;
    }
  }
}
