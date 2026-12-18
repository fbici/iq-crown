import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/config/backend_mode.dart';
import '../../../core/services/cloud_functions_service.dart';
import '../../../core/services/question_translation_service.dart';
import '../../../models/question_model.dart';
import '../../../repositories/question_repository.dart';

enum QuizState { idle, loading, playing, answered, finished }

class QuizProvider extends ChangeNotifier {
  final QuestionRepository _repository;
  final CloudFunctionsService _cloudFunctions;

  QuizProvider({
    QuestionRepository? repository,
    CloudFunctionsService? cloudFunctions,
  })  : _repository = repository ?? MockQuestionRepository(),
        _cloudFunctions = cloudFunctions ?? CloudFunctionsService();

  QuizState _state = QuizState.idle;
  bool _loadFailed = false;
  List<QuestionModel> _questions = [];
  int _currentIndex = 0;
  int _score = 0;
  int _correctAnswers = 0;
  int _xpEarned = 0;
  int _coinsEarned = 0;
  int? _selectedAnswerIndex;
  bool _isCorrect = false;
  int _timeRemaining = 30;
  Timer? _timer;
  DateTime? _questionStartTime;
  final List<int> _responseTimes = [];
  final List<Map<String, dynamic>> _questionResults = [];

  QuizState get state => _state;

  /// Vrai uniquement si le CHARGEMENT a échoué (ou aucune question).
  /// Permet d'afficher l'écran d'erreur sans confondre avec reset()
  /// qui remet l'état à idle lors d'une sortie de quiz (quit/timeout).
  bool get loadFailed => _loadFailed;
  List<QuestionModel> get questions => _questions;
  int get currentIndex => _currentIndex;
  int get score => _score;
  int get correctAnswers => _correctAnswers;
  int get xpEarned => _xpEarned;
  int get coinsEarned => _coinsEarned;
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
  int get averageResponseTime => _responseTimes.isNotEmpty
      ? (_responseTimes.reduce((a, b) => a + b) / _responseTimes.length).round()
      : 0;
  int get maxDifficulty => _questions.isEmpty
      ? 1
      : _questions.map((q) => q.difficulty).reduce(max);

  Future<void> loadQuestions(String category, {int limit = 10, String language = 'fr'}) async {
    _state = QuizState.loading;
    _loadFailed = false;
    notifyListeners();

    try {
      List<QuestionModel> loaded;
      if (category.isEmpty) {
        loaded = await _repository.getAllQuestions();
      } else {
        loaded = await _repository.getQuestionsByCategory(category);
      }

      final random = Random();
      loaded.shuffle(random);

      _questions = loaded.take(limit).map((q) {
        final options = List<String>.from(q.options);
        // Question malformée (correctIndex hors bornes) : on la passe
        // telle quelle, elle sera retirée par le .where ci-dessous —
        // une seule mauvaise question ne doit pas faire échouer toute
        // la partie (audit P2-8).
        if (q.correctIndex < 0 || q.correctIndex >= options.length) {
          return q;
        }
        // On mémorise la bonne réponse PAR INDEX avant shuffle, puis on
        // la réinsère à une position aléatoire : options.indexOf() ren-
        // verrait la 1re occurrence en cas de doublon et noterait faux
        // un choix pourtant identique (audit P2-9).
        final correctAnswer = options.removeAt(q.correctIndex);
        options.shuffle(random);
        final newCorrectIndex = random.nextInt(options.length + 1);
        options.insert(newCorrectIndex, correctAnswer);
        return q.copyWith(
          options: options,
          correctIndex: newCorrectIndex,
        );
      }).where((q) => q.correctIndex >= 0 && q.correctIndex < q.options.length).toList();

      if (_questions.isEmpty) {
        _loadFailed = true;
        _state = QuizState.idle;
        notifyListeners();
        return;
      }

      // Translate questions if needed
      if (language != 'fr') {
        _questions = await QuestionTranslationService().translateQuestions(
          questions: _questions,
          targetLang: language,
        );
      }

      _state = QuizState.playing;
      _startTimer();
    } catch (e) {
      debugPrint('[QuizProvider] Erreur loadQuestions: $e');
      _loadFailed = true;
      _state = QuizState.idle;
    }
    notifyListeners();
  }

