import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/config/backend_mode.dart';
import '../../../core/services/cloud_functions_service.dart';
import '../../../core/services/question_translation_service.dart';
import '../../../models/question_model.dart';
import '../../../models/continent_model.dart';
import '../../../models/country_model.dart';
import '../../../repositories/question_repository.dart';

enum ContinentalState { idle, loading, playing, answered, finished }

class ContinentalProvider extends ChangeNotifier {
  final QuestionRepository _repository;
  final CloudFunctionsService _cloudFunctions;

  ContinentalProvider({
    QuestionRepository? repository,
    CloudFunctionsService? cloudFunctions,
  })  : _repository = repository ?? MockQuestionRepository(),
        _cloudFunctions = cloudFunctions ?? CloudFunctionsService();

  ContinentalState _state = ContinentalState.idle;
  ContinentModel? _selectedContinent;
  CountryModel? _selectedCountry;
  String? _selectedCategoryId;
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

  ContinentalState get state => _state;
  ContinentModel? get selectedContinent => _selectedContinent;
  CountryModel? get selectedCountry => _selectedCountry;
  String? get selectedCategoryId => _selectedCategoryId;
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

  List<CountryModel> getCountriesForContinent() {
    if (_selectedContinent == null) return [];
    return ContinentalCountries.getCountriesForContinent(_selectedContinent!.id);
  }

  List<ContinentalCategory> getCategoriesForCountry() {
    if (_selectedCountry == null) return [];
    return ContinentalCategories.getCategoriesForCountry(_selectedCountry!.id);
  }

  void selectContinent(ContinentModel continent) {
    _selectedContinent = continent;
    notifyListeners();
  }

  void selectContinentById(String continentId) {
    _selectedContinent = ContinentModel.allContinents.firstWhere(
      (c) => c.id == continentId,
      orElse: () => ContinentModel.allContinents.first,
    );
    notifyListeners();
  }

  void selectCountry(CountryModel country) {
    _selectedCountry = country;
    notifyListeners();
  }

  void selectCountryById(String countryId) {
    _selectedCountry = ContinentalCountries.getCountryById(countryId);
    notifyListeners();
  }

  void selectCategory(String categoryId) {
    _selectedCategoryId = categoryId;
    notifyListeners();
  }

  Future<void> loadQuestions({int limit = 15, String language = 'fr'}) async {
    if (_selectedCountry == null || _selectedCategoryId == null) return;

    _state = ContinentalState.loading;
    notifyListeners();

    try {
      // Strict : uniquement la catégorie sélectionnée (jamais tout le pays,
      // pour éviter le mélange de catégories entre elles).
      List<QuestionModel> loaded = await _repository.getQuestionsByCategory(_selectedCategoryId ?? '');

      final random = Random();
      loaded.shuffle(random);

      _questions = loaded.take(limit).map((q) {
        final options = List<String>.from(q.options);
        final correctAnswer = options[q.correctIndex];
        options.shuffle(random);
        final newCorrectIndex = options.indexOf(correctAnswer);
        return q.copyWith(
          options: options,
          correctIndex: newCorrectIndex,
        );
      }).toList();

      // Translate questions if needed
      if (language != 'fr') {
        _questions = await QuestionTranslationService().translateQuestions(
          questions: _questions,
          targetLang: language,
        );
      }

      if (_questions.isEmpty) {
        _state = ContinentalState.idle;
        notifyListeners();
        return;
      }

      _state = ContinentalState.playing;
      _startTimer();
    } catch (e) {
      debugPrint('[ContinentalProvider] Erreur loadQuestions: $e');
      _state = ContinentalState.idle;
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

      int baseXp = 15;
      if (question.difficulty == 2) baseXp += 5;
      if (question.difficulty == 3) baseXp += 10;
      _xpEarned += baseXp;
      _coinsEarned += 8;

      int baseScore = 150;
      if (question.difficulty == 2) baseScore = 200;
      if (question.difficulty == 3) baseScore = 300;
      _score += baseScore;
    } else {
      _isCorrect = false;
    }

    _state = ContinentalState.answered;
    notifyListeners();
  }

  void nextQuestion() {
    if (isLastQuestion) {
      _state = ContinentalState.finished;
      _timer?.cancel();
      unawaited(_submitGameSession());
    } else {
      _currentIndex++;
      _selectedAnswerIndex = null;
      _isCorrect = false;
      _state = ContinentalState.playing;
      _startTimer();
    }
    notifyListeners();
  }

  /// Permet de continuer après une mauvaise réponse (réinitialise l'état réponse).
  void continueAfterWrongAnswer() {
    _selectedAnswerIndex = null;
    _isCorrect = false;
    _state = ContinentalState.playing;
    _startTimer();
    notifyListeners();
  }

  Map<String, dynamic> getResults() {
    return {
      'mode': 'continental',
      'score': _score,
      'totalQuestions': _questions.length,
      'correctAnswers': _correctAnswers,
      'accuracy': accuracy,
      'xpEarned': _xpEarned,
      'coinsEarned': _coinsEarned,
      'averageResponseTime': averageResponseTime,
      'difficulty': maxDifficulty,
      'continent': _selectedContinent?.name ?? '',
      'country': _selectedCountry?.name ?? '',
      'category': _selectedCategoryId ?? '',
    };
  }

  Future<void> _submitGameSession() async {
    if (!kServerProgressEnabled) return; // CF non déployées (billing)
    try {
      await _cloudFunctions.submitGameSession(
        mode: 'continental',
        category: _selectedCategoryId ?? '',
        score: _score,
        totalQuestions: _questions.length,
        correctAnswers: _correctAnswers,
      );
    } catch (e) {
      CloudFunctionsService.logFailure('submitGameSession.continental', e);
    }
  }

  void reset() {
    _timer?.cancel();
    _state = ContinentalState.idle;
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
    _questionStartTime = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
