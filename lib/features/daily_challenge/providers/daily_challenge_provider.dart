import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import '../../../core/config/backend_mode.dart';
import '../../../models/question_model.dart';
import '../../../repositories/question_repository.dart';
import '../../../core/services/cloud_functions_service.dart';
import '../../../core/services/question_translation_service.dart';
import '../../../core/services/storage_service.dart';
import '../../auth/providers/user_provider.dart';

enum DailyChallengeState { idle, loading, playing, answered, finished }

class DailyChallengeProvider extends ChangeNotifier {
  final QuestionRepository _repository;
  final UserProvider _userProvider;
  final StorageService _storage;
  final CloudFunctionsService _cloudFunctions;

  DailyChallengeProvider({
    QuestionRepository? repository,
    required UserProvider userProvider,
    StorageService? storage,
    CloudFunctionsService? cloudFunctions,
  })  : _repository = repository ?? MockQuestionRepository(),
        _userProvider = userProvider,
        _storage = storage ?? StorageService(),
        _cloudFunctions = cloudFunctions ?? CloudFunctionsService();

  DailyChallengeState _state = DailyChallengeState.idle;
  List<QuestionModel> _questions = [];
  int _currentIndex = 0;
  int _score = 0;
  int _correctAnswers = 0;
  int? _selectedAnswerIndex;
  bool _isCorrect = false;
  int _timeRemaining = 20;
  Timer? _timer;
  DateTime? _questionStartTime;

  String _lastCompletedDate = '';
  int _todayBestScore = 0;
  int _dailyChallengesCompleted = 0;
  int _currentStreak = 0;
  int _bestStreak = 0;

  DailyChallengeState get state => _state;
  List<QuestionModel> get questions => _questions;
  int get currentIndex => _currentIndex;
  int get score => _score;
  int get correctAnswers => _correctAnswers;
  int? get selectedAnswerIndex => _selectedAnswerIndex;
  bool get isCorrect => _isCorrect;
  int get timeRemaining => _timeRemaining;
  bool get isAnswered => _selectedAnswerIndex != null;
  bool get isLastQuestion => _currentIndex >= _questions.length - 1;
  int get totalQuestions => _questions.length;
  QuestionModel? get currentQuestion =>
      _questions.isNotEmpty ? _questions[_currentIndex] : null;
  double get accuracy =>
      _questions.isNotEmpty ? (_correctAnswers / _questions.length) * 100 : 0;

  String get lastCompletedDate => _lastCompletedDate;
  int get todayBestScore => _todayBestScore;
  int get dailyChallengesCompleted => _dailyChallengesCompleted;
  int get currentStreak => _currentStreak;
  int get bestStreak => _bestStreak;

  bool get isCompletedToday {
    final today = _getDateString(DateTime.now());
    return _lastCompletedDate == today;
  }