  void _startTimer() {
    _timer?.cancel();
    _timeRemaining = currentQuestion?.timeLimitSeconds ?? 30;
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
      _responseTimes
          .add(DateTime.now().difference(_questionStartTime!).inSeconds);
    }

    if (selectedIndex == question.correctIndex) {
      _isCorrect = true;
      _correctAnswers++;

      int baseXp = 10;
      if (question.difficulty == 3) baseXp += 5;
      _xpEarned += baseXp;
      _coinsEarned += 5;

      int baseScore = 100;
      if (question.difficulty == 2) baseScore = 150;
      if (question.difficulty == 3) baseScore = 200;
      _score += baseScore;
    } else {
      _isCorrect = false;
    }

    // Revue de questions (écran résultat) : upsert par index pour
    // gérer la reprise après pub rewarded (continueAfterWrongAnswer).
    final entry = <String, dynamic>{
      '_index': _currentIndex,
      'question': question.text,
      'correct': selectedIndex == question.correctIndex,
      'skipped': selectedIndex == -1,
    };
    final existingIdx =
        _questionResults.indexWhere((e) => e['_index'] == _currentIndex);
    if (existingIdx >= 0) {
      _questionResults[existingIdx] = entry;
    } else {
      _questionResults.add(entry);
    }

    _state = QuizState.answered;
    notifyListeners();
  }

  void nextQuestion() {
    if (isLastQuestion) {
      _state = QuizState.finished;
      _timer?.cancel();
      unawaited(_submitGameSession());
    } else {
      _currentIndex++;
      _selectedAnswerIndex = null;
      _isCorrect = false;
      _state = QuizState.playing;
      _startTimer();
    }
    notifyListeners();
  }

  /// Continue après une mauvaise réponse grâce à une pub rewarded.
  void continueAfterWrongAnswer() {
    if (_selectedAnswerIndex == null) return;
    _selectedAnswerIndex = null;
    _isCorrect = false;
    _state = QuizState.playing;
    _startTimer();
    notifyListeners();
  }

  Map<String, dynamic> getResults() {
    // Meilleure série de bonnes réponses (recalculée : une réponse
    // peut être remplacée après une pub rewarded).
    int bestStreak = 0;
    int currentStreak = 0;
    for (final e in _questionResults) {
      if (e['correct'] == true) {
        currentStreak++;
        if (currentStreak > bestStreak) bestStreak = currentStreak;
      } else {
        currentStreak = 0;
      }
    }

    return {
      'mode': 'quiz',
      'score': _score,
      'totalQuestions': _questions.length,
      'correctAnswers': _correctAnswers,
      'accuracy': accuracy,
      'xpEarned': _xpEarned,
      'coinsEarned': _coinsEarned,
      'averageResponseTime': averageResponseTime,
      'difficulty': maxDifficulty,
      'streak': bestStreak,
      'questionResults': List<Map<String, dynamic>>.from(_questionResults),
    };
  }

  Future<void> _submitGameSession() async {
    if (!kServerProgressEnabled) return; // CF non déployées (billing)
    try {
      await _cloudFunctions.submitGameSession(
        mode: 'quiz',
        category: _questions.isNotEmpty ? _questions.first.category : '',
        score: _score,
        totalQuestions: _questions.length,
        correctAnswers: _correctAnswers,
      );
    } catch (e) {
      CloudFunctionsService.logFailure('submitGameSession.quiz', e);
    }
  }

  void reset() {
    _timer?.cancel();
    _state = QuizState.idle;
    _loadFailed = false;
    _questions = [];
    _currentIndex = 0;
    _score = 0;
    _correctAnswers = 0;
    _xpEarned = 0;
    _coinsEarned = 0;
    _selectedAnswerIndex = null;
    _isCorrect = false;
    _timeRemaining = 30;
    _responseTimes.clear();
    _questionResults.clear();
    _questionStartTime = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
