import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localization.dart';
import '../../../models/user_model.dart';
import '../../auth/providers/user_provider.dart';
import '../../../widgets/premium/animated_background.dart';
import '../../../widgets/premium/pressable_scale.dart';

class FirstLaunchConfirmScreen extends StatefulWidget {
  final String name;

  const FirstLaunchConfirmScreen({super.key, required this.name});

  @override
  State<FirstLaunchConfirmScreen> createState() =>
      _FirstLaunchConfirmScreenState();
}

class _FirstLaunchConfirmScreenState extends State<FirstLaunchConfirmScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _avatarScale;
  late AnimationController _glowController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.15, 0.8, curve: Curves.easeOut),
      ),
    );
    _avatarScale = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.0, 0.55, curve: Curves.elasticOut),
    );
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalization.of(context);
    return Scaffold(
      body: AnimatedStarfieldBackground(
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: SlideTransition(
              position: _slideAnimation,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.xl,
                  vertical: AppSizes.xl,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: MediaQuery.of(context).size.height -
                        MediaQuery.of(context).padding.vertical -
                        AppSizes.xl * 2,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildStepChip(loc.translate('first_launch_step2')),
                      const SizedBox(height: AppSizes.xl),
                      _buildAvatar(),
                      const SizedBox(height: AppSizes.lg),
                      _buildName(),
                      const SizedBox(height: AppSizes.sm),
                      Text(
                        loc.translate('first_launch_confirm_q'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: AppSizes.fontLg,
                          color: AppColors.white.withValues(alpha: 0.7),
                        ),
                      ),
                      const SizedBox(height: AppSizes.xl),
                      _buildPreviewCard(loc),
                      const SizedBox(height: AppSizes.xxl),
                      _buildActions(loc),
                      const SizedBox(height: AppSizes.lg),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.gold.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.auto_awesome, size: 12, color: AppColors.gold),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppColors.gold,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    return ScaleTransition(
      scale: _avatarScale,
      child: AnimatedBuilder(
        animation: _glowController,
        builder: (context, child) {
          final pulse = 0.30 + 0.20 * _glowController.value;
          return Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: pulse),
                  blurRadius: 40,
                  spreadRadius: 6,
                ),
              ],
            ),
            child: child,
          );
        },
        child: Container(
          width: 110,
          height: 110,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [AppColors.gold, AppColors.goldDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.25),
              width: 2,
            ),
          ),
          child: const Icon(
            Icons.person_rounded,
            size: 54,
            color: AppColors.background,
          ),
        ),
      ),
    );
  }

  Widget _buildName() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.gold.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
      ),
      child: Text(
        widget.name,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: AppSizes.fontXxl,
          fontWeight: FontWeight.w900,
          color: AppColors.gold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildPreviewCard(AppLocalization loc) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSizes.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.backgroundCard, AppColors.backgroundLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: AppColors.gold.withValues(alpha: 0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildPreviewRow(
            Icons.emoji_events,
            loc.translate('preview_league'),
            'Bronze',
            League.bronze.color,
          ),
          const Divider(height: AppSizes.lg),
          _buildPreviewRow(
            Icons.star,
            loc.translate('preview_level'),
            '1',
            AppColors.gold,
          ),
          const Divider(height: AppSizes.lg),
          _buildPreviewRow(
            Icons.monetization_on_rounded,
            loc.translate('preview_coins'),
            '0',
            AppColors.warning,
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewRow(
      IconData icon, String label, String value, Color color) {
    return Row(
      children: [
        _buildCoinIcon(icon, color, 22),
        const SizedBox(width: AppSizes.sm),
        Text(
          label,
          style: const TextStyle(
            fontSize: AppSizes.fontMd,
            color: AppColors.textSecondary,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontSize: AppSizes.fontMd,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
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

  Widget _buildActions(AppLocalization loc) {
    return Row(
      children: [
        Expanded(
          child: PressableScale(
            onTap: () => context.pop(),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                border: Border.all(
                  color: AppColors.gold.withValues(alpha: 0.45),
                  width: 1.5,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.edit_rounded,
                      size: 16, color: AppColors.gold),
                  const SizedBox(width: 6),
                  Text(
                    loc.translate('first_launch_edit'),
                    style: const TextStyle(
                      fontSize: AppSizes.fontMd,
                      fontWeight: FontWeight.w800,
                      color: AppColors.gold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(
          flex: 2,
          child: PressableScale(
            onTap: () async {
              final userProvider = context.read<UserProvider>();
              await userProvider.createUser(widget.name);
              if (!mounted) return;
              context.go('/home');
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.gold, Color(0xFFFFE082), AppColors.gold],
                  stops: [0.0, 0.5, 1.0],
                ),
                borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.gold.withValues(alpha: 0.40),
                    blurRadius: 26,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    loc.translate('first_launch_start'),
                    style: const TextStyle(
                      fontSize: AppSizes.fontLg,
                      fontWeight: FontWeight.w900,
                      color: AppColors.background,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.rocket_launch_rounded,
                      size: 18, color: AppColors.background),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
