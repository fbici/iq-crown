import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/config/backend_mode.dart';
import '../../../core/services/cloud_functions_service.dart';
import '../../../core/services/question_translation_service.dart';
import '../../../models/question_model.dart';
import '../../../repositories/question_repository.dart';

enum MillionaireState { idle, loading, playing, answered, won, lost }

class MillionaireProvider extends ChangeNotifier {
  final QuestionRepository _repository;
  final CloudFunctionsService _cloudFunctions;

  MillionaireProvider({
    QuestionRepository? repository,
    CloudFunctionsService? cloudFunctions,
  })  : _repository = repository ?? MockQuestionRepository(),
        _cloudFunctions = cloudFunctions ?? CloudFunctionsService();

  MillionaireState _state = MillionaireState.idle;
  List<QuestionModel> _questions = [];
  int _currentLevel = 0;
  int _securePrize = 0;
  int? _selectedAnswerIndex;
  bool _isCorrect = false;
  bool _showResult = false;

  bool _fiftyFiftyUsed = false;
  bool _phoneUsed = false;
  bool _audienceUsed = false;
  List<bool> _fiftyFiftyEliminated = [];
  Map<int, int>? _audienceVotes;
  int? _phoneSuggestion;

  static const List<int> prizeScale = [
    0, 100, 200, 300, 500, 1000,
    2000, 4000, 8000, 16000, 32000,
    64000, 125000, 250000, 500000, 1000000,
  ];

  static const List<String> prizeLabels = [
    '', '100', '200', '300', '500', '1 000',
    '2 000', '4 000', '8 000', '16 000', '32 000',
    '64 000', '125 000', '250 000', '500 000', '1 000 000',
  ];

  static const int totalQuestions = 15;
  static const int checkpoint1 = 5;
  static const int checkpoint2 = 10;

  MillionaireState get state => _state;
  List<QuestionModel> get questions => _questions;
  int get currentLevel => _currentLevel;
  int get currentPrize => prizeScale[_currentLevel];
  int get nextPrize =>
      _currentLevel < totalQuestions ? prizeScale[_currentLevel + 1] : 0;
  int get securePrize => _securePrize;
  int get xpEarned => _securePrize ~/ 10;
  int get coinsEarned => _securePrize ~/ 20;
  QuestionModel? get currentQuestion =>
      _questions.isNotEmpty && _currentLevel < _questions.length
          ? _questions[_currentLevel]
          : null;
  int? get selectedAnswerIndex => _selectedAnswerIndex;
  bool get isCorrect => _isCorrect;
  bool get showResult => _showResult;
  bool get fiftyFiftyUsed => _fiftyFiftyUsed;
  bool get phoneUsed => _phoneUsed;
  bool get audienceUsed => _audienceUsed;
  List<bool> get fiftyFiftyEliminated => _fiftyFiftyEliminated;
  Map<int, int>? get audienceVotes => _audienceVotes;
  int? get phoneSuggestion => _phoneSuggestion;
  bool get isLastQuestion => _currentLevel >= totalQuestions - 1;

  // Seuils alignés sur la répartition 3 faciles / 5 moyennes / 7 difficiles.
  static const int easyEnd = 3;
  static const int mediumEnd = 8;

  String get difficultyLabel {
    if (_currentLevel < easyEnd) return 'FACILE';
    if (_currentLevel < mediumEnd) return 'MOYEN';
    return 'DIFFICILE';
  }

  Color get difficultyColor {
    if (_currentLevel < easyEnd) return const Color(0xFF4CAF50);
    if (_currentLevel < mediumEnd) return const Color(0xFFFFA726);
    return const Color(0xFFE53935);
  }

