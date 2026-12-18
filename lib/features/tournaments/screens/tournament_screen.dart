import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../auth/providers/user_provider.dart';
import '../../auth/providers/firebase_auth_provider.dart';
import '../models/tournament_model.dart';
import '../providers/tournament_provider.dart';
import '../../../core/localization/app_localization.dart';

/// Écran principal des tournois.
class TournamentScreen extends StatefulWidget {
  const TournamentScreen({super.key});

  @override
  State<TournamentScreen> createState() => _TournamentScreenState();
}

class _TournamentScreenState extends State<TournamentScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TournamentProvider>().loadTournaments();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalization.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(loc.translate('tournaments')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => context.pop(),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.gold,
          labelColor: AppColors.gold,
          unselectedLabelColor: Colors.white38,
          labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          tabs: [
            Tab(text: loc.translate('ongoing')),
            Tab(text: loc.translate('upcoming')),
            Tab(text: loc.translate('finished')),
          ],
        ),
      ),
      body: Consumer2<FirebaseAuthProvider, TournamentProvider>(
        builder: (context, authProvider, provider, _) {
          // Vérifier si l'utilisateur est authentifié
          if (!authProvider.isAuthenticated) {
            return _buildGuestMessage(context);
          }

          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator(color: AppColors.gold));
          }

          return TabBarView(
            controller: _tabController,
            children: [
              _buildTournamentList(context, provider.activeTournaments, 'active'),
              _buildTournamentList(context, provider.upcomingTournaments, 'upcoming'),
              _buildTournamentList(context, provider.finishedTournaments, 'finished'),
            ],
          );
        },
      ),
    );
  }

  Widget _buildGuestMessage(BuildContext context) {
    final loc = AppLocalization.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.gold.withValues(alpha: 0.1),
                border: Border.all(color: AppColors.gold.withValues(alpha: 0.3)),
              ),
              child: const Icon(Icons.emoji_events, color: AppColors.gold, size: 36),
            ),
            const SizedBox(height: 24),
            Text(
              loc.translate('login_required_title'),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              loc.translate('login_required_text'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.white.withValues(alpha: 0.5),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: () => context.push('/account'),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.gold, AppColors.goldDark],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  loc.translate('create_account'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Colors.black,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTournamentList(
    BuildContext context,
    List<TournamentModel> tournaments,
    String type,
  ) {
    final loc = AppLocalization.of(context);
    if (tournaments.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              type == 'active' ? Icons.emoji_events_outlined : Icons.schedule,
              size: 48,
              color: Colors.white24,
            ),
            const SizedBox(height: 16),
            Text(
              type == 'active'
                  ? loc.translate('no_tournament_ongoing')
                  : type == 'upcoming'
                      ? loc.translate('no_tournament_upcoming')
                      : loc.translate('no_tournament_finished'),
              style: const TextStyle(fontSize: 16, color: Colors.white38),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: tournaments.length,
      itemBuilder: (context, index) {
        final tournament = tournaments[index];
        return _buildTournamentCard(context, tournament);
      },
    );
  }

  Widget _buildTournamentCard(BuildContext context, TournamentModel tournament) {
    final isActive = tournament.state == TournamentState.active;
    final isUpcoming = tournament.state == TournamentState.upcoming;
    final loc = AppLocalization.of(context);

    return GestureDetector(
      onTap: () => _showTournamentDetail(context, tournament),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              tournament.color.withValues(alpha: 0.12),
              tournament.color.withValues(alpha: 0.04),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: tournament.color.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: tournament.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(child: Text(tournament.iconEmoji, style: TextStyle(fontSize: 22, color: tournament.color))),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tournament.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tournament.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.5),
                        ),
                      ),
                    ],
                  ),
                ),
                _buildStateBadge(tournament.state, loc),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildInfoChip(Icons.people, '${tournament.currentParticipants} ${loc.translate('players_count')}'),
                const SizedBox(width: 8),
                _buildInfoChip(Icons.calendar_today, _formatDate(tournament.startDate)),
                if (isActive) ...[
                  const SizedBox(width: 8),
                  _buildInfoChip(Icons.timer, _formatDuration(tournament.timeRemaining)),
                ],
              ],
            ),
            if (isActive) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: tournament.progress,
                  backgroundColor: Colors.white.withValues(alpha: 0.08),
                  valueColor: AlwaysStoppedAnimation<Color>(tournament.color),
                  minHeight: 4,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStateBadge(TournamentState state, AppLocalization loc) {
    final (label, color) = switch (state) {
      TournamentState.active => (loc.translate('ongoing'), const Color(0xFF00FF88)),
      TournamentState.upcoming => (loc.translate('upcoming'), const Color(0xFFFFD700)),
      TournamentState.finished => (loc.translate('finished'), Colors.white38),
      TournamentState.cancelled => (loc.translate('cancelled'), const Color(0xFFFF2D55)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          color: color,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.white38),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: Colors.white54),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _formatDuration(Duration duration) {
    if (duration.inHours > 24) {
      return '${duration.inDays}j ${duration.inHours % 24}h';
    }
    return '${duration.inHours}h ${duration.inMinutes % 60}m';
  }

  void _showTournamentDetail(BuildContext context, TournamentModel tournament) {
    final provider = context.read<TournamentProvider>();
    provider.selectTournament(tournament);
    // Pré-remplir l'état « déjà inscrit » du bouton Participer
    // (l'UID Firebase correspond au nom du doc participant).
    final firebaseUser = context.read<FirebaseAuthProvider>().firebaseUser;
    if (firebaseUser != null) {
      provider.checkParticipation(tournament.id, firebaseUser.uid);
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _TournamentDetailSheet(tournament: tournament),
    );
  }
}

