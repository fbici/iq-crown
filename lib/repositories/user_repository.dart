import 'dart:convert';
import '../models/user_model.dart';
import '../core/services/storage_service.dart';

abstract class UserRepository {
  Future<UserModel?> loadUser();
  Future<void> saveUser(UserModel user);
  Future<void> updateAfterGame({
    required int score,
    required int xpEarned,
    required int coinsEarned,
    required double accuracy,
    required double responseTime,
    required bool isWin,
  });
}

class LocalUserRepository implements UserRepository {
  final StorageService _storage;
  UserModel? _cachedUser;

  LocalUserRepository({StorageService? storage})
      : _storage = storage ?? StorageService();

  @override
  Future<UserModel?> loadUser() async {
    final json = await _storage.loadUserData();
    if (json == null) return null;
    _cachedUser = UserModel.fromMap(jsonDecode(json));
    return _cachedUser;
  }

  @override
  Future<void> saveUser(UserModel user) async {
    _cachedUser = user;
    await _storage.saveUserData(jsonEncode(user.toMap()));
  }

  @override
  Future<void> updateAfterGame({
    required int score,
    required int xpEarned,
    required int coinsEarned,
    required double accuracy,
    required double responseTime,
    required bool isWin,
  }) async {
    final user = _cachedUser;
    if (user == null) return;

    final newGamesPlayed = user.gamesPlayed + 1;
    final newGamesWon = user.gamesWon + (isWin ? 1 : 0);
    final newBestScore = score > user.bestScore ? score : user.bestScore;

    final newAvgAccuracy =
        ((user.averageAccuracy * user.gamesPlayed) + accuracy) /
            newGamesPlayed;
    final newAvgResponseTime =
        ((user.averageResponseTime * user.gamesPlayed) + responseTime) /
            newGamesPlayed;

    final updated = user.copyWith(
      totalXp: user.totalXp + xpEarned,
      coins: user.coins + coinsEarned,
      gamesPlayed: newGamesPlayed,
      gamesWon: newGamesWon,
      bestScore: newBestScore,
      averageAccuracy: newAvgAccuracy,
      averageResponseTime: newAvgResponseTime,
      lastActiveAt: DateTime.now(),
    );

    await saveUser(updated);
  }
}
