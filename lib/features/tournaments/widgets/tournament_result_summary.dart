import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localization.dart';
import '../../auth/providers/firebase_auth_provider.dart';
import '../models/tournament_model.dart';
import '../models/tournament_leaderboard_entry.dart';
import '../providers/tournament_provider.dart';

/// Carte de statistiques de fin de partie en contexte tournoi.
///
/// Affichée sous l'écran de résultat QUAND la partie a été lancée
/// depuis l'écran Tournois (`TournamentProvider.beginGameSession`).
/// Se masque d'elle-même sinon (SizedBox.shrink) : aucun réglage
/// nécessaire dans les écrans qui ne sont pas en contexte tournoi.
class TournamentResultSummary extends StatefulWidget {
  final String mode; // 'quiz' | 'millionaire' | 'continental' | 'dailyChallenge'
  final int score;
  final int correctAnswers;
  final int totalQuestions;

  const TournamentResultSummary({
    super.key,
    required this.mode,
    required this.score,
    required this.correctAnswers,
    required this.totalQuestions,
  });

  @override
  State<TournamentResultSummary> createState() =>
      _TournamentResultSummaryState();
}

class _TournamentResultSummaryState extends State<TournamentResultSummary> {
  bool _hasSession = false;
  bool _loading = true;
  bool _visible = false;

  TournamentModel? _tournament;
  int _rank = 0;
  int _totalParticipants = 0;
  int _myScore = 0;

  @override
  void initState() {
    super.initState();
    final session =
        context.read<TournamentProvider>().gameSessionTournament;
    _hasSession = session != null && _modeMatches(session.gameMode, widget.mode);
    if (_hasSession) {
      // Post-frame pour être enregistré APRÈS le callback de l'écran de
      // résultat qui déclenche updateScoreForCurrentMode.
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
  }

  /// Le tournoi ne concerne que le mode de la partie jouée.
  static bool _modeMatches(TournamentMode tm, String mode) => switch (mode) {
        'quiz' =>
          tm == TournamentMode.quiz || tm == TournamentMode.all,
        'millionaire' => tm == TournamentMode.millionaire,
        'continental' => tm == TournamentMode.continental,
        'dailyChallenge' => tm == TournamentMode.dailyChallenge,
        _ => false,
      };

  Future<void> _load() async {
    try {
      final tp = context.read<TournamentProvider>();
      final session = tp.gameSessionTournament;
      if (session == null || !_modeMatches(session.gameMode, widget.mode)) {
        if (mounted) setState(() => _loading = false);
        return;
      }

      // Laisser l'écran de résultat déclencher sa mise à jour de score
      // (post-frame), puis l'attendre avant de relire le classement.
      await Future.delayed(const Duration(milliseconds: 750));
      await tp.scoreUpdateCompleted;
      if (!mounted) return;

      final uid =
          context.read<FirebaseAuthProvider>().firebaseUser?.uid;
      if (uid == null) {
        if (mounted) setState(() => _loading = false);
        return;
      }

      // Recharger la liste : currentParticipants du snapshot peut être
      // désynchronisé (incrémentation du compteur à la jointure).
      try {
        await tp.loadTournaments();
      } catch (_) {}
      final fresh = tp.tournaments.where((t) => t.id == session.id);
      final tournament = fresh.isNotEmpty ? fresh.first : session;

      final stats = await tp.fetchPlayerStats(tournament.id, uid);
      if (!mounted) return;
      if (stats == null) {
        // Jamais inscrit : pas de carte.
        if (mounted) setState(() => _loading = false);
        return;
      }

      final rank = await tp.fetchPlayerRank(tournament.id, uid) ?? 0;
      if (!mounted) return;

      setState(() {
        _tournament = tournament;
        _rank = rank;
        _totalParticipants = tournament.currentParticipants;
        _myScore = (stats['score'] as num?)?.toInt() ?? 0;
        _visible = true;
        _loading = false;
      });
    } catch (e) {
      debugPrint('[TournamentResultSummary] Erreur: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasSession) return const SizedBox.shrink();
    if (_loading) return const SizedBox.shrink();
    if (!_visible) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.lg),
      child: _buildCard(context),
    );
  }

  // ── Carte ───────────────────────────────────────────────────────

  Widget _buildCard(BuildContext context) {
    final loc = AppLocalization.of(context);
    final t = _tournament!;
    final modeLabel = _modeLabel(t.gameMode, loc);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSizes.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF161C36), Color(0xFF0E1226)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: AppColors.gold.withValues(alpha: 0.10),
            blurRadius: 24,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── En-tête : emoji + nom + rang ──
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.iconEmoji, style: const TextStyle(fontSize: 26)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      modeLabel.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.gold.withValues(alpha: 0.9),
                        letterSpacing: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border:
                      Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
                ),
                child: Text(
                  _rank > 0 ? '#$_rank' : '—',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: AppColors.gold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$_totalParticipants ${loc.translate('players_count')}',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 14),

          // ── 3 tuiles de stats ──
          Row(
            children: [
              Expanded(
                child: _statTile(
                  value: '$_rank',
                  label: loc.translate('rank'),
                  color: AppColors.gold,
                ),
              ),
              const SizedBox(width: AppSizes.sm),
              Expanded(
                child: _statTile(
                  value: '${widget.correctAnswers}/${widget.totalQuestions}',
                  label: loc.translate('questions_label'),
                  color: AppColors.accentBlue,
                ),
              ),
              const SizedBox(width: AppSizes.sm),
              Expanded(
                child: _statTile(
                  value: '$_myScore',
                  label: loc.translate('score'),
                  color: AppColors.success,
                ),
              ),
            ],
          ),

          // ── Récompenses réelles du tournoi ──
          if (_rewardTiers(t).isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              loc.translate('rewards').toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary.withValues(alpha: 0.8),
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _rewardTiers(t)
                  .map((tier) => _rewardChip(tier))
                  .toList(),
            ),
          ],

