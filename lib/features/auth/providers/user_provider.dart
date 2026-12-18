import 'package:flutter/material.dart';
import '../../../core/config/backend_mode.dart';
import '../../../core/services/cloud_functions_service.dart';
import '../../../core/services/pending_game_queue.dart';
import '../../../models/user_model.dart';
import '../../../repositories/user_repository.dart';
import '../../../repositories/firebase/firestore_user_repository.dart';
import '../../../repositories/firebase/leaderboard_repository.dart';

class UserProvider extends ChangeNotifier {
  final UserRepository _repository;
  final FirestoreUserRepository _firestoreRepository;
  final CloudFunctionsService _cloudFunctions;
  final LeaderboardRepository _leaderboardRepository;

  UserProvider({
    UserRepository? repository,
    FirestoreUserRepository? firestoreRepository,
    CloudFunctionsService? cloudFunctions,
    LeaderboardRepository? leaderboardRepository,
  })  : _repository = repository ?? LocalUserRepository(),
        _firestoreRepository = firestoreRepository ?? FirestoreUserRepositoryImpl(),
        _cloudFunctions = cloudFunctions ?? CloudFunctionsService(),
        _leaderboardRepository = leaderboardRepository ?? FirestoreLeaderboardRepository();

  UserModel? _user;
  bool _isLoading = false;
  bool _isFirstLaunch = true;

  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  bool get isFirstLaunch => _isFirstLaunch;
  bool get hasUser => _user != null;

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    _user = await _repository.loadUser();
    _isFirstLaunch = _user == null;