/// Bottom sheet détaillé d'un tournoi.
class _TournamentDetailSheet extends StatelessWidget {
  final TournamentModel tournament;

  const _TournamentDetailSheet({required this.tournament});

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (ctx, scrollController) {
        final loc = AppLocalization.of(ctx);
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFF0A0E21),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            controller: scrollController,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // Header
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: tournament.color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(child: Text(tournament.iconEmoji, style: TextStyle(fontSize: 28, color: tournament.color))),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tournament.name,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tournament.description,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.white.withValues(alpha: 0.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                // Stats
                _buildStatsRow(loc),
                const SizedBox(height: 20),
                // Modes autorisés
                _buildSectionTitle(loc.translate('modes_allowed')),
                const SizedBox(height: 8),
                _buildModeTags(loc),
                const SizedBox(height: 20),
                // Récompenses
                _buildSectionTitle(loc.translate('rewards')),
                const SizedBox(height: 8),
                _buildRewardsPreview(loc),
                const SizedBox(height: 20),
                // Bouton Participer / Jouer
                if (tournament.state == TournamentState.active)
                  _buildActiveAction(context)
                else if (tournament.state == TournamentState.upcoming)
                  _buildJoinButton(context),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatsRow(AppLocalization loc) {
    return Row(
      children: [
        _buildStatTile(Icons.people, '${tournament.currentParticipants}', loc.translate('players_count')),
        const SizedBox(width: 8),
        _buildStatTile(Icons.calendar_today, _formatDate(tournament.startDate), loc.translate('start_date')),
        const SizedBox(width: 8),
        _buildStatTile(Icons.timer, _formatDuration(tournament.timeRemaining), loc.translate('remaining_time')),
      ],
    );
  }

  Widget _buildStatTile(IconData icon, String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: tournament.color),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white)),
            Text(label, style: TextStyle(fontSize: 9, color: Colors.white.withValues(alpha: 0.4))),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w800,
        color: Colors.white,
      ),
    );
  }

  Widget _buildModeTags(AppLocalization loc) {
    final modeLabel = switch (tournament.gameMode) {
      TournamentMode.quiz => 'Quick Quiz',
      TournamentMode.millionaire => 'Millionnaire',
      TournamentMode.continental => 'Continental',
      TournamentMode.dailyChallenge => loc.translate('daily_challenge'),
      TournamentMode.all => loc.translate('filter_all'),
    };

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: tournament.color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: tournament.color.withValues(alpha: 0.2)),
        ),
        child: Text(
          modeLabel,
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: tournament.color),
        ),
      )],
    );
  }

  Widget _buildRewardsPreview(AppLocalization loc) {
    return Row(
      children: [
        _buildRewardPreview('🥇', loc.translate('first_place'), '+500 XP', AppColors.gold),
        const SizedBox(width: 8),
        _buildRewardPreview('🥈', loc.translate('second_place'), '+300 XP', Colors.white54),
        const SizedBox(width: 8),
        _buildRewardPreview('🥉', loc.translate('third_place'), '+150 XP', const Color(0xFFCD7F32)),
      ],
    );
  }

  Widget _buildRewardPreview(String emoji, String rank, String reward, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.15)),
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 4),
            Text(rank, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
            Text(reward, style: TextStyle(fontSize: 10, color: color.withValues(alpha: 0.7))),
          ],
        ),
      ),
    );
  }

  /// Section d'action d'un tournoi ACTIF : état d'inscription + bouton
  /// « Jouer » (ou « Participer & jouer » si pas encore inscrit).
  Widget _buildActiveAction(BuildContext context) {
    final loc = AppLocalization.of(context);
    final provider = context.watch<TournamentProvider>();
    final joined = provider.isParticipating;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: joined
                ? AppColors.success.withValues(alpha: 0.10)
                : Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: joined
                  ? AppColors.success.withValues(alpha: 0.35)
                  : Colors.white.withValues(alpha: 0.10),
            ),
          ),
          child: Row(
            children: [
              Icon(
                joined ? Icons.check_circle : Icons.info_outline,
                size: 16,
                color: joined ? AppColors.success : Colors.white54,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  joined
                      ? loc.translate('tournament_joined_hint')
                      : loc.translate('tournament_join_hint'),
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: joined ? AppColors.success : Colors.white60,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Bouton principal : Jouer (déjà inscrit) ou Participer & jouer.
        GestureDetector(
          onTap: () => _handleActiveAction(context),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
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
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.play_arrow, size: 22, color: Color(0xFF0A0E21)),
                const SizedBox(width: 8),
                Text(
                  joined
                      ? loc.translate('play_now')
                      : loc.translate('join_and_play'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0A0E21),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Inscrit (si besoin) puis lance le jeu correspondant au mode du tournoi.
  Future<void> _handleActiveAction(BuildContext context) async {
    final loc = AppLocalization.of(context);
    final provider = context.read<TournamentProvider>();
    final auth = context.read<FirebaseAuthProvider>();
    final user = context.read<UserProvider>().user;
    // Récupérer le routeur AVANT de fermer la sheet (context popped).
    final router = GoRouter.of(context);

    if (!provider.isParticipating) {
      final firebaseUser = auth.firebaseUser;
      if (user == null || firebaseUser == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(loc.translate('login_required_title')),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }

      final result =
          await provider.joinTournament(firebaseUser.uid, user.username);
      if (!context.mounted) return;
      if (result == TournamentJoinResult.failed) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(loc.translate('join_error')),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }
    }

    final route = switch (tournament.gameMode) {
      TournamentMode.quiz => '/quiz',
      TournamentMode.millionaire => '/millionaire',
      TournamentMode.continental => '/continental',
      TournamentMode.dailyChallenge => '/daily-challenge',
      TournamentMode.all => '/quiz',
    };

    // Contexte tournoi pour la carte de stats en fin de partie.
    provider.beginGameSession(tournament);

    Navigator.pop(context);
    router.push(route);
  }

  Widget _buildJoinButton(BuildContext context) {
    final loc = AppLocalization.of(context);
    final provider = context.watch<TournamentProvider>();

    if (provider.isParticipating) {
      return SizedBox(
        width: double.infinity,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.success.withValues(alpha: 0.4)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle, color: AppColors.success, size: 18),
              const SizedBox(width: 8),
              Text(
                loc.translate('already_joined'),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () async {
          final user = context.read<UserProvider>().user;
          final firebaseUser =
              context.read<FirebaseAuthProvider>().firebaseUser;
          if (user == null || firebaseUser == null) return;

          final provider = context.read<TournamentProvider>();
          final result =
              await provider.joinTournament(firebaseUser.uid, user.username);

          if (!context.mounted) return;

          switch (result) {
            case TournamentJoinResult.joined:
            case TournamentJoinResult.alreadyJoined:
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    result == TournamentJoinResult.joined
                        ? 'Vous avez rejoint ${tournament.name} !'
                        : loc.translate('already_joined'),
                  ),
                  backgroundColor: AppColors.success,
                ),
              );
              Navigator.pop(context);
            case TournamentJoinResult.failed:
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(loc.translate('join_error')),
                  backgroundColor: Colors.redAccent,
                ),
              );
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: tournament.color,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Text(
          loc.translate('participate'),
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _formatDuration(Duration duration) {
    if (duration.inHours > 24) {
      return '${duration.inDays}j ${duration.inHours % 24}h';
    }
    return '${duration.inHours}h ${duration.inMinutes % 60}m';
  }
}
