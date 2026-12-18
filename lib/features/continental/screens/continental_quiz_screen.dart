import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/sound_service.dart';
import '../../../models/country_model.dart';
import '../../../repositories/question_repository.dart';
import '../../../widgets/premium/premium_widgets.dart';
import '../../../widgets/premium/reward_countdown_bar.dart';
import '../../../widgets/premium/quit_game_dialog.dart';
import '../../../widgets/translated_names.dart';
import '../../ads/providers/ads_provider.dart';
import '../../ads/providers/ad_config_provider.dart';
import '../../auth/providers/user_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../tournaments/providers/tournament_provider.dart';
import '../../tournaments/widgets/tournament_result_summary.dart';
import '../providers/continental_provider.dart';
import '../../../core/localization/app_localization.dart';

class ContinentalQuizScreen extends StatefulWidget {
  final String continentId;
  final String countryId;
  final String category;

  const ContinentalQuizScreen({
    super.key,
    required this.continentId,
    required this.countryId,
    required this.category,
  });

  @override
  State<ContinentalQuizScreen> createState() => _ContinentalQuizScreenState();
}

class _ContinentalQuizScreenState extends State<ContinentalQuizScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  late ContinentalProvider _provider;
  bool _resultHandled = false;

  @override
  void initState() {
    super.initState();
    SoundService().playGameplayMusic();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    _fadeController.forward();

    _provider = ContinentalProvider(
      repository: context.read<QuestionRepository>(),
    );
    _provider.selectContinentById(widget.continentId);
    _provider.selectCountryById(widget.countryId);
    _provider.selectCategory(widget.category);

    // Chargement initial (une fois — initState ne s'exécute qu'une fois).
    // NOTE: `_resultHandled` ne doit PAS être touché ici, sinon le
    // bloc de résultat (une fois par partie) ne s'exécute jamais à la
    // première partie (bug corrigé : stats + sons de fin ignorés).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _provider.loadQuestions(limit: 15, language: context.read<SettingsProvider>().language);
    });
  }

  @override
  void dispose() {
    SoundService().playMenuMusic();
    _provider.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _provider,
      child: Consumer<ContinentalProvider>(
        builder: (context, provider, _) {
          if (provider.state == ContinentalState.finished) {
            return _buildResultScreen(context, provider);
          }

          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, result) {
              if (!didPop) _showQuitDialog(context, provider);
            },
            child: Scaffold(
              backgroundColor: Colors.black,
              body: Stack(
                children: [
                  // Background glow
                  _buildBackground(provider),
                  // Floating particles (decorative)
                  ..._buildParticles(),
                  // Timer bar
                  _buildTimerBar(provider),
                  // Main content
                  SafeArea(
                    child: provider.state == ContinentalState.loading
                      ? _buildLoading()
                      : _buildQuizContent(context, provider),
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
                        if (context.mounted) context.pop();
                      },
                      onTimeout: () {
                        provider.reset();
                        context.read<TournamentProvider>().endGameSession();
                        if (context.mounted) context.pop();
                      },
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

  Widget _buildBackground(ContinentalProvider provider) {
    Color glowColor;
    if (provider.state == ContinentalState.answered) {
      glowColor = provider.isCorrect
          ? const Color(0xFF003712)
          : const Color(0xFF370008);
    } else {
      glowColor = const Color(0xFF001E64);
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
        const Offset(26, 50),
        const Offset(280, 88),
        const Offset(18, 168),
        const Offset(240, 210),
        const Offset(22, 430),
        const Offset(250, 350),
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

  Widget _buildTimerBar(ContinentalProvider provider) {
    final total = provider.currentQuestion?.timeLimitSeconds ?? 30;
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
                    : [const Color(0xFF00D4FF), const Color(0xFF4169E1)],
              ),
              boxShadow: [
                BoxShadow(
                  color:
                      (isLow
                              ? const Color(0xFFFF2D55)
                              : const Color(0xFF00D4FF))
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

  Widget _buildLoading() {
    final loc = AppLocalization.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: AppColors.gold),
          const SizedBox(height: 16),
          Text(
            loc.translate('loading_questions'),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuizContent(BuildContext context, ContinentalProvider provider) {
    final loc = AppLocalization.of(context);
    final lang = context.read<SettingsProvider>().language;
    final question = provider.currentQuestion;
    if (question == null) return const SizedBox();
    final qText = question.getText(lang);
    final qOptions = question.getOptions(lang);

    final labels = ['A', 'B', 'C', 'D'];

    return FadeTransition(
      opacity: _fadeAnimation,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(
          children: [
            const SizedBox(height: 8),
            _buildTopBar(provider),
            const SizedBox(height: 12),
            ProgressDots(
              totalQuestions: provider.totalQuestions,
              currentIndex: provider.currentIndex,
              states: List.generate(
                provider.currentIndex,
                (i) => i < provider.currentIndex
                    ? DotState.correct
                    : DotState.upcoming,
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    TranslatedNames(
                      names: [_categoryDisplayName()],
                      builder: (context, tr) {
                        final label = _categoryDisplayName();
                        return GlassmorphismCard(
                          categoryBadge: question.difficulty == 1
                              ? loc.translate('difficulty_easy')
                              : question.difficulty == 2
                                  ? loc.translate('difficulty_medium')
                                  : loc.translate('difficulty_hard'),
                          categoryLabel: tr[label] ?? label,
                          accentColor: const Color(0xFF00D4FF),
                          watermarkNumber: '${provider.currentIndex + 1}',
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (question.imageUrl != null) ...[
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.network(
                                    question.imageUrl!,
                                    height: 150,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) =>
                                        const SizedBox.shrink(),
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ],
                              Text(
                                qText,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  height: 1.55,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: CircularTimer(
                        secondsRemaining: provider.timeRemaining,
                        totalSeconds: question.timeLimitSeconds,
                        isWarning: provider.timeRemaining <= 5,
                      ),
                    ),
                    const SizedBox(height: 16),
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
                      } else if (index == provider.selectedAnswerIndex) {
                        state = HexButtonState.selected;
                      } else {
                        state = HexButtonState.defaultState;
                      }

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: HexagonalButton(
                          label: labels[index],
                          text: qOptions[index],
                          state: state,
                          showCorrectLabel:
                              provider.isAnswered &&
                              index == question.correctIndex &&
                              !provider.isCorrect,
                          onTap: provider.isAnswered
                              ? null
                              : () {
                                  provider.answerQuestion(index);
                                  if (index == question.correctIndex) {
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
                      FeedbackBar(
                        isCorrect: provider.isCorrect,
                        correctAnswer: qOptions[question.correctIndex],
                        explanation: question.getExplanation(lang),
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
                        ? const LinearGradient(
                            colors: [Color(0xFF059669), Color(0xFF00FF88)],
                          )
                        : const LinearGradient(
                            colors: [Color(0xFF00D4FF), Color(0xFF4169E1)],
                          ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color:
                            (provider.isLastQuestion
                                    ? const Color(0xFF00FF88)
                                    : const Color(0xFF00D4FF))
                                .withValues(alpha: 0.28),
                        blurRadius: 24,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      provider.isLastQuestion
                          ? loc.translate('continue_to_results')
                          : loc.translate('next_question_arrow'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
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
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(ContinentalProvider provider) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Close button
        GestureDetector(
          onTap: () => _showQuitDialog(context, provider),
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
        // Question info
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
            Text(
              '⭐ ${provider.score} pts',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Color(0xFFFFD700),
              ),
            ),
          ],
        ),
        // Country flag
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Center(
            child: Text(
              provider.selectedCountry?.flagEmoji ?? '🌍',
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ),
      ],
    );
  }

  String _getCategoryName(String categoryId) {
    final parts = categoryId.split('_');
    if (parts.length >= 2) {
      return '${parts[1][0].toUpperCase()}${parts[1].substring(1)}';
    }
    return categoryId;
  }

  /// Nom d'affichage FR de la catégorie (ContinentalCategories), repli sur
  /// le nom dérivé de l'identifiant.
  String _categoryDisplayName() {
    final list = ContinentalCategories.categoriesByCountry[widget.countryId];
    if (list != null) {
      for (final c in list) {
        if (c.id == widget.category) return c.name;
      }
    }
    return _getCategoryName(widget.category);
  }

  void _showQuitDialog(BuildContext context, ContinentalProvider provider) {
    QuitGameDialog.show(
      context: context,
      currentIndex: provider.currentIndex,
      totalQuestions: provider.totalQuestions,
      onContinue: () => Navigator.pop(context),
      onQuit: () {
        Navigator.pop(context);
        provider.reset();
        context.pop();
      },
    );
  }

  Widget _buildResultScreen(
    BuildContext context,
    ContinentalProvider provider,
  ) {
    final loc = AppLocalization.of(context);
    final results = provider.getResults();
    final accuracy = results['accuracy'] as double;
    final isGood = accuracy >= 70;

    if (!_resultHandled) {
      _resultHandled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (isGood) {
          SoundService().playVictory();
        } else {
          SoundService().playDefeat();
        }
        // Mettre à jour le score du tournoi si applicable
        context.read<UserProvider>().updateAfterGame(
          score: results['score'] as int,
          xpEarned: results['xpEarned'] as int,
          coinsEarned: results['coinsEarned'] as int,
          accuracy: accuracy,
          responseTime: (results['averageResponseTime'] as int).toDouble(),
          isWin: isGood,
          mode: 'continental',
          correctAnswers: results['correctAnswers'] as int,
          totalQuestions: results['totalQuestions'] as int,
          difficulty: results['difficulty'] as int? ?? 1,
        );
        context.read<TournamentProvider>().updateScoreForCurrentMode(
          mode: 'continental',
          score: results['score'] as int,
          correctAnswers: results['correctAnswers'] as int,
          totalQuestions: results['totalQuestions'] as int,
          context: context,
        );
        // Interstitial en fin de partie (compteur géré par AdsProvider).
        context.read<AdsProvider>().onGameCompleted();
        context.read<AdsProvider>().showInterstitialIfNeeded(
              frequency: context.read<AdConfigProvider>().interstitialFrequency,
            );
      });
    }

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

    final continentName = provider.selectedContinent?.name ?? '';
    final countryName = provider.selectedCountry?.name ?? '';

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.3),
                radius: 1.2,
                colors: [
                  const Color(0xFF4169E1).withValues(alpha: 0.18),
                  const Color(0xFF00D4FF).withValues(alpha: 0.05),
                  Colors.black,
                ],
              ),
            ),
          ),
          SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      const SizedBox(height: 32),
                      _buildResultTrophy(isGood),
                      const SizedBox(height: 20),
                      _buildResultTitle(title),
                      const SizedBox(height: 6),
                      TranslatedNames(
                        names: [continentName, countryName],
                        builder: (context, tr) => Text(
                          '${tr[continentName] ?? continentName} · ${tr[countryName] ?? countryName}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.35),
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      _buildResultScoreDisplay(context, provider),
                      const SizedBox(height: 24),
                      _buildResultStatsGrid(context, provider),
                      const SizedBox(height: 24),
                      TournamentResultSummary(
                        mode: 'continental',
                        score: results['score'] as int,
                        correctAnswers: results['correctAnswers'] as int,
                        totalQuestions: results['totalQuestions'] as int,
                      ),
                      const SizedBox(height: 24),
                    ]),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  sliver: SliverToBoxAdapter(
                    child: _buildResultActions(context, provider),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultTrophy(bool isGood) {
    final Color glowColor = isGood
        ? const Color(0xFFFFD700)
        : const Color(0xFFE53935);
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
                    color: glowColor.withValues(alpha: 0.35),
                    blurRadius: 50,
                    spreadRadius: 10,
                  ),
                  BoxShadow(
                    color: glowColor.withValues(alpha: 0.15),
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
                    glowColor.withValues(alpha: 0.3),
                    glowColor.withValues(alpha: 0.05),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(
                  color: glowColor.withValues(alpha: 0.2),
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

  Widget _buildResultTitle(String title) {
    return Text(
      title,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w900,
        letterSpacing: 3,
        foreground: Paint()
          ..shader = const LinearGradient(
            colors: [AppColors.gold, AppColors.goldLight, AppColors.gold],
          ).createShader(const Rect.fromLTWH(0, 0, 200, 40)),
      ),
    );
  }

  Widget _buildResultScoreDisplay(BuildContext context, ContinentalProvider provider) {
    final loc = AppLocalization.of(context);
    final results = provider.getResults();
    return Column(
      children: [
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [AppColors.gold, AppColors.goldLight, AppColors.gold],
          ).createShader(bounds),
          child: Text(
            '${results['score']}',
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
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
            letterSpacing: 4,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildRewardBadge(
              Icons.star_rounded,
              '+${results['xpEarned']} XP',
              AppColors.gold,
            ),
            const SizedBox(width: 16),
            _buildRewardBadge(
              Icons.monetization_on_rounded,
              '+${results['coinsEarned']}',
              AppColors.warning,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRewardBadge(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.15),
            color.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildCoinIcon(icon, color, 18),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultStatsGrid(BuildContext context, ContinentalProvider provider) {
    final loc = AppLocalization.of(context);
    final results = provider.getResults();
    final total = results['totalQuestions'] as int;
    final correct = results['correctAnswers'] as int;
    final wrong = total - correct;
    return Row(
      children: [
        Expanded(
          child: _buildResultStat(
            value: '$correct',
            label: loc.translate('ok_label'),
            color: AppColors.success,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildResultStat(
            value: '$wrong',
            label: loc.translate('wrong_label'),
            color: AppColors.error,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildResultStat(
            value: '${results['accuracy'].round()}%',
            label: loc.translate('precision_label'),
            color: AppColors.accentBlue,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildResultStat(
            value: '${results['averageResponseTime']}s',
            label: loc.translate('time_label'),
            color: const Color(0xFFFFA726),
          ),
        ),
      ],
    );
  }

  Widget _buildResultStat({
    required String value,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.12),
            color.withValues(alpha: 0.04),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: Colors.white.withValues(alpha: 0.4),
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultActions(
    BuildContext context,
    ContinentalProvider provider,
  ) {
    final loc = AppLocalization.of(context);
    return Column(
      children: [
        GestureDetector(
          onTap: () {
            _resultHandled = false;
            provider.reset();
            provider.loadQuestions(limit: 15, language: context.read<SettingsProvider>().language);
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.gold, AppColors.goldDark],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: 0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Center(
              child: Text(
                loc.translate('replay'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Colors.black,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () {
            provider.reset();
            context.read<TournamentProvider>().endGameSession();
            context.pop();
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: Text(
                loc.translate('back'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white.withValues(alpha: 0.5),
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