  String _getDateString(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  String get todayFormatted {
    final now = DateTime.now();
    final months = [
      '', 'Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin',
      'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre'
    ];
    return '${now.day} ${months[now.month]} ${now.year}';
  }

  Future<void> initialize() async {
    _lastCompletedDate = await _storage.getString('daily_last_completed') ?? '';
    _todayBestScore = await _storage.getInt('daily_best_score_${_getDateString(DateTime.now())}');
    _dailyChallengesCompleted = await _storage.getInt('daily_completed_total');
    _currentStreak = await _storage.getInt('daily_current_streak');
    _bestStreak = await _storage.getInt('daily_best_streak');

    final today = _getDateString(DateTime.now());
    if (_lastCompletedDate != today) {
      final yesterday = _getDateString(DateTime.now().subtract(const Duration(days: 1)));
      if (_lastCompletedDate != yesterday) {
        _currentStreak = 0;
      }
    }

    notifyListeners();
  }

  Future<void> startChallenge({String language = 'fr'}) async {
    _state = DailyChallengeState.loading;
    notifyListeners();

    try {
      // Only load a limited pool — daily challenge only needs 15 questions
      List<QuestionModel> pool;
      try {
        final snapshot = await FirebaseFirestore.instance
            .collection('questions')
            .limit(500)
            .get();
        pool = snapshot.docs.map((doc) {
          final data = doc.data();
          data['id'] = doc.id;
          return QuestionModel.fromMap(data);
        }).toList();
      } catch (e) {
        pool = await _repository.getAllQuestions();
      }

      final seed = await _getSeed();
      final random = Random(seed);

      final shuffled = List<QuestionModel>.from(pool)..shuffle(random);

      _questions = shuffled.take(15).map((q) {
        final options = List<String>.from(q.options);
        final correctAnswer = options[q.correctIndex];
        options.shuffle(random);
        final newCorrectIndex = options.indexOf(correctAnswer);
        return q.copyWith(options: options, correctIndex: newCorrectIndex, timeLimitSeconds: 20);
      }).toList();

      // Translate questions if needed
      if (language != 'fr') {
        _questions = await QuestionTranslationService().translateQuestions(
          questions: _questions,
          targetLang: language,
        );
      }

      _currentIndex = 0;
      _score = 0;
      _correctAnswers = 0;
      _selectedAnswerIndex = null;
      _isCorrect = false;

      _state = DailyChallengeState.playing;
      _startTimer();
    } catch (e) {
      debugPrint('[DailyChallengeProvider] Erreur startChallenge: $e');
      _state = DailyChallengeState.idle;
    }
    notifyListeners();
  }

  Future<int> _getSeed() async {
    // Mode serveur : seed signé par la CF getDailyChallenge.
    // MODE INTÉRIMAIRE (CF non déployées) : seed local déterministe
    // (même jour → mêmes questions pour tous, anti-anticipation de
    // base — completable côté serveur à l'ouverture du billing).
    if (!kServerProgressEnabled) {
      final now = DateTime.now();
      return now.year * 10000 + now.month * 100 + now.day;
    }
    try {
      final challenge = await _cloudFunctions.getDailyChallenge();
      return challenge.seed;
    } catch (e) {
      CloudFunctionsService.logFailure('getDailyChallenge', e);
      final now = DateTime.now();
      return now.year * 10000 + now.month * 100 + now.day;
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timeRemaining = 20;
    _questionStartTime = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeRemaining > 0) {
        _timeRemaining--;
        notifyListeners();
      } else {
        _timer?.cancel();
        answerQuestion(-1);
      }
    });
  }

  void answerQuestion(int selectedIndex) {
    if (_selectedAnswerIndex != null) return;
    _timer?.cancel();

    _selectedAnswerIndex = selectedIndex;
    final question = currentQuestion!;

    if (_questionStartTime != null) {
      // Record response time (unused but kept for future Firebase sync)
    }

    if (selectedIndex == question.correctIndex) {
      _isCorrect = true;
      _correctAnswers++;

      int baseXp = 10;
      if (question.difficulty == 3) baseXp += 5;
      _score += baseXp;

      int baseScore = 100;
      if (question.difficulty == 2) baseScore = 150;
      if (question.difficulty == 3) baseScore = 200;
      _score += baseScore;
    } else {
      _isCorrect = false;
    }

    _state = DailyChallengeState.answered;
    notifyListeners();
  }

  void nextQuestion() {
    if (isLastQuestion) {
      _state = DailyChallengeState.finished;
      _timer?.cancel();
    } else {
      _currentIndex++;
      _selectedAnswerIndex = null;
      _isCorrect = false;
      _state = DailyChallengeState.playing;
      _startTimer();
    }
    notifyListeners();
  }

  /// Continue après une mauvaise réponse grâce à une pub rewarded.
  void continueAfterWrongAnswer() {
    _selectedAnswerIndex = null;
    _isCorrect = false;
    _state = DailyChallengeState.playing;
    _startTimer();
    notifyListeners();
  }

  double get streakMultiplier {
    if (_currentStreak >= 7) return 2.0;
    if (_currentStreak >= 5) return 1.75;
    if (_currentStreak >= 3) return 1.5;
    if (_currentStreak >= 1) return 1.25;
    return 1.0;
  }

  Future<Map<String, dynamic>> completeChallenge() async {
    final user = _userProvider.user;
    if (user == null) return {};

    final today = _getDateString(DateTime.now());
    final isFirstCompletion = _lastCompletedDate != today;

    int xpEarned = 0;
    int coinsEarned = 0;

    if (isFirstCompletion) {
      final yesterday = _getDateString(DateTime.now().subtract(const Duration(days: 1)));
      final wasYesterday = _lastCompletedDate == yesterday;
      final wasEmpty = _lastCompletedDate.isEmpty;

      if (wasYesterday || wasEmpty) {
        _currentStreak++;
      } else {
        _currentStreak = 1;
      }

      final multiplier = streakMultiplier;
      xpEarned = (150 * multiplier).round();
      coinsEarned = (75 * multiplier).round();

      if (_score > _todayBestScore) {
        _todayBestScore = _score;
        await _storage.saveInt('daily_best_score_$today', _score);
      }

      _lastCompletedDate = today;
      await _storage.saveString('daily_last_completed', today);

      _dailyChallengesCompleted++;
      await _storage.saveInt('daily_completed_total', _dailyChallengesCompleted);

      await _storage.saveInt('daily_current_streak', _currentStreak);

      if (_currentStreak > _bestStreak) {
        _bestStreak = _currentStreak;
        await _storage.saveInt('daily_best_streak', _bestStreak);
      }
    }

    notifyListeners();
    unawaited(_submitGameSession());

    return {
      'score': _score,
      'correctAnswers': _correctAnswers,
      'totalQuestions': _questions.length,
      'xpEarned': xpEarned,
      'coinsEarned': coinsEarned,
      'isFirstCompletion': isFirstCompletion,
      'currentStreak': _currentStreak,
      'bestStreak': _bestStreak,
      'todayBestScore': _todayBestScore,
      'streakMultiplier': streakMultiplier,
    };
  }

  Future<void> _submitGameSession() async {
    if (!kServerProgressEnabled) return; // CF non déployées (billing)
    try {
      await _cloudFunctions.submitGameSession(
        mode: 'daily',
        category: 'daily_challenge',
        score: _score,
        totalQuestions: _questions.length,
        correctAnswers: _correctAnswers,
      );
    } catch (e) {
      CloudFunctionsService.logFailure('submitGameSession.daily', e);
    }
  }

  void reset() {
    _timer?.cancel();
    _state = DailyChallengeState.idle;
    _questions = [];
    _currentIndex = 0;
    _score = 0;
    _correctAnswers = 0;
    _selectedAnswerIndex = null;
    _isCorrect = false;
    _timeRemaining = 20;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
