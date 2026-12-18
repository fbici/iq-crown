import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/services/sound_service.dart';
import '../../../models/category_model.dart';
import '../../../repositories/category_repository.dart';
import '../../../repositories/question_repository.dart';
import '../../../widgets/premium/premium_widgets.dart';
import '../../../widgets/premium/reward_countdown_bar.dart';
import '../../../widgets/premium/quit_game_dialog.dart';
import '../../../widgets/translated_names.dart';
import '../../ads/providers/ads_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../tournaments/providers/tournament_provider.dart';
import '../providers/quiz_provider.dart';
import 'quiz_result_screen.dart';
import '../../../core/localization/app_localization.dart';

class QuizScreen extends StatefulWidget {
  final String category;
  const QuizScreen({super.key, required this.category});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> with SingleTickerProviderStateMixin {
  late final QuizProvider _quizProvider;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  List<CategoryModel> _categories = [];

  @override
  void initState() {
    super.initState();
    SoundService().playGameplayMusic();
    _fadeController = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
    _fadeAnimation = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _fadeController.forward();
    final repo = context.read<QuestionRepository>();
    _quizProvider = QuizProvider(repository: repo);
    final lang = context.read<SettingsProvider>().language;
    _quizProvider.loadQuestions(widget.category, language: lang);
    _loadCategoryName();
  }

  /// Charge le nom d'affichage FR de la catégorie (cache mémoire/Hive).
  Future<void> _loadCategoryName() async {
    try {
      final categories =
          await context.read<CategoryRepository>().getAllCategories();
      if (mounted) setState(() => _categories = categories);
    } catch (e) {
      debugPrint('[QuizScreen] catégories indisponibles: $e');
    }
  }

  /// Nom FR réel de la catégorie, ou null tant qu'il n'est pas chargé.
  String? get _realCategoryName {
    for (final c in _categories) {
      if (c.id == widget.category) return c.name;
    }
    return null;
  }

  @override
  void dispose() {
    SoundService().playMenuMusic();
    _quizProvider.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _quizProvider,
      child: Consumer<QuizProvider>(
        builder: (context, provider, _) {
          if (provider.state == QuizState.loading) return _buildLoading();
          if (provider.state == QuizState.finished)
            return QuizResultScreen(
              results: provider.getResults(),
              onReplay: () {
                provider.reset();
                final lang = context.read<SettingsProvider>().language;
                provider.loadQuestions(widget.category, language: lang);
              },
            );
          // idle = soit un échec de chargement (erreur), soit un reset de
          // sortie (quit/timeout) → on ne montre l'erreur QUE si le
          // chargement a réellement échoué, sinon écran neutre pendant
          // la transition de pop (fix « Aucune question disponible »).
          if (provider.state == QuizState.idle) {
            return provider.loadFailed ? _buildError() : _buildLoading();
          }
          return _buildQuiz(context, provider);
        },
      ),
    );
  }

