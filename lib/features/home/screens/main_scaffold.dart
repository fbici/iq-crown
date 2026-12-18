import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localization.dart';
import '../../../core/services/sound_service.dart';

class MainScaffold extends StatefulWidget {
  final Widget child;

  const MainScaffold({super.key, required this.child});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int _previousIndex = 0;

  int _getCurrentIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    if (location.startsWith('/home')) return 0;
    if (location.startsWith('/leaderboard')) return 1;
    if (location.startsWith('/profile')) return 2;
    // Settings + pages légales (about/creator/privacy/terms) → onglet Paramètres.
    if (location.startsWith('/settings') ||
        location.startsWith('/about') ||
        location.startsWith('/creator') ||
        location.startsWith('/privacy') ||
        location.startsWith('/terms')) {
      return 3;
    }
    return 0;
  }

  @override
  void initState() {
    super.initState();
    // Musique menu au premier affichage (idempotent — ne redémarre
    // pas si la piste est déjà en cours, ex. démarrée par les réglages).
    // Le cycle de vie (arrière-plan) est géré globalement par SoundService.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      SoundService().playMenuMusic();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Sur changement d'onglet : s'assurer que la piste MENU joue
    // (ex: retour d'un écran de jeu qui avait la piste gameplay).
    final currentIndex = _getCurrentIndex(context);
    if (currentIndex != _previousIndex) {
      _previousIndex = currentIndex;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        SoundService().playMenuMusic();
      });
    }
  }

  void _onTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/home');
        break;
      case 1:
        context.go('/leaderboard');
        break;
      case 2:
        context.go('/profile');
        break;
      case 3:
        context.go('/settings');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: widget.child,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.backgroundCard,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.md,
              vertical: AppSizes.sm,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavItem(
                  icon: Icons.home_rounded,
                  label: AppLocalization.of(context).translate('home'),
                  isSelected: _getCurrentIndex(context) == 0,
                  onTap: () => _onTap(context, 0),
                ),
                _NavItem(
                  icon: Icons.leaderboard_rounded,
                  label: AppLocalization.of(context).translate('leaderboard'),
                  isSelected: _getCurrentIndex(context) == 1,
                  onTap: () => _onTap(context, 1),
                ),
                _NavItem(
                  icon: Icons.person_rounded,
                  label: AppLocalization.of(context).translate('profile'),
                  isSelected: _getCurrentIndex(context) == 2,
                  onTap: () => _onTap(context, 2),
                ),
                _NavItem(
                  icon: Icons.settings_rounded,
                  label: AppLocalization.of(context).translate('settings'),
                  isSelected: _getCurrentIndex(context) == 3,
                  onTap: () => _onTap(context, 3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.md,
          vertical: AppSizes.sm,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.gold.withValues(alpha: 0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? AppColors.gold : AppColors.textMuted,
              size: AppSizes.iconSize,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: AppSizes.fontXs,
                color: isSelected ? AppColors.gold : AppColors.textMuted,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
