import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../models/achievement_model.dart';
import '../providers/achievement_provider.dart';
import '../../ads/widgets/ad_banner_widget.dart';
import '../../../core/localization/app_localization.dart';

class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen>
    with TickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnim;
  late AnimationController _glowController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _scaleAnim = CurvedAnimation(parent: _animController, curve: Curves.elasticOut);
    _animController.forward();

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          loc.translate('achievements'),
          style: const TextStyle(
            color: AppColors.white,
            fontWeight: FontWeight.bold,
            fontSize: AppSizes.fontLg,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Consumer<AchievementProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.gold),
            );
          }
          return Stack(
            children: [
              Column(
                children: [
                  _buildHeader(provider),
                  _buildCategoryFilter(provider),
                  Expanded(
                    child: Column(
                      children: [
                        Expanded(child: _buildAchievementList(provider)),
                        const AdBannerWidget(),
                      ],
                    ),
                  ),
                ],
              ),
              if (provider.showPopup && provider.newlyUnlocked != null)
                _buildPopup(provider),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(AchievementProvider provider) {
    final progress = provider.completionProgress;
    final unlocked = provider.unlockedCount;
    final total = provider.totalCount;

    return AnimatedBuilder(
      animation: _glowController,
      builder: (context, _) {
        final loc = AppLocalization.of(context);
        final glowOpacity = 0.1 + (_glowController.value * 0.15);
        return Container(
          margin: const EdgeInsets.all(AppSizes.md),
          padding: const EdgeInsets.all(AppSizes.lg),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.gold.withValues(alpha: 0.12 + glowOpacity),
                AppColors.gold.withValues(alpha: 0.04),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(AppSizes.radiusLg),
            border: Border.all(
              color: AppColors.gold.withValues(alpha: 0.25 + glowOpacity),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.gold.withValues(alpha: glowOpacity * 0.5),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [AppColors.gold, AppColors.goldDark],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.gold.withValues(alpha: 0.4),
                          blurRadius: 12,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: Icon(Icons.emoji_events, size: 26, color: AppColors.gold),
                  ),
                  const SizedBox(width: AppSizes.md),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$unlocked / $total',
                        style: const TextStyle(
                          fontSize: AppSizes.fontXl,
                          fontWeight: FontWeight.bold,
                          color: AppColors.gold,
                        ),
                      ),
                      Text(
                        loc.translate('unlocked_count'),
                        style: TextStyle(
                          fontSize: AppSizes.fontSm,
                          color: AppColors.textSecondary.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.md),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppSizes.radiusCircular),
                child: Stack(
                  children: [
                    Container(
                      height: 10,
                      color: AppColors.backgroundCard,
                    ),
                    FractionallySizedBox(
                      widthFactor: progress,
                      child: Container(
                        height: 10,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.goldLight, AppColors.gold, AppColors.goldDark],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.gold.withValues(alpha: 0.5),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSizes.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${(progress * 100).round()}% ${loc.translate('completed_percent')}',
                    style: const TextStyle(
                      fontSize: AppSizes.fontSm,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '${total - unlocked} ${total - unlocked > 1 ? loc.translate('remaining_plural') : loc.translate('remaining_singular')}',
                    style: const TextStyle(
                      fontSize: AppSizes.fontSm,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCategoryFilter(AchievementProvider provider) {
    final loc = AppLocalization.of(context);
    final categories = [
      (loc.translate('filter_all'), AchievementCategory.all, Icons.grid_view_rounded),
      (loc.translate('filter_progression'), AchievementCategory.progression, Icons.trending_up),
      (loc.translate('filter_quiz'), AchievementCategory.quiz, Icons.quiz),
      (loc.translate('filter_answers'), AchievementCategory.responses, Icons.check_circle_outline),
      (loc.translate('filter_millionaire'), AchievementCategory.millionnaire, 'coin'),
      (loc.translate('filter_leagues'), AchievementCategory.leagues, Icons.military_tech),
      (loc.translate('filter_coins'), AchievementCategory.coins, Icons.savings),
    ];

    return SizedBox(
      height: 44,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.md),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final (label, category, icon) = categories[index];
          final isSelected = provider.selectedCategory == category;
          return GestureDetector(
            onTap: () => provider.setCategory(category),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: AppSizes.sm),
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.md),
              decoration: BoxDecoration(
                gradient: isSelected
                    ? LinearGradient(
                        colors: [
                          AppColors.gold.withValues(alpha: 0.2),
                          AppColors.gold.withValues(alpha: 0.1),
                        ],
                      )
                    : null,
                color: isSelected ? null : AppColors.backgroundCard,
                borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                border: Border.all(
                  color: isSelected
                      ? AppColors.gold.withValues(alpha: 0.5)
                      : AppColors.textMuted.withValues(alpha: 0.15),
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppColors.gold.withValues(alpha: 0.2),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildCategoryIcon(icon),
                    const SizedBox(width: 4),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: AppSizes.fontSm,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected ? AppColors.gold : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAchievementList(AchievementProvider provider) {
    final loc = AppLocalization.of(context);
    final achievements = provider.filteredAchievements;
    if (achievements.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.emoji_events_outlined,
              size: 64,
              color: AppColors.textMuted.withValues(alpha: 0.3),
            ),
            const SizedBox(height: AppSizes.md),
            Text(
              loc.translate('no_achievements_cat'),
              style: TextStyle(color: AppColors.textSecondary, fontSize: AppSizes.fontMd),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppSizes.md),
      itemCount: achievements.length,
      itemBuilder: (context, index) {
        return _buildAchievementCard(achievements[index], index);
      },
    );
  }

  Widget _buildAchievementCard(AchievementModel achievement, int index) {
    final isUnlocked = achievement.unlocked;
    final loc = AppLocalization.of(context);

    return AnimatedBuilder(
      animation: _glowController,
      builder: (context, _) {
        final glowStrength = isUnlocked ? _glowController.value * 0.3 : 0.0;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.only(bottom: AppSizes.sm),
          padding: const EdgeInsets.all(AppSizes.md),
          decoration: BoxDecoration(
            gradient: isUnlocked
                ? LinearGradient(
                    colors: [
                      AppColors.gold.withValues(alpha: 0.1 + glowStrength * 0.1),
                      AppColors.gold.withValues(alpha: 0.03),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : LinearGradient(
                    colors: [
                      AppColors.backgroundCard,
                      AppColors.backgroundCard,
                    ],
                  ),
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            border: Border.all(
              color: isUnlocked
                  ? AppColors.gold.withValues(alpha: 0.3 + glowStrength)
                  : AppColors.textMuted.withValues(alpha: 0.1),
            ),
            boxShadow: isUnlocked
                ? [
                    BoxShadow(
                      color: AppColors.gold.withValues(alpha: glowStrength * 0.5),
                      blurRadius: 12 + glowStrength * 8,
                      spreadRadius: glowStrength * 2,
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: isUnlocked
                      ? const LinearGradient(
                          colors: [AppColors.gold, AppColors.goldDark],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : null,
                  color: isUnlocked ? null : AppColors.textMuted.withValues(alpha: 0.08),
                  boxShadow: isUnlocked
                      ? [
                          BoxShadow(
                            color: AppColors.gold.withValues(alpha: 0.4),
                            blurRadius: 10,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),
                child: isUnlocked
                    ? Icon(_getIcon(achievement.icon), size: 26, color: AppColors.gold)
                    : Icon(
                        Icons.lock_outline,
                        color: AppColors.textMuted.withValues(alpha: 0.4),
                        size: 22,
                      ),
              ),
              const SizedBox(width: AppSizes.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      achievement.title,
                      style: TextStyle(
                        fontSize: AppSizes.fontMd,
                        fontWeight: FontWeight.bold,
                        color: isUnlocked ? AppColors.white : AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      achievement.description,
                      style: TextStyle(
                        fontSize: AppSizes.fontSm,
                        color: isUnlocked ? AppColors.textSecondary : AppColors.textMuted,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSizes.xs),
                    if (!isUnlocked) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: Stack(
                          children: [
                            Container(
                              height: 6,
                              color: AppColors.textMuted.withValues(alpha: 0.12),
                            ),
                            FractionallySizedBox(
                              widthFactor: achievement.progress.clamp(0.0, 1.0),
                              child: Container(
                                height: 6,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      AppColors.accentBlue.withValues(alpha: 0.8),
                                      AppColors.accentBlue,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${achievement.current} / ${achievement.target}',
                            style: const TextStyle(
                              fontSize: AppSizes.fontXs,
                              color: AppColors.textMuted,
                            ),
                          ),
                          Text(
                            '${(achievement.progress * 100).round()}%',
                            style: const TextStyle(
                              fontSize: AppSizes.fontXs,
                              color: AppColors.accentBlue,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (isUnlocked && achievement.unlockedAt != null)
                      Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            color: AppColors.gold.withValues(alpha: 0.8),
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${loc.translate('unlocked_date')} ${_formatDate(achievement.unlockedAt!)}',
                            style: TextStyle(
                              fontSize: AppSizes.fontXs,
                              color: AppColors.gold.withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  IconData _getIcon(String iconName) {
    switch (iconName) {
      case 'star':
        return Icons.star;
      case 'quiz':
        return Icons.quiz;
      case 'check':
        return Icons.check_circle;
      case 'shield':
        return Icons.shield;
      case 'trending_up':
        return Icons.trending_up;
      case 'emoji_events':
        return Icons.emoji_events;
      case 'diamond':
        return Icons.diamond;
      case 'military_tech':
        return Icons.military_tech;
      case 'attach_money':
        return Icons.attach_money;
      default:
        return Icons.emoji_events;
    }
  }

  Widget _buildCategoryIcon(dynamic icon) {
    if (icon is String && icon == 'coin') {
      return Image.asset(
        'assets/images/coins/dollar.png',
        width: 16,
        height: 16,
        fit: BoxFit.contain,
      );
    }
    return Icon(icon as IconData);
  }

  Widget _buildPopup(AchievementProvider provider) {
    final loc = AppLocalization.of(context);
    final achievement = provider.newlyUnlocked!;
    return AnimatedBuilder(
      animation: _scaleAnim,
      builder: (context, child) {
        return Container(
          color: Colors.black.withValues(alpha: 0.7 * _scaleAnim.value),
          child: Center(
            child: ScaleTransition(
              scale: _scaleAnim,
              child: Container(
                margin: const EdgeInsets.all(AppSizes.xl),
                padding: const EdgeInsets.all(AppSizes.xl),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1A237E), Color(0xFF0D47A1)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(AppSizes.radiusXl),
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.6),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.gold.withValues(alpha: 0.4),
                      blurRadius: 40,
                      spreadRadius: 8,
                    ),
                    BoxShadow(
                      color: AppColors.accentBlue.withValues(alpha: 0.3),
                      blurRadius: 60,
                      spreadRadius: 12,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: [AppColors.goldLight, AppColors.gold, AppColors.goldDark],
                      ).createShader(bounds),
                      child: Text(
                        loc.translate('achievement_unlocked_title'),
                        style: const TextStyle(
                          fontSize: AppSizes.fontMd,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 3,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSizes.lg),
                    Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [AppColors.goldLight, AppColors.gold, AppColors.goldDark],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.gold.withValues(alpha: 0.6),
                            blurRadius: 24,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: Icon(_getIcon(achievement.icon), size: 44, color: AppColors.gold),
                    ),
                    const SizedBox(height: AppSizes.lg),
                    Text(
                      achievement.title,
                      style: const TextStyle(
                        fontSize: AppSizes.fontXl,
                        fontWeight: FontWeight.bold,
                        color: AppColors.white,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSizes.sm),
                    Text(
                      achievement.description,
                      style: const TextStyle(
                        fontSize: AppSizes.fontMd,
                        color: AppColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSizes.xl),
                    GestureDetector(
                      onTap: () => provider.dismissPopup(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSizes.xl,
                          vertical: AppSizes.md,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.goldLight, AppColors.gold],
                          ),
                          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.gold.withValues(alpha: 0.4),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Text(
                          loc.translate('great'),
                          style: const TextStyle(
                            fontSize: AppSizes.fontMd,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1A1E31),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
