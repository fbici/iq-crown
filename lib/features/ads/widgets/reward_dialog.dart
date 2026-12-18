import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localization.dart';

/// Dialogue premium pour proposer une récompense contre une pub rewarded.
///
/// Affiche :
/// - Un emoji/gift icon avec glow
/// - Le titre de la récompense
/// - Les gains (XP, Coins)
/// - Deux boutons : "Plus tard" et "Regarder"
class RewardDialog extends StatefulWidget {
  final String title;
  final String? subtitle;
  final int xpReward;
  final int coinsReward;
  final VoidCallback onWatch;
  final VoidCallback onLater;

  const RewardDialog({
    super.key,
    required this.title,
    this.subtitle,
    required this.xpReward,
    required this.coinsReward,
    required this.onWatch,
    required this.onLater,
  });

  /// Affiche le dialogue et retourne true si le joueur a choisi de regarder.
  static Future<bool> show({
    required BuildContext context,
    required String title,
    String? subtitle,
    required int xpReward,
    required int coinsReward,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => RewardDialog(
        title: title,
        subtitle: subtitle,
        xpReward: xpReward,
        coinsReward: coinsReward,
        onWatch: () => Navigator.pop(ctx, true),
        onLater: () => Navigator.pop(ctx, false),
      ),
    );
    return result ?? false;
  }

  @override
  State<RewardDialog> createState() => _RewardDialogState();
}

class _RewardDialogState extends State<RewardDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _scaleAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.elasticOut,
    );
    _glowAnimation = Tween<double>(begin: 0.3, end: 0.6).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalization.of(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 320),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1A1E31), Color(0xFF0A0E21)],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: AppColors.gold.withValues(alpha: 0.3),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.gold.withValues(alpha: 0.15),
                blurRadius: 40,
                spreadRadius: 4,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Gift icon with glow
              AnimatedBuilder(
                animation: _glowAnimation,
                builder: (context, child) {
                  return Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.gold.withValues(alpha: _glowAnimation.value),
                          AppColors.gold.withValues(alpha: _glowAnimation.value * 0.3),
                          Colors.transparent,
                        ],
                      ),
                    ),
                    child: const Center(
                      child: Text('🎁', style: TextStyle(fontSize: 40)),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              // Title
              Text(
                widget.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              if (widget.subtitle != null) ...[
                const SizedBox(height: 6),
                Text(
                  widget.subtitle!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              // Rewards
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildRewardChip(
                    icon: Icons.star_rounded,
                    value: '+${widget.xpReward} XP',
                    color: AppColors.gold,
                  ),
                  const SizedBox(width: 12),
                  _buildRewardChip(
                    icon: Icons.monetization_on_rounded,
                    value: '+${widget.coinsReward}',
                    color: AppColors.warning,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              // Buttons
              GestureDetector(
                onTap: widget.onWatch,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF00D4FF), Color(0xFF4169E1)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF00D4FF).withValues(alpha: 0.3),
                        blurRadius: 20,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      loc.translate('watch_ad_now'),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: widget.onLater,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    loc.translate('later'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.4),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRewardChip({
    required IconData icon,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.15),
            color.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildCoinIcon(icon, color, 20),
          const SizedBox(width: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoinIcon(IconData icon, Color color, double size) {
    if (icon == Icons.monetization_on_rounded) {
      return Image.asset(
        'assets/images/coins/dollar.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
      );
    }
    return Icon(icon, color: color, size: size);
  }
}
