import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/services/sound_service.dart';
import '../../../widgets/premium/premium_widgets.dart';
import '../../../widgets/premium/reward_countdown_bar.dart';
import '../../../widgets/premium/quit_game_dialog.dart';
import '../../ads/providers/ads_provider.dart';
import '../../ads/providers/ad_config_provider.dart';
import '../../auth/providers/user_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../tournaments/providers/tournament_provider.dart';
import '../../tournaments/widgets/tournament_result_summary.dart';
import '../providers/daily_challenge_provider.dart';
import '../../../core/localization/app_localization.dart';

class DailyChallengeScreen extends StatefulWidget {
  const DailyChallengeScreen({super.key});

  @override
  State<DailyChallengeScreen> createState() => _DailyChallengeScreenState();
}

class _DailyChallengeScreenState extends State<DailyChallengeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  Map<String, dynamic>? _challengeResults;
  bool _completingChallenge = false;
  String? _completeError;

  @override
  void initState() {
    super.initState();
    SoundService().playGameplayMusic();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _fadeController.forward();
  }

  @override
  void dispose() {
    SoundService().playMenuMusic();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalization.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          final provider = context.read<DailyChallengeProvider>();
          if (provider.state == DailyChallengeState.playing) {
            _showQuitDialog(provider);
          } else {
            Navigator.pop(context);
          }
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Consumer<DailyChallengeProvider>(
          builder: (context, provider, _) {
            return _buildBody(context, provider);
          },
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, DailyChallengeProvider provider) {
    switch (provider.state) {
      case DailyChallengeState.idle:
        return _buildStartScreen(context, provider);
      case DailyChallengeState.loading:
        return _buildLoadingScreen(context);
      case DailyChallengeState.playing:
      case DailyChallengeState.answered:
        return _buildGameScreen(context, provider);
      case DailyChallengeState.finished:
        return _buildResultScreen(context, provider);
    }
  }

  // ── Start Screen ─────────────────────────────────────────────────

  Widget _buildStartScreen(BuildContext context, DailyChallengeProvider provider) {
    final loc = AppLocalization.of(context);
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Glowing orb icon
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF2B4BC9).withValues(alpha: 0.5),
                      blurRadius: 60,
                      spreadRadius: 15,
                    ),
                    BoxShadow(
                      color: const Color(0xFF4169E1).withValues(alpha: 0.3),
                      blurRadius: 100,
                      spreadRadius: 30,
                    ),
                  ],
                ),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2B4BC9), Color(0xFF4169E1)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.1),
                      width: 2,
                    ),
                  ),
                  child: const Icon(
                    Icons.calendar_today_rounded,
                    size: 50,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: AppSizes.xl),
              // Date
              Text(
                provider.todayFormatted,
                style: TextStyle(
                  fontSize: AppSizes.fontXl,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: AppSizes.sm),
              // Subtitle
              Text(
                provider.isCompletedToday
                    ? loc.translate('already_completed_today')
                    : loc.translate('questions_per_question'),
                style: TextStyle(
                  fontSize: AppSizes.fontMd,
                  color: provider.isCompletedToday
                      ? AppColors.success
                      : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSizes.lg),
              // Streak info
              if (provider.currentStreak > 0) ...[
                _buildStreakBadge(context, provider),
                const SizedBox(height: AppSizes.lg),
              ],
              // Completed info
              if (provider.isCompletedToday) ...[
                _buildCompletedInfo(context, provider),
                const SizedBox(height: AppSizes.xl),
              ],
              // Buttons
              if (!provider.isCompletedToday)
                _buildStartButton(context, provider),
              if (provider.isCompletedToday)
                _buildRetryButton(context, provider),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStreakBadge(BuildContext context, DailyChallengeProvider provider) {
    final loc = AppLocalization.of(context);
    final multiplier = provider.streakMultiplier;
    final streak = provider.currentStreak;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.lg, vertical: AppSizes.md),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFFFF6B00).withValues(alpha: 0.12),
            const Color(0xFFFFD700).withValues(alpha: 0.06),
          ],
        ),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: const Color(0xFFFFD700).withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.local_fire_department, color: Color(0xFFFF6B00), size: 24),
          const SizedBox(width: AppSizes.sm),
          Text(
            '$streak ${loc.translate('day')}${streak > 1 ? 's' : ''}',
            style: const TextStyle(
              fontSize: AppSizes.fontLg,
              fontWeight: FontWeight.w800,
              color: Color(0xFFFFD700),
            ),
          ),
          const SizedBox(width: AppSizes.md),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFF00FF88).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF00FF88).withValues(alpha: 0.3)),
            ),
            child: Text(
              'x${multiplier.toStringAsFixed(multiplier == 1.0 ? 0 : 1)}',
              style: const TextStyle(
                fontSize: AppSizes.fontSm,
                fontWeight: FontWeight.w800,
                color: Color(0xFF00FF88),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompletedInfo(BuildContext context, DailyChallengeProvider provider) {
    final loc = AppLocalization.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSizes.lg),
      decoration: BoxDecoration(
        color: AppColors.backgroundCard,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle, color: AppColors.success, size: 24),
              const SizedBox(width: AppSizes.sm),
              Text(
                loc.translate('finished_label'),
                style: TextStyle(
                  fontSize: AppSizes.fontLg,
                  fontWeight: FontWeight.bold,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildStatColumn(loc.translate('score'), '${provider.todayBestScore}', AppColors.gold),
              _buildStatColumn(loc.translate('streak'), '${provider.currentStreak} ${loc.translate('day')}${provider.currentStreak > 1 ? 's' : ''}', const Color(0xFFFF6B00)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: AppSizes.fontXl,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: AppSizes.fontSm,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildStartButton(BuildContext context, DailyChallengeProvider provider) {
    final loc = AppLocalization.of(context);
    return GestureDetector(
      onTap: () async {
        await provider.startChallenge(language: context.read<SettingsProvider>().language);
        _fadeController.forward(from: 0);
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF2B4BC9), Color(0xFF4169E1)],
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2B4BC9).withValues(alpha: 0.4),
              blurRadius: 24,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Center(
          child: Text(
            loc.translate('start_challenge'),
            style: TextStyle(
              fontSize: AppSizes.fontLg,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: 1,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRetryButton(BuildContext context, DailyChallengeProvider provider) {
    final loc = AppLocalization.of(context);
    return GestureDetector(
      onTap: () async {
        await provider.startChallenge(language: context.read<SettingsProvider>().language);
        _fadeController.forward(from: 0);
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.backgroundCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.accentBlue.withValues(alpha: 0.3)),
        ),
        child: Center(
          child: Text(
            loc.translate('replay_challenge'),
            style: TextStyle(
              fontSize: AppSizes.fontLg,
              fontWeight: FontWeight.w700,
              color: AppColors.accentBlue,
            ),
          ),
        ),
      ),
    );
  }

  // ── Loading Screen ───────────────────────────────────────────────

  Widget _buildLoadingScreen(BuildContext context) {
    final loc = AppLocalization.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: AppColors.gold),
          const SizedBox(height: AppSizes.lg),
          Text(
            loc.translate('preparing_challenge'),
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  // ── Game Screen ──────────────────────────────────────────────────

  Widget _buildGameScreen(BuildContext context, DailyChallengeProvider provider) {
    final loc = AppLocalization.of(context);
    final lang = context.read<SettingsProvider>().language;
    final question = provider.currentQuestion;
    if (question == null) return const SizedBox.shrink();
    final qText = question.getText(lang);
    final qOptions = question.getOptions(lang);

    final labels = ['A', 'B', 'C', 'D'];

    return FadeTransition(
      opacity: _fadeAnimation,
      child: Stack(
        children: [
          _buildBackground(provider),
          ..._buildParticles(),
          _buildTimerBar(provider),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Column(
                children: [
                  const SizedBox(height: 8),
                  _buildTopBar(provider),
                  const SizedBox(height: 14),
                  ProgressDots(
                    totalQuestions: provider.totalQuestions,
                    currentIndex: provider.currentIndex,
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          const SizedBox(height: 18),
                          GlassmorphismCard(
                            categoryBadge: question.difficulty == 1
                                ? loc.translate('difficulty_easy')
                                : question.difficulty == 2
                                    ? loc.translate('difficulty_medium')
                                    : loc.translate('difficulty_hard'),
                            categoryLabel: loc.translate('daily_challenge_title'),
                            accentColor: const Color(0xFF2B4BC9),
                            borderColor: const Color(0xFF4169E1),
                            watermarkNumber: '${provider.currentIndex + 1}',
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (question.imageUrl != null) ...[
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.network(
                                      question.imageUrl!,
                                      height: 160,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                Text(
                                  qText,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    height: 1.55,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          Center(
                            child: CircularTimer(
                              secondsRemaining: provider.timeRemaining,
                              totalSeconds: 20,
                              isWarning: provider.timeRemaining <= 5,
                            ),
                          ),
                          const SizedBox(height: 18),
                          ...List.generate(qOptions.length, (index) {
                            HexButtonState state;
                            if (provider.isAnswered) {
                              if (index == provider.selectedAnswerIndex) {
                                state = provider.isCorrect
                                    ? HexButtonState.correct
                                    : HexButtonState.wrong;
                              } else if (index == question.correctIndex) {
                                state = HexButtonState.correct;
                              } else {
                                state = HexButtonState.dimmed;
                              }
                            } else {
                              state = HexButtonState.defaultState;
                            }

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: HexagonalButton(
                                label: labels[index],
                                text: qOptions[index],
                                state: state,
                                showCorrectLabel: provider.isAnswered &&
                                    index == question.correctIndex &&
                                    !provider.isCorrect,
                                onTap: provider.isAnswered
                                    ? null
                                    : () {
                                        provider.answerQuestion(index);
                                        final isCorrect =
                                            index == provider.currentQuestion!.correctIndex;
                                        if (isCorrect) {
                                          SoundService().playCorrect();
                                        } else {
                                          SoundService().playWrong();
                                        }
                                      },
                              ),
                            );
                          }),
                          if (provider.isAnswered) ...[
                            const SizedBox(height: 12),
                            ConfettiWidget(
                              show: provider.isCorrect,
                              child: FeedbackBar(
                                isCorrect: provider.isCorrect,
                                correctAnswer: qOptions[question.correctIndex],
                                explanation: question.getExplanation(lang),
                              ),
                            ),
                          ],
                          const SizedBox(height: 80),
                        ],
                      ),
                    ),
                  ),
                   if (provider.isAnswered && provider.isCorrect)
                      GestureDetector(
                        onTap: () {
                          provider.nextQuestion();
                          _fadeController.forward(from: 0);
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            gradient: provider.isLastQuestion
                                ? const LinearGradient(colors: [Color(0xFF059669), Color(0xFF00FF88)])
                                : const LinearGradient(colors: [Color(0xFF00D4FF), Color(0xFF4169E1)]),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: (provider.isLastQuestion ? const Color(0xFF00FF88) : const Color(0xFF00D4FF)).withValues(alpha: 0.28),
                                blurRadius: 24,
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              provider.isLastQuestion ? loc.translate('continue_to_results') : loc.translate('next_question_arrow'),
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                  if (!provider.isAnswered)
                    Text(
                      loc.translate('tap_answer'),
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.13),
                        letterSpacing: 0.6,
                      ),
                    ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          // ── Overlay countdown quand mauvaise réponse ──
          // (invisible pendant revealDelay: réponse rouge/vert d'abord)
          if (provider.isAnswered && !provider.isCorrect)
            Positioned.fill(
              child: RewardCountdownBar(
                onWatch: () async {
                  final adsProvider = context.read<AdsProvider>();
                  final watched = await adsProvider.showRewarded(
                    onRewardEarned: () {
                      provider.continueAfterWrongAnswer();
                      _fadeController.forward(from: 0);
                    },
                    rewardType: 'joker',
                    rewardAmount: 1,
                  );
                  if (!watched && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(AppLocalization.of(context).translate('ad_unavailable')),
                        backgroundColor: Colors.orange,
                      ),
                    );
                    return false;
                  }
                  return true;
                },
                onQuit: () {
                  provider.reset();
                  context.read<TournamentProvider>().endGameSession();
                  Navigator.pop(context);
                },
                onTimeout: () {
                  provider.reset();
                  context.read<TournamentProvider>().endGameSession();
                  if (context.mounted) Navigator.pop(context);
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBackground(DailyChallengeProvider provider) {
    Color glowColor;
    if (provider.state == DailyChallengeState.answered) {
      glowColor = provider.isCorrect
          ? const Color(0xFF003712)
          : const Color(0xFF370008);
    } else {
      glowColor = const Color(0xFF1A0040);
    }

    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.3),
          radius: 1.2,
          colors: [glowColor.withValues(alpha: 0.42), Colors.black],
        ),
      ),
    );
  }

  List<Widget> _buildParticles() {
    return List.generate(6, (index) {
      final positions = [
        const Offset(26, 50), const Offset(280, 88),
        const Offset(18, 168), const Offset(240, 210),
        const Offset(22, 430), const Offset(250, 350),
      ];
      return Positioned(
        left: positions[index].dx,
        top: positions[index].dy,
        child: Container(
          width: 2 + (index % 3).toDouble(),
          height: 2 + (index % 3).toDouble(),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.2 + (index % 3) * 0.05),
          ),
        ),
      );
    });
  }

  Widget _buildTimerBar(DailyChallengeProvider provider) {
    final total = 20;
    final progress = total > 0 ? provider.timeRemaining / total : 0.0;
    final isLow = provider.timeRemaining <= 5;

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: 3,
      child: Container(
        color: Colors.white.withValues(alpha: 0.05),
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: progress,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isLow
                    ? [const Color(0xFFFF2D55), const Color(0xFFCC0033)]
                    : [const Color(0xFF2B4BC9), const Color(0xFF4169E1)],
              ),
              boxShadow: [
                BoxShadow(
                  color: (isLow ? const Color(0xFFFF2D55) : const Color(0xFF2B4BC9))
                      .withValues(alpha: 0.5),
                  blurRadius: 8,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(DailyChallengeProvider provider) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        GestureDetector(
          onTap: () {
            _showQuitDialog(provider);
          },
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: const Icon(Icons.close, color: Colors.white38, size: 18),
          ),
        ),
        Column(
          children: [
            Text(
              'Q ${provider.currentIndex + 1} / ${provider.totalQuestions}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: Colors.white.withValues(alpha: 0.4),
              ),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Text(
                  '⭐ ${provider.score} pts',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFFFD700),
                  ),
                ),
                if (provider.streakMultiplier > 1.0) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00FF88).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'x${provider.streakMultiplier.toStringAsFixed(1)}',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF00FF88),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
        // Streak fire icon
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.local_fire_department, color: Color(0xFFFF6B00), size: 14),
              Text(
                '${provider.currentStreak}',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFFF6B00),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Result Screen ────────────────────────────────────────────────

  Widget _buildResultScreen(BuildContext context, DailyChallengeProvider provider) {
    // Capturés AVANT l'écart asynchrone (lint use_build_context_synchronously).
    final adsProvider = context.read<AdsProvider>();
    final interstitialFreq = context.read<AdConfigProvider>().interstitialFrequency;
    if (_challengeResults == null && !_completingChallenge && _completeError == null) {
      _completingChallenge = true;
      provider.completeChallenge().then((results) {
        if (mounted) {
          setState(() {
            _challengeResults = results;
            _completingChallenge = false;
          });
          final isFirstCompletion = results['isFirstCompletion'] as bool? ?? false;
          if (isFirstCompletion) {
            context.read<UserProvider>().updateAfterGame(
                  score: provider.score,
                  xpEarned: results['xpEarned'] as int? ?? 0,
                  coinsEarned: results['coinsEarned'] as int? ?? 0,
                  accuracy: provider.accuracy,
                  responseTime: 0,
                  isWin: provider.correctAnswers >= 8,
                  mode: 'daily',
                  correctAnswers: provider.correctAnswers,
                  totalQuestions: provider.totalQuestions,
                  difficulty: 1,
                );
            context.read<TournamentProvider>().updateScoreForCurrentMode(
                  mode: 'dailyChallenge',
                  score: provider.score,
                  correctAnswers: provider.correctAnswers,
                  totalQuestions: provider.totalQuestions,
                  context: context,
                );
          }
          // Interstitial en fin de partie (compteur géré par AdsProvider).
          adsProvider.onGameCompleted();
          adsProvider.showInterstitialIfNeeded(frequency: interstitialFreq);
        }
      }).catchError((Object e) {
        // Sans catchError, _completingChallenge resterait à true et le
        // joueur verrait un spinner infini (audit P1-7).
        debugPrint('[DailyChallenge] completeChallenge failed: $e');
        if (mounted) {
          setState(() {
            _completingChallenge = false;
            _completeError = 'La validation de la partie a échoué. Vérifiez votre connexion.';
          });
        }
      });
    }

    if (_completeError != null && _challengeResults == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: AppColors.error, size: 48),
            const SizedBox(height: 16),
            Text(
              _completeError!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ElevatedButton(
                  onPressed: () => setState(() {
                    _completeError = null;
                  }),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold),
                  child: const Text('Réessayer', style: TextStyle(color: Colors.black)),
                ),
                const SizedBox(width: 12),
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Retour', style: TextStyle(color: AppColors.textSecondary)),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (_challengeResults == null) {
      return const Center(child: CircularProgressIndicator(color: AppColors.gold));
    }

    final results = _challengeResults!;
    final xpEarned = results['xpEarned'] as int? ?? 0;
    final coinsEarned = results['coinsEarned'] as int? ?? 0;
    final isFirstCompletion = results['isFirstCompletion'] as bool? ?? false;
    final currentStreak = results['currentStreak'] as int? ?? 0;
    final bestStreak = results['bestStreak'] as int? ?? 0;
    final streakMultiplier = results['streakMultiplier'] as double? ?? 1.0;
    final accuracy = provider.accuracy;
    final isGood = accuracy >= 70;

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.lg),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const SizedBox(height: AppSizes.xl),
                // Trophy
                _buildTrophy(isGood),
                const SizedBox(height: AppSizes.lg),
                // Title
                _buildResultTitle(context, accuracy),
                const SizedBox(height: AppSizes.space4),
                // Score
                _buildScoreDisplay(context, provider.score, xpEarned, coinsEarned),
                const SizedBox(height: AppSizes.xl),
                // Stats
                _buildStatsGrid(context, provider),
                const SizedBox(height: AppSizes.xl),
                // Streak section
                _buildStreakSection(context, currentStreak, bestStreak, streakMultiplier),
                const SizedBox(height: AppSizes.xl),
                TournamentResultSummary(
                  mode: 'dailyChallenge',
                  score: provider.score,
                  correctAnswers: provider.correctAnswers,
                  totalQuestions: provider.totalQuestions,
                ),
                const SizedBox(height: AppSizes.xl),
              ]),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
                AppSizes.lg, 0, AppSizes.lg, AppSizes.xl),
            sliver: SliverToBoxAdapter(
              child: _buildActionButtons(context, provider),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrophy(bool isGood) {
    return Center(
      child: SizedBox(
        width: 140,
        height: 140,
        child: Stack(
          alignment: Alignment.center,
          children: [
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
            Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    (isGood ? AppColors.gold : AppColors.error).withValues(alpha: 0.3),
                    (isGood ? AppColors.gold : AppColors.error).withValues(alpha: 0.05),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(
                  color: (isGood ? AppColors.gold : AppColors.error).withValues(alpha: 0.2),
                  width: 2,
                ),
              ),
            ),
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [AppColors.backgroundCard, AppColors.backgroundLight],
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

  Widget _buildResultTitle(BuildContext context, double accuracy) {
    final loc = AppLocalization.of(context);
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

  Widget _buildScoreDisplay(BuildContext context, int score, int xp, int coins) {
    final loc = AppLocalization.of(context);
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
          style: TextStyle(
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

  Widget _buildStatsGrid(BuildContext context, DailyChallengeProvider provider) {
    final loc = AppLocalization.of(context);
    return Row(
      children: [
        Expanded(
          child: _buildStatTile(
            value: '${provider.correctAnswers}',
            label: loc.translate('ok_label'),
            color: AppColors.success,
          ),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(
          child: _buildStatTile(
            value: '${provider.totalQuestions - provider.correctAnswers}',
            label: loc.translate('wrong_label'),
            color: AppColors.error,
          ),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(
          child: _buildStatTile(
            value: '${provider.accuracy.round()}%',
            label: loc.translate('precision_label'),
            color: AppColors.accentBlue,
          ),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(
          child: _buildStatTile(
            value: '20s',
            label: loc.translate('time_label'),
            color: const Color(0xFFFFA726),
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

  Widget _buildStreakSection(BuildContext context, int currentStreak, int bestStreak, double multiplier) {
    final loc = AppLocalization.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSizes.lg),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFFFF6B00).withValues(alpha: 0.08),
            const Color(0xFFFFD700).withValues(alpha: 0.04),
          ],
        ),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(
          color: const Color(0xFFFFD700).withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        children: [
          Text(
            loc.translate('daily_streak'),
            style: TextStyle(
              fontSize: AppSizes.fontSm,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: AppSizes.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildStreakStat(
                Icons.local_fire_department,
                '$currentStreak',
                loc.translate('current_label'),
                const Color(0xFFFF6B00),
              ),
              Container(
                width: 1,
                height: 40,
                color: Colors.white.withValues(alpha: 0.1),
              ),
              _buildStreakStat(
                Icons.emoji_events,
                '$bestStreak',
                loc.translate('best_label'),
                AppColors.gold,
              ),
              Container(
                width: 1,
                height: 40,
                color: Colors.white.withValues(alpha: 0.1),
              ),
              _buildStreakStat(
                Icons.speed,
                'x${multiplier.toStringAsFixed(multiplier == 1.0 ? 0 : 1)}',
                loc.translate('multiplier_label'),
                const Color(0xFF00FF88),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStreakStat(IconData icon, String value, String label, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: AppSizes.fontXl,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: AppSizes.fontXs,
            color: color.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(BuildContext context, DailyChallengeProvider provider) {
    final loc = AppLocalization.of(context);
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: AppSizes.buttonHeight,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2B4BC9), Color(0xFF4169E1)],
              ),
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF2B4BC9).withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ElevatedButton(
              onPressed: () async {
                provider.reset();
                await provider.startChallenge(language: context.read<SettingsProvider>().language);
                _fadeController.forward(from: 0);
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
                style: TextStyle(
                  fontSize: AppSizes.fontLg,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSizes.md),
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
                provider.reset();
                context.read<TournamentProvider>().endGameSession();
                Navigator.pop(context);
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
                loc.translate('home_button'),
                style: TextStyle(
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

  void _showQuitDialog(DailyChallengeProvider provider) {
    QuitGameDialog.show(
      context: context,
      currentIndex: provider.currentIndex,
      totalQuestions: provider.totalQuestions,
      onContinue: () => Navigator.pop(context),
      onQuit: () {
        Navigator.pop(context);
        provider.reset();
        context.read<TournamentProvider>().endGameSession();
        Navigator.pop(context);
      },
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
