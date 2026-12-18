import 'package:flutter/material.dart';
import '../../../models/game_config_model.dart';
import '../../../repositories/firebase/game_config_repository.dart';

class GameConfigProvider extends ChangeNotifier {
  final GameConfigRepository _repository;

  GameConfigProvider({GameConfigRepository? repository})
      : _repository = repository ?? FirestoreGameConfigRepository();

  GameConfigModel _config = const GameConfigModel();
  bool _isLoading = false;
  String? _error;
  bool _isListening = false;

  GameConfigModel get config => _config;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isMaintenance => _config.maintenance;
  bool get isQuizEnabled => _config.quizEnabled;
  bool get isMillionaireEnabled => _config.millionaireEnabled;
  bool get isDailyChallengeEnabled => _config.dailyChallengeEnabled;

  Future<void> loadConfig() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _config = await _repository.loadConfig();
    } catch (e) {
      debugPrint('[GameConfigProvider] Erreur loadConfig: $e');
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Écoute temps réel de game_config/current (maintenance, versions,
  /// toggles de modes) — effet immédiat sans redémarrage.
  /// Idempotent: un double appel ne crée pas de 2e abonnement.
  void startListening() {
    if (_isListening) return;
    _isListening = true;
    _repository.configStream().listen(
      (config) {
        _config = config;
        notifyListeners();
      },
      onError: (e) {
        _error = e.toString();
        notifyListeners();
      },
    );
  }
}
