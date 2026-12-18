import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../repositories/firebase/leaderboard_repository.dart';
import '../../../models/user_model.dart';
import '../../auth/providers/firebase_auth_provider.dart';
import '../providers/leaderboard_provider.dart';
import '../../ads/widgets/ad_banner_widget.dart';
import '../../../core/localization/app_localization.dart';

/// Classement premium : fond lumineux, onglets à curseur animé,
/// podium avec faisceau et couronne, lignes avec micro-barre de
/// progression, position utilisateur en verre dépoli.
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen>
    with TickerProviderStateMixin {
  /// Halo ambiant pulsant (podium / ligne « moi »).
  late AnimationController _glowController;

  /// Entrée en scène séquencée (header, onglets, podium).
  late AnimationController _introController;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadLeaderboard();
    });
  }

  @override
  void dispose() {
    _glowController.dispose();
    _introController.dispose();
    super.dispose();
  }

  void _loadLeaderboard() {
    final authProvider = context.read<FirebaseAuthProvider>();
    final leaderboardProvider = context.read<LeaderboardProvider>();
    leaderboardProvider.loadLeaderboard(
      leaderboardProvider.selectedTab,
      currentUserId: authProvider.firebaseUser?.uid,
    );
  }

  /// Entrée en scène décalée [start]→[end] (0→1 de _introController).
  Widget _stagger(Interval interval, Widget child) {
    return FadeTransition(
      opacity: CurvedAnimation(parent: _introController, curve: interval),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: _introController, curve: interval)),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalization.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // ── Fond lumineux ambiant ──
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.9),
                  radius: 1.5,
                  colors: [
                    AppColors.gold.withValues(alpha: 0.12),
                    AppColors.accentBlue.withValues(alpha: 0.07),
                    AppColors.background,
                  ],
                  stops: const [0.0, 0.35, 0.75],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _stagger(
                  const Interval(0.0, 0.35, curve: Curves.easeOutCubic),
                  _buildHeader(loc),
                ),
                _stagger(
                  const Interval(0.10, 0.5, curve: Curves.easeOutCubic),
                  _buildTabs(),
                ),
                _stagger(
                  const Interval(0.20, 0.65, curve: Curves.easeOutCubic),
                  _buildPodium(),
                ),
                Expanded(child: _buildLeaderboardList()),
                _buildUserPosition(),
                const AdBannerWidget(),
                const SizedBox(height: AppSizes.md),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── En-tête ────────────────────────────────────────────────────────

  Widget _buildHeader(AppLocalization loc) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSizes.lg, AppSizes.md, AppSizes.lg, AppSizes.xs),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.gold, AppColors.goldDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: 0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: const Icon(Icons.emoji_events_rounded, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  loc.translate('leaderboard'),
                  style: const TextStyle(
                    color: AppColors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: AppSizes.fontXl,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  loc.translate('leaderboard_subtitle'),
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: AppSizes.fontXs + 1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Onglets à curseur animé ────────────────────────────────────────

  Widget _buildTabs() {
    return Consumer<LeaderboardProvider>(
      builder: (context, provider, _) {
        final loc = AppLocalization.of(context);
        final tabs = LeaderboardTab.values;
        final labels = [
          'XP',
          loc.translate('levels'),
          'Coins',
          loc.translate('score'),
        ];
        final selectedIndex = tabs.indexOf(provider.selectedTab);

        return Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.md,
            vertical: AppSizes.sm,
          ),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.backgroundCard.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final tabWidth = constraints.maxWidth / tabs.length;
                return Stack(
                  children: [
                    // Curseur glissant
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      left: selectedIndex * tabWidth + 2,
                      top: 2,
                      bottom: 2,
                      width: tabWidth - 4,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.gold, Color(0xFFF0C000)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.gold.withValues(alpha: 0.35),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Libellés
                    Row(
                      children: tabs.asMap().entries.map((entry) {
                        final isSelected = entry.key == selectedIndex;
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            final authProvider = context.read<FirebaseAuthProvider>();
                            provider.setTab(
                              entry.value,
                              currentUserId: authProvider.firebaseUser?.uid,
                            );
                          },
                          child: SizedBox(
                            width: tabWidth,
                            child: Center(
                              child: AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 200),
                                style: TextStyle(
                                  fontSize: AppSizes.fontSm,
                                  fontWeight:
                                      isSelected ? FontWeight.w800 : FontWeight.w600,
                                  color: isSelected
                                      ? const Color(0xFF141000)
                                      : AppColors.textSecondary,
                                ),
                                child: Text(labels[entry.key]),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  // ── Podium ─────────────────────────────────────────────────────────

  Widget _buildPodium() {
    return Consumer<LeaderboardProvider>(
      builder: (context, provider, _) {
        if (provider.entries.length < 3) return const SizedBox.shrink();

        final first = provider.entries[0];
        final second = provider.entries[1];
        final third = provider.entries[2];

        return AnimatedBuilder(
          animation: _glowController,
          builder: (context, _) {
            final glow = 0.3 + (_glowController.value * 0.25);
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: AppSizes.md),
              padding: const EdgeInsets.fromLTRB(
                AppSizes.md,
                AppSizes.lg,
                AppSizes.md,
                AppSizes.xl,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.gold.withValues(alpha: 0.08),
                    AppColors.accentBlue.withValues(alpha: 0.04),
                    Colors.transparent,
                  ],
                ),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
                border: Border(
                  bottom: BorderSide(
                    color: AppColors.gold.withValues(alpha: 0.18),
                  ),
                ),
              ),
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  // Faisceau lumineux derrière le 1er
                  Positioned(
                    bottom: 0,
                    child: Container(
                      width: 130,
                      height: 230,
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(20),
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppColors.gold.withValues(alpha: glow * 0.35),
                            AppColors.gold.withValues(alpha: 0.02),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _buildTopPlayer(
                        entry: second,
                        rank: 2,
                        color: const Color(0xFFC0C0C0),
                        height: 100,
                        provider: provider,
                        glowOpacity: glow * 0.5,
                      ),
                      _buildTopPlayer(
                        entry: first,
                        rank: 1,
                        color: AppColors.gold,
                        height: 146,
                        provider: provider,
                        glowOpacity: glow,
                      ),
                      _buildTopPlayer(
                        entry: third,
                        rank: 3,
                        color: const Color(0xFFCD7F32),
                        height: 82,
                        provider: provider,
                        glowOpacity: glow * 0.3,
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTopPlayer({
    required LeaderboardEntry entry,
    required int rank,
    required Color color,
    required double height,
    required LeaderboardProvider provider,
    required double glowOpacity,
  }) {
    final isFirst = rank == 1;
    final avatarSize = isFirst ? 76.0 : 62.0;
    final value = provider.formatValue(
      entry.getValueForTab(provider.selectedTab),
      provider.selectedTab,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.topCenter,
          children: [
            // Couronne animée du 1er
            if (isFirst)
              Positioned(
                top: -6,
                child: Transform.translate(
                  offset: Offset(0, -2 - 2 * glowOpacity),
                  child: const Text('👑', style: TextStyle(fontSize: 24)),
                ),
              ),
            Container(
              margin: EdgeInsets.only(top: isFirst ? 26 : 20),
              width: avatarSize,
              height: avatarSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [color, color.withValues(alpha: 0.65)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: isFirst
                    ? Border.all(
                        color: AppColors.white.withValues(alpha: 0.85),
                        width: 3,
                      )
                    : Border.all(
                        color: color.withValues(alpha: 0.5),
                        width: 2,
                      ),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.30 + glowOpacity * 0.5),
                    blurRadius: 18 + glowOpacity * 12,
                    offset: const Offset(0, 6),
                    spreadRadius: glowOpacity * 2,
                  ),
                ],
              ),
              child: Icon(
                Icons.person,
                color: AppColors.background.withValues(alpha: 0.85),
                size: isFirst ? 34 : 28,
              ),
            ),
            // Médaille
            Positioned(
              top: 0,
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color, color.withValues(alpha: 0.75)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.55),
                      blurRadius: 10,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Text(
                  rank == 1 ? '🥇' : rank == 2 ? '🥈' : '🥉',
                  style: TextStyle(fontSize: isFirst ? 18 : 15),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSizes.sm),
        SizedBox(
          width: 84,
          child: Text(
            entry.username,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: AppSizes.fontMd,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: AppSizes.fontSm,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary.withValues(alpha: 0.95),
          ),
        ),
        const SizedBox(height: AppSizes.sm),
        // Barre de podium
        Container(
          width: 60,
          height: height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                color.withValues(alpha: 0.32),
                color.withValues(alpha: 0.10),
              ],
            ),
            borderRadius: BorderRadius.vertical(
              top: const Radius.circular(12),
              bottom: Radius.circular(isFirst ? 12 : 6),
            ),
            border: Border.all(color: color.withValues(alpha: 0.40)),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.15 + glowOpacity * 0.2),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Liseré lumineux en haut
              Container(
                width: 34,
                height: 3,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(2),
                  boxShadow: [
                    BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: 6),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '#$rank',
                style: TextStyle(
                  fontSize: isFirst ? AppSizes.fontXl + 2 : AppSizes.fontLg,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Liste ──────────────────────────────────────────────────────────

  Widget _buildLeaderboardList() {
    return Consumer<LeaderboardProvider>(
      builder: (context, provider, _) {
        final loc = AppLocalization.of(context);
        if (provider.state == LeaderboardState.loading) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.gold),
          );
        }

        if (provider.state == LeaderboardState.error) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.error.withValues(alpha: 0.1),
                  ),
                  child: const Icon(
                    Icons.error_outline,
                    color: AppColors.error,
                    size: 48,
                  ),
                ),
                const SizedBox(height: AppSizes.md),
                Text(
                  provider.error ?? loc.translate('error_loading'),
                  style: const TextStyle(color: AppColors.textSecondary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSizes.lg),
                GestureDetector(
                  onTap: () => _loadLeaderboard(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.lg,
                      vertical: AppSizes.sm,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.gold.withValues(alpha: 0.2),
                          AppColors.gold.withValues(alpha: 0.1),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                      border: Border.all(
                        color: AppColors.gold.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      loc.translate('retry'),
                      style: const TextStyle(
                        color: AppColors.gold,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        if (provider.state == LeaderboardState.empty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.gold.withValues(alpha: 0.08),
                    border: Border.all(
                      color: AppColors.gold.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Icon(
                    Icons.leaderboard_outlined,
                    color: AppColors.gold.withValues(alpha: 0.5),
                    size: 52,
                  ),
                ),
                const SizedBox(height: AppSizes.md),
                Text(
                  loc.translate('no_players_leaderboard'),
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: AppSizes.fontMd,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSizes.sm),
                Text(
                  loc.translate('be_first'),
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: AppSizes.fontSm,
                  ),
                ),
              ],
            ),
          );
        }

        final displayEntries = provider.entries.length > 3
            ? provider.entries.sublist(3)
            : [];
        final maxValue = provider.entries
            .map((e) => e.getValueForTab(provider.selectedTab))
            .fold<int>(0, (a, b) => b > a ? b : a);

        return RefreshIndicator(
          onRefresh: () async {
            final authProvider = context.read<FirebaseAuthProvider>();
            await provider.refresh(
              currentUserId: authProvider.firebaseUser?.uid,
            );
          },
          color: AppColors.gold,
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.md,
              AppSizes.xs,
              AppSizes.md,
              AppSizes.sm,
            ),
            itemCount: displayEntries.length,
            itemBuilder: (context, index) {
              final entry = displayEntries[index];
              final rank = index + 4;
              final authProvider = context.read<FirebaseAuthProvider>();
              final isCurrentUser =
                  authProvider.firebaseUser?.uid == entry.uid;

              return _buildLeaderboardItem(
                entry,
                rank,
                provider,
                isCurrentUser,
                maxValue,
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildLeaderboardItem(
    LeaderboardEntry entry,
    int rank,
    LeaderboardProvider provider,
    bool isCurrentUser,
    int maxValue,
  ) {
    final loc = AppLocalization.of(context);
    final leagueColor = _getLeagueColor(entry.league);
    final value = entry.getValueForTab(provider.selectedTab);
    final ratio = maxValue > 0
        ? (value / maxValue).clamp(0.02, 1.0)
        : 0.0;

    return AnimatedBuilder(
      animation: _glowController,
      builder: (context, _) {
        final glowStrength =
            isCurrentUser ? _glowController.value * 0.15 : 0.0;
        return Container(
          margin: const EdgeInsets.only(bottom: AppSizes.sm),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.md,
            vertical: AppSizes.sm + 2,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isCurrentUser
                  ? [
                      AppColors.gold.withValues(alpha: 0.14 + glowStrength),
                      AppColors.gold.withValues(alpha: 0.05),
                    ]
                  : [
                      AppColors.backgroundCard,
                      AppColors.backgroundCard.withValues(alpha: 0.7),
                    ],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            border: isCurrentUser
                ? Border.all(
                    color: AppColors.gold.withValues(alpha: 0.35 + glowStrength),
                  )
                : Border.all(color: Colors.white.withValues(alpha: 0.05)),
            boxShadow: isCurrentUser
                ? [
                    BoxShadow(
                      color: AppColors.gold.withValues(alpha: glowStrength),
                      blurRadius: 12,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              // Rang
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: isCurrentUser
                      ? const LinearGradient(
                          colors: [AppColors.gold, AppColors.goldDark],
                        )
                      : const LinearGradient(
                          colors: [
                            AppColors.backgroundLight,
                            AppColors.backgroundCard,
                          ],
                        ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isCurrentUser
                        ? AppColors.gold.withValues(alpha: 0.6)
                        : Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                child: Text(
                  '$rank',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: AppSizes.fontSm,
                    color: isCurrentUser ? Colors.white : AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: AppSizes.sm + 2),
              // Avatar ligue
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      leagueColor.withValues(alpha: 0.55),
                      leagueColor.withValues(alpha: 0.25),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(
                    color: leagueColor.withValues(alpha: 0.55),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: leagueColor.withValues(alpha: 0.18),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: const Icon(Icons.person, color: Colors.white, size: 19),
              ),
              const SizedBox(width: AppSizes.sm + 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.username,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: AppSizes.fontMd,
                        fontWeight: FontWeight.w700,
                        color: isCurrentUser ? AppColors.gold : AppColors.white,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${loc.translate('levels')} ${entry.level}'
                      ' • ${_getLeagueLabel(entry.league, context)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: AppSizes.fontXs,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 5),
                    // Micro-barre vs 1er
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: SizedBox(
                        height: 3,
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: ratio,
                  child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: isCurrentUser
                                    ? const [
                                        AppColors.gold,
                                        AppColors.goldLight,
                                      ]
                                    : [
                                        leagueColor.withValues(alpha: 0.9),
                                        leagueColor.withValues(alpha: 0.5),
                                      ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSizes.sm),
              // Valeur
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.sm + 2,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: (isCurrentUser
                          ? AppColors.gold
                          : AppColors.accentBlue)
                      .withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                    color: (isCurrentUser
                            ? AppColors.gold
                            : AppColors.accentBlue)
                        .withValues(alpha: 0.25),
                  ),
                ),
                child: Text(
                  provider.formatValue(value, provider.selectedTab),
                  style: TextStyle(
                    fontSize: AppSizes.fontSm,
                    fontWeight: FontWeight.w800,
                    color:
                        isCurrentUser ? AppColors.gold : AppColors.accentBlue,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Position « moi » (verre dépoli) ────────────────────────────────

  Widget _buildUserPosition() {
    return Consumer2<FirebaseAuthProvider, LeaderboardProvider>(
      builder: (context, authProvider, leaderboardProvider, _) {
        final loc = AppLocalization.of(context);
        if (!authProvider.isAuthenticated ||
            leaderboardProvider.userRank <= 0) {
          return const SizedBox.shrink();
        }

        final user = authProvider.user;
        if (user == null) return const SizedBox.shrink();

        return AnimatedBuilder(
          animation: _glowController,
          builder: (context, _) {
            final glowOpacity = 0.3 + (_glowController.value * 0.2);
            return ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  padding: const EdgeInsets.all(AppSizes.md),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.background.withValues(alpha: 0.85),
                        AppColors.gold.withValues(alpha: 0.10),
                      ],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    border: Border(
                      top: BorderSide(
                        color: AppColors.gold.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.gold.withValues(alpha: glowOpacity * 0.2),
                        blurRadius: 12,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.gold, AppColors.goldDark],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.gold.withValues(alpha: 0.35),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: Text(
                          '#${leaderboardProvider.userRank}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: AppSizes.fontMd,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSizes.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              loc.translate('your_position'),
                              style: const TextStyle(
                                fontSize: AppSizes.fontXs,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              user.username,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: AppSizes.fontMd,
                                fontWeight: FontWeight.w700,
                                color: AppColors.gold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSizes.md,
                          vertical: AppSizes.xs,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.gold.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          leaderboardProvider.formatValue(
                            user.getValueForTab(
                              leaderboardProvider.selectedTab,
                            ),
                            leaderboardProvider.selectedTab,
                          ),
                          style: const TextStyle(
                            fontSize: AppSizes.fontMd,
                            fontWeight: FontWeight.w800,
                            color: AppColors.gold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────

  Color _getLeagueColor(String league) {
    switch (league) {
      case 'silver':
        return const Color(0xFFC0C0C0);
      case 'gold':
        return AppColors.gold;
      case 'platinum':
        return const Color(0xFFE5E4E2);
      case 'diamond':
        return const Color(0xFFB9F2FF);
      case 'legend':
        return const Color(0xFFFF6B6B);
      default:
        return const Color(0xFFCD7F32);
    }
  }

  String _getLeagueLabel(String league, BuildContext context) {
    final loc = AppLocalization.of(context);
    switch (league) {
      case 'silver':
        return loc.translate('league_argent');
      case 'gold':
        return loc.translate('league_or');
      case 'platinum':
        return loc.translate('league_platine');
      case 'diamond':
        return loc.translate('league_diamant');
      case 'legend':
        return loc.translate('league_legende');
      default:
        return loc.translate('league_bronze');
    }
  }
}

extension UserModelLeaderboard on UserModel {
  int getValueForTab(LeaderboardTab tab) {
    switch (tab) {
      case LeaderboardTab.xp:
        return totalXp;
      case LeaderboardTab.level:
        return level;
      case LeaderboardTab.coins:
        return coins;
      case LeaderboardTab.bestScore:
        return bestScore;
    }
  }
}