    _isLoading = false;
    notifyListeners();
  }

  Future<void> createUser(String username, {String email = ''}) async {
    final now = DateTime.now();
    _user = UserModel(
      id: 'user_${now.millisecondsSinceEpoch}',
      username: username,
      email: email,
      createdAt: now,
      lastActiveAt: now,
    );
    await _repository.saveUser(_user!);
    _isFirstLaunch = false;
    notifyListeners();

    // Sync immédiat vers Firestore
    try {
      await _firestoreRepository.createUserIfNotExists(_user!);
    } catch (e) {
      debugPrint('[UserProvider] Erreur création Firestore: $e');
    }
  }

  Future<void> updateUsername(String newUsername) async {
    if (_user == null) return;
    _user = _user!.copyWith(
      username: newUsername,
      lastActiveAt: DateTime.now(),
    );
    await _repository.saveUser(_user!);
    notifyListeners();

    // Sync vers Firestore
    try {
      await _firestoreRepository.syncUserToFirestore(_user!);
    } catch (e) {
      debugPrint('[UserProvider] Erreur sync Firestore updateUsername: $e');
    }
  }

  /// Déduit des coins (achat boutique).
  /// - Mode serveur : validé par la Cloud Function `spendCoins`.
  /// - MODE INTÉRIMAIRE (sans billing) : déduction locale bornée,
  ///   persistée sur Firestore + classement (rules relaxées).
  /// Retourne false si refusé : le solde local n'est PAS modifié.
  Future<bool> spendCoins(int amount) async {
    if (_user == null || amount <= 0) return false;

    if (!kServerProgressEnabled) {
      if (_user!.coins < amount) return false;
      _user = _user!.copyWith(
        coins: _user!.coins - amount,
        lastActiveAt: DateTime.now(),
      );
      await _repository.saveUser(_user!);
      await _persistProgress();
      return true;
    }

    try {
      final newCoins = await _cloudFunctions.spendCoins(amount);
      _user = _user!.copyWith(
        coins: newCoins,
        lastActiveAt: DateTime.now(),
      );
      await _repository.saveUser(_user!);
      notifyListeners();
      return true;
    } catch (e) {
      CloudFunctionsService.logFailure('spendCoins', e);
      return false;
    }
  }

  /// Ajoute des coins gagnés en regardant une pub ([amount] = montant
  /// de la config admin). En mode serveur, le montant réel est calculé
  /// par la Cloud Function `grantAdCoins` (cooldown + quota quotidien).
  /// Retourne le montant réellement crédité (0 si refusé).
  Future<int> addCoins(int amount) async {
    if (_user == null || amount <= 0) return 0;

    if (!kServerProgressEnabled) {
      _user = _user!.copyWith(
        coins: _user!.coins + amount,
        lastActiveAt: DateTime.now(),
      );
      await _repository.saveUser(_user!);
      await _persistProgress();
      return amount;
    }

    try {
      final result = await _cloudFunctions.grantAdCoins();
      _user = _user!.copyWith(
        coins: result.newCoins,
        lastActiveAt: DateTime.now(),
      );
      await _repository.saveUser(_user!);
      notifyListeners();
      return result.earned;
    } catch (e) {
      CloudFunctionsService.logFailure('grantAdCoins', e);
      return 0;
    }
  }

  /// Récompense quotidienne ([amount] = config.dailyRewardCoins,
  /// ignorée en mode serveur : montant + « une fois par jour » gérés
  /// par la Cloud Function `claimDailyReward`).
  /// Retourne le montant réellement crédité (0 si déjà pris / erreur).
  Future<int> addDailyReward({int amount = 0}) async {
    if (_user == null) return 0;

    if (!kServerProgressEnabled) {
      if (amount <= 0) return 0;
      _user = _user!.copyWith(
        coins: _user!.coins + amount,
        lastActiveAt: DateTime.now(),
      );
      await _repository.saveUser(_user!);
      await _persistProgress();
      return amount;
    }

    try {
      final result = await _cloudFunctions.claimDailyReward();
      _user = _user!.copyWith(
        coins: result.newCoins,
        lastActiveAt: DateTime.now(),
      );
      await _repository.saveUser(_user!);
      notifyListeners();
      return result.earned;
    } catch (e) {
      CloudFunctionsService.logFailure('claimDailyReward', e);
      return 0;
    }
  }

  /// Applique le résultat de partie.
  /// - MODE INTÉRIMAIRE (sans billing) : calcul local des récompenses
  ///   (mêmes formules que le repli historique) + persistance
  ///   Firestore/classement — bornes appliquées par firestore.rules.
  /// - Mode serveur : validation Cloud Function, 3 tentatives puis
  ///   mise en file d'attente (`PendingGameQueue`). JAMAIS de crédit
  ///   local en mode serveur (audit P0-3).
  /// Retourne true si la progression a été appliquée.
  Future<bool> updateAfterGame({
    required int score,
    required int xpEarned,
    required int coinsEarned,
    required double accuracy,
    required double responseTime,
    required bool isWin,
    String mode = 'quiz',
    int? correctAnswers,
    int? totalQuestions,
    int difficulty = 1,
  }) async {
    if (_user == null || correctAnswers == null || totalQuestions == null) {
      return false;
    }

    if (!kServerProgressEnabled) {
      final u = _user!;
      final newGamesPlayed = u.gamesPlayed + 1;
      final newGamesWon = u.gamesWon + (isWin ? 1 : 0);
      final newBestScore = score > u.bestScore ? score : u.bestScore;
      _user = u.copyWith(
        totalXp: u.totalXp + xpEarned,
        coins: u.coins + coinsEarned,
        gamesPlayed: newGamesPlayed,
        gamesWon: newGamesWon,
        bestScore: newBestScore,
        averageAccuracy:
            ((u.averageAccuracy * u.gamesPlayed) + accuracy) / newGamesPlayed,
        averageResponseTime:
            ((u.averageResponseTime * u.gamesPlayed) + responseTime) /
                newGamesPlayed,
        lastActiveAt: DateTime.now(),
      );
      await _repository.saveUser(_user!);
      await _persistProgress();
      return true;
    }

    for (var attempt = 0; attempt < 3; attempt++) {
      if (attempt > 0) {
        await Future.delayed(Duration(seconds: attempt)); // 1s puis 2s
      }
      try {
        final validated = await _cloudFunctions.validateGameResult(
          mode: mode,
          score: score,
          correctAnswers: correctAnswers,
          totalQuestions: totalQuestions,
          avgResponseTime: responseTime,
          difficulty: difficulty,
        );
        await _applyValidatedResult(validated);
        return true;
      } catch (e) {
        CloudFunctionsService.logFailure('validateGameResult', e);
      }
    }

    // Serveur injoignable : on ne crédite RIEN localement, on rejoue
    // la validation plus tard (crédités à la prochaine ouverture).
    await PendingGameQueue.enqueue({
      'mode': mode,
      'score': score,
      'correctAnswers': correctAnswers,
      'totalQuestions': totalQuestions,
      'avgResponseTime': responseTime,
      'difficulty': difficulty,
    });
    return false;
  }

  /// Persiste la progression locale sur Firestore + le classement
  /// (MODE INTÉRIMAIRE uniquement — en mode serveur, les CF écrivent).
  Future<void> _persistProgress() async {
    try {
      await _firestoreRepository.syncUserToFirestore(_user!);
      await _leaderboardRepository.updateLeaderboardEntry(_user!);
    } catch (e) {
      debugPrint('[UserProvider] Erreur persistance progression: $e');
    }
    notifyListeners();
  }

  /// Applique le résultat validé par la Cloud Function. Celle-ci a
  /// déjà écrit `users/{uid}` + le leaderboard (écritures client
  /// bloquées par firestore.rules) : on met juste à jour le local.
  Future<void> _applyValidatedResult(ValidatedGameResult validated) async {
    if (_user == null) return;
    _user = _user!.copyWith(
      totalXp: validated.newTotalXp,
      coins: validated.newCoins,
      gamesPlayed: validated.gamesPlayed,
      gamesWon: validated.gamesWon,
      bestScore: validated.bestScore,
      averageAccuracy: validated.averageAccuracy,
      averageResponseTime: validated.averageResponseTime,
      lastActiveAt: DateTime.now(),
    );
    await _repository.saveUser(_user!);
    notifyListeners();
  }

  /// Rejoue les parties en attente (appelé au lancement, après que
  /// l'authentification est prête). S'arrête au premier échec en
  /// conservant la suite de la file. Sans billing, la file reste en
  /// suspend (elle sera rejouée après la bascule en mode serveur).
  Future<void> flushPendingValidations() async {
    if (!kServerProgressEnabled) return;
    final items = await PendingGameQueue.load();
    if (items.isEmpty) return;

    final remaining = <Map<String, dynamic>>[];
    var failed = false;
    for (final item in items) {
      if (failed) {
        remaining.add(item);
        continue;
      }
      try {
        final validated = await _cloudFunctions.validateGameResult(
          mode: item['mode'] as String? ?? 'quiz',
          score: (item['score'] as num?)?.toInt() ?? 0,
          correctAnswers: (item['correctAnswers'] as num?)?.toInt() ?? 0,
          totalQuestions: (item['totalQuestions'] as num?)?.toInt() ?? 1,
          avgResponseTime: (item['avgResponseTime'] as num?)?.toDouble() ?? 0,
          difficulty: (item['difficulty'] as num?)?.toInt() ?? 1,
        );
        await _applyValidatedResult(validated);
      } catch (e) {
        CloudFunctionsService.logFailure('flushPendingValidations', e);
        failed = true;
        remaining.add(item);
      }
    }
    await PendingGameQueue.save(remaining);
  }
}
