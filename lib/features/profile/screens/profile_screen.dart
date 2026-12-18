import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../models/user_model.dart';
import '../../auth/providers/user_provider.dart';
import '../../achievements/providers/achievement_provider.dart';
import '../../ads/widgets/ad_banner_widget.dart';
import '../../notifications/providers/notification_provider.dart';
import '../../shop/providers/shop_provider.dart';
import '../../../core/localization/app_localization.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalization.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Consumer<UserProvider>(
        builder: (context, provider, _) {
          final user = provider.user;
          if (user == null) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.gold),
            );
          }
          return CustomScrollView(
            slivers: [
              _buildCoverHeader(context, user),
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    _buildHeroCard(context, user),
                    const SizedBox(height: AppSizes.md),
                    _buildBadgesRow(context, user),
                    const SizedBox(height: AppSizes.md),
                    _buildSectionTitle(loc.translate('statistics')),
                    const SizedBox(height: AppSizes.xs),
                    _buildStatsGrid(context, user),
                    const SizedBox(height: AppSizes.md),
                    _buildSectionTitle(loc.translate('best_category')),
                    const SizedBox(height: AppSizes.md),
                    _buildBestCategory(context, user),
                    const SizedBox(height: AppSizes.xl),
                    _buildLeagueCard(context, user),
                    const SizedBox(height: AppSizes.xl),
                    _buildShopButton(context),
                    const SizedBox(height: AppSizes.xl),
                    _buildSectionTitle(loc.translate('achievements')),
                    const SizedBox(height: AppSizes.md),
                    _buildAchievements(context),
                    const SizedBox(height: AppSizes.xl),
                    _buildEditProfileButton(context),
                    const SizedBox(height: AppSizes.xxl),
                    const AdBannerWidget(),
                    const SizedBox(height: AppSizes.md),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ── Cover Header ──────────────────────────────────────────────────

  Widget _buildCoverHeader(BuildContext context, UserModel user) {
    return SliverToBoxAdapter(
      child: Container(
        height: 170,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              user.league.color.withValues(alpha: 0.55),
              user.league.color.withValues(alpha: 0.18),
              AppColors.background,
            ],
          ),
        ),
        child: Stack(
          children: [
            // Décor : anneaux discrets.
            Positioned(
              top: -46,
              right: -34,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.06),
                    width: 18,
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 10,
              left: -26,
              child: Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.05),
                    width: 12,
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: _buildNotificationBell(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationBell(BuildContext context) {
    return Consumer<NotificationProvider>(
      builder: (context, notif, _) {
        return GestureDetector(
          onTap: () => context.push('/notifications'),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 40,
                height: 40,
                margin: const EdgeInsets.only(right: 12, top: 4),
                decoration: BoxDecoration(
                  color: AppColors.backgroundCard,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.3),
                  ),
                ),
                child: const Icon(
                  Icons.notifications_none_rounded,
                  color: AppColors.gold,
                  size: 22,
                ),
              ),
              if (notif.hasUnread)
                Positioned(
                  top: 2,
                  right: 10,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.background,
                        width: 2,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        notif.unreadCount > 9 ? '9+' : '${notif.unreadCount}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // ── Hero card : avatar + identité (bien rangé) ────────────────────

  Widget _buildHeroCard(BuildContext context, UserModel user) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.md),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          // Carte d'identité.
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 58),
            padding: const EdgeInsets.fromLTRB(20, 66, 20, 20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  user.league.color.withValues(alpha: 0.14),
                  AppColors.backgroundCard,
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: AppColors.gold.withValues(alpha: 0.30),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: 0.10),
                  blurRadius: 30,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              children: [
                _buildName(user),
                const SizedBox(height: AppSizes.xs),
                _buildLeagueBadge(user),
                const SizedBox(height: AppSizes.sm),
                _buildXpText(context, user),
              ],
            ),
          ),
          // Avatar qui chevauche le haut de la carte.
          Positioned(top: 0, child: _buildAvatar(context, user)),
        ],
      ),
    );
  }

  // ── Avatar ────────────────────────────────────────────────────────

  Widget _buildAvatar(BuildContext context, UserModel user) {
    final shop = context.watch<ShopProvider>();
    final equippedAvatar = shop.equippedAvatar;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 116,
          height: 116,
          padding: const EdgeInsets.all(3.5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.gold, AppColors.goldDark],
            ),
            boxShadow: [
              BoxShadow(
                color: user.league.color.withValues(alpha: 0.55),
                blurRadius: 26,
                spreadRadius: 4,
              ),
              BoxShadow(
                color: AppColors.gold.withValues(alpha: 0.30),
                blurRadius: 18,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: user.league.color,
                width: 2.5,
              ),
            ),
            child: ClipOval(
              child: Container(
                width: double.infinity,
                height: double.infinity,
                color: AppColors.backgroundCard,
                child: Center(
                  child: equippedAvatar == null
                      ? Icon(
                          Icons.person,
                          color: user.league.color,
                          size: 56,
                        )
                      : equippedAvatar.imagePath != null
                          ? Image.asset(
                              equippedAvatar.imagePath!,
                              width: double.infinity,
                              height: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  FittedBox(
                                fit: BoxFit.contain,
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Text(
                                    equippedAvatar.emoji,
                                    style: const TextStyle(fontSize: 56),
                                  ),
                                ),
                              ),
                            )
                          : FittedBox(
                              fit: BoxFit.contain,
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Text(
                                  equippedAvatar.emoji,
                                  style: const TextStyle(fontSize: 56),
                                ),
                              ),
                            ),
                ),
              ),
            ),
          ),
        ),
        // Pastille de niveau.
        Positioned(
          bottom: -4,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.gold, AppColors.goldDark],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.background,
                  width: 2,
                ),
              ),
              child: Text(
                'Nv. ${user.level}',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: AppColors.background,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Name & Info ───────────────────────────────────────────────────

  Widget _buildName(UserModel user) {
    return Text(
      user.username,
      style: const TextStyle(
        fontSize: AppSizes.fontXl,
        fontWeight: FontWeight.bold,
        color: AppColors.white,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildLeagueBadge(UserModel user) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.md,
        vertical: AppSizes.xs + 2,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            user.league.color.withValues(alpha: 0.2),
            user.league.color.withValues(alpha: 0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(AppSizes.radiusCircular),
        border: Border.all(
          color: user.league.color.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(user.league.icon, color: user.league.color, size: 16),
          const SizedBox(width: AppSizes.xs),
          Text(
            'Niveau ${user.level} • ${user.league.label}',
            style: TextStyle(
              fontSize: AppSizes.fontSm,
              color: user.league.color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildXpText(BuildContext context, UserModel user) {
    final loc = AppLocalization.of(context);
    return Text(
      '${_formatNumber(user.totalXp)} ${loc.translate('total_xp')}',
      style: const TextStyle(
        fontSize: AppSizes.fontMd,
        color: AppColors.textSecondary,
      ),
    );
  }

  // ── Badges Row ────────────────────────────────────────────────────

  Widget _buildBadgesRow(BuildContext context, UserModel user) {
    final loc = AppLocalization.of(context);
    final badges = [
      _BadgeData(
        label: '${user.gamesPlayed}',
        icon: Icons.local_fire_department_rounded,
        color: AppColors.error,
        sublabel: loc.translate('games_played'),
      ),
      _BadgeData(
        label: '#${_getRank(user)}',
        icon: Icons.emoji_events_rounded,
        color: AppColors.gold,
        sublabel: loc.translate('rank'),
      ),
      _BadgeData(
        label: '${user.averageAccuracy.round()}%',
        icon: Icons.track_changes_rounded,
        color: AppColors.success,
        sublabel: loc.translate('precision'),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.lg),
      child: Row(
        children: badges.map((b) {
          return Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 5),
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    b.color.withValues(alpha: 0.14),
                    b.color.withValues(alpha: 0.03),
                  ],
                ),
                border: Border.all(
                  color: b.color.withValues(alpha: 0.22),
                ),
                boxShadow: [
                  BoxShadow(
                    color: b.color.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: b.color.withValues(alpha: 0.18),
                      border: Border.all(
                        color: b.color.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Icon(b.icon, color: b.color, size: 20),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    b.label,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: b.color,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    b.sublabel,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.4),
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  String _getRank(UserModel user) {
    return '${(100 - (user.totalXp / 250).clamp(1, 99)).round()}';
  }

  // ── Section Title ─────────────────────────────────────────────────

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.md),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.gold, AppColors.accentBlue],
              ),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: AppSizes.sm),
          Text(
            title,
            style: const TextStyle(
              fontSize: AppSizes.fontLg,
              fontWeight: FontWeight.bold,
              color: AppColors.white,
            ),
          ),
        ],
      ),
    );
  }

  // ── Stats Grid ────────────────────────────────────────────────────

  Widget _buildStatsGrid(BuildContext context, UserModel user) {
    final loc = AppLocalization.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.md),
      child: GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        mainAxisSpacing: AppSizes.sm,
        crossAxisSpacing: AppSizes.sm,
        childAspectRatio: 2.1,
        children: [
          _buildStatCard(
            loc.translate('games_played_stat'),
            '${user.gamesPlayed}',
            Icons.quiz_rounded,
            [AppColors.accentBlue, AppColors.accentBlue.withValues(alpha: 0.5)],
          ),
          _buildStatCard(
            loc.translate('games_won_stat'),
            '${user.gamesWon}',
            Icons.emoji_events_rounded,
            [AppColors.success, AppColors.success.withValues(alpha: 0.5)],
          ),
          _buildStatCard(
            loc.translate('best_score_stat'),
            _formatNumber(user.bestScore),
            Icons.star_rounded,
            [AppColors.gold, AppColors.goldDark],
          ),
          _buildStatCard(
            loc.translate('precision'),
            '${user.averageAccuracy.round()}%',
            Icons.check_circle_rounded,
            [
              user.averageAccuracy >= 70 ? AppColors.success : AppColors.warning,
              (user.averageAccuracy >= 70 ? AppColors.success : AppColors.warning)
                  .withValues(alpha: 0.5),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    IconData icon,
    List<Color> gradientColors,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            gradientColors[0].withValues(alpha: 0.16),
            gradientColors[0].withValues(alpha: 0.04),
          ],
        ),
        border: Border.all(
          color: gradientColors[0].withValues(alpha: 0.22),
        ),
        boxShadow: [
          BoxShadow(
            color: gradientColors[0].withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: gradientColors[0].withValues(alpha: 0.18),
              border: Border.all(
                color: gradientColors[0].withValues(alpha: 0.3),
              ),
            ),
            child: Icon(icon, color: gradientColors[0], size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: gradientColors[0],
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.45),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Best Category ─────────────────────────────────────────────────

  Widget _buildBestCategory(BuildContext context, UserModel user) {
    final loc = AppLocalization.of(context);
    final accuracy = user.averageAccuracy;
    final label = accuracy >= 80
        ? loc.translate('science')
        : accuracy >= 60
            ? loc.translate('history')
            : accuracy >= 40
                ? loc.translate('geography')
                : loc.translate('culture_g');
    final color = accuracy >= 80
        ? AppColors.success
        : accuracy >= 60
            ? AppColors.accentBlue
            : accuracy >= 40
                ? AppColors.gold
                : AppColors.warning;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.md),
      child: Container(
        padding: const EdgeInsets.all(AppSizes.md),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              color.withValues(alpha: 0.1),
              AppColors.backgroundCard,
            ],
          ),
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          border: Border.all(
            color: color.withValues(alpha: 0.2),
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        color.withValues(alpha: 0.25),
                        color.withValues(alpha: 0.08),
                      ],
                    ),
                  ),
                  child: Icon(Icons.emoji_events, color: color, size: 24),
                ),
                const SizedBox(width: AppSizes.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        loc.translate('best_category'),
                        style: TextStyle(
                          fontSize: AppSizes.fontSm,
                          color: AppColors.textMuted,
                        ),
                      ),
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: AppSizes.fontLg,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${accuracy.round()}%',
                  style: TextStyle(
                    fontSize: AppSizes.fontXl,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSizes.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSizes.radiusSm),
              child: LinearProgressIndicator(
                value: accuracy / 100,
                backgroundColor: AppColors.background,
                valueColor: AlwaysStoppedAnimation<Color>(color),
                minHeight: 8,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── League Card ───────────────────────────────────────────────────

  Widget _buildLeagueCard(BuildContext context, UserModel user) {
    final loc = AppLocalization.of(context);
    final league = user.league;
    final progress = league == League.legend
        ? 1.0
        : (user.totalXp - league.minXp) / (league.nextXp - league.minXp);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.md),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSizes.lg),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              league.color.withValues(alpha: 0.15),
              AppColors.backgroundCard,
            ],
          ),
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          border: Border.all(
            color: league.color.withValues(alpha: 0.3),
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [league.color, league.color.withValues(alpha: 0.6)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: league.color.withValues(alpha: 0.4),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  child: Icon(
                    league.icon,
                    color: AppColors.background,
                    size: 28,
                  ),
                ),
                const SizedBox(width: AppSizes.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ligue ${league.label}',
                        style: TextStyle(
                          fontSize: AppSizes.fontLg,
                          fontWeight: FontWeight.bold,
                          color: league.color,
                        ),
                      ),
                      if (league != League.legend)
                        Text(
                          '${_formatNumber(league.nextXp - user.totalXp)} ${loc.translate('xp_for_next_league')}',
                          style: const TextStyle(
                            fontSize: AppSizes.fontSm,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (league != League.legend) ...[
              const SizedBox(height: AppSizes.md),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                child: LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  backgroundColor: AppColors.background,
                  valueColor: AlwaysStoppedAnimation<Color>(league.color),
                  minHeight: 8,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Achievements ──────────────────────────────────────────────────

  Widget _buildAchievements(BuildContext context) {
    final loc = AppLocalization.of(context);
    return Consumer<AchievementProvider>(
      builder: (context, provider, _) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.md),
          child: SizedBox(
            height: 100,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _buildAchievementBadge(
                  loc.translate('achievement_first_quiz'),
                  Icons.star,
                  AppColors.gold,
                  provider.achievements.any((a) => a.id == 'games_10' && a.unlocked),
                ),
                _buildAchievementBadge(
                  loc.translate('achievement_streak_5'),
                  Icons.local_fire_department,
                  AppColors.error,
                  provider.achievements.any((a) => a.id == 'correct_50' && a.unlocked),
                ),
                _buildAchievementBadge(
                  loc.translate('achievement_expert'),
                  Icons.school,
                  AppColors.accentBlue,
                  provider.achievements.any((a) => a.id == 'level_25' && a.unlocked),
                ),
                _buildAchievementBadge(
                  loc.translate('achievement_fast'),
                  Icons.speed,
                  AppColors.success,
                  provider.achievements.any((a) => a.id == 'games_100' && a.unlocked),
                ),
                _buildAchievementBadge(
                  loc.translate('achievement_collector'),
                  Icons.collections_bookmark,
                  AppColors.warning,
                  false,
                ),
                _buildAchievementBadge(
                  loc.translate('achievement_icon'),
                  Icons.workspace_premium,
                  AppColors.gold,
                  false,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAchievementBadge(String label, IconData icon, Color color, bool unlocked) {
    return Container(
      width: 80,
      margin: const EdgeInsets.only(right: AppSizes.sm),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: unlocked
                    ? [color, color.withValues(alpha: 0.5)]
                    : [AppColors.textMuted, AppColors.textMuted.withValues(alpha: 0.3)],
              ),
              boxShadow: unlocked
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : [],
            ),
            child: Container(
              margin: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: unlocked ? AppColors.background.withValues(alpha: 0.3) : Colors.transparent,
              ),
              child: Icon(
                icon,
                color: unlocked ? Colors.white : Colors.white.withValues(alpha: 0.4),
                size: 26,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: AppSizes.fontXs,
              color: unlocked ? AppColors.textSecondary : AppColors.textMuted,
              fontWeight: unlocked ? FontWeight.w600 : FontWeight.normal,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // ── Edit Profile Button ───────────────────────────────────────────

  Widget _buildShopButton(BuildContext context) {
    final loc = AppLocalization.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.xl),
      child: GestureDetector(
        onTap: () => context.push('/my-assets'),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF2E7D32), Color(0xFF1B5E20)],
            ),
            borderRadius: BorderRadius.circular(AppSizes.radiusLg),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2E7D32).withValues(alpha: 0.3),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.shopping_bag_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Text(
                  loc.translate('my_assets'),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEditProfileButton(BuildContext context) {
    final loc = AppLocalization.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.xl),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.gold.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          border: Border.all(
            color: AppColors.gold.withValues(alpha: 0.55),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.gold.withValues(alpha: 0.15),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppSizes.radiusLg),
            onTap: () => _showEditProfileDialog(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSizes.md),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.gold.withValues(alpha: 0.65),
                      ),
                    ),
                    child: const Icon(
                      Icons.edit_rounded,
                      color: AppColors.gold,
                      size: 15,
                    ),
                  ),
                  const SizedBox(width: AppSizes.sm),
                  Text(
                    loc.translate('edit_profile'),
                    style: const TextStyle(
                      fontSize: AppSizes.fontMd,
                      fontWeight: FontWeight.w800,
                      color: AppColors.gold,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showEditProfileDialog(BuildContext context) {
    final loc = AppLocalization.of(context);
    final userProvider = context.read<UserProvider>();
    final currentUsername = userProvider.user?.username ?? '';
    final controller = TextEditingController(text: currentUsername);

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1E2340), Color(0xFF0B0E1A)],
            ),
            border: Border.all(
              color: AppColors.gold.withValues(alpha: 0.2),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.gold.withValues(alpha: 0.1),
                blurRadius: 50,
                spreadRadius: 2,
              ),
              const BoxShadow(
                color: Color(0x99000000),
                blurRadius: 40,
                offset: Offset(0, 16),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Icône ──
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.gold.withValues(alpha: 0.25),
                      AppColors.gold.withValues(alpha: 0.06),
                      Colors.transparent,
                    ],
                  ),
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                ),
                child: const Icon(
                  Icons.edit_rounded,
                  color: AppColors.gold,
                  size: 28,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                loc.translate('edit_profile'),
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                loc.translate('new_username'),
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.45),
                ),
              ),
              const SizedBox(height: 22),

              // ── Champ pseudo ──
              TextField(
                controller: controller,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  hintText: loc.translate('enter_name'),
                  hintStyle: TextStyle(
                    color: Colors.white.withValues(alpha: 0.25),
                    fontWeight: FontWeight.w400,
                  ),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.05),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: AppColors.gold,
                      width: 1.5,
                    ),
                  ),
                ),
                maxLength: 20,
              ),
              const SizedBox(height: 20),

              // ── Boutons ──
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: Material(
                        color: Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => Navigator.pop(ctx),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.08),
                              ),
                            ),
                            child: Center(
                              child: Text(
                                loc.translate('cancel'),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white.withValues(alpha: 0.5),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 46,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.gold, AppColors.goldDark],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.gold.withValues(alpha: 0.3),
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () async {
                              final newUsername = controller.text.trim();
                              if (newUsername.isNotEmpty &&
                                  newUsername != currentUsername) {
                                await userProvider.updateUsername(newUsername);
                                if (ctx.mounted) Navigator.pop(ctx);
                              } else {
                                if (ctx.mounted) Navigator.pop(ctx);
                              }
                            },
                            child: Center(
                              child: Text(
                                loc.translate('save'),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF0A0E21),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────

  String _formatNumber(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
  }
}

class _BadgeData {
  final String label;
  final IconData icon;
  final Color color;
  final String sublabel;

  const _BadgeData({
    required this.label,
    required this.icon,
    required this.color,
    required this.sublabel,
  });
}
