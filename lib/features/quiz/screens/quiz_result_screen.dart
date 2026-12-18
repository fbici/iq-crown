import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../auth/providers/user_provider.dart';
import '../../ads/providers/ads_provider.dart';
import '../../ads/providers/ad_config_provider.dart';
import '../../tournaments/providers/tournament_provider.dart';
import '../../tournaments/widgets/tournament_result_summary.dart';
import '../../../core/localization/app_localization.dart';

class QuizResultScreen extends StatefulWidget {
  final Map<String, dynamic> results;

  /// Rejouer la même catégorie : reset + reload du provider.
  final VoidCallback? onReplay;

  const QuizResultScreen({super.key, required this.results, this.onReplay});

  @override
  State<QuizResultScreen> createState() => _QuizResultScreenState();
}

class _QuizResultScreenState extends State<QuizResultScreen> {
  /// Garde-fou : le crédit XP/coins + interstitielle + score tournoi ne
  /// doit s'exécuter QU'une seule fois, même si le widget est reconstruit
  /// (sinon récompenses doublées — audit P1-6).
  bool _rewardsCredited = false;

  @override
  void initState() {
    super.initState();
    // addPostFrameCallback dans initState (et non dans build) : exécuté
    // une seule fois, après le premier rendu.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_rewardsCredited || !mounted) return;
      _rewardsCredited = true;
      final results = widget.results;
      final score = results['score'] as int;
      final totalQuestions = results['totalQuestions'] as int;
      final correctAnswers = results['correctAnswers'] as int;
      final accuracy = results['accuracy'] as double;
      final xpEarned = results['xpEarned'] as int;
      final coinsEarned = results['coinsEarned'] as int;
      final avgTime = results['averageResponseTime'] as int;
      final isWin = accuracy >= 70;
      context.read<UserProvider>().updateAfterGame(
            score: score,
            xpEarned: xpEarned,
            coinsEarned: coinsEarned,
            accuracy: accuracy,
            responseTime: avgTime.toDouble(),
            isWin: isWin,
            mode: results['mode'] as String? ?? 'quiz',
            correctAnswers: correctAnswers,
            totalQuestions: totalQuestions,
            difficulty: results['difficulty'] as int? ?? 1,
          );
      // Afficher une interstitial après la partie
      context.read<AdsProvider>().onGameCompleted();
      context.read<AdsProvider>().showInterstitialIfNeeded(
        frequency: context.read<AdConfigProvider>().interstitialFrequency,
      );
      // Mettre à jour le score du tournoi si applicable
      context.read<TournamentProvider>().updateScoreForCurrentMode(
            mode: 'quiz',
            score: score,
            correctAnswers: correctAnswers,
            totalQuestions: totalQuestions,
            context: context,
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalization.of(context);
    final results = widget.results;
    final score = results['score'] as int;
    final totalQuestions = results['totalQuestions'] as int;
    final correctAnswers = results['correctAnswers'] as int;
    final accuracy = results['accuracy'] as double;
    final xpEarned = results['xpEarned'] as int;
    final coinsEarned = results['coinsEarned'] as int;
    final avgTime = results['averageResponseTime'] as int;
    final wrongAnswers = totalQuestions - correctAnswers;
    final streak = results['streak'] as int? ?? 0;
    final questionResults =
        (results['questionResults'] as List<Map<String, dynamic>>?) ?? [];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.lg),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const SizedBox(height: AppSizes.xl),
                  _buildTrophy(accuracy),
                  const SizedBox(height: AppSizes.lg),
                  _buildTitle(accuracy, loc),
                  const SizedBox(height: AppSizes.space4),
                  _buildScoreDisplay(score, xpEarned, coinsEarned, loc),
                  const SizedBox(height: AppSizes.xl),
                  _buildStatsGrid(
                      correctAnswers, wrongAnswers, streak, avgTime, loc),
                  const SizedBox(height: AppSizes.xl),
                  TournamentResultSummary(
                    mode: results['mode'] as String? ?? 'quiz',
                    score: score,
                    correctAnswers: correctAnswers,
                    totalQuestions: totalQuestions,
                  ),
                  if (questionResults.isNotEmpty) ...[
                    _buildQuestionsHeader(loc),
                    const SizedBox(height: AppSizes.md),
                  ],
                ]),
              ),
            ),
            if (questionResults.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.lg),
                sliver: SliverList.builder(
                  itemCount: questionResults.length,
                  itemBuilder: (context, index) {
                    final q = questionResults[index];
                    return _buildQuestionTile(index, q, loc);
                  },
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                  AppSizes.lg, AppSizes.xl, AppSizes.lg, AppSizes.xl),
              sliver: SliverToBoxAdapter(
                child: _buildButtons(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Trophy ────────────────────────────────────────────────────────

  Widget _buildTrophy(double accuracy) {
    final isGood = accuracy >= 70;
    return Center(
      child: SizedBox(
        width: 140,
        height: 140,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Outer glow ring
            Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: (isGood ? AppColors.gold : AppColors.error)
                        .withValues(alpha: 0.35),
                    blurRadius: 50,
                    spreadRadius: 10,
                  ),
                  BoxShadow(
                    color: (isGood ? AppColors.gold : AppColors.error)
                        .withValues(alpha: 0.15),
                    blurRadius: 80,
                    spreadRadius: 20,
                  ),
                ],
              ),
            ),
            // Decorative ring
            Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    (isGood ? AppColors.gold : AppColors.error)
                        .withValues(alpha: 0.3),
                    (isGood ? AppColors.gold : AppColors.error)
                        .withValues(alpha: 0.05),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(
                  color: (isGood ? AppColors.gold : AppColors.error)
                      .withValues(alpha: 0.2),
                  width: 2,
                ),
              ),
            ),
            // Main circle
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    AppColors.backgroundCard,
                    AppColors.backgroundLight,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Icon(
                isGood ? Icons.emoji_events_rounded : Icons.refresh_rounded,
                color: isGood ? AppColors.gold : AppColors.error,
                size: 52,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Title ─────────────────────────────────────────────────────────

  Widget _buildTitle(double accuracy, AppLocalization loc) {
    String title;
    if (accuracy >= 90) {
      title = loc.translate('exceptional');
    } else if (accuracy >= 70) {
      title = loc.translate('well_played');
    } else if (accuracy >= 50) {
      title = loc.translate('not_bad');
    } else {
      title = loc.translate('keep_going');
    }
    return Text(
      title,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: AppSizes.fontXxl,
        fontWeight: FontWeight.w900,
        letterSpacing: 3,
        foreground: Paint()
          ..shader = const LinearGradient(
            colors: [AppColors.gold, AppColors.goldLight, AppColors.gold],
          ).createShader(
            const Rect.fromLTWH(0, 0, 200, 40),
          ),
      ),
    );
  }

  // ── Score display ─────────────────────────────────────────────────

  Widget _buildScoreDisplay(int score, int xp, int coins, AppLocalization loc) {
    return Column(
      children: [
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [AppColors.gold, AppColors.goldLight, AppColors.gold],
          ).createShader(bounds),
          child: Text(
            '$score',
            style: const TextStyle(
              fontSize: 64,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              height: 1,
            ),
          ),
        ),
        Text(
          loc.translate('points_label'),
          style: const TextStyle(
            fontSize: AppSizes.fontSm,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
            letterSpacing: 4,
          ),
        ),
        const SizedBox(height: AppSizes.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildRewardBadge(Icons.star_rounded, '+$xp XP', AppColors.gold),
            const SizedBox(width: AppSizes.md),
            _buildRewardBadge(
                Icons.monetization_on_rounded, '+$coins', AppColors.warning),
          ],
        ),
      ],
      
    );
  }

  Widget _buildRewardBadge(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.md,
        vertical: AppSizes.space8,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.15),
            color.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(AppSizes.radiusXl),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildCoinIcon(icon, color, 18),
          const SizedBox(width: AppSizes.xs),
          Text(
            label,
            style: TextStyle(
              fontSize: AppSizes.fontMd,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ── Stats grid ────────────────────────────────────────────────────

  Widget _buildStatsGrid(
    int correct,
    int wrong,
    int streak,
    int avgTime,
    AppLocalization loc,
  ) {
    return Row(
      children: [
        Expanded(
          child: _buildStatTile(
            value: '$correct',
            label: loc.translate('ok_label'),
            color: AppColors.success,
          ),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(
          child: _buildStatTile(
            value: '$wrong',
            label: loc.translate('wrong_label'),
            color: AppColors.error,
          ),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(
          child: _buildStatTile(
            value: '$streak',
            label: loc.translate('streak_label'),
            color: AppColors.gold,
          ),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(
          child: _buildStatTile(
            value: '${avgTime}s',
            label: loc.translate('time_label'),
            color: AppColors.accentBlue,
          ),
        ),
      ],
    );
  }

  Widget _buildStatTile({
    required String value,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: AppSizes.space12,
        horizontal: AppSizes.space8,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.12),
            color.withValues(alpha: 0.04),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: AppSizes.fontXl,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: AppSizes.space4),
          Text(
            label,
            style: TextStyle(
              fontSize: AppSizes.fontXs,
              fontWeight: FontWeight.w600,
              color: color.withValues(alpha: 0.8),
              letterSpacing: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ── Questions list ────────────────────────────────────────────────

  Widget _buildQuestionsHeader(AppLocalization loc) {
    return Row(
      children: [
        Text(
          loc.translate('questions_label'),
          style: const TextStyle(
            fontSize: AppSizes.fontSm,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
            letterSpacing: 2,
          ),
        ),
        const Expanded(child: Divider(color: AppColors.backgroundLight, indent: 12)),
      ],
    );
  }

  Widget _buildQuestionTile(int index, Map<String, dynamic> q, AppLocalization loc) {
    final correct = q['correct'] as bool? ?? false;
    final skipped = q['skipped'] as bool? ?? false;
    final question = q['question'] as String? ?? '${loc.translate('question_number')} ${index + 1}';

    Color dotColor;
    if (skipped) {
      dotColor = AppColors.warning;
    } else if (correct) {
      dotColor = AppColors.success;
    } else {
      dotColor = AppColors.error;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: AppSizes.sm),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.md,
        vertical: AppSizes.space12,
      ),
      decoration: BoxDecoration(
        color: AppColors.backgroundCard,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(color: AppColors.backgroundLight),
      ),
      child: Row(
        children: [
          // Number
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: dotColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppSizes.radiusSm),
            ),
            child: Text(
              '${index + 1}',
              style: TextStyle(
                fontSize: AppSizes.fontSm,
                fontWeight: FontWeight.w700,
                color: dotColor,
              ),
            ),
          ),
          const SizedBox(width: AppSizes.md),
          // Question text
          Expanded(
            child: Text(
              question,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: AppSizes.fontMd,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: AppSizes.sm),
          // Status dot
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: dotColor.withValues(alpha: 0.4),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Buttons ───────────────────────────────────────────────────────

  Widget _buildButtons(BuildContext context) {
    final loc = AppLocalization.of(context);
    return Column(
      children: [
        // Rejouer - gradient
        SizedBox(
          width: double.infinity,
          height: AppSizes.buttonHeight,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.accentBlue, Color(0xFF7B5EA7)],
              ),
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              boxShadow: [
                BoxShadow(
                  color: AppColors.accentBlue.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ElevatedButton(
              onPressed: () {
                if (widget.onReplay != null) {
                  widget.onReplay!();
                } else {
                  context.read<TournamentProvider>().endGameSession();
                  context.pop();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: AppColors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                ),
              ),
              child: Text(
                loc.translate('replay'),
                style: const TextStyle(
                  fontSize: AppSizes.fontLg,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSizes.md),
        // Retour → page précédente (catégories), jamais l'accueil direct.
        SizedBox(
          width: double.infinity,
          height: AppSizes.buttonHeight,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.backgroundCard,
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              border: Border.all(color: AppColors.backgroundLight),
            ),
            child: ElevatedButton(
              onPressed: () {
                context.read<TournamentProvider>().endGameSession();
                context.pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: AppColors.textSecondary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                ),
              ),
              child: Text(
                loc.translate('back'),
                style: const TextStyle(
                  fontSize: AppSizes.fontLg,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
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
}