  Widget _buildLoading() {
    final loc = AppLocalization.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: AppColors.gold),
            const SizedBox(height: AppSizes.md),
            Text(
              loc.translate('loading_questions'),
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    final loc = AppLocalization.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: AppColors.error, size: 48),
            const SizedBox(height: AppSizes.md),
            Text(loc.translate('no_questions'), style: const TextStyle(color: Colors.white, fontSize: AppSizes.fontLg)),
            const SizedBox(height: AppSizes.lg),
            ElevatedButton(onPressed: () => context.pop(), child: Text(loc.translate('back'))),
          ],
        ),
      ),
    );
  }

  Widget _buildQuiz(BuildContext context, QuizProvider provider) {
    final loc = AppLocalization.of(context);
    final lang = context.read<SettingsProvider>().language;
    final question = provider.currentQuestion!;
    final qText = question.getText(lang);
    final qOptions = question.getOptions(lang);
    final labels = ['A', 'B', 'C', 'D'];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _showQuitDialog(provider);
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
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
                  const SizedBox(height: 12),
                  ProgressDots(totalQuestions: provider.totalQuestions, currentIndex: provider.currentIndex),
                  const SizedBox(height: 14),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          TranslatedNames(
                            names: _realCategoryName == null
                                ? const []
                                : [_realCategoryName!],
                            builder: (context, tr) {
                              final realName = _realCategoryName;
                              final label = realName != null
                                  ? (tr[realName] ?? realName)
                                  : _getCategoryName(widget.category);
                              return GlassmorphismCard(
                                categoryBadge: question.difficulty == 1 ? loc.translate('difficulty_easy') : question.difficulty == 2 ? loc.translate('difficulty_medium') : loc.translate('difficulty_hard'),
                                categoryLabel: label,
                                accentColor: AppColors.accentBlue,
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
                                    Text(qText, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white, height: 1.55)),
                                  ],
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          Center(child: CircularTimer(secondsRemaining: provider.timeRemaining, totalSeconds: question.timeLimitSeconds, isWarning: provider.timeRemaining <= 5)),
                          const SizedBox(height: 16),
                          ...List.generate(qOptions.length, (index) {
                            HexButtonState state;
                            if (provider.isAnswered) {
                              if (index == provider.selectedAnswerIndex) {
                                state = provider.isCorrect ? HexButtonState.correct : HexButtonState.wrong;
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
                                showCorrectLabel: provider.isAnswered && index == question.correctIndex && !provider.isCorrect,
                                onTap: provider.isAnswered ? null : () {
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
                              ? const LinearGradient(colors: [Color(0xFF059669), Color(0xFF00FF88)])
                              : const LinearGradient(colors: [Color(0xFF00D4FF), Color(0xFF4169E1)]),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [BoxShadow(color: (provider.isLastQuestion ? const Color(0xFF00FF88) : const Color(0xFF00D4FF)).withValues(alpha: 0.28), blurRadius: 24)],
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
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(loc.translate('tap_answer'), style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.13), letterSpacing: 0.6)),
                    ),
                ],
              ),
            ),
          ),
          // ── Overlay countdown quand mauvaise réponse ──
          // (le widget reste invisible pendant revealDelay: le joueur
          // voit d'abord sa réponse en rouge et la bonne en vert)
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
                  context.read<TournamentProvider>().endGameSession();
                  provider.reset();
                  context.pop();
                },
                onTimeout: () {
                  context.read<TournamentProvider>().endGameSession();
                  provider.reset();
                  if (context.mounted) context.pop();
                },
              ),
            ),
        ],
      ),
    ),
    );
  }

  Widget _buildBackground(QuizProvider provider) {
    Color glowColor = provider.state == QuizState.answered
        ? (provider.isCorrect ? const Color(0xFF003712) : const Color(0xFF370008))
        : const Color(0xFF001E64);
    return Container(decoration: BoxDecoration(gradient: RadialGradient(center: const Alignment(0, -0.3), radius: 1.2, colors: [glowColor.withValues(alpha: 0.42), Colors.black])));
  }

  List<Widget> _buildParticles() {
    return List.generate(6, (index) {
      final positions = [const Offset(26, 50), const Offset(280, 88), const Offset(18, 168), const Offset(240, 210), const Offset(22, 430), const Offset(250, 350)];
      return Positioned(left: positions[index].dx, top: positions[index].dy, child: Container(width: 2 + (index % 3).toDouble(), height: 2 + (index % 3).toDouble(), decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.2 + (index % 3) * 0.05))));
    });
  }

  Widget _buildTimerBar(QuizProvider provider) {
    final total = provider.currentQuestion?.timeLimitSeconds ?? 30;
    final progress = total > 0 ? provider.timeRemaining / total : 0.0;
    final isLow = provider.timeRemaining <= 5;
    return Positioned(
      top: 0, left: 0, right: 0, height: 3,
      child: Container(
        color: Colors.white.withValues(alpha: 0.05),
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: progress,
          child: Container(decoration: BoxDecoration(
            gradient: LinearGradient(colors: isLow ? [const Color(0xFFFF2D55), const Color(0xFFCC0033)] : [const Color(0xFF00D4FF), const Color(0xFF4169E1)]),
            boxShadow: [BoxShadow(color: (isLow ? const Color(0xFFFF2D55) : const Color(0xFF00D4FF)).withValues(alpha: 0.5), blurRadius: 8)],
          )),
        ),
      ),
    );
  }

  Widget _buildTopBar(QuizProvider provider) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        GestureDetector(onTap: () => _showQuitDialog(provider), child: Container(width: 32, height: 32, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(9), border: Border.all(color: Colors.white.withValues(alpha: 0.08))), child: const Icon(Icons.close, color: Colors.white38, size: 18))),
        Column(children: [
          Text('Q ${provider.currentIndex + 1} / ${provider.totalQuestions}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white.withValues(alpha: 0.4))),
          const SizedBox(height: 2),
          Text('⭐ ${provider.score} pts', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFFFFD700))),
        ]),
        Container(width: 32, height: 32, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(9), border: Border.all(color: Colors.white.withValues(alpha: 0.08))), child: const Icon(Icons.quiz, color: Colors.white38, size: 18)),
      ],
    );
  }

  String _getCategoryName(String categoryId) {
    final parts = categoryId.split('_');
    if (parts.length >= 2) return '${parts.last[0].toUpperCase()}${parts.last.substring(1)}';
    return categoryId;
  }

  void _showQuitDialog(QuizProvider provider) {
    QuitGameDialog.show(
      context: context,
      currentIndex: provider.currentIndex,
      totalQuestions: provider.totalQuestions,
      onContinue: () => Navigator.pop(context),
      onQuit: () {
        Navigator.pop(context);
        context.read<TournamentProvider>().endGameSession();
        provider.reset();
        context.pop();
      },
    );
  }
}
