import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../../../core/services/storage_service.dart';
import '../../auth/providers/user_provider.dart';
import '../../home/providers/game_config_provider.dart';

/// Popup « Récompense quotidienne » :
/// - pièce dorée pulsée + textes personnalisés (aucune couronne) ;
/// - petit ✕ en haut à droite pour fermer sans récupérer ;
/// - « Récupérer ma récompense » déclenche les pièces puis FERME TOUT SEUL.
class DailyRewardPopup extends StatefulWidget {
  const DailyRewardPopup({super.key});

  static Future<void> showIfNeeded(BuildContext context) async {
    final storage = StorageService();
    final lastReward = await storage.getString('last_daily_reward');
    final now = DateTime.now();
    final today = '${now.year}-${now.month}-${now.day}';

    if (lastReward == today) return;

    await Future.delayed(const Duration(seconds: 2));

    if (!context.mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const DailyRewardPopup(),
    );

    await storage.saveString('last_daily_reward', today);
  }

  @override
  State<DailyRewardPopup> createState() => _DailyRewardPopupState();
}

class _DailyRewardPopupState extends State<DailyRewardPopup>
    with TickerProviderStateMixin {
  late AnimationController _scaleController;
  late Animation<double> _scaleAnim;
  late AnimationController _coinController;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;
  bool _claimed = false;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _scaleAnim =
        CurvedAnimation(parent: _scaleController, curve: Curves.elasticOut);

    _coinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    // Respiration douce de la pièce (aller-retour fluide).
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.07).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _scaleController.forward();
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _coinController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  /// Récupère la récompense puis referme la popup automatiquement.
  void _collectReward() {
    if (_claimed) return;
    setState(() => _claimed = true);

    _coinController.forward().then((_) {
      if (!mounted) return;
      final userProvider = context.read<UserProvider>();
      // Mode serveur : montant + « une fois par jour » gérés par la
      // Cloud Function claimDailyReward. MODE INTÉRIMAIRE : montant
      // de la config admin (bornes firestore.rules).
      final coinsAmount =
          context.read<GameConfigProvider>().config.dailyRewardCoins;
      userProvider.addDailyReward(amount: coinsAmount);
      // Fermeture automatique : plus besoin de bouton « Fermer ».
      Navigator.pop(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalization.of(context);
    final config = context.read<GameConfigProvider>().config;
    final coinsAmount = config.dailyRewardCoins;

    return Dialog(
      backgroundColor: Colors.transparent,
      child: ScaleTransition(
        scale: _scaleAnim,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // ── Carte principale ──
            Container(
              constraints: const BoxConstraints(maxWidth: 330),
              padding: const EdgeInsets.fromLTRB(24, 30, 24, 22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1A1E31), Color(0xFF0A0E21)],
                ),
                borderRadius: BorderRadius.circular(24),
                border:
                    Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.gold.withValues(alpha: 0.18),
                    blurRadius: 40,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ── Pièce dorée qui respire ──
                  _buildCoinVisual(),
                  const SizedBox(height: 14),
                  Text(
                    loc.translate('daily_reward_title'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      color: AppColors.gold,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    loc.translate('daily_reward_subtitle'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      color: Colors.white.withValues(alpha: 0.60),
                    ),
                  ),
                  const SizedBox(height: 18),
                  // ── Montant animé ──
                  AnimatedBuilder(
                    animation: _coinController,
                    builder: (context, child) {
                      final t = _coinController.value;
                      return Transform.scale(
                        scale: 1.0 + 0.18 * Curves.easeOutBack.transform(t),
                        child: Opacity(
                          opacity: 1.0 - 0.85 * t,
                          child: child,
                        ),
                      );
                    },
                    child: _buildRewardChip('+$coinsAmount'),
                  ),
                  const SizedBox(height: 20),
                  // ── Bouton « Récupérer ma récompense » ──
                  GestureDetector(
                    onTap: _collectReward,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 200),
                      opacity: _claimed ? 0.6 : 1.0,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.gold, AppColors.goldDark],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.gold.withValues(alpha: 0.30),
                              blurRadius: 16,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Center(
                          child: _claimed
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                    color: Color(0xFF0A0E21),
                                  ),
                                )
                              : Text(
                                  loc.translate('daily_reward_cta'),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0A0E21),
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  // ── Note « revenez demain » ──
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.calendar_month,
                        size: 12,
                        color: Colors.white.withValues(alpha: 0.38),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          loc.translate('come_back_tomorrow'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withValues(alpha: 0.38),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // ── Petit croix pour fermer sans récupérer ──
            Positioned(
              right: 10,
              top: 10,
              child: Tooltip(
                message: loc.translate('daily_reward_close'),
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.15),
                      ),
                    ),
                    child: const Icon(
                      Icons.close,
                      size: 16,
                      color: Colors.white70,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Pièce dorée dans un halo qui pulse doucement.
  Widget _buildCoinVisual() {
    return AnimatedBuilder(
      animation: _pulseAnim,
      builder: (context, child) {
        final glow = 0.22 + 0.12 * (_pulseAnim.value - 1.0) / 0.07;
        return Container(
          width: 112,
          height: 112,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                AppColors.gold.withValues(alpha: glow + 0.10),
                AppColors.gold.withValues(alpha: glow * 0.45),
                Colors.transparent,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.gold.withValues(alpha: glow),
                blurRadius: 34,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Center(
            child: Transform.scale(
              scale: _pulseAnim.value,
              child: child,
            ),
          ),
        );
      },
      child: Image.asset(
        'assets/images/coins/dollar.png',
        width: 62,
        height: 62,
        fit: BoxFit.contain,
      ),
    );
  }

  Widget _buildRewardChip(String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.gold.withValues(alpha: 0.16),
            AppColors.gold.withValues(alpha: 0.06),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/images/coins/dollar.png',
            width: 22,
            height: 22,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: AppColors.gold,
            ),
          ),
        ],
      ),
    );
  }
}
