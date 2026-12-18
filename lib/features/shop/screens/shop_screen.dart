import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../auth/providers/user_provider.dart';
import '../../ads/providers/ads_provider.dart';
import '../../ads/providers/ad_config_provider.dart';
import '../models/shop_item.dart';
import '../models/shop_catalog.dart';
import '../providers/shop_provider.dart';
import '../../../widgets/premium/coin_bill_widget.dart';
import '../../../widgets/premium/reward_countdown_bar.dart';
import '../../../core/localization/app_localization.dart';

/// Écran principal de la boutique — version « spectaculaire » :
/// bannière gagner-des-coins, cartes par rareté avec halo/shimmer,
/// pilules d'achat pulsées et barre permanente de gain de coins
/// (boucle jeu → coins → boutique).
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ScrollController _gridScroll = ScrollController();
  ShopItemType _selectedType = ShopItemType.avatar;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      final type = _tabController.index == 0
          ? ShopItemType.avatar
          : _tabController.index == 1
              ? ShopItemType.frame
              : ShopItemType.luxury;
      // Le listener se déclenche plusieurs fois par interaction :
      // on n'agit que lorsque le type change réellement.
      if (type == _selectedType) return;
      setState(() => _selectedType = type);
      // Retour en haut de la grille au changement d'onglet.
      if (_gridScroll.hasClients) {
        _gridScroll.animateTo(
          0,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
        );
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ShopProvider>().initialize();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _gridScroll.dispose();
    super.dispose();
  }

  List<ShopItem> _itemsFor(ShopItemType type) {
    switch (type) {
      case ShopItemType.avatar:
        return ShopCatalog.avatars;
      case ShopItemType.frame:
        return ShopCatalog.frames;
      case ShopItemType.luxury:
        return ShopCatalog.luxury;
    }
  }

  int _ownedCount(ShopProvider shop, ShopItemType type) {
    switch (type) {
      case ShopItemType.avatar:
        return shop.ownedAvatarIds.length;
      case ShopItemType.frame:
        return shop.ownedFrameIds.length;
      case ShopItemType.luxury:
        return shop.ownedLuxuryIds.length;
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalization.of(context);
    final user = context.watch<UserProvider>().user;
    final adConfig = context.watch<AdConfigProvider>();
    final shopWatch = context.watch<ShopProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      // ── Barre permanente « gagne des coins » : la boucle
      // pub → coins → boutique toujours à portée de pouce ──
      bottomNavigationBar: _EarnCoinsBar(
        coinsReward: adConfig.rewardedCoins,
        onTap: () => _showEarnCoinsOverlay(context),
      ),
      appBar: AppBar(
        title: Text(loc.translate('shop')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          // ── Solde tactile : tap = gagner des coins ──
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: GestureDetector(
                onTap: () => _showEarnCoinsOverlay(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF232841), Color(0xFF161A2E)],
                    ),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.gold.withValues(alpha: 0.12),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CoinIcon(size: 22),
                      const SizedBox(width: 6),
                      Text(
                        '${user?.coins ?? 0}',
                        style: const TextStyle(
                          fontSize: AppSizes.fontLg,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.goldLight, AppColors.gold],
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.add, size: 14, color: Color(0xFF0A0E21)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.gold,
          indicatorWeight: 3,
          labelColor: AppColors.gold,
          unselectedLabelColor: Colors.white54,
          labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          tabs: _buildTabs(loc, shopWatch),
        ),
      ),
      body: Consumer<ShopProvider>(
        builder: (context, shop, _) {
          final items = _itemsFor(_selectedType);

          return Column(
            children: [
              // ── Bannière héro ──
              _ShopHeroBanner(coinsReward: adConfig.rewardedCoins, onEarn: () => _showEarnCoinsOverlay(context)),
              // ── Grille d'articles ──
              Expanded(
                child: GridView.builder(
                  controller: _gridScroll,
                  padding: const EdgeInsets.fromLTRB(AppSizes.md, AppSizes.md, AppSizes.md, AppSizes.md),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.78,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    // Entrée décalée : les cartes montent en fondu
                    return TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: Duration(milliseconds: 420 + (index % 8) * 55),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, child) => Opacity(
                        opacity: value,
                        child: Transform.translate(
                          offset: Offset(0, 22 * (1 - value)),
                          child: child,
                        ),
                      ),
                      child: _ShopItemCard(
                        item: item,
                        isOwned: shop.isOwned(item.id),
                        isEquipped: shop.isEquipped(item.id),
                        userCoins: user?.coins ?? 0,
                        onBuy: () => _buyItem(context, item),
                        onEquip: () => shop.equipItem(item),
                        onUnequip: () => shop.unequipItem(item),
                        onShortfall: () => _showEarnCoinsOverlay(context, item: item),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _buildTabs(AppLocalization loc, ShopProvider shop) {
    return [
      _tabWithBadge(
        icon: Icons.face_rounded,
        label: loc.translate('avatars_tab'),
        owned: _ownedCount(shop, ShopItemType.avatar),
        total: ShopCatalog.avatars.length,
      ),
      _tabWithBadge(
        icon: Icons.dashboard_rounded,
        label: loc.translate('frames_tab'),
        owned: _ownedCount(shop, ShopItemType.frame),
        total: ShopCatalog.frames.length,
      ),
      _tabWithBadge(
        icon: Icons.diamond_rounded,
        label: loc.translate('luxury_tab'),
        owned: _ownedCount(shop, ShopItemType.luxury),
        total: ShopCatalog.luxury.length,
      ),
    ];
  }

  Widget _tabWithBadge({
    required IconData icon,
    required String label,
    required int owned,
    required int total,
  }) {
    return Tab(
      icon: Badge(
        backgroundColor: AppColors.gold,
        label: Text(
          '$owned/$total',
          style: const TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w900,
            color: Color(0xFF0A0E21),
          ),
        ),
        child: Icon(icon),
      ),
      text: label,
    );
  }

  Future<void> _buyItem(BuildContext context, ShopItem item) async {
    final loc = AppLocalization.of(context);
    final shop = context.read<ShopProvider>();
    final user = context.read<UserProvider>();

    if (user.user == null || user.user!.coins < item.price) {
      _showEarnCoinsOverlay(context, item: item);
      return;
    }

    final success = await shop.buyItem(item, user);
    if (success && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text('${item.name} ${loc.translate('item_bought')}')),
            ],
          ),
          backgroundColor: const Color(0xFF43A047),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  /// Overlay « gagne des coins » (rewarded ad).
  /// - avec [item] : solde insuffisant pour cet article ;
  /// - sans : CTA libre depuis la bannière / la barre / le solde.
  void _showEarnCoinsOverlay(BuildContext context, {ShopItem? item}) {
    final loc = AppLocalization.of(context);
    final adsProvider = context.read<AdsProvider>();
    final adConfig = context.read<AdConfigProvider>();
    final user = context.read<UserProvider>();
    final coinsReward = adConfig.rewardedCoins;

    final title = item != null ? loc.translate('not_enough_coins') : loc.translate('earn');
    final subtitle = '${loc.translate('watch_ad_for')} $coinsReward ${loc.translate('coins_unit')}';
    final watchLabel = '${loc.translate('earn')} $coinsReward ${loc.translate('coins_unit')}';

    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: '',
      barrierColor: Colors.transparent,
      pageBuilder: (context, animation, secondaryAnimation) {
        return RewardCountdownBar(
          seconds: 10,
          revealDelay: Duration.zero,
          title: title,
          subtitle: subtitle,
          watchLabel: watchLabel,
          quitLabel: loc.translate('cancel'),
          rewardIcon: Icons.monetization_on_rounded,
          onWatch: () async {
            Navigator.pop(context);
            final watched = await adsProvider.showRewarded(
              onRewardEarned: () {
                user.addCoins(coinsReward);
              },
              rewardType: 'coins',
              rewardAmount: coinsReward,
            );
            if (watched && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('+$coinsReward ${loc.translate('coins_earned')}'),
                  backgroundColor: const Color(0xFFFFD700),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              );
            }
            return watched;
          },
          onQuit: () => Navigator.pop(context),
          onTimeout: () => Navigator.pop(context),
        );
      },
    );
  }
}

// ════════════════════════════════════════════════════════════════
// BANNIÈRE HÉRO — invitation permanente à gagner des coins
// ════════════════════════════════════════════════════════════════
class _ShopHeroBanner extends StatelessWidget {
  final int coinsReward;
  final VoidCallback onEarn;

  const _ShopHeroBanner({required this.coinsReward, required this.onEarn});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalization.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(AppSizes.md, AppSizes.md, AppSizes.md, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2B2350), Color(0xFF151A33), Color(0xFF1D2447)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: AppColors.gold.withValues(alpha: 0.10),
            blurRadius: 24,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Row(
        children: [
          // Pile de pièces décorative
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.gold.withValues(alpha: 0.35),
                  AppColors.gold.withValues(alpha: 0.08),
                ],
              ),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
            ),
            child: Center(
              child: Image.asset(
                'assets/images/coins/dollar.png',
                width: 34,
                height: 34,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) =>
                    const Icon(Icons.monetization_on_rounded, color: AppColors.gold, size: 30),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  loc.translate('shop_desc'),
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Colors.white.withValues(alpha: 0.65),
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: onEarn,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.goldLight, AppColors.gold, AppColors.goldDark],
                      ),
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.gold.withValues(alpha: 0.35),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.play_arrow_rounded, size: 16, color: Color(0xFF0A0E21)),
                        const SizedBox(width: 4),
                        Text(
                          '${loc.translate('earn')} $coinsReward ${loc.translate('coins_unit')}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF0A0E21),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// BARRE PERSISTANTE « GAGNE DES COINS »
// ════════════════════════════════════════════════════════════════
class _EarnCoinsBar extends StatelessWidget {
  final int coinsReward;
  final VoidCallback onTap;

  const _EarnCoinsBar({required this.coinsReward, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalization.of(context);
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSizes.md,
        10,
        AppSizes.md,
        MediaQuery.of(context).padding.bottom + 10,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF11152A),
        border: Border(top: BorderSide(color: AppColors.gold.withValues(alpha: 0.25))),
      ),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.gold.withValues(alpha: 0.18),
                AppColors.gold.withValues(alpha: 0.08),
              ],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.play_circle_fill_rounded, color: AppColors.gold, size: 20),
              const SizedBox(width: 8),
              Text(
                '${loc.translate('watch_ad')} — ${loc.translate('earn')} $coinsReward ${loc.translate('coins_unit')}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.gold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// CARTE ARTICLE — rareté en halo, shimmer légendaire, pilule pulsée
// ════════════════════════════════════════════════════════════════
class _ShopItemCard extends StatefulWidget {
  final ShopItem item;
  final bool isOwned;
  final bool isEquipped;
  final int userCoins;
  final VoidCallback onBuy;
  final VoidCallback onEquip;
  final VoidCallback onUnequip;
  final VoidCallback onShortfall;

  const _ShopItemCard({
    required this.item,
    required this.isOwned,
    required this.isEquipped,
    required this.userCoins,
    required this.onBuy,
    required this.onEquip,
    required this.onUnequip,
    required this.onShortfall,
  });

  @override
  State<_ShopItemCard> createState() => _ShopItemCardState();
}

class _ShopItemCardState extends State<_ShopItemCard> with SingleTickerProviderStateMixin {
  late final AnimationController _fx;

  bool get _animate =>
      widget.item.rarity == ShopRarity.legendary ||
      widget.item.rarity == ShopRarity.epic ||
      (!widget.isOwned && widget.userCoins >= widget.item.price);

  @override
  void initState() {
    super.initState();
    _fx = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    if (_animate) _fx.repeat();
  }

  @override
  void didUpdateWidget(covariant _ShopItemCard old) {
    super.didUpdateWidget(old);
    if (_animate && !_fx.isAnimating) {
      _fx.repeat();
    } else if (!_animate && _fx.isAnimating) {
      _fx.stop();
      _fx.value = 0;
    }
  }

  @override
  void dispose() {
    _fx.dispose();
    super.dispose();
  }

  Color get _rarityColor {
    switch (widget.item.rarity) {
      case ShopRarity.common:
        return const Color(0xFF9CA3AF);
      case ShopRarity.rare:
        return const Color(0xFF3B82F6);
      case ShopRarity.epic:
        return const Color(0xFF8B5CF6);
      case ShopRarity.legendary:
        return const Color(0xFFF59E0B);
    }
  }

  bool get _affordable => widget.userCoins >= widget.item.price;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalization.of(context);
    final item = widget.item;
    final rarity = _rarityColor;
    final isTopTier =
        item.rarity == ShopRarity.epic || item.rarity == ShopRarity.legendary;

    return AnimatedBuilder(
      animation: _fx,
      builder: (context, _) {
        final t = _fx.value;
        // Respiration douce de la pilule d'achat abordable.
        final pulse = 1.0 + 0.03 * sin(t * 2 * pi);
        // Balayage lumineux (shimmer) des cartes haut de gamme.
        final sweep = -0.6 + 2.2 * t;

        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: widget.isEquipped
                  ? AppColors.gold
                  : rarity.withValues(alpha: isTopTier ? 0.65 : 0.35),
              width: widget.isEquipped ? 2 : 1.2,
            ),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                rarity.withValues(alpha: isTopTier ? 0.16 : 0.07),
                const Color(0xFF141829),
                const Color(0xFF101426),
              ],
              stops: const [0.0, 0.45, 1.0],
            ),
            boxShadow: widget.isEquipped
                ? [
                    BoxShadow(
                      color: AppColors.gold.withValues(alpha: 0.30),
                      blurRadius: 16,
                      spreadRadius: 1,
                    ),
                  ]
                : isTopTier
                    ? [
                        BoxShadow(
                          color: rarity.withValues(alpha: 0.22 + 0.10 * sin(t * 2 * pi)),
                          blurRadius: 18,
                          spreadRadius: 1,
                        ),
                      ]
                    : [],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              // Shimmer balayant les cartes épiques/légendaires
              if (isTopTier)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Transform.translate(
                      offset: Offset(sweep * 160, 0),
                      child: Container(
                        width: 70,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              Colors.white.withValues(alpha: 0.10),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              // Contenu
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // ── Chips hauts ──
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _RarityChip(label: item.rarityLabel, color: rarity),
                        if (widget.isEquipped)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.gold,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.check, size: 12, color: Color(0xFF0A0E21)),
                          )
                        else if (widget.isOwned)
                          Icon(Icons.workspace_premium_rounded,
                              size: 15, color: AppColors.gold.withValues(alpha: 0.85)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // ── Visuel de l'article ──
                    GestureDetector(
                      onTap: item.imagePath != null ? () => _showImagePreview(context, item) : null,
                      child: Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              rarity.withValues(alpha: 0.32),
                              rarity.withValues(alpha: 0.06),
                              Colors.transparent,
                            ],
                          ),
                          border: Border.all(color: rarity.withValues(alpha: 0.45)),
                        ),
                        child: Center(
                          child: item.imagePath != null
                              ? Image.asset(
                                  item.imagePath!,
                                  width: 46,
                                  height: 46,
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Text(item.emoji, style: const TextStyle(fontSize: 36)),
                                )
                              : Text(item.emoji, style: const TextStyle(fontSize: 36)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // ── Nom ──
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 10),
                    // ── Pilule d'action ──
                    _buildActionPulse(loc, pulse),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildActionPulse(AppLocalization loc, double pulse) {
    final item = widget.item;

    if (widget.isEquipped) {
      return GestureDetector(
        onTap: widget.onUnequip,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: AppColors.gold.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
          ),
          child: Text(
            loc.translate('equipped'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.gold),
          ),
        ),
      );
    }

    if (widget.isOwned) {
      return GestureDetector(
        onTap: widget.onEquip,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF00D4FF), Color(0xFF4169E1)]),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00D4FF).withValues(alpha: 0.25),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Text(
            loc.translate('equip'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Colors.white),
          ),
        ),
      );
    }

    final affordable = _affordable;
    return GestureDetector(
      onTap: affordable ? widget.onBuy : widget.onShortfall,
      child: Transform.scale(
        scale: affordable ? pulse : 1.0,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            gradient: affordable
                ? const LinearGradient(colors: [Color(0xFF43A047), Color(0xFF2E7D32)])
                : const LinearGradient(colors: [Color(0xFF2A2F45), Color(0xFF1A1E31)]),
            borderRadius: BorderRadius.circular(12),
            border: affordable ? null : Border.all(color: const Color(0xFFEF5350).withValues(alpha: 0.45)),
            boxShadow: affordable
                ? [
                    BoxShadow(
                      color: const Color(0xFF2E7D32).withValues(alpha: 0.40),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : [],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (affordable) ...[
                CoinIcon(size: 15),
                const SizedBox(width: 5),
                Text(
                  '${item.price}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ] else ...[
                const Icon(Icons.play_circle_fill_rounded, size: 14, color: Color(0xFFEF5350)),
                const SizedBox(width: 5),
                Text(
                  '${item.price}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFEF5350),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showImagePreview(BuildContext context, ShopItem item) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: '',
      barrierColor: Colors.black87,
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (context, animation, secondaryAnimation) {
        final loc = AppLocalization.of(context);
        return GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: Stack(
              children: [
                Positioned(
                  top: MediaQuery.of(context).padding.top + 16,
                  right: 16,
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.1),
                      ),
                      child: const Icon(Icons.close, color: Colors.white, size: 20),
                    ),
                  ),
                ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: MediaQuery.of(context).size.width * 0.85,
                        height: MediaQuery.of(context).size.height * 0.5,
                        margin: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A1E31),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: _rarityColor.withValues(alpha: 0.3)),
                          boxShadow: [
                            BoxShadow(
                              color: _rarityColor.withValues(alpha: 0.25),
                              blurRadius: 40,
                              spreadRadius: 3,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: InteractiveViewer(
                            minScale: 0.5,
                            maxScale: 4.0,
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Image.asset(
                                  item.imagePath!,
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Text(item.emoji, style: const TextStyle(fontSize: 100));
                                  },
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A1E31).withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          children: [
                            Text(
                              item.name,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.rarityLabel,
                              style: TextStyle(
                                fontSize: 12,
                                color: _rarityColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  bottom: MediaQuery.of(context).padding.bottom + 24,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        loc.translate('pinch_zoom'),
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.white.withValues(alpha: 0.35),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ════════════════════════════════════════════════════════════════
// CHIP RARETÉ
// ════════════════════════════════════════════════════════════════
class _RarityChip extends StatelessWidget {
  final String label;
  final Color color;

  const _RarityChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              color: color,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}
