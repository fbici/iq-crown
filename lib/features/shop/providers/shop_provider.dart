import 'package:flutter/material.dart';
import '../../../core/services/storage_service.dart';
import '../../auth/providers/user_provider.dart';
import '../models/shop_item.dart';
import '../models/shop_catalog.dart';

/// Provider pour la gestion de la boutique.
class ShopProvider extends ChangeNotifier {
  final StorageService _storage;

  ShopProvider({StorageService? storage}) : _storage = storage ?? StorageService();

  List<String> _ownedAvatarIds = [];
  List<String> _ownedFrameIds = [];
  List<String> _ownedLuxuryIds = [];
  String? _equippedAvatarId;
  String? _equippedFrameId;
  bool _initialized = false;

  List<String> get ownedAvatarIds => _ownedAvatarIds;
  List<String> get ownedFrameIds => _ownedFrameIds;
  List<String> get ownedLuxuryIds => _ownedLuxuryIds;
  String? get equippedAvatarId => _equippedAvatarId;
  String? get equippedFrameId => _equippedFrameId;

  List<ShopItem> get ownedAvatars => _ownedAvatarIds
      .map((id) => ShopCatalog.findById(id))
      .whereType<ShopItem>()
      .toList();

  List<ShopItem> get ownedFrames => _ownedFrameIds
      .map((id) => ShopCatalog.findById(id))
      .whereType<ShopItem>()
      .toList();

  List<ShopItem> get ownedLuxury => _ownedLuxuryIds
      .map((id) => ShopCatalog.findById(id))
      .whereType<ShopItem>()
      .toList();

  ShopItem? get equippedAvatar => _equippedAvatarId != null
      ? ShopCatalog.findById(_equippedAvatarId!)
      : null;

  ShopItem? get equippedFrame => _equippedFrameId != null
      ? ShopCatalog.findById(_equippedFrameId!)
      : null;

  bool isOwned(String itemId) =>
      _ownedAvatarIds.contains(itemId) || _ownedFrameIds.contains(itemId) || _ownedLuxuryIds.contains(itemId);

  bool isEquipped(String itemId) =>
      _equippedAvatarId == itemId || _equippedFrameId == itemId;

  /// Initialise le provider depuis le stockage local.
  Future<void> initialize() async {
    if (_initialized) return;

    final avatarsStr = await _storage.getString('shop_owned_avatars');
    final framesStr = await _storage.getString('shop_owned_frames');
    final luxuryStr = await _storage.getString('shop_owned_luxury');
    _equippedAvatarId = await _storage.getString('shop_equipped_avatar');
    _equippedFrameId = await _storage.getString('shop_equipped_frame');

    _ownedAvatarIds = avatarsStr != null ? avatarsStr.split(',').where((s) => s.isNotEmpty).toList() : [];
    _ownedFrameIds = framesStr != null ? framesStr.split(',').where((s) => s.isNotEmpty).toList() : [];
    _ownedLuxuryIds = luxuryStr != null ? luxuryStr.split(',').where((s) => s.isNotEmpty).toList() : [];

    _initialized = true;
    notifyListeners();
  }

  /// Achète un article. Retourne true si succès.
  Future<bool> buyItem(ShopItem item, UserProvider userProvider) async {
    if (isOwned(item.id)) return false;

    final user = userProvider.user;
    if (user == null || user.coins < item.price) return false;

    // Déduction validée SERVEUR (Cloud Function spendCoins) — si le
    // serveur refuse (solde insuffisant, hors ligne), on n'accorde
    // pas l'article.
    final ok = await userProvider.spendCoins(item.price);
    if (!ok) return false;

    // Ajouter à l'inventaire
    if (item.type == ShopItemType.avatar) {
      _ownedAvatarIds.add(item.id);
      await _storage.saveString('shop_owned_avatars', _ownedAvatarIds.join(','));
    } else if (item.type == ShopItemType.frame) {
      _ownedFrameIds.add(item.id);
      await _storage.saveString('shop_owned_frames', _ownedFrameIds.join(','));
    } else {
      _ownedLuxuryIds.add(item.id);
      await _storage.saveString('shop_owned_luxury', _ownedLuxuryIds.join(','));
    }

    notifyListeners();
    return true;
  }

  /// Équipe un article possédé.
  Future<void> equipItem(ShopItem item) async {
    if (!isOwned(item.id)) return;

    if (item.type == ShopItemType.avatar) {
      _equippedAvatarId = item.id;
      await _storage.saveString('shop_equipped_avatar', item.id);
    } else {
      _equippedFrameId = item.id;
      await _storage.saveString('shop_equipped_frame', item.id);
    }

    notifyListeners();
  }

  /// Déséquipe un article.
  Future<void> unequipItem(ShopItem item) async {
    if (item.type == ShopItemType.avatar && _equippedAvatarId == item.id) {
      _equippedAvatarId = null;
      await _storage.saveString('shop_equipped_avatar', '');
    } else if (item.type == ShopItemType.frame && _equippedFrameId == item.id) {
      _equippedFrameId = null;
      await _storage.saveString('shop_equipped_frame', '');
    }

    notifyListeners();
  }
}