  Future<void> startGame({String language = 'fr'}) async {
    _state = MillionaireState.loading;
    notifyListeners();

    try {
      // Query only the difficulties we need from Firestore (fast).
      // Questions de base uniquement (hors continentales) : filtre countryId.
      final easy = (await _repository.getQuestionsByDifficulty(1))
          .where((q) => q.countryId == null)
          .toList();
      final medium = (await _repository.getQuestionsByDifficulty(2))
          .where((q) => q.countryId == null)
          .toList();
      final hard = (await _repository.getQuestionsByDifficulty(3))
          .where((q) => q.countryId == null)
          .toList();
      final random = Random();

      easy.shuffle(random);
      medium.shuffle(random);
      hard.shuffle(random);

      // Aucune question en double (dé-doublonnage strict par id).
      final seen = <String>{};
      List<QuestionModel> takeFrom(List<QuestionModel> pool, int count) {
        final result = <QuestionModel>[];
        for (final q in pool) {
          if (result.length >= count) break;
          if (seen.add(q.id)) result.add(_shuffleOptions(q));
        }
        return result;
      }

      // Répartition orientée vers la difficulté : 3 faciles, 5 moyennes, 7 difficiles.
      _questions = [
        ...takeFrom(easy, 3),
        ...takeFrom(medium, 5),
        ...takeFrom(hard, 7),
      ];

      if (_questions.length < totalQuestions) {
        final allAvailable = [...easy, ...medium, ...hard];
        final remaining = allAvailable
            .where((q) => seen.add(q.id))
            .toList()
          ..shuffle(random);
        while (_questions.length < totalQuestions && remaining.isNotEmpty) {
          _questions.add(_shuffleOptions(remaining.removeLast()));
        }
      }

      _questions = _questions.take(totalQuestions).toList();

      // Translate questions if needed
      if (language != 'fr') {
        _questions = await QuestionTranslationService().translateQuestions(
          questions: _questions,
          targetLang: language,
        );
      }

      _currentLevel = 0;
      _securePrize = 0;
      _selectedAnswerIndex = null;
      _isCorrect = false;
      _showResult = false;
      _fiftyFiftyUsed = false;
      _phoneUsed = false;
      _audienceUsed = false;
      _fiftyFiftyEliminated = List.filled(4, false);
      _audienceVotes = null;
      _phoneSuggestion = null;
      _state = MillionaireState.playing;
    } catch (e) {
      debugPrint('[MillionaireProvider] Erreur startGame: $e');
      _state = MillionaireState.idle;
    }
    notifyListeners();
  }

  QuestionModel _shuffleOptions(QuestionModel q) {
    final random = Random();
    final options = List<String>.from(q.options);
    final correctAnswer = options[q.correctIndex];
    options.shuffle(random);
    final newCorrectIndex = options.indexOf(correctAnswer);
    return q.copyWith(options: options, correctIndex: newCorrectIndex);
  }

  void answerQuestion(int selectedIndex) {
    if (_selectedAnswerIndex != null || _state != MillionaireState.playing) {
      return;
    }

    _selectedAnswerIndex = selectedIndex;
    final question = currentQuestion!;
    _isCorrect = selectedIndex == question.correctIndex;
    _showResult = true;
    _state = MillionaireState.answered;
    notifyListeners();
  }

  void nextQuestion() {
    if (!_isCorrect) {
      unawaited(_submitGameSession());
      _state = MillionaireState.lost;
      _showResult = false;
      _currentLevel = 0;
      _selectedAnswerIndex = null;
      _fiftyFiftyEliminated = List.filled(4, false);
      _audienceVotes = null;
      _phoneSuggestion = null;
      notifyListeners();
      return;
    }

    _currentLevel++;

    if (_currentLevel == checkpoint1 || _currentLevel == checkpoint2) {
      _securePrize = prizeScale[_currentLevel];
    }

    if (_currentLevel >= totalQuestions) {
      _securePrize = prizeScale[totalQuestions];
      _state = MillionaireState.won;
      _showResult = true;
      _selectedAnswerIndex = null;
      _fiftyFiftyEliminated = List.filled(4, false);
      _audienceVotes = null;
      _phoneSuggestion = null;
      unawaited(_submitGameSession());
      notifyListeners();
      return;
    }

    _selectedAnswerIndex = null;
    _isCorrect = false;
    _showResult = false;
    _fiftyFiftyEliminated = List.filled(4, false);
    _audienceVotes = null;
    _phoneSuggestion = null;
    _state = MillionaireState.playing;
    notifyListeners();
  }