          // ── Voir le classement ──
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: GestureDetector(
              onTap: _showLeaderboard,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.leaderboard_rounded,
                        size: 16, color: AppColors.gold),
                    const SizedBox(width: 8),
                    Text(
                      loc.translate('leaderboard'),
                      style: const TextStyle(
                        fontSize: 13,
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
        ],
      ),
    );
  }

  Widget _statTile({
    required String value,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: color.withValues(alpha: 0.85),
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  // ── Récompenses ─────────────────────────────────────────────────

  List<({String emoji, String label, String reward, Color color})>
      _rewardTiers(TournamentModel t) {
    const keys = [
      ('first', '🥇', 'first_place'),
      ('second', '🥈', 'second_place'),
      ('third', '🥉', 'third_place'),
    ];
    const colors = [AppColors.gold, Colors.white54, Color(0xFFCD7F32)];

    final out = <({String emoji, String label, String reward, Color color})>[];
    for (var i = 0; i < keys.length; i++) {
      final (key, emoji, labelKey) = keys[i];
      final raw = t.rewardsConfig[key];
      if (raw is! Map) continue;
      final xp = (raw['xp'] as num?)?.toInt() ?? 0;
      final coins = (raw['coins'] as num?)?.toInt() ?? 0;
      if (xp == 0 && coins == 0) continue;
      final parts = <String>[
        if (xp > 0) '+$xp XP',
        if (coins > 0) '+$coins',
      ];
      out.add((
        emoji: emoji,
        label: AppLocalization.of(context).translate(labelKey),
        reward: parts.join(' · '),
        color: colors[i],
      ));
    }
    return out;
  }

  Widget _rewardChip(
      ({String emoji, String label, String reward, Color color}) tier) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: tier.color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tier.color.withValues(alpha: 0.28)),
      ),
      child: Text(
        '${tier.emoji} ${tier.reward}',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: tier.color,
        ),
      ),
    );
  }

  // ── Libellés ────────────────────────────────────────────────────

  String _modeLabel(TournamentMode mode, AppLocalization loc) =>
      switch (mode) {
        TournamentMode.quiz => 'Quick Quiz',
        TournamentMode.millionaire => 'Millionnaire',
        TournamentMode.continental => 'Continental',
        TournamentMode.dailyChallenge => loc.translate('daily_challenge'),
        TournamentMode.all => loc.translate('filter_all'),
      };

  // ── Classement ──────────────────────────────────────────────────

  Future<void> _showLeaderboard() async {
    final loc = AppLocalization.of(context);
    final tp = context.read<TournamentProvider>();
    final t = _tournament!;
    final uid = context.read<FirebaseAuthProvider>().firebaseUser?.uid;

    try {
      await tp.loadLeaderboard(t.id);
    } catch (e) {
      debugPrint('[TournamentResultSummary] Erreur leaderboard: $e');
    }
    if (!mounted) return;

    final entries = tp.leaderboard;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(sheetContext).size.height * 0.7,
        ),
        decoration: const BoxDecoration(
          color: Color(0xFF0E1226),
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.fromLTRB(AppSizes.lg, 12, AppSizes.lg, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.leaderboard_rounded,
                    size: 18, color: AppColors.gold),
                const SizedBox(width: 8),
                Text(
                  loc.translate('leaderboard'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.white,
                  ),
                ),
                const Spacer(),
                Text(
                  t.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (entries.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    '—',
                    style: TextStyle(
                      color: AppColors.textSecondary.withValues(alpha: 0.7),
                    ),
                  ),
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: entries.length,
                  itemBuilder: (context, index) =>
                      _leaderboardTile(entries[index], uid, index),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _leaderboardTile(
    TournamentLeaderboardEntry entry,
    String? uid,
    int index,
  ) {
    final isMe = uid != null && entry.userId == uid;
    final rankColor = switch (entry.rank) {
      1 => AppColors.gold,
      2 => Colors.white54,
      3 => const Color(0xFFCD7F32),
      _ => AppColors.textSecondary,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isMe
            ? AppColors.gold.withValues(alpha: 0.10)
            : Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isMe
              ? AppColors.gold.withValues(alpha: 0.5)
              : Colors.white.withValues(alpha: 0.07),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text(
              '${entry.rank > 0 ? entry.rank : index + 1}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: rankColor,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              entry.username,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isMe ? FontWeight.w800 : FontWeight.w600,
                color: isMe ? AppColors.gold : AppColors.white,
              ),
            ),
          ),
          if (entry.accuracy > 0)
            Text(
              '${entry.accuracy.toStringAsFixed(0)}%',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary.withValues(alpha: 0.8),
              ),
            ),
          const SizedBox(width: 10),
          Text(
            '${entry.score}',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.white,
            ),
          ),
        ],
      ),
    );
  }
}
