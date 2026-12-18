import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/services/sound_service.dart';
import '../../../repositories/question_repository.dart';
import '../../../widgets/premium/premium_widgets.dart';
import '../../../widgets/premium/reward_countdown_bar.dart';
import '../../../widgets/premium/quit_game_dialog.dart';
import '../../achievements/providers/achievement_provider.dart';
import '../../ads/providers/ads_provider.dart';
import '../../ads/providers/ad_config_provider.dart';
import '../../auth/providers/user_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../tournaments/providers/tournament_provider.dart';
import '../../tournaments/widgets/tournament_result_summary.dart';
import '../providers/millionaire_provider.dart';
import '../../../core/localization/app_localization.dart';

class MillionaireScreen extends StatefulWidget {
  const MillionaireScreen({super.key});

  @override
  State<MillionaireScreen> createState() => _MillionaireScreenState();
}

class _MillionaireScreenState extends State<MillionaireScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;
  late Animation<double> _scaleAnim;
  late MillionaireProvider _provider;
  bool _endHandled = false;

  @override
  void initState() {
    super.initState();
    SoundService().playGameplayMusic();
    _provider = MillionaireProvider(repository: context.read<QuestionRepository>());
    _animController = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeIn);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _scaleAnim = Tween<double>(begin: 0.8, end: 1.0)
        .animate(CurvedAnimation(parent: _animController, curve: Curves.elasticOut));
    _animController.forward();
  }

  @override
  void dispose() {
    SoundService().playMenuMusic();
    _animController.dispose();
    _provider.dispose();
    super.dispose();
  }

  void _playTransition() {
    _animController.reset();
    _animController.forward();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalization.of(context);
    return ChangeNotifierProvider.value(
      value: _provider,
      child: Consumer<MillionaireProvider>(
        builder: (context, provider, _) {
          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, result) {
              if (!didPop) _showQuitDialog(context, provider);
            },
            child: Scaffold(
            backgroundColor: Colors.black,
            body: Stack(
              children: [
                _buildBackground(),
                ..._buildParticles(),
                SafeArea(
                  child: Column(
                    children: [
                      _buildTopBar(context, provider),
                      Expanded(child: _buildBody(context, provider)),
                    ],
                  ),
                ),
                // ── Overlay countdown quand mauvaise réponse ──
                // (invisible pendant revealDelay: réponse rouge/vert d'abord)
                if (provider.showResult && !provider.isCorrect)
                  Positioned.fill(
                    child: RewardCountdownBar(
                      onWatch: () async {
                        final adsProvider = context.read<AdsProvider>();
                        final watched = await adsProvider.showRewarded(
                          onRewardEarned: () {
                            provider.continueAfterWrongAnswer();
                            _playTransition();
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
                        // Défaite : écran GAME OVER (récompenses attribuées
                        // par _awardGameEnd) au lieu d'un retour silencieux.
                        provider.quitGame();
                        _playTransition();
                      },
                      onTimeout: () {
                        provider.quitGame();
                        _playTransition();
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

  // ══════════════════════════════════════════════════════════════════
  // BACKGROUND & PARTICLES
  // ══════════════════════════════════════════════════════════════════

  Widget _buildBackground() {
    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.3),
          radius: 1.2,
          colors: [
            const Color(0xFF1A237E).withValues(alpha: 0.15),
            const Color(0xFFFFD700).withValues(alpha: 0.05),
            Colors.black,
          ],
        ),
      ),
    );
  }

  List<Widget> _buildParticles() {
    return List.generate(6, (i) {
      final positions = [
        const Offset(26, 50), const Offset(280, 88), const Offset(18, 168),
        const Offset(240, 210), const Offset(22, 430), const Offset(250, 350),
      ];
      return Positioned(
        left: positions[i].dx, top: positions[i].dy,
        child: Container(
          width: 2 + (i % 3).toDouble(), height: 2 + (i % 3).toDouble(),
          decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.15 + (i % 3) * 0.05)),
        ),
      );
    });
  }

  // ══════════════════════════════════════════════════════════════════
  // TOP BAR
  // ══════════════════════════════════════════════════════════════════

  Widget _buildTopBar(BuildContext context, MillionaireProvider provider) {
    final loc = AppLocalization.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => _showQuitDialog(context, provider),
            child: Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              child: const Icon(Icons.close, color: Colors.white38, size: 18),
            ),
          ),
          if (provider.state == MillionaireState.playing || provider.state == MillionaireState.answered)
            Column(
              children: [
                Text(
                  'Q ${provider.currentLevel + 1} / 15',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white.withValues(alpha: 0.4)),
                ),
                const SizedBox(height: 2),
                Text(
                  '💰 ${MillionaireProvider.prizeLabels[provider.currentLevel + 1]}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFFFFD700)),
                ),
              ],
            )
          else
            Text(
              loc.translate('millionaire'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFFFFD700)),
            ),
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: const Icon(Icons.attach_money, color: Colors.white38, size: 18),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // BODY ROUTER
  // ══════════════════════════════════════════════════════════════════

  Widget _buildBody(BuildContext context, MillionaireProvider provider) {
    switch (provider.state) {
      case MillionaireState.idle: return _buildStartScreen(context, provider);
      case MillionaireState.loading: return _buildLoadingScreen();
      case MillionaireState.playing:
      case MillionaireState.answered: return _buildGameScreen(context, provider);
      case MillionaireState.won: return _buildWinScreen(context, provider);
      case MillionaireState.lost: return _buildLoseScreen(context, provider);
    }
  }

  // ══════════════════════════════════════════════════════════════════
  // START SCREEN
  // ══════════════════════════════════════════════════════════════════

  Widget _buildStartScreen(BuildContext context, MillionaireProvider provider) {
    final loc = AppLocalization.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ScaleTransition(
            scale: _scaleAnim,
            child: SizedBox(
              width: 120, height: 120,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(width: 120, height: 120, decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: AppColors.gold.withValues(alpha: 0.35), blurRadius: 50, spreadRadius: 10)])),
                  Container(width: 110, height: 110, decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [AppColors.gold.withValues(alpha: 0.3), AppColors.gold.withValues(alpha: 0.05)]), border: Border.all(color: AppColors.gold.withValues(alpha: 0.2), width: 2))),
                  Container(width: 90, height: 90, decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(colors: [AppColors.backgroundCard, AppColors.backgroundLight]), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 5))]), child: const Icon(Icons.emoji_events_rounded, color: AppColors.gold, size: 44)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 28),
          Text(loc.translate('millionaire_title'), textAlign: TextAlign.center, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.gold, letterSpacing: 3, height: 1.2)),
          const SizedBox(height: 8),
          Text(loc.translate('millionaire_subtitle'), style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.4))),
          const SizedBox(height: 12),
          _buildDifficultyPreview(context),
          const SizedBox(height: 32),
          GestureDetector(
            onTap: () async { final lang = context.read<SettingsProvider>().language; await provider.startGame(language: lang); _playTransition(); },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.gold, AppColors.goldDark]),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: AppColors.gold.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 6))],
              ),
              child: Text(loc.translate('start_quiz'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0A0E21), letterSpacing: 2)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDifficultyPreview(BuildContext context) {
    final loc = AppLocalization.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildDiffChip('Q1-3', loc.translate('easy'), const Color(0xFF4CAF50)),
        const SizedBox(width: 8),
        _buildDiffChip('Q4-8', loc.translate('medium'), const Color(0xFFFFA726)),
        const SizedBox(width: 8),
        _buildDiffChip('Q9-15', loc.translate('hard'), const Color(0xFFE53935)),
      ],
    );
  }

  Widget _buildDiffChip(String range, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text('$range $label', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: color)),
    );
  }

  Widget _buildLoadingScreen() {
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

  // ══════════════════════════════════════════════════════════════════
  // GAME SCREEN
  // ══════════════════════════════════════════════════════════════════

  Widget _buildGameScreen(BuildContext context, MillionaireProvider provider) {
    return FadeTransition(
      opacity: _fadeAnim,
      child: SlideTransition(
        position: _slideAnim,
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Column(
                        children: [
                          _buildQuestionCard(provider),
                          const SizedBox(height: 12),
                          _buildAnswerGrid(context, provider),
                          if (provider.showResult) ...[
                            const SizedBox(height: 12),
                            _buildResultFeedback(provider),
                          ],
                        ],
                      ),
                    ),
                  ),
                  // Lifelines + Next button are fixed at bottom
                  _buildLifelines(context, provider),
                  if (provider.showResult && provider.isCorrect) ...[
                    const SizedBox(height: 4),
                    _buildNextButton(context, provider),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
            _buildPrizeLadder(provider),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // QUESTION CARD (GLASSMORPHISM)
  // ══════════════════════════════════════════════════════════════════

  Widget _buildQuestionCard(MillionaireProvider provider) {
    final question = provider.currentQuestion;
    if (question == null) return const SizedBox.shrink();
    final lang = context.read<SettingsProvider>().language;
    final loc = AppLocalization.of(context);
    final difficultyKey = provider.currentLevel < MillionaireProvider.easyEnd
        ? 'easy'
        : provider.currentLevel < MillionaireProvider.mediumEnd
            ? 'medium'
            : 'hard';

    return GlassmorphismCard(
      categoryBadge: loc.translate(difficultyKey),
      categoryLabel: '${loc.translate('question_number')} ${provider.currentLevel + 1}/15',
      accentColor: const Color(0xFF1A237E),
      watermarkNumber: '${provider.currentLevel + 1}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (question.imageUrl != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                question.imageUrl!,
                height: 140,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            question.getText(lang),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white, height: 1.5),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // ANSWER GRID (HEXAGONAL)
  // ══════════════════════════════════════════════════════════════════

  Widget _buildAnswerGrid(BuildContext context, MillionaireProvider provider) {
    final question = provider.currentQuestion;
    if (question == null) return const SizedBox.shrink();
    final lang = context.read<SettingsProvider>().language;
    final qOptions = question.getOptions(lang);
    final labels = ['A', 'B', 'C', 'D'];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: List.generate(qOptions.length, (index) {
          HexButtonState state;
          if (provider.fiftyFiftyEliminated.isNotEmpty && provider.fiftyFiftyEliminated[index]) {
            state = HexButtonState.dimmed;
          } else if (provider.showResult) {
            if (index == question.correctIndex) state = HexButtonState.correct;
            else if (provider.selectedAnswerIndex == index) state = HexButtonState.wrong;
            else state = HexButtonState.dimmed;
          } else {
            state = HexButtonState.defaultState;
          }

          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: HexagonalButton(
              label: labels[index],
              text: qOptions[index],
              state: state,
              showCorrectLabel: provider.showResult && index == question.correctIndex && provider.selectedAnswerIndex != index,
              onTap: provider.showResult ? null : () {
                provider.answerQuestion(index);
                if (index == question.correctIndex) SoundService().playCorrect();
                else SoundService().playWrong();
                _playTransition();
              },
            ),
          );
        }),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // RESULT FEEDBACK
  // ══════════════════════════════════════════════════════════════════

  Widget _buildResultFeedback(MillionaireProvider provider) {
    final lang = context.read<SettingsProvider>().language;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: FeedbackBar(
        isCorrect: provider.isCorrect,
        correctAnswer: provider.currentQuestion!.getOptions(lang)[provider.currentQuestion!.correctIndex],
        explanation: provider.currentQuestion!.getExplanation(lang),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // NEXT BUTTON
  // ══════════════════════════════════════════════════════════════════

  Widget _buildNextButton(BuildContext context, MillionaireProvider provider) {
    final loc = AppLocalization.of(context);
    if (!provider.isCorrect) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: GestureDetector(
        onTap: () { provider.nextQuestion(); _playTransition(); },
        child: Container(
          width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [AppColors.gold, AppColors.goldDark]),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [BoxShadow(color: AppColors.gold.withValues(alpha: 0.3), blurRadius: 20)],
          ),
          child: Center(
            child: Text(
              provider.isLastQuestion ? loc.translate('see_results') : loc.translate('next_question_arrow'),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0A0E21)),
            ),
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // LIFELINES
  // ══════════════════════════════════════════════════════════════════

  Widget _buildLifelines(BuildContext context, MillionaireProvider provider) {
    final loc = AppLocalization.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildLifelineBtn('50:50', Icons.close, provider.fiftyFiftyUsed, () => provider.useFiftyFifty()),
          _buildLifelineBtn(loc.translate('phone_friend'), Icons.phone, provider.phoneUsed, () => provider.usePhone(),
            suggestion: provider.phoneSuggestion != null ? provider.currentQuestion?.options[provider.phoneSuggestion!] : null),
          _buildLifelineBtn(loc.translate('ask_public'), Icons.people, provider.audienceUsed, () => provider.useAudience(),
            votes: provider.audienceVotes, question: provider.currentQuestion),
        ],
      ),
    );
  }

  Widget _buildLifelineBtn(String label, IconData icon, bool used, VoidCallback onTap, {String? suggestion, Map<int, int>? votes, dynamic question}) {
    return GestureDetector(
      onTap: used ? null : onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: used ? Colors.white.withValues(alpha: 0.03) : const Color(0xFF1A237E).withValues(alpha: 0.3),
              border: Border.all(color: used ? Colors.white.withValues(alpha: 0.1) : const Color(0xFF42A5F5).withValues(alpha: 0.3)),
            ),
            child: Icon(icon, color: used ? Colors.white24 : const Color(0xFF42A5F5), size: 18),
          ),
          const SizedBox(height: 3),
          Text(label, style: TextStyle(fontSize: 9, color: used ? Colors.white24 : Colors.white54)),
          if (suggestion != null)
            Container(
              margin: const EdgeInsets.only(top: 3),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: AppColors.gold.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(4)),
              child: Text(suggestion, style: TextStyle(fontSize: 8, color: AppColors.gold, fontWeight: FontWeight.w700)),
            ),
          if (votes != null && question != null)
            Container(
              margin: const EdgeInsets.only(top: 3), padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.03), borderRadius: BorderRadius.circular(4), border: Border.all(color: Colors.white.withValues(alpha: 0.08))),
              child: Column(children: List.generate(4, (i) {
                final pct = votes[i] ?? 0;
                return Row(children: [
                  SizedBox(width: 8, child: Text(String.fromCharCode(65 + i), style: TextStyle(fontSize: 7, color: i == question.correctIndex ? const Color(0xFF00FF88) : Colors.white38))),
                  const SizedBox(width: 2),
                  Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(2), child: LinearProgressIndicator(value: pct / 100, minHeight: 3, backgroundColor: Colors.white.withValues(alpha: 0.05), valueColor: AlwaysStoppedAnimation(i == question.correctIndex ? const Color(0xFF00FF88) : const Color(0xFF42A5F5))))),
                  const SizedBox(width: 2),
                  SizedBox(width: 16, child: Text('$pct%', style: TextStyle(fontSize: 7, color: Colors.white38))),
                ]);
              })),
            ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // PRIZE LADDER
  // ══════════════════════════════════════════════════════════════════

  Widget _buildPrizeLadder(MillionaireProvider provider) {
    return Container(
      width: 72,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.02),
        border: Border(left: BorderSide(color: Colors.white.withValues(alpha: 0.06))),
      ),
      child: ListView.builder(
        reverse: true, padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: MillionaireProvider.prizeLabels.length - 1,
        itemBuilder: (context, index) {
          final level = index + 1;
          final isActive = level == provider.currentLevel + 1;
          final isPast = level <= provider.currentLevel;
          final isCheckpoint = level == MillionaireProvider.checkpoint1 || level == MillionaireProvider.checkpoint2;
          final prize = MillionaireProvider.prizeLabels[level];

          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            decoration: BoxDecoration(
              color: isActive ? const Color(0xFFFFD700).withValues(alpha: 0.15) : isPast ? const Color(0xFF00FF88).withValues(alpha: 0.08) : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
              border: isActive ? Border.all(color: const Color(0xFFFFD700).withValues(alpha: 0.4)) : isCheckpoint ? Border.all(color: const Color(0xFFFFD700).withValues(alpha: 0.1)) : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isCheckpoint) ...[
                  Icon(Icons.shield, size: 7, color: AppColors.gold.withValues(alpha: 0.6)),
                  const SizedBox(width: 2),
                ],
                Text(prize, textAlign: TextAlign.center, style: TextStyle(
                  fontSize: 8,
                  fontWeight: isActive || isCheckpoint ? FontWeight.w800 : FontWeight.w500,
                  color: isActive ? AppColors.gold : isPast ? const Color(0xFF00FF88) : isCheckpoint ? AppColors.gold.withValues(alpha: 0.6) : Colors.white38,
                )),
              ],
            ),
          );
        },
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // WIN SCREEN
  // ══════════════════════════════════════════════════════════════════

  /// Interstitial en fin de partie (compteur géré par AdsProvider).
  void _showEndInterstitial(BuildContext context) {
    context.read<AdsProvider>().onGameCompleted();
    context.read<AdsProvider>().showInterstitialIfNeeded(
          frequency: context.read<AdConfigProvider>().interstitialFrequency,
        );
  }

  /// Attribue récompenses, stats et succès de fin de partie (victoire ou
  /// défaite). Appelé une seule fois par fin de partie : le garde-fou
  /// [_endHandled] est posé par l'écran avant le post-frame.
  void _awardGameEnd(BuildContext context, MillionaireProvider provider,
      {required bool isWin}) {
    final score = provider.securePrize;
    final correctAnswers = provider.currentLevel;
    const totalQuestions = MillionaireProvider.totalQuestions;
    final accuracy =
        totalQuestions > 0 ? (correctAnswers / totalQuestions) * 100 : 0.0;

    final userProvider = context.read<UserProvider>();
    final tournamentProvider = context.read<TournamentProvider>();
    final achievementProvider = context.read<AchievementProvider>();

    tournamentProvider.updateScoreForCurrentMode(
      mode: 'millionaire',
      score: score,
      correctAnswers: correctAnswers,
      totalQuestions: totalQuestions,
      context: context,
    );

    userProvider
        .updateAfterGame(
          score: score,
          xpEarned: provider.xpEarned,
          coinsEarned: provider.coinsEarned,
          accuracy: accuracy,
          responseTime: 0,
          isWin: isWin,
          mode: 'millionaire',
          correctAnswers: correctAnswers,
          totalQuestions: totalQuestions,
          difficulty: 3,
        )
        .then((_) => achievementProvider.checkAchievements(
              millionaireSecurePrize: score,
              millionaireLevel: correctAnswers,
            ))
        .catchError((Object e) {
      debugPrint('[MillionaireScreen] Erreur attribution récompenses: $e');
    });
  }

  Widget _buildWinScreen(BuildContext context, MillionaireProvider provider) {
    final loc = AppLocalization.of(context);
    if (!_endHandled) {
      _endHandled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        SoundService().playVictory();
        _awardGameEnd(context, provider, isWin: true);
        _showEndInterstitial(context);
      });
    }

    return FadeTransition(
      opacity: _fadeAnim,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildTrophyGlow(true),
              const SizedBox(height: 24),
              ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(colors: [AppColors.gold, AppColors.goldLight, AppColors.gold]).createShader(bounds),
                child: const Text('MILLIONAIRE', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 4)),
              ),
              const SizedBox(height: 8),
              Text(loc.translate('you_won'), textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: Colors.white.withValues(alpha: 0.5), height: 1.5)),
              const SizedBox(height: 24),
              _buildRewardCard(context, provider),
              const SizedBox(height: 24),
              TournamentResultSummary(
                mode: 'millionaire',
                score: provider.securePrize,
                correctAnswers: provider.currentLevel,
                totalQuestions: MillionaireProvider.totalQuestions,
              ),
              const SizedBox(height: 24),
              _buildActionBtns(context, provider, won: true),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // LOSE SCREEN
  // ══════════════════════════════════════════════════════════════════

  Widget _buildLoseScreen(BuildContext context, MillionaireProvider provider) {
    final loc = AppLocalization.of(context);
    if (!_endHandled) {
      _endHandled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        SoundService().playDefeat();
        _awardGameEnd(context, provider, isWin: false);
        _showEndInterstitial(context);
      });
    }

    return FadeTransition(
      opacity: _fadeAnim,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildTrophyGlow(false),
              const SizedBox(height: 24),
              Text(loc.translate('game_over'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.error, letterSpacing: 4)),
              const SizedBox(height: 8),
              Text(
                provider.securePrize > 0
                    ? '${loc.translate('secure_prize')}${MillionaireProvider.prizeLabels[MillionaireProvider.prizeScale.indexOf(provider.securePrize)]}'
                    : loc.translate('no_prize'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.white.withValues(alpha: 0.5), height: 1.5),
              ),
              const SizedBox(height: 24),
              _buildRewardCard(context, provider),
              const SizedBox(height: 24),
              TournamentResultSummary(
                mode: 'millionaire',
                score: provider.securePrize,
                correctAnswers: provider.currentLevel,
                totalQuestions: MillionaireProvider.totalQuestions,
              ),
              const SizedBox(height: 24),
              _buildActionBtns(context, provider, won: false),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // SHARED WIDGETS
  // ══════════════════════════════════════════════════════════════════

  Widget _buildTrophyGlow(bool isWin) {
    final color = isWin ? AppColors.gold : AppColors.error;
    return SizedBox(
      width: 140, height: 140,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(width: 140, height: 140, decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 50, spreadRadius: 10), BoxShadow(color: color.withValues(alpha: 0.15), blurRadius: 80, spreadRadius: 20)])),
          Container(width: 130, height: 130, decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [color.withValues(alpha: 0.3), color.withValues(alpha: 0.05)]), border: Border.all(color: color.withValues(alpha: 0.2), width: 2))),
          Container(width: 110, height: 110, decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(colors: [AppColors.backgroundCard, AppColors.backgroundLight]), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 5))]), child: Icon(isWin ? Icons.emoji_events_rounded : Icons.sentiment_dissatisfied_rounded, color: color, size: 52)),
        ],
      ),
    );
  }

  Widget _buildRewardCard(BuildContext context, MillionaireProvider provider) {
    final loc = AppLocalization.of(context);
    return Container(
      width: double.infinity, padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [const Color(0xFF00D4FF).withValues(alpha: 0.1), const Color(0xFF4169E1).withValues(alpha: 0.1)]),
        border: Border.all(color: const Color(0xFF00D4FF).withValues(alpha: 0.18)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _buildRewardRow(loc.translate('xp_bonus'), '+${provider.xpEarned}', Icons.star, AppColors.gold),
          const SizedBox(height: 8),
          _buildRewardRow(loc.translate('coins_bonus'), '+${provider.coinsEarned}', Icons.monetization_on_rounded, const Color(0xFFFFA726)),
          if (provider.securePrize > 0) ...[
            const SizedBox(height: 8),
            _buildRewardRow(loc.translate('prize_secured'), MillionaireProvider.prizeLabels[MillionaireProvider.prizeScale.indexOf(provider.securePrize)], Icons.shield, const Color(0xFF00FF88)),
          ],
        ],
      ),
    );
  }

  Widget _buildRewardRow(String label, String value, IconData icon, Color color) {
    return Row(
      children: [
        _buildCoinIcon(icon, color, 18),
        const SizedBox(width: 8),
        Text(label, style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.5))),
        const Spacer(),
        Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color)),
      ],
    );
  }

  Widget _buildActionBtns(BuildContext context, MillionaireProvider provider, {required bool won}) {
    final loc = AppLocalization.of(context);
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () {
              context.read<TournamentProvider>().endGameSession();
              provider.reset();
              Navigator.pop(context);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white.withValues(alpha: 0.08))),
              child: Center(child: Text(loc.translate('home_button'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white.withValues(alpha: 0.5)))),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: GestureDetector(
            onTap: () async { _endHandled = false; provider.reset(); final lang = context.read<SettingsProvider>().language; await provider.startGame(language: lang); _playTransition(); },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                gradient: won ? const LinearGradient(colors: [AppColors.gold, AppColors.goldDark]) : const LinearGradient(colors: [Color(0xFF42A5F5), Color(0xFF1A237E)]),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(child: Text(loc.translate('replay_button'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: won ? const Color(0xFF0A0E21) : Colors.white))),
            ),
          ),
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════
  // QUIT DIALOG
  // ══════════════════════════════════════════════════════════════════

  void _showQuitDialog(BuildContext context, MillionaireProvider provider) {
    final loc = AppLocalization.of(context);
    final secureLabel = provider.securePrize > 0
        ? MillionaireProvider.prizeLabels[MillionaireProvider.prizeScale.indexOf(provider.securePrize)]
        : null;

    QuitGameDialog.show(
      context: context,
      currentIndex: provider.currentLevel,
      totalQuestions: MillionaireProvider.totalQuestions,
      extraMessage: secureLabel != null
          ? '${loc.translate('keep_prize')}$secureLabel'
          : loc.translate('no_gain'),
      onContinue: () => Navigator.pop(context),
      onQuit: () {
        Navigator.pop(context);
        provider.quitGame();
        if (provider.securePrize > 0) {
          context.read<UserProvider>().updateAfterGame(
            score: provider.securePrize,
            xpEarned: provider.xpEarned,
            coinsEarned: provider.coinsEarned,
            accuracy: 0,
            responseTime: 0,
            isWin: false,
            mode: 'millionaire',
            correctAnswers: provider.currentLevel,
            totalQuestions: MillionaireProvider.totalQuestions,
            difficulty: 3,
          );
          context.read<TournamentProvider>().updateScoreForCurrentMode(
            mode: 'millionaire', score: provider.securePrize,
            correctAnswers: provider.currentLevel, totalQuestions: MillionaireProvider.totalQuestions,
            context: context,
          );
        }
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