  /// Continue après une mauvaise réponse grâce à une pub rewarded.
  void continueAfterWrongAnswer() {
    _selectedAnswerIndex = null;
    _isCorrect = false;
    _showResult = false;
    _fiftyFiftyEliminated = List.filled(4, false);
    _audienceVotes = null;
    _phoneSuggestion = null;
    _state = MillionaireState.playing;
    notifyListeners();
  }

  void useFiftyFifty() {
    if (_fiftyFiftyUsed || _state != MillionaireState.playing) return;

    _fiftyFiftyUsed = true;
    final question = currentQuestion!;
    final random = Random();

    final wrongIndices = <int>[];
    for (int i = 0; i < question.options.length; i++) {
      if (i != question.correctIndex) wrongIndices.add(i);
    }
    wrongIndices.shuffle(random);
    final toRemove = wrongIndices.take(2).toList();

    _fiftyFiftyEliminated = List.filled(4, false);
    for (final idx in toRemove) {
      _fiftyFiftyEliminated[idx] = true;
    }
    notifyListeners();
  }

  void usePhone() {
    if (_phoneUsed || _state != MillionaireState.playing) return;

    _phoneUsed = true;
    final question = currentQuestion!;
    final random = Random();

    if (random.nextDouble() < 0.8) {
      _phoneSuggestion = question.correctIndex;
    } else {
      final wrongIndices = <int>[];
      for (int i = 0; i < question.options.length; i++) {
        if (i != question.correctIndex) wrongIndices.add(i);
      }
      wrongIndices.shuffle(random);
      _phoneSuggestion = wrongIndices.first;
    }
    notifyListeners();
  }

  void useAudience() {
    if (_audienceUsed || _state != MillionaireState.playing) return;

    _audienceUsed = true;
    final question = currentQuestion!;
    final random = Random();

    int correctShare = 30 + random.nextInt(40);
    int remaining = 100 - correctShare;

    final wrongIndices = <int>[];
    for (int i = 0; i < question.options.length; i++) {
      if (i != question.correctIndex) wrongIndices.add(i);
    }
    wrongIndices.shuffle(random);

    _audienceVotes = {question.correctIndex: correctShare};
    final votes = _audienceVotes!;
    for (int i = 0; i < wrongIndices.length; i++) {
      if (i == wrongIndices.length - 1) {
        votes[wrongIndices[i]] = remaining;
      } else {
        final share = remaining > 0 ? random.nextInt(remaining) : 0;
        votes[wrongIndices[i]] = share;
        remaining -= share;
      }
    }
    notifyListeners();
  }

  void quitGame() {
    unawaited(_submitGameSession());
    _state = MillionaireState.lost;
    _showResult = false;
    notifyListeners();
  }

  Future<void> _submitGameSession() async {
    if (!kServerProgressEnabled) return; // CF non déployées (billing)
    try {
      await _cloudFunctions.submitGameSession(
        mode: 'millionaire',
        category: 'millionaire',
        score: _securePrize,
        totalQuestions: totalQuestions,
        correctAnswers: _currentLevel,
      );
    } catch (e) {
      CloudFunctionsService.logFailure('submitGameSession.millionaire', e);
    }
  }

  void reset() {
    _state = MillionaireState.idle;
    _questions = [];
    _currentLevel = 0;
    _securePrize = 0;
    _selectedAnswerIndex = null;
    _isCorrect = false;
    _showResult = false;
    _fiftyFiftyUsed = false;
    _phoneUsed = false;
    _audienceUsed = false;
    _fiftyFiftyEliminated = List.filled(4, false);
    _audienceVotes = null;
    _phoneSuggestion = null;
    notifyListeners();
  }
}
